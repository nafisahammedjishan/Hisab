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
                HomePlaceholderView()
            }
            .tabItem {
                Label(
                    AppTab.home.title(language: appState.currentLanguage),
                    systemImage: AppTab.home.iconName
                )
            }
            .tag(AppTab.home)

            NavigationStack {
                TransactionsPlaceholderView()
            }
            .tabItem {
                Label(
                    AppTab.transactions.title(language: appState.currentLanguage),
                    systemImage: AppTab.transactions.iconName
                )
            }
            .tag(AppTab.transactions)

            NavigationStack {
                BudgetPlaceholderView()
            }
            .tabItem {
                Label(
                    AppTab.budget.title(language: appState.currentLanguage),
                    systemImage: AppTab.budget.iconName
                )
            }
            .tag(AppTab.budget)

            NavigationStack {
                AnalyticsPlaceholderView()
            }
            .tabItem {
                Label(
                    AppTab.analytics.title(language: appState.currentLanguage),
                    systemImage: AppTab.analytics.iconName
                )
            }
            .tag(AppTab.analytics)

            NavigationStack {
                ProfilePlaceholderView()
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
            VStack(spacing: HishabSpacing.lg) {
                Text(HishabStringKey.quickAddExpense.localized(language: appState.currentLanguage))
                    .font(HishabFont.title3)
                if let amount = amount {
                    Text("Prefilled: \(amount.toBDTCurrency())")
                        .font(HishabFont.headline)
                }
                Text("Expense sheet flow (Implemented in Phase 2)")
                    .font(HishabFont.footnote)
                    .foregroundColor(HishabColor.textSecondary)
                
                HishabButton("Done") {
                    router.dismissSheet()
                }
            }
            .padding()
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        case .addIncome, .addTransfer, .addSharedExpense, .roommateManager, .editProfile:
            VStack(spacing: HishabSpacing.lg) {
                Text("Action Sheet")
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

// MARK: - Placeholder Views for Architectural Setup

struct HomePlaceholderView: View {
    @Environment(AppState.self) private var appState
    @Environment(NavigationRouter.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: HishabSpacing.lg) {
                // Header Greeting
                VStack(alignment: .leading, spacing: HishabSpacing.xxs) {
                    Text(HishabStringKey.appName.localized(language: appState.currentLanguage))
                        .font(HishabFont.largeTitle)
                        .foregroundColor(HishabColor.primaryIndigo)
                    Text(HishabStringKey.appTagline.localized(language: appState.currentLanguage))
                        .font(HishabFont.subheadline)
                        .foregroundColor(HishabColor.textSecondary)
                }
                .padding(.horizontal)
                .padding(.top, HishabSpacing.md)

                // Feature 1: Safe-to-Spend Preview Card
                HishabCard {
                    VStack(alignment: .leading, spacing: HishabSpacing.sm) {
                        HStack {
                            StatusBadge("SAFE TO SPEND", icon: "shield.lefthalf.filled", style: .safe)
                            Spacer()
                            Text("10 days remaining")
                                .font(HishabFont.caption)
                                .foregroundColor(HishabColor.textSecondary)
                        }
                        
                        Text("৳350")
                            .font(HishabFont.heroAmount)
                            .foregroundColor(HishabColor.textPrimary)
                        
                        Text("Available for today's spending without breaking monthly budget.")
                            .font(HishabFont.footnote)
                            .foregroundColor(HishabColor.textSecondary)
                    }
                }
                .padding(.horizontal)

                // Quick Amount Bar
                VStack(alignment: .leading, spacing: HishabSpacing.xs) {
                    Text("Quick Expense (3-second entry)")
                        .font(HishabFont.footnote)
                        .foregroundColor(HishabColor.textSecondary)
                        .padding(.horizontal)
                    
                    QuickAmountBar { amount in
                        router.presentAddExpense(amount: amount)
                    }
                }

                Spacer(minLength: 40)
            }
        }
        .background(HishabColor.background.ignoresSafeArea())
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct TransactionsPlaceholderView: View {
    var body: some View {
        VStack {
            Text("Transactions Architecture Ready")
                .font(HishabFont.headline)
            Text("Ready for Phase 2: Core Expense Tracking")
                .font(HishabFont.footnote)
                .foregroundColor(HishabColor.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(HishabColor.background.ignoresSafeArea())
        .navigationTitle("Transactions")
    }
}

struct BudgetPlaceholderView: View {
    var body: some View {
        VStack {
            Text("Budget & Mess Manager")
                .font(HishabFont.headline)
            Text("Ready for Phase 3 & 4")
                .font(HishabFont.footnote)
                .foregroundColor(HishabColor.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(HishabColor.background.ignoresSafeArea())
        .navigationTitle("Budget")
    }
}

struct AnalyticsPlaceholderView: View {
    var body: some View {
        VStack {
            Text("Spending Intelligence & Charts")
                .font(HishabFont.headline)
            Text("Ready for Phase 5")
                .font(HishabFont.footnote)
                .foregroundColor(HishabColor.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(HishabColor.background.ignoresSafeArea())
        .navigationTitle("Analytics")
    }
}

struct ProfilePlaceholderView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        VStack(spacing: HishabSpacing.lg) {
            Text("Student Profile & Settings")
                .font(HishabFont.headline)
            
            HStack {
                Text("Language:")
                    .font(HishabFont.body)
                Spacer()
                Button(appState.currentLanguage == .en ? "বাংলায় পরিবর্তন করুন" : "Switch to English") {
                    appState.currentLanguage = appState.currentLanguage == .en ? .bn : .en
                }
                .font(HishabFont.subheadline)
                .foregroundColor(HishabColor.softBlue)
            }
            .padding()
            .hishabCard()
            .padding(.horizontal)
            
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(HishabColor.background.ignoresSafeArea())
        .navigationTitle("Profile")
    }
}

