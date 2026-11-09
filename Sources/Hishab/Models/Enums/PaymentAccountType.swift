import Foundation

public enum PaymentAccountType: String, Codable, CaseIterable, Identifiable, Sendable {
    case cash = "cash"
    case bKash = "bkash"
    case nagad = "nagad"
    case rocket = "rocket"
    case bankAccount = "bank_account"
    case card = "card"
    case other = "other"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .cash:
            return "Cash"
        case .bKash:
            return "bKash (বিকাশ)"
        case .nagad:
            return "Nagad (নগদ)"
        case .rocket:
            return "Rocket (রকেট)"
        case .bankAccount:
            return "Bank Account"
        case .card:
            return "Debit/Credit Card"
        case .other:
            return "Other"
        }
    }

    public var banglaName: String {
        switch self {
        case .cash:
            return "নগদ টাকা (ক্যাশ)"
        case .bKash:
            return "বিকাশ"
        case .nagad:
            return "নগদ"
        case .rocket:
            return "রকেট"
        case .bankAccount:
            return "ব্যাংক অ্যাকাউন্ট"
        case .card:
            return "কার্ড"
        case .other:
            return "অন্যান্য"
        }
    }

    public var defaultIconName: String {
        switch self {
        case .cash:
            return "banknote.fill"
        case .bKash:
            return "iphone.gen2.circle.fill"
        case .nagad:
            return "iphone.gen1.circle.fill"
        case .rocket:
            return "bolt.horizontal.circle.fill"
        case .bankAccount:
            return "building.columns.fill"
        case .card:
            return "creditcard.fill"
        case .other:
            return "wallet.pass.fill"
        }
    }

    /// Primary brand or accent hex color
    public var defaultColorHex: String {
        switch self {
        case .cash:
            return "#10B981" // Emerald Green
        case .bKash:
            return "#E2136E" // bKash Pink/Magenta
        case .nagad:
            return "#F7941D" // Nagad Orange
        case .rocket:
            return "#8B2384" // Rocket Purple
        case .bankAccount:
            return "#2563EB" // Bank Blue
        case .card:
            return "#6366F1" // Indigo
        case .other:
            return "#64748B" // Slate
        }
    }
}

