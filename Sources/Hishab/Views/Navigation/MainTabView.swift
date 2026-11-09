import SwiftUI
import SwiftData

public struct MainTabView: View {
    @Environment(NavigationRouter.self) private var router
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext

    public init() {}

    public var body: some View {
        @Bindable var bindableRouter = router

        TabView(selection: $bindableRouter.selectedTab) {
            NavigationStack {
                DashboardView()
            }
            .tabItem {
                Label(
                    AppTab.home.title(language: appState.currentLanguage),
                    systemImage: AppTab.home.iconName
                )
            }
            .tag(AppTab.home)

            NavigationStack {
                TransactionsView()
            }
            .tabItem {
                Label(
                    AppTab.transactions.title(language: appState.currentLanguage),
                    systemImage: AppTab.transactions.iconName
                )
            }
            .tag(AppTab.transactions)

            NavigationStack {
                BudgetView()
            }
            .tabItem {
                Label(
                    AppTab.budget.title(language: appState.currentLanguage),
                    systemImage: AppTab.budget.iconName
                )
            }
            .tag(AppTab.budget)

            NavigationStack {
                AnalyticsView()
            }
            .tabItem {
                Label(
                    AppTab.analytics.title(language: appState.currentLanguage),
                    systemImage: AppTab.analytics.iconName
                )
            }
            .tag(AppTab.analytics)

            NavigationStack {
                ProfileView()
            }
            .tabItem {
                Label(
                    AppTab.profile.title(language: appState.currentLanguage),
                    systemImage: AppTab.profile.iconName
                )
            }
            .tag(AppTab.profile)
        }
        .tint(HishabColor.primaryIndigo)
        .sheet(item: $bindableRouter.activeSheet) { sheet in
            sheetDestination(sheet)
        }
    }

    @ViewBuilder
    private func sheetDestination(_ sheet: ActiveSheet) -> some View {
        switch sheet {
        case .addExpense(let amount):
            AddExpenseView(initialAmount: amount)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)

        case .addIncome:
            AddIncomeView()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)

        case .addTransfer:
            InternalTransferView()
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)

        case .addSharedExpense:
            AddSharedExpenseView()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)

        case .messManager:
            MessManagerView()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)

        case .walletsManager:
            WalletsView()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)

        case .roommateManager:
            RoommateManagerView()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)

        case .loanManager:
            LoanManagerView()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)

        case .addLoan:
            AddLoanView()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)

        case .editProfile:
            VStack(spacing: HishabSpacing.lg) {
                Text("Edit Profile")
                    .font(HishabFont.title3)
                HishabButton("Dismiss") {
                    router.dismissSheet()
                }
            }
            .padding()
            .presentationDetents([.medium])
        }
    }
}
