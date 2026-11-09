import SwiftUI
import Observation

public enum AppTab: Int, CaseIterable, Identifiable, Sendable {
    case home = 0
    case transactions = 1
    case budget = 2
    case analytics = 3
    case profile = 4

    public var id: Int { rawValue }

    public func title(language: AppLanguage) -> String {
        switch self {
        case .home:
            return HishabStringKey.tabHome.localized(language: language)
        case .transactions:
            return HishabStringKey.tabTransactions.localized(language: language)
        case .budget:
            return language == .bn ? "বাজেট" : "Budget"
        case .analytics:
            return HishabStringKey.tabAnalytics.localized(language: language)
        case .profile:
            return HishabStringKey.tabProfile.localized(language: language)
        }
    }

    public var iconName: String {
        switch self {
        case .home:
            return "house.fill"
        case .transactions:
            return "list.bullet.rectangle.portrait.fill"
        case .budget:
            return "chart.pie.fill"
        case .analytics:
            return "chart.bar.xaxis"
        case .profile:
            return "person.crop.circle.fill"
        }
    }
}

public enum ActiveSheet: Identifiable {
    case addExpense(prefilledAmount: Decimal? = nil)
    case addIncome
    case addTransfer
    case addSharedExpense
    case messManager
    case walletsManager
    case roommateManager
    case loanManager
    case addLoan
    case editProfile

    public var id: String {
        switch self {
        case .addExpense: return "addExpense"
        case .addIncome: return "addIncome"
        case .addTransfer: return "addTransfer"
        case .addSharedExpense: return "addSharedExpense"
        case .messManager: return "messManager"
        case .walletsManager: return "walletsManager"
        case .roommateManager: return "roommateManager"
        case .loanManager: return "loanManager"
        case .addLoan: return "addLoan"
        case .editProfile: return "editProfile"
        }
    }
}

@Observable
public final class NavigationRouter {
    public var selectedTab: AppTab = .home
    public var activeSheet: ActiveSheet? = nil
    public var isQuickAddExpensePresented: Bool = false
    
    public init() {}

    public func presentAddExpense(amount: Decimal? = nil) {
        activeSheet = .addExpense(prefilledAmount: amount)
    }

    public func presentAddIncome() {
        activeSheet = .addIncome
    }

    public func presentTransfer() {
        activeSheet = .addTransfer
    }

    public func presentSharedExpense() {
        activeSheet = .addSharedExpense
    }

    public func presentMessManager() {
        activeSheet = .messManager
    }

    public func presentWalletsManager() {
        activeSheet = .walletsManager
    }

    public func presentLoanManager() {
        activeSheet = .loanManager
    }

    public func presentAddLoan() {
        activeSheet = .addLoan
    }

    public func dismissSheet() {
        activeSheet = nil
    }
}
