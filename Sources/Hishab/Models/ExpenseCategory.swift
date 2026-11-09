import Foundation
import SwiftData

@Model
public final class ExpenseCategory {
    @Attribute(.unique) public var id: UUID
    public var name: String
    public var banglaName: String
    public var groupRaw: String
    public var iconName: String
    public var colorHex: String
    public var isDefault: Bool
    public var isEssential: Bool // Crucial for Financial Survival Mode
    public var createdAt: Date
    
    @Relationship(deleteRule: .nullify, inverse: \Transaction.category)
    public var transactions: [Transaction]? = []

    @Relationship(deleteRule: .cascade, inverse: \CategoryBudget.category)
    public var categoryBudgets: [CategoryBudget]? = []

    public init(
        id: UUID = UUID(),
        name: String,
        banglaName: String,
        group: ExpenseCategoryGroup,
        iconName: String,
        colorHex: String,
        isDefault: Bool = false,
        isEssential: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.banglaName = banglaName
        self.groupRaw = group.rawValue
        self.iconName = iconName
        self.colorHex = colorHex
        self.isDefault = isDefault
        self.isEssential = isEssential
        self.createdAt = createdAt
    }

    public var group: ExpenseCategoryGroup {
        get { ExpenseCategoryGroup(rawValue: groupRaw) ?? .other }
        set { groupRaw = newValue.rawValue }
    }
}

