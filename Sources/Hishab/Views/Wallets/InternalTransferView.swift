import SwiftUI
import SwiftData

public struct InternalTransferView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState

    @Query private var accounts: [PaymentAccount]
    @Query private var categories: [ExpenseCategory]

    @State private var fromAccount: PaymentAccount?
    @State private var toAccount: PaymentAccount?
    @State private var amountText: String = ""
    @State private var feeText: String = "0"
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
                Section(header: Text(useBangla ? "অ্যাকাউন্ট নির্বাচন" : "Select Accounts")) {
                    Picker(useBangla ? "যেখান থেকে ট্রান্সফার হবে" : "From Account", selection: $fromAccount) {
                        ForEach(activeAccounts) { acc in
                            Text("\(acc.name) (\(acc.currentBalance.toBDTCurrency()))").tag(acc as PaymentAccount?)
                        }
                    }

                    Picker(useBangla ? "যে অ্যাকাউন্টে যাবে" : "To Account", selection: $toAccount) {
                        ForEach(activeAccounts.filter { $0.id != fromAccount?.id }) { acc in
                            Text("\(acc.name) (\(acc.currentBalance.toBDTCurrency()))").tag(acc as PaymentAccount?)
                        }
                    }
                }

                Section(header: Text(useBangla ? "টাকার পরিমাণ ও চার্জ" : "Amount & Transfer Fee")) {
                    HStack {
                        Text("৳")
                            .font(HishabFont.headline)
                        TextField("Transfer Amount (e.g. 1000)", text: $amountText)
                            .keyboardType(.numberPad)
                            .font(HishabFont.monospacedCurrency(size: 20))
                    }

                    HStack {
                        Text("Charge / Fee: ৳")
                            .font(HishabFont.subheadline)
                        TextField("0", text: $feeText)
                            .keyboardType(.numberPad)
                    }

                    // bKash Cash Out Fee Helper
                    if fromAccount?.typeRaw == PaymentAccountType.bKash.rawValue || fromAccount?.typeRaw == PaymentAccountType.nagad.rawValue {
                        Button("Auto-calculate bKash/Nagad Cash-Out Fee (1.49%)") {
                            if let amt = Decimal(string: amountText) {
                                let fee = (amt * Decimal(string: "0.0149")!).roundedToTwoDecimals
                                feeText = "\(fee)"
                            }
                        }
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.softBlue)
                    }
                }

                Section(header: Text("Note")) {
                    TextField("e.g. ATM cash withdrawal, Bank to bKash add money", text: $note)
                }

                Section(footer: Text("Internal transfers do NOT count as income or expenses. They simply move money between your wallets.")) {
                    EmptyView()
                }

                if let err = errorMessage {
                    Section {
                        Text(err)
                            .font(HishabFont.caption)
                            .foregroundColor(HishabColor.dangerRed)
                    }
                }
            }
            .navigationTitle(useBangla ? "অভ্যন্তরীণ ট্রান্সফার" : "Internal Transfer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Transfer") { executeTransfer() }
                }
            }
            .onAppear {
                fromAccount = activeAccounts.first { $0.typeRaw == PaymentAccountType.bankAccount.rawValue } ?? activeAccounts.first
                toAccount = activeAccounts.first { $0.typeRaw == PaymentAccountType.bKash.rawValue } ?? activeAccounts.last
            }
        }
    }

    private func executeTransfer() {
        guard let from = fromAccount, let to = toAccount, from.id != to.id else {
            errorMessage = "Please choose two different accounts."
            return
        }

        guard let amount = Decimal(string: amountText), amount > .zero else {
            errorMessage = "Please enter a valid transfer amount."
            return
        }

        let fee = Decimal(string: feeText) ?? .zero
        let totalDeduction = amount + fee

        guard from.currentBalance >= totalDeduction else {
            errorMessage = "Insufficient balance in \(from.name) (৳\(from.currentBalance))."
            return
        }

        // Deduct from sender
        from.currentBalance -= totalDeduction

        // Credit receiver
        to.currentBalance += amount

        // Log AccountTransfer record (excluded from income/expenses)
        let transfer = AccountTransfer(
            amount: amount,
            transferFee: fee,
            date: Date(),
            note: note.isEmpty ? "Transfer from \(from.name) to \(to.name)" : note,
            fromAccount: from,
            toAccount: to
        )
        modelContext.insert(transfer)

        // If a transfer fee exists (e.g. bKash Cash Out fee), record the fee as a personal expense
        if fee > .zero {
            let feeCategory = categories.first { $0.group == .other }
            let feeTxn = Transaction(
                title: "\(from.name) Transfer Fee",
                amount: fee,
                type: .expense,
                date: Date(),
                category: feeCategory,
                paymentAccount: from,
                note: "Service charge for transferring ৳\(amount) to \(to.name)"
            )
            modelContext.insert(feeTxn)
        }

        try? modelContext.save()

        #if os(iOS)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        #endif

        dismiss()
    }
}

