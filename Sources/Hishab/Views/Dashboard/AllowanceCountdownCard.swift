import SwiftUI

public struct AllowanceCountdownCard: View {
    public let nextAllowanceDate: Date
    public let expectedAmount: Decimal
    public let currentBalance: Decimal
    public let daysRemaining: Int
    public let recommendedDaily: Decimal
    public let averageDailySpent: Decimal
    public let predictedBalanceOnDay: Decimal
    public let isLowBudgetMode: Bool
    public let useBanglaDigits: Bool

    public init(
        nextAllowanceDate: Date,
        expectedAmount: Decimal,
        currentBalance: Decimal,
        daysRemaining: Int,
        recommendedDaily: Decimal,
        averageDailySpent: Decimal,
        predictedBalanceOnDay: Decimal,
        isLowBudgetMode: Bool = false,
        useBanglaDigits: Bool = false
    ) {
        self.nextAllowanceDate = nextAllowanceDate
        self.expectedAmount = expectedAmount
        self.currentBalance = currentBalance
        self.daysRemaining = daysRemaining
        self.recommendedDaily = recommendedDaily
        self.averageDailySpent = averageDailySpent
        self.predictedBalanceOnDay = predictedBalanceOnDay
        self.isLowBudgetMode = isLowBudgetMode
        self.useBanglaDigits = useBanglaDigits
    }

    private var dateFormatter: DateFormatter {
        let f = DateFormatter()
        f.dateFormat = "d MMMM yyyy"
        return f
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: HishabSpacing.md) {
            HStack {
                HStack(spacing: HishabSpacing.xs) {
                    Image(systemName: "hourglass")
                        .foregroundColor(HishabColor.softBlue)
                    Text("Allowance Countdown")
                        .font(HishabFont.headline)
                        .foregroundColor(HishabColor.textPrimary)
                }
                Spacer()
                Text("\(daysRemaining) days left")
                    .font(HishabFont.caption)
                    .fontWeight(.semibold)
                    .padding(.horizontal, HishabSpacing.sm)
                    .padding(.vertical, HishabSpacing.xxs)
                    .background(HishabColor.softBlueSubtle)
                    .foregroundColor(HishabColor.softBlue)
                    .clipShape(Capsule())
            }

            // Expected info
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Next Allowance")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textSecondary)
                    Text(dateFormatter.string(from: nextAllowanceDate))
                        .font(HishabFont.headline)
                        .foregroundColor(HishabColor.textPrimary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("Expected Amount")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textSecondary)
                    Text(expectedAmount.toBDTCurrency(useBanglaDigits: useBanglaDigits))
                        .font(HishabFont.headline)
                        .foregroundColor(HishabColor.successGreen)
                }
            }

            // Financial Survival Mode banner if low
            if isLowBudgetMode || currentBalance <= 1500 {
                HStack(alignment: .top, spacing: HishabSpacing.sm) {
                    Image(systemName: "flame.fill")
                        .foregroundColor(HishabColor.warningOrange)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Financial Survival Mode")
                            .font(HishabFont.caption)
                            .fontWeight(.bold)
                            .foregroundColor(HishabColor.warningOrange)
                        Text("Prioritize meals, mess bills & transport until \(nextAllowanceDate.formattedRelative(useBangla: useBanglaDigits)).")
                            .font(HishabFont.caption)
                            .foregroundColor(HishabColor.textSecondary)
                    }
                }
                .padding(HishabSpacing.sm)
                .background(HishabColor.warningOrangeSubtle)
                .clipShape(RoundedRectangle(cornerRadius: HishabRadius.sm))
            }

            Divider()
                .background(HishabColor.border)

            // Metrics: Average daily spent & Predicted balance on arrival day
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Avg Daily Spending")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textSecondary)
                    Text(averageDailySpent.toBDTCurrency(useBanglaDigits: useBanglaDigits))
                        .font(HishabFont.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(HishabColor.textPrimary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("Predicted Balance on Day")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textSecondary)
                    Text(predictedBalanceOnDay.toBDTCurrency(useBanglaDigits: useBanglaDigits))
                        .font(HishabFont.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(predictedBalanceOnDay >= .zero ? HishabColor.successGreen : HishabColor.dangerRed)
                }
            }
        }
        .padding(HishabSpacing.lg)
        .hishabCard()
    }
}

