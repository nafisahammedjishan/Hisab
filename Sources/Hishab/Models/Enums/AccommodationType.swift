import Foundation

public enum AccommodationType: String, Codable, CaseIterable, Identifiable, Sendable {
    case universityHall = "university_hall"
    case privateHostel = "private_hostel"
    case mess = "mess"
    case sharedApartment = "shared_apartment"
    case livingWithFamily = "living_with_family"
    case other = "other"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .universityHall:
            return "University Hall (হল)"
        case .privateHostel:
            return "Private Hostel (হোস্টেল)"
        case .mess:
            return "Mess (মেস)"
        case .sharedApartment:
            return "Shared Apartment (বাসা/ফ্ল্যাট)"
        case .livingWithFamily:
            return "Living with Family (পরিবারের সাথে)"
        case .other:
            return "Other (অন্যান্য)"
        }
    }

    public var banglaName: String {
        switch self {
        case .universityHall:
            return "বিশ্ববিদ্যালয় হল"
        case .privateHostel:
            return "প্রাইভেট হোস্টেল"
        case .mess:
            return "ছাত্র মেস"
        case .sharedApartment:
            return "শেয়ার্ড ফ্ল্যাট"
        case .livingWithFamily:
            return "পরিবারের সাথে"
        case .other:
            return "অন্যান্য"
        }
    }

    public var iconName: String {
        switch self {
        case .universityHall:
            return "building.columns.fill"
        case .privateHostel:
            return "building.2.fill"
        case .mess:
            return "person.3.fill"
        case .sharedApartment:
            return "house.lodge.fill"
        case .livingWithFamily:
            return "house.fill"
        case .other:
            return "ellipsis.circle.fill"
        }
    }
}

