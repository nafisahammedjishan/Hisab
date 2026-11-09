import SwiftUI
import SwiftData

public struct RecordLoanRepaymentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState

    public let loan: StudentLoan

    @Query private var accounts: [PaymentAccount]

    @State private var repaymentAmountText: String = ""
    @State private var selectedAccount: PaymentAccount?
    @State private var note: String = ""
    @State private var errorMessage: String? = nil

    public init(loan: StudentLoan) {
        self.loan = loan
    }

    private var useBangla: Bool {
        appState.currentLanguage == .bn
    }

    private var activeAccounts: [PaymentAccount] {
        accounts.filter { !$0.isArchived }
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section(header: Text(useBangla ? "ঋণের বর্তমান অবস্থা" : "Loan Status")) {
                    HStack {
                        Text(loan.personName)
                            .font(HishabFont.headline)
                        Spacer()
                        StatusBadge(
                            loan.type == .borrowed
                                ? (useBangla ? "দেনা (পরিশোধ করবেন)" : "Borrowed (You Owe)")
                                : (useBangla ? "পাওনা (ফেরত পাবেন)" : "Lent (They Owe)"),
                            style: loan.type == .borrowed ? .danger : .safe
                        )
                    }

                    HStack {
                        Text("Total Amount")
                        Spacer()
                        Text(loan.amount.toBDTCurrency(useBanglaDigits: useBangla))
                            .font(HishabFont.monospacedCurrency(size: 14))
                    }

                    HStack {
                        Text("Already Repaid")
                        Spacer()
                        Text(loan.repaidAmount.toBDTCurrency(useBanglaDigits: useBangla))
                            .font(HishabFont.monospacedCurrency(size: 14))
                    }

                    HStack {
                        Text("Remaining Owed")
                            .fontWeight(.bold)
                        Spacer()
                        Text(loan.remainingAmount.toBDTCurrency(useBanglaDigits: useBangla))
                            .font(HishabFont.monospacedCurrency(size: 16, weight: .bold))
                            .foregroundColor(loan.type == .borrowed ? HishabColor.dangerRed : HishabColor.successGreen)
                    }
                }

                Section(header: Text(useBangla ? "পরিশোধ বা সংগ্রহের পরিমাণ" : "Payment Amount")) {
                    HStack {
                        Text("৳")
                            .font(HishabFont.headline)
                        TextField("Amount", text: $repaymentAmountText)
                            .keyboardType(.numberPad)
                            .font(HishabFont.monospacedCurrency(size: 20))
                    }

                    Button("Pay Full Remaining (\(loan.remainingAmount.toBDTCurrency(useBanglaDigits: useBangla)))") {
                        repaymentAmountText = "\(loan.remainingAmount)"
                    }
                    .font(HishabFont.caption)
                    .foregroundColor(HishabColor.softBlue)
                }

                Section(header: Text(loan.type == .borrowed
                                     ? (useBangla ? "যে অ্যাকাউন্ট থেকে পরিশোধ করবেন" : "Pay From Account")
                                     : (useBangla ? "যে অ্যাকাউন্টে ফেরত টাকা জমা হবে" : "Deposit Returned Money Into"))) {
                    Picker("Account", selection: $selectedAccount) {
                        ForEach(activeAccounts) { acc in
                            Text("\(acc.name) (\(acc.currentBalance.toBDTCurrency()))").tag(acc as PaymentAccount?)
                        }
                    }
                }

                Section(header: Text("Note")) {
                    TextField("Optional note", text: $note)
                }

                if let err = errorMessage {
                    Section {
                        Text(err)
                            .font(HishabFont.caption)
                            .foregroundColor(HishabColor.dangerRed)
                    }
                }
            }
            .navigationTitle(loan.type == .borrowed
                             ? (useBangla ? "দেনা পরিশোধ করুন" : "Repay Borrowed Loan")
                             : (useBangla ? "পাওনা সংগ্রহ করুন" : "Collect Lent Money"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Confirm") { recordRepayment() }
                }
            }
            .onAppear {
                repaymentAmountText = "\(loan.remainingAmount)"
                selectedAccount = activeAccounts.first { $0.typeRaw == PaymentAccountType.cash.rawValue } ?? activeAccounts.first
            }
        }
    }

    private func recordRepayment() {
        guard let amount = Decimal(string: repaymentAmountText), amount > .zero else {
            errorMessage = "Please enter a valid amount."
            return
        }

        let account = selectedAccount ?? activeAccounts.first

        if loan.type == .borrowed {
            // I am paying back money I borrowed -> money leaves my wallet
            guard let acc = account, acc.currentBalance >= amount else {
                errorMessage = "Insufficient balance in \(account?.name ?? "account")."
                return
            }
            acc.currentBalance -= amount
        } else {
            // Friend is paying me back -> money enters my wallet
            account?.currentBalance += amount
        }

        loan.repaidAmount += amount
        if loan.repaidAmount >= loan.amount {
            loan.isSettled = true
            loan.settledDate = Date()
        }

        let rep = LoanRepayment(
            amount: amount,
            date: Date(),
            note: note.isEmpty ? nil : note,
            loan: loan,
            paymentAccount: account
        )
        modelContext.insert(rep)

        try? modelContext.save()

        #if os(iOS)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        #endif

        dismiss()
    }
}

