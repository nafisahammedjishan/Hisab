import Foundation

public enum IncomeSource: String, Codable, CaseIterable, Identifiable, Sendable {
    case familyAllowance = "family_allowance"
    case tuition = "tuition"
    case freelancing = "freelancing"
    case scholarship = "scholarship"
    case partTimeJob = "part_time_job"
    case other = "other"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .familyAllowance:
            return "Family Allowance (মাসিক খরচ)"
        case .tuition:
            return "Tuition (টিউশনি)"
        case .freelancing:
            return "Freelancing"
        case .scholarship:
            return "Scholarship / Stipend"
        case .partTimeJob:
            return "Part-time Job"
        case .other:
            return "Other Income"
        }
    }

    public var banglaName: String {
        switch self {
        case .familyAllowance:
            return "বাড়ি থেকে পাঠানো খরচ"
        case .tuition:
            return "টিউশনির আয়"
        case .freelancing:
            return "ফ্রিল্যান্সিং"
        case .scholarship:
            return "স্কলারশিপ / উপবৃত্তি"
        case .partTimeJob:
            return "খন্ডকালীন কাজ"
        case .other:
            return "অন্যান্য আয়"
        }
    }

    public var iconName: String {
        switch self {
        case .familyAllowance:
            return "heart.fill"
        case .tuition:
            return "graduationcap.fill"
        case .freelancing:
            return "laptopcomputer"
        case .scholarship:
            return "award.fill"
        case .partTimeJob:
            return "briefcase.fill"
        case .other:
            return "plus.circle.fill"
        }
    }

    public var defaultColorHex: String {
        switch self {
        case .familyAllowance:
            return "#10B981"
        case .tuition:
            return "#3B82F6"
        case .freelancing:
            return "#8B5CF6"
        case .scholarship:
            return "#F59E0B"
        case .partTimeJob:
            return "#06B6D4"
        case .other:
            return "#64748B"
        }
    }
}

