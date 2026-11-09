import Foundation
import SwiftData

public struct CategoryBudgetProgress: Identifiable, Sendable {
    public let id: UUID
    public let categoryName: String
    public let banglaName: String
    public let iconName: String
    public let colorHex: String
    public let allocatedAmount: Decimal
    public let spentAmount: Decimal
    public let remainingAmount: Decimal
    public let progressRatio: Double
    public let warningThreshold: ThresholdLevel

    public enum ThresholdLevel: String, Sendable {
        case normal
        case reached50
        case reached75
        case reached90
        case exceeded100

        public var badgeText: String {
            switch self {
            case .normal: return "On Track"
            case .reached50: return "50% Used"
            case .reached75: return "75% Warning"
            case .reached90: return "90% Near Limit"
            case .exceeded100: return "Over Budget"
            }
        }
    }
}

public struct BudgetManager {

    /// Calculates progress for each category budget limit.
    public static func evaluateCategoryBudgets(
        allocations: [CategoryBudget],
        transactionsInCycle: [Transaction]
    ) -> [CategoryBudgetProgress] {
        allocations.compactMap { alloc in
            guard let cat = alloc.category else { return nil }
            let spent = transactionsInCycle
                .filter { $0.category?.id == cat.id && $0.type == .expense }
                .reduce(Decimal.zero) { $0 + $1.amount }

            let allocated = alloc.allocatedAmount
            let remaining = max(.zero, allocated - spent)
            let ratio: Double
            if allocated > .zero {
                let sDouble = NSDecimalNumber(decimal: spent).doubleValue
                let aDouble = NSDecimalNumber(decimal: allocated).doubleValue
                ratio = sDouble / aDouble
            } else {
                ratio = 0.0
            }

            let threshold: CategoryBudgetProgress.ThresholdLevel
            if ratio >= 1.0 {
                threshold = .exceeded100
            } else if ratio >= 0.9 {
                threshold = .reached90
            } else if ratio >= 0.75 {
                threshold = .reached75
            } else if ratio >= 0.5 {
                threshold = .reached50
            } else {
                threshold = .normal
            }

            return CategoryBudgetProgress(
                id: alloc.id,
                categoryName: cat.name,
                banglaName: cat.banglaName,
                iconName: cat.iconName,
                colorHex: cat.colorHex,
                allocatedAmount: allocated,
                spentAmount: spent,
                remainingAmount: remaining,
                progressRatio: min(ratio, 1.0),
                warningThreshold: threshold
            )
        }
    }

    /// Calculates rollover amount from previous cycle.
    public static func calculateRollover(
        previousBudgetLimit: Decimal,
        previousActualSpent: Decimal
    ) -> Decimal {
        max(.zero, previousBudgetLimit - previousActualSpent)
    }

    /// Generates default student budget allocations based on monthly allowance.
    /// E.g. 40% Food, 25% Accommodation/Mess, 10% Transport, 10% Education, 5% Personal, 10% Emergency.
    public static func defaultAllocations(for monthlyAllowance: Decimal) -> [ExpenseCategoryGroup: Decimal] {
        return [
            .food: (monthlyAllowance * Decimal(string: "0.40")!).roundedToTwoDecimals,
            .accommodation: (monthlyAllowance * Decimal(string: "0.25")!).roundedToTwoDecimals,
            .transportation: (monthlyAllowance * Decimal(string: "0.10")!).roundedToTwoDecimals,
            .education: (monthlyAllowance * Decimal(string: "0.10")!).roundedToTwoDecimals,
            .personal: (monthlyAllowance * Decimal(string: "0.05")!).roundedToTwoDecimals,
            .other: (monthlyAllowance * Decimal(string: "0.10")!).roundedToTwoDecimals
        ]
    }
}

