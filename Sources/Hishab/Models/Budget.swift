import Foundation
import SwiftData

@Model
public final class Budget {
    @Attribute(.unique) public var id: UUID
    public var year: Int
    public var month: Int
    public var totalLimit: Decimal
    public var rolloverAmount: Decimal
    public var createdAt: Date
    
    @Relationship(deleteRule: .cascade, inverse: \CategoryBudget.budget)
    public var categoryBudgets: [CategoryBudget]? = []

    public init(
        id: UUID = UUID(),
        year: Int,
        month: Int,
        totalLimit: Decimal,
        rolloverAmount: Decimal = .zero,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.year = year
        self.month = month
        self.totalLimit = totalLimit
        self.rolloverAmount = rolloverAmount
        self.createdAt = createdAt
    }
}

@Model
public final class CategoryBudget {
    @Attribute(.unique) public var id: UUID
    public var allocatedAmount: Decimal
    public var budget: Budget?
    public var category: ExpenseCategory?
    
    public var hasNotified50: Bool
    public var hasNotified75: Bool
    public var hasNotified90: Bool
    public var hasNotified100: Bool

    public init(
        id: UUID = UUID(),
        allocatedAmount: Decimal,
        budget: Budget? = nil,
        category: ExpenseCategory? = nil,
        hasNotified50: Bool = false,
        hasNotified75: Bool = false,
        hasNotified90: Bool = false,
        hasNotified100: Bool = false
    ) {
        self.id = id
        self.allocatedAmount = allocatedAmount
        self.budget = budget
        self.category = category
        self.hasNotified50 = hasNotified50
        self.hasNotified75 = hasNotified75
        self.hasNotified90 = hasNotified90
        self.hasNotified100 = hasNotified100
    }
}

