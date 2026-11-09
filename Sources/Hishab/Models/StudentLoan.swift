import Foundation
import SwiftData

@Model
public final class StudentLoan {
    @Attribute(.unique) public var id: UUID
    public var personName: String
    public var personPhone: String?
    public var amount: Decimal
    public var repaidAmount: Decimal
    public var typeRaw: String
    public var dueDate: Date?
    public var note: String?
    public var isSettled: Bool
    public var settledDate: Date?
    public var createdAt: Date
    
    public var account: PaymentAccount?

    @Relationship(deleteRule: .cascade, inverse: \LoanRepayment.loan)
    public var repayments: [LoanRepayment]? = []

    public init(
        id: UUID = UUID(),
        personName: String,
        personPhone: String? = nil,
        amount: Decimal,
        repaidAmount: Decimal = .zero,
        type: LoanType = .borrowed,
        dueDate: Date? = nil,
        note: String? = nil,
        isSettled: Bool = false,
        settledDate: Date? = nil,
        account: PaymentAccount? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.personName = personName
        self.personPhone = personPhone
        self.amount = amount
        self.repaidAmount = repaidAmount
        self.typeRaw = type.rawValue
        self.dueDate = dueDate
        self.note = note
        self.isSettled = isSettled
        self.settledDate = settledDate
        self.account = account
        self.createdAt = createdAt
    }

    public var type: LoanType {
        get { LoanType(rawValue: typeRaw) ?? .borrowed }
        set { typeRaw = newValue.rawValue }
    }

    public var remainingAmount: Decimal {
        max(.zero, amount - repaidAmount)
    }

    public var progressRatio: Double {
        guard amount > .zero else { return 0 }
        let repaidD = NSDecimalNumber(decimal: repaidAmount).doubleValue
        let amountD = NSDecimalNumber(decimal: amount).doubleValue
        return min(max(repaidD / amountD, 0.0), 1.0)
    }
}

@Model
public final class LoanRepayment {
    @Attribute(.unique) public var id: UUID
    public var amount: Decimal
    public var date: Date
    public var note: String?
    public var createdAt: Date

    public var loan: StudentLoan?
    public var paymentAccount: PaymentAccount?

    public init(
        id: UUID = UUID(),
        amount: Decimal,
        date: Date = Date(),
        note: String? = nil,
        loan: StudentLoan? = nil,
        paymentAccount: PaymentAccount? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.amount = amount
        self.date = date
        self.note = note
        self.loan = loan
        self.paymentAccount = paymentAccount
        self.createdAt = createdAt
    }
}

