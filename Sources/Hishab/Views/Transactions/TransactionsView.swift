import SwiftUI
import SwiftData

public struct TransactionsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState

    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @Query private var accounts: [PaymentAccount]

    @State private var searchText: String = ""
    @State private var selectedAccountFilter: String = "ALL"
    @State private var selectedTypeFilter: String = "ALL" // ALL, EXPENSE, INCOME

    public init() {}

    private var useBangla: Bool {
        appState.currentLanguage == .bn
    }

    private var filteredTransactions: [Transaction] {
        transactions.filter { txn in
            let matchesSearch = searchText.isEmpty ||
                txn.title.localizedCaseInsensitiveContains(searchText) ||
                (txn.note?.localizedCaseInsensitiveContains(searchText) ?? false) ||
                (txn.category?.name.localizedCaseInsensitiveContains(searchText) ?? false) ||
                (txn.category?.banglaName.localizedCaseInsensitiveContains(searchText) ?? false)

            let matchesAccount = selectedAccountFilter == "ALL" ||
                txn.paymentAccount?.name == selectedAccountFilter

            let matchesType = selectedTypeFilter == "ALL" ||
                (selectedTypeFilter == "EXPENSE" && txn.type == .expense) ||
                (selectedTypeFilter == "INCOME" && txn.type == .income)

            return matchesSearch && matchesAccount && matchesType
        }
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search Field
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(HishabColor.textSecondary)
                    TextField(useBangla ? "লেনদেন খুঁজুন..." : "Search transactions, notes, categories...", text: $searchText)
                        .font(HishabFont.body)
                    if !searchText.isEmpty {
                        Button(action: { searchText = "" }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(HishabColor.textSecondary)
                        }
                    }
                }
                .padding(HishabSpacing.md)
                .background(HishabColor.surface)
                .clipShape(RoundedRectangle(cornerRadius: HishabRadius.md))
                .overlay(RoundedRectangle(cornerRadius: HishabRadius.md).stroke(HishabColor.border, lineWidth: 1))
                .padding(.horizontal)
                .padding(.top, HishabSpacing.sm)

                // Account Filter Chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: HishabSpacing.xs) {
                        filterChip(title: "All Accounts", tag: "ALL")
                        ForEach(accounts.filter { !$0.isArchived }) { acc in
                            filterChip(title: acc.name, tag: acc.name)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, HishabSpacing.sm)
                }

                // Transaction List
                if filteredTransactions.isEmpty {
                    VStack(spacing: HishabSpacing.md) {
                        Spacer()
                        Image(systemName: "tray.fill")
                            .font(.system(size: 40))
                            .foregroundColor(HishabColor.textMuted)
                        Text(useBangla ? "কোনো লেনদেন পাওয়া যায়নি" : "No transactions found")
                            .font(HishabFont.headline)
                            .foregroundColor(HishabColor.textSecondary)
                        Spacer()
                    }
                } else {
                    List {
                        ForEach(filteredTransactions) { txn in
                            transactionRow(txn)
                                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                                .listRowSeparator(.hidden)
                                .listRowBackground(Color.clear)
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    Button(role: .destructive) {
                                        deleteTransaction(txn)
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .background(HishabColor.background.ignoresSafeArea())
            .navigationTitle(useBangla ? "লেনদেনসমূহ" : "Transactions")
        }
    }

    private func filterChip(title: String, tag: String) -> some View {
        Button(action: {
            selectedAccountFilter = tag
        }) {
            Text(title)
                .font(HishabFont.caption)
                .fontWeight(.semibold)
                .padding(.horizontal, HishabSpacing.md)
                .padding(.vertical, 6)
                .background(selectedAccountFilter == tag ? HishabColor.primaryIndigo : HishabColor.surface)
                .foregroundColor(selectedAccountFilter == tag ? .white : HishabColor.textPrimary)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(HishabColor.border, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func transactionRow(_ txn: Transaction) -> some View {
        HStack(spacing: HishabSpacing.md) {
            let cat = txn.category
            Image(systemName: cat?.iconName ?? "cart.fill")
                .font(.system(size: 16))
                .foregroundColor(.white)
                .frame(width: 40, height: 40)
                .background(Color(hex: cat?.colorHex ?? "#3B82F6"))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(txn.title)
                    .font(HishabFont.headline)
                    .foregroundColor(HishabColor.textPrimary)

                HStack(spacing: 4) {
                    if let acc = txn.paymentAccount {
                        Text(acc.name)
                            .font(HishabFont.caption)
                            .foregroundColor(HishabColor.textMuted)
                        Text("•")
                            .font(HishabFont.caption)
                            .foregroundColor(HishabColor.textMuted)
                    }
                    Text(txn.date.formattedRelative(useBangla: useBangla))
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textSecondary)
                }
            }

            Spacer()

            CurrencyText(
                txn.amount,
                size: 16,
                weight: .bold,
                useBanglaDigits: useBangla,
                showSign: true,
                isExpense: txn.type == .expense
            )
        }
        .padding(HishabSpacing.md)
        .hishabCard()
    }

    private func deleteTransaction(_ txn: Transaction) {
        // Revert balance on payment account
        if let acc = txn.paymentAccount {
            if txn.type == .expense {
                acc.currentBalance += txn.amount // refund
            } else {
                acc.currentBalance -= txn.amount
            }
        }
        modelContext.delete(txn)
        try? modelContext.save()
    }
}

