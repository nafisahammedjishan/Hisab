import Foundation
import SwiftData

@Model
public final class Roommate {
    @Attribute(.unique) public var id: UUID
    public var name: String
    public var phone: String?
    public var roomNumber: String?
    public var avatarColorHex: String
    public var isCurrentUser: Bool
    public var createdAt: Date
    
    @Relationship(deleteRule: .nullify, inverse: \SharedExpense.payer)
    public var expensesPaid: [SharedExpense]? = []

    @Relationship(deleteRule: .cascade, inverse: \SharedExpenseParticipant.roommate)
    public var participations: [SharedExpenseParticipant]? = []

    public init(
        id: UUID = UUID(),
        name: String,
        phone: String? = nil,
        roomNumber: String? = nil,
        avatarColorHex: String = "#3B82F6",
        isCurrentUser: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.phone = phone
        self.roomNumber = roomNumber
        self.avatarColorHex = avatarColorHex
        self.isCurrentUser = isCurrentUser
        self.createdAt = createdAt
    }
}

