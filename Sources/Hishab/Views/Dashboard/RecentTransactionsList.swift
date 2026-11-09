import SwiftUI

public struct RecentTransactionsList: View {
    public let transactions: [Transaction]
    public let useBanglaDigits: Bool
    public var onSelectTransaction: (Transaction) -> Void
    public var onViewAll: () -> Void

    public init(
        transactions: [Transaction],
        useBanglaDigits: Bool = false,
        onSelectTransaction: @escaping (Transaction) -> Void,
        onViewAll: @escaping () -> Void
    ) {
        self.transactions = transactions
        self.useBanglaDigits = useBanglaDigits
        self.onSelectTransaction = onSelectTransaction
        self.onViewAll = onViewAll
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: HishabSpacing.md) {
            HStack {
                Text("Recent Transactions")
                    .font(HishabFont.title3)
                    .foregroundColor(HishabColor.textPrimary)
                Spacer()
                Button("View All") {
                    onViewAll()
                }
                .font(HishabFont.subheadline)
                .foregroundColor(HishabColor.softBlue)
            }

            if transactions.isEmpty {
                VStack(spacing: HishabSpacing.sm) {
                    Image(systemName: "tray")
                        .font(.system(size: 32))
                        .foregroundColor(HishabColor.textMuted)
                    Text("No transactions yet this cycle.")
                        .font(HishabFont.footnote)
                        .foregroundColor(HishabColor.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, HishabSpacing.lg)
                .hishabCard()
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(transactions.prefix(5).enumerated()), id: \.element.id) { index, item in
                        Button(action: {
                            onSelectTransaction(item)
                        }) {
                            HStack(spacing: HishabSpacing.md) {
                                // Category Icon
                                let iconName = item.category?.iconName ?? "cart.fill"
                                let colorHex = item.category?.colorHex ?? "#3B82F6"
                                Image(systemName: iconName)
                                    .font(.system(size: 16))
                                    .foregroundColor(.white)
                                    .frame(width: 36, height: 36)
                                    .background(Color(hex: colorHex))
                                    .clipShape(Circle())

                                // Title, Category & Account
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.title)
                                        .font(HishabFont.headline)
                                        .foregroundColor(HishabColor.textPrimary)
                                        .lineLimit(1)

                                    HStack(spacing: 4) {
                                        if let acc = item.paymentAccount {
                                            Text(acc.name)
                                                .font(HishabFont.caption)
                                                .foregroundColor(HishabColor.textMuted)
                                            Text("•")
                                                .font(HishabFont.caption)
                                                .foregroundColor(HishabColor.textMuted)
                                        }
                                        Text(item.date.formattedRelative(useBangla: useBanglaDigits))
                                            .font(HishabFont.caption)
                                            .foregroundColor(HishabColor.textSecondary)
                                    }
                                }

                                Spacer()

                                // Amount
                                CurrencyText(
                                    item.amount,
                                    size: 16,
                                    weight: .semibold,
                                    useBanglaDigits: useBanglaDigits,
                                    showSign: true,
                                    isExpense: item.type == .expense
                                )
                            }
                            .padding(.vertical, HishabSpacing.md)
                        }
                        .buttonStyle(.plain)

                        if index < min(transactions.count, 5) - 1 {
                            Divider()
                                .background(HishabColor.border)
                        }
                    }
                }
                .padding(.horizontal, HishabSpacing.lg)
                .hishabCard()
            }
        }
    }
}

