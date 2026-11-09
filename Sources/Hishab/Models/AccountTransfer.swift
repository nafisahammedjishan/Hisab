import Foundation
import SwiftData

@Model
public final class AccountTransfer {
    @Attribute(.unique) public var id: UUID
    public var amount: Decimal
    public var transferFee: Decimal
    public var date: Date
    public var note: String?
    public var createdAt: Date
    
    public var fromAccount: PaymentAccount?
    public var toAccount: PaymentAccount?

    public init(
        id: UUID = UUID(),
        amount: Decimal,
        transferFee: Decimal = .zero,
        date: Date = Date(),
        note: String? = nil,
        fromAccount: PaymentAccount? = nil,
        toAccount: PaymentAccount? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.amount = amount
        self.transferFee = transferFee
        self.date = date
        self.note = note
        self.fromAccount = fromAccount
        self.toAccount = toAccount
        self.createdAt = createdAt
    }
}

