import SwiftUI
import SwiftData

public struct DailySafeToSpendCard: View {
    public let availableBalance: Decimal
    public let todaySpent: Decimal
    public let remainingBudget: Decimal
    public let daysRemaining: Int
    public let safeDailySpend: Decimal
    public let emergencyReserve: Decimal
    public let unpaidBills: Decimal
    public let isLowBudgetMode: Bool
    public let useBanglaDigits: Bool
    public var onQuickAdd: () -> Void

    public init(
        availableBalance: Decimal,
        todaySpent: Decimal,
        remainingBudget: Decimal,
        daysRemaining: Int,
        safeDailySpend: Decimal,
        emergencyReserve: Decimal = .zero,
        unpaidBills: Decimal = .zero,
        isLowBudgetMode: Bool = false,
        useBanglaDigits: Bool = false,
        onQuickAdd: @escaping () -> Void
    ) {
        self.availableBalance = availableBalance
        self.todaySpent = todaySpent
        self.remainingBudget = remainingBudget
        self.daysRemaining = daysRemaining
        self.safeDailySpend = safeDailySpend
        self.emergencyReserve = emergencyReserve
        self.unpaidBills = unpaidBills
        self.isLowBudgetMode = isLowBudgetMode
        self.useBanglaDigits = useBanglaDigits
        self.onQuickAdd = onQuickAdd
    }

    private var isOverDailyTarget: Bool {
        todaySpent > safeDailySpend
    }

    private var overspendDifference: Decimal {
        max(.zero, todaySpent - safeDailySpend)
    }

    private var remainingForToday: Decimal {
        max(.zero, safeDailySpend - todaySpent)
    }

    private var cardStatusStyle: StatusBadgeStyle {
        if isLowBudgetMode || availableBalance <= emergencyReserve {
            return .danger
        } else if isOverDailyTarget {
            return .warning
        } else {
            return .safe
        }
    }

    private var statusText: String {
        if isLowBudgetMode {
            return "SURVIVAL MODE ACTIVE"
        } else if isOverDailyTarget {
            return "OVER DAILY TARGET"
        } else {
            return "SAFE TO SPEND TODAY"
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: HishabSpacing.md) {
            // Header: Status badge & Cycle Days
            HStack {
                StatusBadge(
                    statusText,
                    icon: isOverDailyTarget ? "exclamationmark.triangle.fill" : "shield.checkered",
                    style: cardStatusStyle
                )
                Spacer()
                Text("\(daysRemaining) days left in cycle")
                    .font(HishabFont.caption)
                    .foregroundColor(HishabColor.textSecondary)
            }

            // Main Display: Safe Daily Amount
            VStack(alignment: .leading, spacing: 2) {
                Text(safeDailySpend.toBDTCurrency(includeDecimals: false, useBanglaDigits: useBanglaDigits))
                    .font(HishabFont.heroAmount)
                    .foregroundColor(HishabColor.textPrimary)

                Text(isOverDailyTarget
                     ? "You exceeded today's recommended spending by \(overspendDifference.toBDTCurrency(includeDecimals: false, useBanglaDigits: useBanglaDigits))."
                     : "Recommended daily limit to comfortably reach your next allowance.")
                    .font(HishabFont.footnote)
                    .foregroundColor(isOverDailyTarget ? HishabColor.dangerRed : HishabColor.textSecondary)
            }

            Divider()
                .background(HishabColor.border)

            // Today's Actual Spending vs Target
            HStack(spacing: HishabSpacing.lg) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Today's Spent")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textSecondary)
                    Text(todaySpent.toBDTCurrency(includeDecimals: false, useBanglaDigits: useBanglaDigits))
                        .font(HishabFont.headline)
                        .foregroundColor(isOverDailyTarget ? HishabColor.dangerRed : HishabColor.textPrimary)
                }

                Spacer()

                VStack(alignment: .leading, spacing: 2) {
                    Text("Remaining for Today")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textSecondary)
                    Text(remainingForToday.toBDTCurrency(includeDecimals: false, useBanglaDigits: useBanglaDigits))
                        .font(HishabFont.headline)
                        .foregroundColor(remainingForToday > .zero ? HishabColor.successGreen : HishabColor.textSecondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("Total Remaining")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textSecondary)
                    Text(availableBalance.toBDTCurrency(includeDecimals: false, useBanglaDigits: useBanglaDigits))
                        .font(HishabFont.headline)
                        .foregroundColor(HishabColor.textPrimary)
                }
            }

            if unpaidBills > .zero || emergencyReserve > .zero {
                HStack(spacing: HishabSpacing.sm) {
                    Image(systemName: "info.circle.fill")
                        .font(.system(size: 12))
                        .foregroundColor(HishabColor.softBlue)
                    Text("Calculated after reserving \(emergencyReserve.toBDTCurrency()) emergency funds & \(unpaidBills.toBDTCurrency()) upcoming bills.")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textMuted)
                }
            }
        }
        .padding(HishabSpacing.lg)
        .hishabCard(
            borderColor: isOverDailyTarget ? HishabColor.warningOrange.opacity(0.5) : HishabColor.border
        )
    }
}

