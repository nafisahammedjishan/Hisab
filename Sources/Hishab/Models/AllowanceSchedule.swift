import Foundation
import SwiftData

@Model
public final class AllowanceSchedule {
    @Attribute(.unique) public var id: UUID
    public var expectedDate: Date
    public var expectedAmount: Decimal
    public var sourceRaw: String
    public var isReceived: Bool
    public var actualReceivedDate: Date?
    public var actualAmount: Decimal?
    public var note: String?
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        expectedDate: Date,
        expectedAmount: Decimal,
        source: IncomeSource = .familyAllowance,
        isReceived: Bool = false,
        actualReceivedDate: Date? = nil,
        actualAmount: Decimal? = nil,
        note: String? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.expectedDate = expectedDate
        self.expectedAmount = expectedAmount
        self.sourceRaw = source.rawValue
        self.isReceived = isReceived
        self.actualReceivedDate = actualReceivedDate
        self.actualAmount = actualAmount
        self.note = note
        self.createdAt = createdAt
    }

    public var source: IncomeSource {
        get { IncomeSource(rawValue: sourceRaw) ?? .familyAllowance }
        set { sourceRaw = newValue.rawValue }
    }
}

