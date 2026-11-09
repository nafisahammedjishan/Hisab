import Foundation
import SwiftData

@Model
public final class RecurringPayment {
    @Attribute(.unique) public var id: UUID
    public var title: String
    public var amount: Decimal
    public var frequencyRaw: String
    public var dueDay: Int // Day of month (1...31)
    public var reminderEnabled: Bool
    public var reminderDaysAhead: Int
    public var isEssential: Bool
    public var isMessBill: Bool
    public var isActive: Bool
    public var lastPaidDate: Date?
    public var createdAt: Date
    
    public var category: ExpenseCategory?

    public init(
        id: UUID = UUID(),
        title: String,
        amount: Decimal,
        frequency: RecurrenceFrequency = .monthly,
        dueDay: Int = 10,
        reminderEnabled: Bool = true,
        reminderDaysAhead: Int = 3,
        isEssential: Bool = true,
        isMessBill: Bool = false,
        isActive: Bool = true,
        lastPaidDate: Date? = nil,
        category: ExpenseCategory? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.amount = amount
        self.frequencyRaw = frequency.rawValue
        self.dueDay = min(max(dueDay, 1), 31)
        self.reminderEnabled = reminderEnabled
        self.reminderDaysAhead = reminderDaysAhead
        self.isEssential = isEssential
        self.isMessBill = isMessBill
        self.isActive = isActive
        self.lastPaidDate = lastPaidDate
        self.category = category
        self.createdAt = createdAt
    }

    public var frequency: RecurrenceFrequency {
        get { RecurrenceFrequency(rawValue: frequencyRaw) ?? .monthly }
        set { frequencyRaw = newValue.rawValue }
    }
}

