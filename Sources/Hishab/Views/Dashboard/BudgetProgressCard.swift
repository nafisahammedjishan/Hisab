import SwiftUI

public struct BudgetProgressCard: View {
    public let totalBudget: Decimal
    public let totalSpent: Decimal
    public let remainingBudget: Decimal
    public let useBanglaDigits: Bool

    public init(
        totalBudget: Decimal,
        totalSpent: Decimal,
        remainingBudget: Decimal,
        useBanglaDigits: Bool = false
    ) {
        self.totalBudget = totalBudget
        self.totalSpent = totalSpent
        self.remainingBudget = remainingBudget
        self.useBanglaDigits = useBanglaDigits
    }

    private var progressRatio: Double {
        guard totalBudget > .zero else { return 0 }
        let spent = NSDecimalNumber(decimal: totalSpent).doubleValue
        let budget = NSDecimalNumber(decimal: totalBudget).doubleValue
        return min(max(spent / budget, 0.0), 1.0)
    }

    private var percentageText: String {
        let percent = Int(progressRatio * 100)
        let str = "\(percent)%"
        return useBanglaDigits ? str.convertingToBanglaDigits() : str
    }

    private var progressColor: Color {
        if progressRatio >= 0.90 {
            return HishabColor.dangerRed
        } else if progressRatio >= 0.75 {
            return HishabColor.warningOrange
        } else {
            return HishabColor.primaryIndigo
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: HishabSpacing.md) {
            HStack {
                Text("Monthly Budget Progress")
                    .font(HishabFont.headline)
                    .foregroundColor(HishabColor.textPrimary)
                Spacer()
                Text(percentageText)
                    .font(HishabFont.subheadline)
                    .fontWeight(.bold)
                    .foregroundColor(progressColor)
            }

            // Progress Bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(HishabColor.surfaceElevated)
                        .frame(height: 10)

                    RoundedRectangle(cornerRadius: 6)
                        .fill(progressColor)
                        .frame(width: geo.size.width * CGFloat(progressRatio), height: 10)
                        .animation(.spring(response: 0.5), value: progressRatio)
                }
            }
            .frame(height: 10)

            // Spent vs Total
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Spent So Far")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textSecondary)
                    Text(totalSpent.toBDTCurrency(useBanglaDigits: useBanglaDigits))
                        .font(HishabFont.headline)
                        .foregroundColor(HishabColor.textPrimary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("Budget Limit")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textSecondary)
                    Text(totalBudget.toBDTCurrency(useBanglaDigits: useBanglaDigits))
                        .font(HishabFont.headline)
                        .foregroundColor(HishabColor.textPrimary)
                }
            }
        }
        .padding(HishabSpacing.lg)
        .hishabCard()
    }
}

