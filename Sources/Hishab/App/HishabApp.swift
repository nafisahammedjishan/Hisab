import SwiftUI
import SwiftData

@main
public struct HishabApp: App {
    @State private var router = NavigationRouter()
    @State private var appState = AppState()
    
    private let sharedModelContainer: ModelContainer

    public init() {
        do {
            let schema = Schema([
                UserProfile.self,
                PaymentAccount.self,
                AccountTransfer.self,
                ExpenseCategory.self,
                Transaction.self,
                Budget.self,
                CategoryBudget.self,
                Income.self,
                Roommate.self,
                SharedExpense.self,
                SharedExpenseParticipant.self,
                SavingsGoal.self,
                RecurringPayment.self,
                AllowanceSchedule.self,
                NotificationPreference.self,
                StudentLoan.self,
                LoanRepayment.self,
                MessMealRecord.self
            ])
            
            let modelConfiguration = ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: false
            )
            
            let container = try ModelContainer(for: schema, configurations: [modelConfiguration])
            self.sharedModelContainer = container
            
            // Seed default Bangladesh categories on first launch
            Task { @MainActor in
                CategorySeed.seedCategoriesIfNeeded(in: container.mainContext)
            }
        } catch {
            fatalError("Could not initialize SwiftData ModelContainer: \(error)")
        }
    }

    public var body: some Scene {
        WindowGroup {
            AppRootView()
                .environment(router)
                .environment(appState)
                .modelContainer(sharedModelContainer)
                .preferredColorScheme(nil) // Respects system light / dark mode
        }
    }
}

struct AppRootView: View {
    @Environment(AppState.self) private var appState
    @Query private var userProfiles: [UserProfile]

    private var hasOnboarded: Bool {
        appState.hasCompletedOnboarding || (userProfiles.first?.hasCompletedOnboarding ?? false)
    }

    var body: some View {
        Group {
            if appState.isBiometricsLocked {
                BiometricsLockView()
            } else if !hasOnboarded {
                OnboardingView()
            } else {
                MainTabView()
            }
        }
    }
}

struct BiometricsLockView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        VStack(spacing: HishabSpacing.xl) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 64))
                .foregroundColor(HishabColor.primaryIndigo)
            
            VStack(spacing: HishabSpacing.xs) {
                Text(HishabStringKey.appName.localized(language: appState.currentLanguage))
                    .font(HishabFont.largeTitle)
                Text("Your finances are protected")
                    .font(HishabFont.subheadline)
                    .foregroundColor(HishabColor.textSecondary)
            }
            
            HishabButton("Unlock with Face ID", icon: "faceid") {
                Task {
                    _ = await appState.authenticateWithBiometrics()
                }
            }
            .padding(.horizontal, HishabSpacing.xxl)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(HishabColor.background.ignoresSafeArea())
    }
}
