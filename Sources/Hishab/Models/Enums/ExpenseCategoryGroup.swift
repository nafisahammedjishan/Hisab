import Foundation

public enum ExpenseCategoryGroup: String, Codable, CaseIterable, Identifiable, Sendable {
    case food = "food"
    case accommodation = "accommodation"
    case transportation = "transportation"
    case education = "education"
    case personal = "personal"
    case social = "social"
    case other = "other"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .food:
            return "Food & Dining"
        case .accommodation:
            return "Accommodation & Mess"
        case .transportation:
            return "Transportation"
        case .education:
            return "Education & Study"
        case .personal:
            return "Personal & Health"
        case .social:
            return "Social & Treats"
        case .other:
            return "Other Expenses"
        }
    }

    public var banglaName: String {
        switch self {
        case .food:
            return "খাবার ও মেসের মিল"
        case .accommodation:
            return "আবাসন ও মেস খরচ"
        case .transportation:
            return "যাতায়াত ও ভাড়া"
        case .education:
            return "পড়াশোনা ও বইপত্র"
        case .personal:
            return "ব্যক্তিগত ও স্বাস্থ্য"
        case .social:
            return "বন্ধুবান্ধব ও সামাজিক"
        case .other:
            return "অন্যান্য খরচ"
        }
    }

    public var iconName: String {
        switch self {
        case .food:
            return "fork.knife"
        case .accommodation:
            return "house.fill"
        case .transportation:
            return "car.fill"
        case .education:
            return "book.fill"
        case .personal:
            return "person.crop.circle.fill"
        case .social:
            return "person.2.fill"
        case .other:
            return "square.grid.2x2.fill"
        }
    }

    public var defaultColorHex: String {
        switch self {
        case .food:
            return "#F59E0B" // Amber
        case .accommodation:
            return "#4F46E5" // Indigo
        case .transportation:
            return "#06B6D4" // Cyan
        case .education:
            return "#3B82F6" // Blue
        case .personal:
            return "#EC4899" // Pink
        case .social:
            return "#8B5CF6" // Purple
        case .other:
            return "#6B7280" // Gray
        }
    }
}

