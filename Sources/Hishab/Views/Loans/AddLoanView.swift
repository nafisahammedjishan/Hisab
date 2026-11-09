import SwiftUI
import SwiftData

public struct AddLoanView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState

    @Query private var accounts: [PaymentAccount]

    @State private var loanType: LoanType = .borrowed
    @State private var personName: String = ""
    @State private var personPhone: String = ""
    @State private var amountText: String = ""
    @State private var selectedAccount: PaymentAccount?
    @State private var hasDueDate: Bool = true
    @State private var dueDate: Date = Calendar.current.date(byAdding: .day, value: 14, to: Date()) ?? Date()
    @State private var note: String = ""
    @State private var errorMessage: String? = nil

    public init() {}

    private var useBangla: Bool {
        appState.currentLanguage == .bn
    }

    private var activeAccounts: [PaymentAccount] {
        accounts.filter { !$0.isArchived }
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section(header: Text(useBangla ? "ঋণ বা ধারের ধরণ" : "Loan Type")) {
                    Picker("Loan Type", selection: $loanType) {
                        Text(loanTypeTitle(.borrowed)).tag(LoanType.borrowed)
                        Text(loanTypeTitle(.lent)).tag(LoanType.lent)
                    }
                    .pickerStyle(.segmented)

                    Text(loanType == .borrowed
                         ? (useBangla ? "আপনি কারও কাছ থেকে টাকা ধার নিয়েছেন (আপনার দেনা)।" : "You borrowed money from someone. You need to repay it.")
                         : (useBangla ? "আপনি কাউকে টাকা ধার দিয়েছেন (আপনার পাওনা)।" : "You lent money to someone. They need to pay you back."))
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textSecondary)
                }

                Section(header: Text(useBangla ? "ব্যক্তির তথ্য ও টাকার পরিমাণ" : "Person & Amount")) {
                    TextField(useBangla ? "ব্যক্তির নাম (যেমন: ফাহিম, তানভীর ভাই, হল ক্যান্টিন)" : "Person Name (e.g. Fahim, Senior Brother, Canteen)", text: $personName)

                    TextField(useBangla ? "মোবাইল নম্বর (ঐচ্ছিক)" : "Phone Number (Optional)", text: $personPhone)
                        .keyboardType(.phonePad)

                    HStack {
                        Text("৳")
                            .font(HishabFont.headline)
                        TextField("Amount (e.g. 1000)", text: $amountText)
                            .keyboardType(.numberPad)
                            .font(HishabFont.monospacedCurrency(size: 20))
                    }
                }

                Section(header: Text(loanType == .borrowed
                                     ? (useBangla ? "টাকা জমা হবে যে অ্যাকাউন্টে" : "Deposit Money Into Account")
                                     : (useBangla ? "টাকা প্রদান করা হয়েছে যে অ্যাকাউন্ট থেকে" : "Paid From Account"))) {
                    Picker("Account", selection: $selectedAccount) {
                        ForEach(activeAccounts) { acc in
                            Text("\(acc.name) (\(acc.currentBalance.toBDTCurrency()))").tag(acc as PaymentAccount?)
                        }
                    }
                }

                Section(header: Text(useBangla ? "ফেরতের সম্ভাব্য তারিখ" : "Expected Repayment Date")) {
                    Toggle(useBangla ? "ফেরতের নির্দিষ্ট তারিখ আছে" : "Has Due Date", isOn: $hasDueDate)
                    if hasDueDate {
                        DatePicker("Due Date", selection: $dueDate, in: Date()..., displayedComponents: [.date])
                    }
                    TextField(useBangla ? "নোট বা কারণ (ঐচ্ছিক)" : "Note / Reason (Optional)", text: $note)
                }

                if let err = errorMessage {
                    Section {
                        Text(err)
                            .font(HishabFont.caption)
                            .foregroundColor(HishabColor.dangerRed)
                    }
                }
            }
            .navigationTitle(useBangla ? "ধার / দেনা-পাওনা যুক্ত করুন" : "Add Loan / Debt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveLoan() }
                }
            }
            .onAppear {
                if selectedAccount == nil {
                    selectedAccount = activeAccounts.first { $0.typeRaw == PaymentAccountType.bKash.rawValue } ?? activeAccounts.first
                }
            }
        }
    }

    private func loanTypeTitle(_ type: LoanType) -> String {
        switch type {
        case .borrowed:
            return useBangla ? "ধার নিয়েছি (দেনা)" : "I Borrowed"
        case .lent:
            return useBangla ? "ধার দিয়েছি (পাওনা)" : "I Lent"
        }
    }

    private func saveLoan() {
        guard let amount = Decimal(string: amountText), amount > .zero else {
            errorMessage = "Please enter a valid amount."
            return
        }

        guard !personName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "Please enter the person's name."
            return
        }

        let account = selectedAccount ?? activeAccounts.first

        // Adjust wallet balance accordingly
        if loanType == .borrowed {
            // Money came into my wallet
            account?.currentBalance += amount
        } else {
            // Money left my wallet
            guard let acc = account, acc.currentBalance >= amount else {
                errorMessage = "Insufficient balance in \(account?.name ?? "account")."
                return
            }
            acc.currentBalance -= amount
        }

        let loan = StudentLoan(
            personName: personName.trimmingCharacters(in: .whitespacesAndNewlines),
            personPhone: personPhone.isEmpty ? nil : personPhone,
            amount: amount,
            repaidAmount: .zero,
            type: loanType,
            dueDate: hasDueDate ? dueDate : nil,
            note: note.isEmpty ? nil : note,
            isSettled: false,
            account: account
        )

        modelContext.insert(loan)
        try? modelContext.save()

        #if os(iOS)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        #endif

        dismiss()
    }
}

