import Foundation
import SwiftData

@Model
public final class MessMealRecord {
    @Attribute(.unique) public var id: UUID
    public var date: Date
    public var breakfastCount: Double
    public var lunchCount: Double
    public var dinnerCount: Double
    public var note: String?
    public var createdAt: Date

    public var roommate: Roommate?

    public init(
        id: UUID = UUID(),
        date: Date = Date(),
        breakfastCount: Double = 0.5,
        lunchCount: Double = 1.0,
        dinnerCount: Double = 1.0,
        note: String? = nil,
        roommate: Roommate? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.date = date
        self.breakfastCount = breakfastCount
        self.lunchCount = lunchCount
        self.dinnerCount = dinnerCount
        self.note = note
        self.roommate = roommate
        self.createdAt = createdAt
    }

    public var totalMeals: Double {
        breakfastCount + lunchCount + dinnerCount
    }
}

