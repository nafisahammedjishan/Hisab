import Foundation
import SwiftData

@Model
public final class PaymentAccount {
    @Attribute(.unique) public var id: UUID
    public var name: String
    public var typeRaw: String
    public var openingBalance: Decimal
    public var currentBalance: Decimal
    public var accountNumberMasked: String?
    public var colorHex: String
    public var iconName: String
    public var isArchived: Bool
    public var createdAt: Date
    public var lastReconciledAt: Date?
    
    @Relationship(deleteRule: .cascade, inverse: \Transaction.paymentAccount)
    public var transactions: [Transaction]? = []

    @Relationship(deleteRule: .nullify, inverse: \AccountTransfer.fromAccount)
    public var transfersOut: [AccountTransfer]? = []

    @Relationship(deleteRule: .nullify, inverse: \AccountTransfer.toAccount)
    public var transfersIn: [AccountTransfer]? = []

    public init(
        id: UUID = UUID(),
        name: String,
        type: PaymentAccountType,
        openingBalance: Decimal = .zero,
        currentBalance: Decimal = .zero,
        accountNumberMasked: String? = nil,
        colorHex: String? = nil,
        iconName: String? = nil,
        isArchived: Bool = false,
        createdAt: Date = Date(),
        lastReconciledAt: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.typeRaw = type.rawValue
        self.openingBalance = openingBalance
        self.currentBalance = currentBalance
        self.accountNumberMasked = accountNumberMasked
        self.colorHex = colorHex ?? type.defaultColorHex
        self.iconName = iconName ?? type.defaultIconName
        self.isArchived = isArchived
        self.createdAt = createdAt
        self.lastReconciledAt = lastReconciledAt
    }

    public var accountType: PaymentAccountType {
        get { PaymentAccountType(rawValue: typeRaw) ?? .other }
        set { typeRaw = newValue.rawValue }
    }
}

