import Foundation
import SwiftData

@Model
public final class Income {
    @Attribute(.unique) public var id: UUID
    public var title: String
    public var amount: Decimal
    public var sourceRaw: String
    public var date: Date
    public var note: String?
    public var createdAt: Date
    
    public var paymentAccount: PaymentAccount?

    public init(
        id: UUID = UUID(),
        title: String,
        amount: Decimal,
        source: IncomeSource = .familyAllowance,
        date: Date = Date(),
        note: String? = nil,
        paymentAccount: PaymentAccount? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.amount = amount
        self.sourceRaw = source.rawValue
        self.date = date
        self.note = note
        self.paymentAccount = paymentAccount
        self.createdAt = createdAt
    }

    public var source: IncomeSource {
        get { IncomeSource(rawValue: sourceRaw) ?? .other }
        set { sourceRaw = newValue.rawValue }
    }
}

