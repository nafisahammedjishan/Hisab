import Foundation

public enum AppLanguage: String, Codable, CaseIterable, Identifiable, Sendable {
    case en = "en"
    case bn = "bn"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .en:
            return "English"
        case .bn:
            return "বাংলা (Bangla)"
        }
    }

    public var flagIcon: String {
        switch self {
        case .en:
            return "globe"
        case .bn:
            return "b.circle.fill"
        }
    }
}

public enum TransactionType: String, Codable, CaseIterable, Identifiable, Sendable {
    case expense = "expense"
    case income = "income"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .expense:
            return "Expense"
        case .income:
            return "Income"
        }
    }

    public var banglaName: String {
        switch self {
        case .expense:
            return "খরচ"
        case .income:
            return "আয়"
        }
    }

    public var iconName: String {
        switch self {
        case .expense:
            return "arrow.up.right"
        case .income:
            return "arrow.down.left"
        }
    }
}

