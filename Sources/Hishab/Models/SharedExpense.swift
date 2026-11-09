import Foundation
import SwiftData

@Model
public final class SharedExpense {
    @Attribute(.unique) public var id: UUID
    public var title: String
    public var totalAmount: Decimal
    public var date: Date
    public var splitTypeRaw: String
    public var notes: String?
    public var isFullySettled: Bool
    public var createdAt: Date
    
    public var payer: Roommate?
    public var category: ExpenseCategory?
    
    @Relationship(deleteRule: .cascade, inverse: \SharedExpenseParticipant.sharedExpense)
    public var participants: [SharedExpenseParticipant]? = []

    @Relationship(deleteRule: .nullify, inverse: \Transaction.sharedExpense)
    public var personalTransaction: Transaction?

    public init(
        id: UUID = UUID(),
        title: String,
        totalAmount: Decimal,
        date: Date = Date(),
        payer: Roommate? = nil,
        category: ExpenseCategory? = nil,
        splitType: SplitType = .equal,
        notes: String? = nil,
        isFullySettled: Bool = false,
        personalTransaction: Transaction? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.totalAmount = totalAmount
        self.date = date
        self.payer = payer
        self.category = category
        self.splitTypeRaw = splitType.rawValue
        self.notes = notes
        self.isFullySettled = isFullySettled
        self.personalTransaction = personalTransaction
        self.createdAt = createdAt
    }

    public var splitType: SplitType {
        get { SplitType(rawValue: splitTypeRaw) ?? .equal }
        set { splitTypeRaw = newValue.rawValue }
    }
}

@Model
public final class SharedExpenseParticipant {
    @Attribute(.unique) public var id: UUID
    public var shareAmount: Decimal
    public var paidShareAmount: Decimal
    public var isSettled: Bool
    public var settledDate: Date?
    
    public var sharedExpense: SharedExpense?
    public var roommate: Roommate?

    public init(
        id: UUID = UUID(),
        shareAmount: Decimal,
        paidShareAmount: Decimal = .zero,
        isSettled: Bool = false,
        settledDate: Date? = nil,
        sharedExpense: SharedExpense? = nil,
        roommate: Roommate? = nil
    ) {
        self.id = id
        self.shareAmount = shareAmount
        self.paidShareAmount = paidShareAmount
        self.isSettled = isSettled
        self.settledDate = settledDate
        self.sharedExpense = sharedExpense
        self.roommate = roommate
    }

    public var remainingOwed: Decimal {
        max(.zero, shareAmount - paidShareAmount)
    }
}

