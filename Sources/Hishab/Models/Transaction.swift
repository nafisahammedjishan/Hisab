import Foundation
import SwiftData

@Model
public final class Transaction {
    @Attribute(.unique) public var id: UUID
    public var title: String
    public var amount: Decimal
    public var typeRaw: String
    public var date: Date
    public var note: String?
    
    @Attribute(.externalStorage)
    public var receiptImageData: Data?
    
    public var isRecurring: Bool
    public var isShared: Bool
    public var createdAt: Date
    
    public var category: ExpenseCategory?
    public var paymentAccount: PaymentAccount?
    
    public var sharedExpense: SharedExpense?

    public init(
        id: UUID = UUID(),
        title: String,
        amount: Decimal,
        type: TransactionType = .expense,
        date: Date = Date(),
        category: ExpenseCategory? = nil,
        paymentAccount: PaymentAccount? = nil,
        note: String? = nil,
        receiptImageData: Data? = nil,
        isRecurring: Bool = false,
        isShared: Bool = false,
        sharedExpense: SharedExpense? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.amount = amount
        self.typeRaw = type.rawValue
        self.date = date
        self.category = category
        self.paymentAccount = paymentAccount
        self.note = note
        self.receiptImageData = receiptImageData
        self.isRecurring = isRecurring
        self.isShared = isShared
        self.sharedExpense = sharedExpense
        self.createdAt = createdAt
    }

    public var type: TransactionType {
        get { TransactionType(rawValue: typeRaw) ?? .expense }
        set { typeRaw = newValue.rawValue }
    }
}

