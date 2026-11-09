import Foundation

public enum SplitType: String, Codable, CaseIterable, Identifiable, Sendable {
    case equal = "equal"
    case customAmount = "custom_amount"
    case percentage = "percentage"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .equal:
            return "Split Equally"
        case .customAmount:
            return "Exact Amounts"
        case .percentage:
            return "By Percentage"
        }
    }

    public var banglaName: String {
        switch self {
        case .equal:
            return "সমান ভাগে"
        case .customAmount:
            return "নির্দিষ্ট পরিমাণে"
        case .percentage:
            return "শতকরা হারে"
        }
    }

    public var iconName: String {
        switch self {
        case .equal:
            return "equal.circle.fill"
        case .customAmount:
            return "numbers.rectangle.fill"
        case .percentage:
            return "percent"
        }
    }
}

