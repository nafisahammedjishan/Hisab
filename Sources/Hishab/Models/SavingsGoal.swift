import Foundation
import SwiftData

@Model
public final class SavingsGoal {
    @Attribute(.unique) public var id: UUID
    public var title: String
    public var targetAmount: Decimal
    public var currentAmount: Decimal
    public var targetDate: Date?
    public var iconName: String
    public var colorHex: String
    public var notes: String?
    public var isCompleted: Bool
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        title: String,
        targetAmount: Decimal,
        currentAmount: Decimal = .zero,
        targetDate: Date? = nil,
        iconName: String = "target",
        colorHex: String = "#10B981",
        notes: String? = nil,
        isCompleted: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.targetAmount = targetAmount
        self.currentAmount = currentAmount
        self.targetDate = targetDate
        self.iconName = iconName
        self.colorHex = colorHex
        self.notes = notes
        self.isCompleted = isCompleted
        self.createdAt = createdAt
    }

    public var progressRatio: Double {
        guard targetAmount > .zero else { return 0 }
        let currentDouble = NSDecimalNumber(decimal: currentAmount).doubleValue
        let targetDouble = NSDecimalNumber(decimal: targetAmount).doubleValue
        return min(max(currentDouble / targetDouble, 0.0), 1.0)
    }

    public var remainingAmount: Decimal {
        max(.zero, targetAmount - currentAmount)
    }
}

