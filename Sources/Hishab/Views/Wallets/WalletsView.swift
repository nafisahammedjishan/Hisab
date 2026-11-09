import SwiftUI
import SwiftData

public struct WalletsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState

    @Query private var accounts: [PaymentAccount]
    @Query(sort: \AccountTransfer.date, order: .reverse) private var transfers: [AccountTransfer]

    @State private var isTransferPresented: Bool = false
    @State private var isAddAccountPresented: Bool = false
    @State private var accountToReconcile: PaymentAccount? = nil
    @State private var reconciledAmountText: String = ""

    public init() {}

    private var useBangla: Bool {
        appState.currentLanguage == .bn
    }

    private var totalBalance: Decimal {
        accounts.filter { !$0.isArchived }.reduce(Decimal.zero) { $0 + $1.currentBalance }
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: HishabSpacing.lg) {
                    // Total Balance Card
                    heroBalanceCard

                    // Quick Actions
                    HStack(spacing: HishabSpacing.md) {
                        Button(action: { isTransferPresented = true }) {
                            HStack {
                                Image(systemName: "arrow.left.arrow.right")
                                Text(useBangla ? "টাকা ট্রান্সফার" : "Transfer Funds")
                            }
                            .font(HishabFont.subheadline)
                            .fontWeight(.bold)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, HishabSpacing.md)
                            .background(HishabColor.primaryIndigo)
                            .foregroundColor(.white)
                            .clipShape(RoundedRectangle(cornerRadius: HishabRadius.md))
                        }
                        .buttonStyle(.plain)

                        Button(action: { isAddAccountPresented = true }) {
                            HStack {
                                Image(systemName: "plus.circle.fill")
                                Text(useBangla ? "নতুন অ্যাকাউন্ট" : "Add Account")
                            }
                            .font(HishabFont.subheadline)
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, HishabSpacing.md)
                            .hishabCard()
                        }
                        .buttonStyle(.plain)
                    }

                    // Accounts List
                    VStack(alignment: .leading, spacing: HishabSpacing.sm) {
                        Text(useBangla ? "অ্যাকাউন্ট ও ওয়ালেটসমূহ" : "Accounts & Wallets")
                            .font(HishabFont.headline)
                            .foregroundColor(HishabColor.textPrimary)

                        ForEach(accounts.filter { !$0.isArchived }) { acc in
                            accountCard(acc)
                        }
                    }

                    // Recent Transfers History
                    if !transfers.isEmpty {
                        VStack(alignment: .leading, spacing: HishabSpacing.sm) {
                            Text(useBangla ? "ট্রান্সফার হিস্টোরি" : "Internal Transfers")
                                .font(HishabFont.headline)
                                .foregroundColor(HishabColor.textPrimary)

                            ForEach(transfers.prefix(5)) { tr in
                                HStack {
                                    Image(systemName: "arrow.left.arrow.right.circle.fill")
                                        .foregroundColor(HishabColor.softBlue)
                                        .frame(width: 24)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(tr.fromAccount?.name ?? "Account") → \(tr.toAccount?.name ?? "Account")")
                                            .font(HishabFont.headline)
                                        Text(tr.date.formattedRelative(useBangla: useBangla))
                                            .font(HishabFont.caption)
                                            .foregroundColor(HishabColor.textMuted)
                                    }

                                    Spacer()

                                    Text(tr.amount.toBDTCurrency(useBanglaDigits: useBangla))
                                        .font(HishabFont.monospacedCurrency(size: 15, weight: .bold))
                                        .foregroundColor(HishabColor.textPrimary)
                                }
                                .padding()
                                .hishabCard()
                            }
                        }
                    }

                    Spacer(minLength: 40)
                }
                .padding()
            }
            .background(HishabColor.background.ignoresSafeArea())
            .navigationTitle(useBangla ? "ওয়ালেট ও অ্যাকাউন্ট" : "Wallets & Accounts")
            .sheet(isPresented: $isTransferPresented) {
                InternalTransferView()
            }
            .sheet(isPresented: $isAddAccountPresented) {
                addAccountSheet
            }
            .sheet(item: $accountToReconcile) { acc in
                reconcileSheet(for: acc)
            }
        }
    }

    // MARK: - Subviews

    private var heroBalanceCard: some View {
        VStack(alignment: .leading, spacing: HishabSpacing.md) {
            Text(useBangla ? "মোট ব্যালেন্স" : "Total Net Balance")
                .font(HishabFont.caption)
                .foregroundColor(HishabColor.textSecondary)

            Text(totalBalance.toBDTCurrency(useBanglaDigits: useBangla))
                .font(HishabFont.heroAmount)
                .foregroundColor(HishabColor.textPrimary)

            HStack {
                Text("\(accounts.filter { !$0.isArchived }.count) active accounts")
                    .font(HishabFont.footnote)
                    .foregroundColor(HishabColor.textSecondary)
                Spacer()
                Text("Tap any account to reconcile balance")
                    .font(HishabFont.caption)
                    .foregroundColor(HishabColor.softBlue)
            }
        }
        .padding()
        .hishabCard()
    }

    private func accountCard(_ acc: PaymentAccount) -> some View {
        VStack(alignment: .leading, spacing: HishabSpacing.sm) {
            HStack {
                Circle()
                    .fill(Color(hex: acc.colorHex))
                    .frame(width: 10, height: 10)

                Text(acc.name)
                    .font(HishabFont.headline)
                    .foregroundColor(HishabColor.textPrimary)

                if let mask = acc.accountNumberMasked {
                    Text("(\(mask))")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textMuted)
                }

                Spacer()

                Text(acc.currentBalance.toBDTCurrency(useBanglaDigits: useBangla))
                    .font(HishabFont.monospacedCurrency(size: 17, weight: .bold))
                    .foregroundColor(HishabColor.textPrimary)
            }

            Divider()
                .background(HishabColor.border)

            HStack {
                if let last = acc.lastReconciledAt {
                    Text("Reconciled: \(last.formattedRelative(useBangla: useBangla))")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textMuted)
                } else {
                    Text("Opening Balance: \(acc.openingBalance.toBDTCurrency())")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textMuted)
                }

                Spacer()

                Button("Reconcile") {
                    accountToReconcile = acc
                    reconciledAmountText = "\(acc.currentBalance)"
                }
                .font(HishabFont.caption)
                .fontWeight(.bold)
                .foregroundColor(HishabColor.softBlue)
            }
        }
        .padding()
        .hishabCard()
    }

    private func reconcileSheet(for acc: PaymentAccount) -> some View {
        NavigationStack {
            VStack(spacing: HishabSpacing.lg) {
                Text("Reconcile \(acc.name) Balance")
                    .font(HishabFont.title3)
                    .fontWeight(.bold)

                Text("Enter the actual physical balance in your \(acc.name) to calibrate Hishab with real life.")
                    .font(HishabFont.footnote)
                    .foregroundColor(HishabColor.textSecondary)
                    .multilineTextAlignment(.center)

                HStack {
                    Text("৳")
                        .font(HishabFont.title2)
                    TextField("0", text: $reconciledAmountText)
                        .font(HishabFont.monospacedCurrency(size: 26))
                        .keyboardType(.numberPad)
                }
                .padding()
                .hishabCard()

                HishabButton("Save Reconciled Balance", icon: "checkmark") {
                    if let newBal = Decimal(string: reconciledAmountText) {
                        acc.currentBalance = newBal
                        acc.lastReconciledAt = Date()
                        try? modelContext.save()
                    }
                    accountToReconcile = nil
                }

                Spacer()
            }
            .padding()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { accountToReconcile = nil }
                }
            }
        }
        .presentationDetents([.medium])
    }

    private var addAccountSheet: some View {
        AddAccountModalView()
    }
}

struct AddAccountModalView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var name: String = ""
    @State private var selectedType: PaymentAccountType = .bKash
    @State private var openingBalanceText: String = "0"
    @State private var maskedNumber: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Account Details")) {
                    Picker("Account Type", selection: $selectedType) {
                        ForEach(PaymentAccountType.allCases) { type in
                            Text(type.displayName).tag(type)
                        }
                    }

                    TextField("Account Label (e.g. Personal bKash, Hall ATM)", text: $name)
                    TextField("Opening Balance", text: $openingBalanceText)
                        .keyboardType(.numberPad)
                    TextField("Masked Number (Optional e.g. 017***123)", text: $maskedNumber)
                }
            }
            .navigationTitle("Add Payment Account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let bal = Decimal(string: openingBalanceText) ?? .zero
                        let accName = name.isEmpty ? selectedType.displayName : name
                        let account = PaymentAccount(
                            name: accName,
                            type: selectedType,
                            openingBalance: bal,
                            currentBalance: bal,
                            accountNumberMasked: maskedNumber.isEmpty ? nil : maskedNumber
                        )
                        modelContext.insert(account)
                        try? modelContext.save()
                        dismiss()
                    }
                }
            }
        }
    }
}

