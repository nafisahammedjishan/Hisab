import Foundation

public enum LoanType: String, Codable, CaseIterable, Identifiable, Sendable {
    case borrowed = "borrowed" // I owe money (আমার দেনা / টাকা ধার নিয়েছি)
    case lent = "lent"         // Someone owes me (আমার পাওনা / টাকা ধার দিয়েছি)

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .borrowed:
            return "I Borrowed (দেনা)"
        case .lent:
            return "I Lent (পাওনা)"
        }
    }

    public var banglaName: String {
        switch self {
        case .borrowed:
            return "টাকা ধার নিয়েছি (দেনা)"
        case .lent:
            return "টাকা ধার দিয়েছি (পাওনা)"
        }
    }

    public var iconName: String {
        switch self {
        case .borrowed:
            return "arrow.down.forward.circle.fill"
        case .lent:
            return "arrow.up.right.circle.fill"
        }
    }
}

