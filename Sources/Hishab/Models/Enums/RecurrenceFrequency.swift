import Foundation

public enum RecurrenceFrequency: String, Codable, CaseIterable, Identifiable, Sendable {
    case daily = "daily"
    case weekly = "weekly"
    case monthly = "monthly"
    case semester = "semester"
    case yearly = "yearly"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .daily:
            return "Daily"
        case .weekly:
            return "Weekly"
        case .monthly:
            return "Monthly"
        case .semester:
            return "Per Semester (৬ মাস)"
        case .yearly:
            return "Yearly"
        }
    }

    public var banglaName: String {
        switch self {
        case .daily:
            return "দৈনিক"
        case .weekly:
            return "সাপ্তাহিক"
        case .monthly:
            return "মাসিক"
        case .semester:
            return "সেমিস্টার ভিত্তিক"
        case .yearly:
            return "বার্ষিক"
        }
    }
}

