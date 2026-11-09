import Foundation

public struct SafeToSpendResult: Sendable, Equatable {
    public let dailySafeLimit: Decimal
    public let todaySpent: Decimal
    public let remainingForToday: Decimal
    public let isOverDailyLimit: Bool
    public let overspendDelta: Decimal
    public let status: SpendingStatus
    public let daysRemainingInCycle: Int
    public let daysRemainingUntilAllowance: Int
    public let predictedCycleEndBalance: Decimal
    public let exhaustionDate: Date?
    public let isExhaustionBeforeAllowance: Bool
    public let guidanceMessage: String
    public let guidanceBangla: String

    public enum SpendingStatus: String, Sendable {
        case safe
        case warning
        case critical
        case survival
    }
}

public struct SafeToSpendEngine {

    /// Computes the complete Daily Safe-to-Spend financial state.
    /// - Parameters:
    ///   - availableBalance: Sum of active cash/bKash/Nagad/Bank balances.
    ///   - todaySpent: Total expenses recorded for today.
    ///   - emergencyReserve: Buffer reserved aside (e.g. ৳1,000).
    ///   - unpaidEssentialBills: Sum of unpaid essential recurring bills (e.g. mess bill, seat rent).
    ///   - pendingSavingsTarget: Sum allocated towards active savings goals this month.
    ///   - daysRemainingInCycle: Days left until the monthly cycle resets (minimum 1).
    ///   - nextAllowanceDate: Expected arrival date of family allowance or income.
    ///   - averageDailySpent: Historic average daily spending this cycle.
    ///   - isManualSurvivalMode: Whether user manually engaged Low-Budget Mode.
    /// - Returns: Fully evaluated `SafeToSpendResult`.
    public static func calculate(
        availableBalance: Decimal,
        todaySpent: Decimal,
        emergencyReserve: Decimal = .zero,
        unpaidEssentialBills: Decimal = .zero,
        pendingSavingsTarget: Decimal = .zero,
        daysRemainingInCycle: Int,
        nextAllowanceDate: Date,
        averageDailySpent: Decimal,
        isManualSurvivalMode: Bool = false
    ) -> SafeToSpendResult {
        let safeDays = max(1, daysRemainingInCycle)
        let daysToAllowance = max(0, Date().daysRemaining(until: nextAllowanceDate))

        // Total protected obligations
        let obligations = emergencyReserve + unpaidEssentialBills + pendingSavingsTarget
        let netSpendable = max(.zero, availableBalance - obligations)

        // Flexible recommendation formula
        let rawDailyLimit = netSpendable.safeDivided(by: Decimal(safeDays))
        let dailyLimit = isManualSurvivalMode ? (rawDailyLimit * Decimal(string: "0.75")!).roundedToTwoDecimals : rawDailyLimit

        let isOver = todaySpent > dailyLimit
        let overDelta = max(.zero, todaySpent - dailyLimit)
        let remainingToday = max(.zero, dailyLimit - todaySpent)

        // Status Determination
        let status: SafeToSpendResult.SpendingStatus
        if isManualSurvivalMode || availableBalance <= emergencyReserve {
            status = .survival
        } else if availableBalance <= (emergencyReserve + 500) {
            status = .critical
        } else if isOver {
            status = .warning
        } else {
            status = .safe
        }

        // Predicted Balance at end of cycle
        let expectedBurnRemaining = averageDailySpent * Decimal(safeDays)
        let predictedBalance = availableBalance - expectedBurnRemaining

        // Budget Exhaustion Prediction
        var exhaustionDate: Date? = nil
        var isExhaustionEarly = false

        if averageDailySpent > .zero && availableBalance > .zero {
            let burnDaysDouble = NSDecimalNumber(decimal: availableBalance).doubleValue / NSDecimalNumber(decimal: averageDailySpent).doubleValue
            let burnDaysInt = max(1, Int(burnDaysDouble))
            exhaustionDate = Calendar.current.date(byAdding: .day, value: burnDaysInt, to: Date())

            if let exhaust = exhaustionDate, exhaust < nextAllowanceDate {
                isExhaustionEarly = true
            }
        }

        // Contextual Guidance Messages
        let guidanceEn: String
        let guidanceBn: String

        if status == .survival {
            guidanceEn = "Your balance is critical! Prioritize mess meals, medicine, and campus bus until \(nextAllowanceDate.formattedRelative(useBangla: false))."
            guidanceBn = "টাকা প্রায় শেষ! পরবর্তী হাতখরচ পাওয়ার আগ পর্যন্ত শুধু মেসের খাবার ও জরুরি যাতায়াত চালু রাখুন।"
        } else if isOver {
            guidanceEn = "You exceeded today's recommended spending by \(overDelta.toBDTCurrency()). Your remaining daily budget has been adjusted."
            guidanceBn = "আজকের খরচের লক্ষ্যমাত্রা \(overDelta.toBDTCurrency(useBanglaDigits: true)) ছাড়িয়ে গেছে। বাকি দিনগুলোর দৈনিক বাজেট সমন্বয় করা হয়েছে।"
        } else if isExhaustionEarly {
            guidanceEn = "Warning: At your current pace, your funds may run out before your next allowance arrives on \(nextAllowanceDate.formattedRelative(useBangla: false))."
            guidanceBn = "সতর্কবার্তা: বর্তমান খরচের গতি বজায় থাকলে পরবর্তী হাতখরচ আসার আগেই টাকা শেষ হয়ে যেতে পারে।"
        } else {
            guidanceEn = "You have \(remainingToday.toBDTCurrency()) available for today's spending. Stay within this limit to maintain your monthly budget."
            guidanceBn = "আজকের জন্য আর \(remainingToday.toBDTCurrency(useBanglaDigits: true)) খরচ করতে পারেন। মাস শেষ হওয়া পর্যন্ত এই গতি বজায় রাখুন।"
        }

        return SafeToSpendResult(
            dailySafeLimit: dailyLimit,
            todaySpent: todaySpent,
            remainingForToday: remainingToday,
            isOverDailyLimit: isOver,
            overspendDelta: overDelta,
            status: status,
            daysRemainingInCycle: safeDays,
            daysRemainingUntilAllowance: daysToAllowance,
            predictedCycleEndBalance: predictedBalance,
            exhaustionDate: exhaustionDate,
            isExhaustionBeforeAllowance: isExhaustionEarly,
            guidanceMessage: guidanceEn,
            guidanceBangla: guidanceBn
        )
    }
}

