import SwiftUI
import SwiftData

public struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(NavigationRouter.self) private var router
    @Environment(AppState.self) private var appState

    @Query private var profiles: [UserProfile]
    @Query private var accounts: [PaymentAccount]
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @Query private var recurringBills: [RecurringPayment]

    @State private var isInternalTransferPresented: Bool = false
    @State private var selectedTxnForDetail: Transaction? = nil

    public init() {}

    private var profile: UserProfile {
        profiles.first ?? UserProfile()
    }

    private var useBangla: Bool {
        appState.currentLanguage == .bn
    }

    // Calculations for Feature 1 (Daily Safe-to-Spend) & Feature 4 (Multi-Wallet)
    private var totalAvailableBalance: Decimal {
        accounts.filter { !$0.isArchived }.reduce(Decimal.zero) { $0 + $1.currentBalance }
    }

    private var cycleBounds: (start: Date, end: Date, daysRemaining: Int) {
        Date.currentCycleBounds(cycleStartDay: profile.budgetCycleStartDay)
    }

    private var cycleTransactions: [Transaction] {
        let (start, end, _) = cycleBounds
        return transactions.filter { $0.date >= start && $0.date <= end && $0.type == .expense }
    }

    private var totalCycleSpent: Decimal {
        cycleTransactions.reduce(Decimal.zero) { $0 + $1.amount }
    }

    private var todaySpent: Decimal {
        let todayStart = Date().startOfDay
        let todayEnd = Date().endOfDay
        return transactions
            .filter { $0.date >= todayStart && $0.date <= todayEnd && $0.type == .expense }
            .reduce(Decimal.zero) { $0 + $1.amount }
    }

    private var unpaidEssentialBills: Decimal {
        recurringBills.filter { $0.isActive && $0.isEssential }.reduce(Decimal.zero) { $0 + $1.amount }
    }

    private var safeDailySpend: Decimal {
        let days = Decimal(max(1, cycleBounds.daysRemaining))
        let netAvailable = max(.zero, totalAvailableBalance - profile.emergencyReserve - unpaidEssentialBills)
        return netAvailable.safeDivided(by: days)
    }

    private var averageDailySpent: Decimal {
        let daysPassed = max(1, 30 - cycleBounds.daysRemaining)
        return totalCycleSpent.safeDivided(by: Decimal(daysPassed))
    }

    private var predictedBalanceOnDay: Decimal {
        let expectedSpendRemaining = averageDailySpent * Decimal(cycleBounds.daysRemaining)
        return totalAvailableBalance - expectedSpendRemaining
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: HishabSpacing.lg) {
                // Greeting & Profile Header
                headerGreeting

                // FEATURE 1: Daily Safe-to-Spend Card
                DailySafeToSpendCard(
                    availableBalance: totalAvailableBalance,
                    todaySpent: todaySpent,
                    remainingBudget: max(.zero, profile.monthlyAllowance - totalCycleSpent),
                    daysRemaining: cycleBounds.daysRemaining,
                    safeDailySpend: safeDailySpend,
                    emergencyReserve: profile.emergencyReserve,
                    unpaidBills: unpaidEssentialBills,
                    isLowBudgetMode: profile.isLowBudgetModeEnabled || totalAvailableBalance <= 1500,
                    useBanglaDigits: useBangla,
                    onQuickAdd: {
                        router.presentAddExpense()
                    }
                )

                // 3-Second Quick Expense Entry Chips
                quickExpenseSection

                // Quick Actions Bar (Income, Mess, Wallets, Transfer)
                quickActionsBar

                // FEATURE 4: Multi-Wallet Overview
                walletOverviewSection

                // FEATURE 3: Allowance Countdown
                AllowanceCountdownCard(
                    nextAllowanceDate: profile.nextAllowanceDate,
                    expectedAmount: profile.monthlyAllowance,
                    currentBalance: totalAvailableBalance,
                    daysRemaining: max(0, Date().daysRemaining(until: profile.nextAllowanceDate)),
                    recommendedDaily: safeDailySpend,
                    averageDailySpent: averageDailySpent,
                    predictedBalanceOnDay: predictedBalanceOnDay,
                    isLowBudgetMode: profile.isLowBudgetModeEnabled || totalAvailableBalance <= 1500,
                    useBanglaDigits: useBangla
                )

                // Monthly Budget Progress
                BudgetProgressCard(
                    totalBudget: profile.monthlyAllowance,
                    totalSpent: totalCycleSpent,
                    remainingBudget: max(.zero, profile.monthlyAllowance - totalCycleSpent),
                    useBanglaDigits: useBangla
                )

                // Recent Transactions List
                RecentTransactionsList(
                    transactions: transactions,
                    useBanglaDigits: useBangla,
                    onSelectTransaction: { txn in
                        selectedTxnForDetail = txn
                    },
                    onViewAll: {
                        router.selectedTab = .transactions
                    }
                )

                Spacer(minLength: 60)
            }
            .padding(.horizontal)
            .padding(.top, HishabSpacing.sm)
        }
        .background(HishabColor.background.ignoresSafeArea())
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Subviews

    private var headerGreeting: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text(Date().formattedRelative(useBangla: useBangla))
                    .font(HishabFont.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(HishabColor.textSecondary)

                Text(useBangla ? "স্বাগতম, \(profile.name) 👋" : "Hey, \(profile.name) 👋")
                    .font(HishabFont.largeTitle)
                    .foregroundColor(HishabColor.textPrimary)

                if let uni = profile.university {
                    Text(uni)
                        .font(HishabFont.footnote)
                        .foregroundColor(HishabColor.textMuted)
                }
            }

            Spacer()

            // Survival Mode Quick Toggle
            Button(action: {
                profile.isLowBudgetModeEnabled.toggle()
                try? modelContext.save()
            }) {
                Image(systemName: profile.isLowBudgetModeEnabled ? "flame.fill" : "flame")
                    .font(.system(size: 16))
                    .foregroundColor(profile.isLowBudgetModeEnabled ? HishabColor.warningOrange : HishabColor.textSecondary)
                    .padding(8)
                    .background(HishabColor.surface)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(HishabColor.border, lineWidth: 1))
            }
        }
    }

    private var quickExpenseSection: some View {
        VStack(alignment: .leading, spacing: HishabSpacing.xs) {
            HStack {
                Text(useBangla ? "দ্রুত খরচ (৩ সেকেন্ড)" : "Quick Expense (3-sec log)")
                    .font(HishabFont.footnote)
                    .fontWeight(.bold)
                    .foregroundColor(HishabColor.textSecondary)
                Spacer()
                Text("One-Tap")
                    .font(HishabFont.caption)
                    .foregroundColor(HishabColor.softBlue)
            }

            QuickAmountBar(useBanglaDigits: useBangla) { amount in
                router.presentAddExpense(amount: amount)
            }
        }
    }

    private var quickActionsBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: HishabSpacing.sm) {
                Button(action: { router.presentAddIncome() }) {
                    HStack(spacing: 6) {
                        Image(systemName: "plus.circle.fill")
                            .foregroundColor(HishabColor.successGreen)
                        Text(useBangla ? "আয় যুক্ত করুন" : "+ Add Income")
                            .font(HishabFont.caption)
                            .fontWeight(.semibold)
                    }
                    .padding(.horizontal, HishabSpacing.md)
                    .padding(.vertical, HishabSpacing.sm)
                    .hishabCard()
                }
                .buttonStyle(.plain)

                Button(action: { router.presentMessManager() }) {
                    HStack(spacing: 6) {
                        Image(systemName: "person.3.fill")
                            .foregroundColor(HishabColor.softBlue)
                        Text(useBangla ? "মেস ও রুমমেট" : "Mess & Hostel")
                            .font(HishabFont.caption)
                            .fontWeight(.semibold)
                    }
                    .padding(.horizontal, HishabSpacing.md)
                    .padding(.vertical, HishabSpacing.sm)
                    .hishabCard()
                }
                .buttonStyle(.plain)

                Button(action: { router.presentTransfer() }) {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.left.arrow.right")
                            .foregroundColor(HishabColor.warningOrange)
                        Text(useBangla ? "ট্রান্সফার" : "Transfer")
                            .font(HishabFont.caption)
                            .fontWeight(.semibold)
                    }
                    .padding(.horizontal, HishabSpacing.md)
                    .padding(.vertical, HishabSpacing.sm)
                    .hishabCard()
                }
                .buttonStyle(.plain)

                Button(action: { router.presentLoanManager() }) {
                    HStack(spacing: 6) {
                        Image(systemName: "hands.sparkles.fill")
                            .foregroundColor(HishabColor.dangerRed)
                        Text(useBangla ? "দেনা-পাওনা" : "Loans & Debts")
                            .font(HishabFont.caption)
                            .fontWeight(.semibold)
                    }
                    .padding(.horizontal, HishabSpacing.md)
                    .padding(.vertical, HishabSpacing.sm)
                    .hishabCard()
                }
                .buttonStyle(.plain)

                Button(action: { router.presentWalletsManager() }) {
                    HStack(spacing: 6) {
                        Image(systemName: "wallet.pass.fill")
                            .foregroundColor(HishabColor.primaryIndigo)
                        Text(useBangla ? "সব ওয়ালেট" : "All Wallets")
                            .font(HishabFont.caption)
                            .fontWeight(.semibold)
                    }
                    .padding(.horizontal, HishabSpacing.md)
                    .padding(.vertical, HishabSpacing.sm)
                    .hishabCard()
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var walletOverviewSection: some View {
        VStack(alignment: .leading, spacing: HishabSpacing.sm) {
            HStack {
                Text(useBangla ? "আমার ওয়ালেট" : "My Wallets & Accounts")
                    .font(HishabFont.headline)
                    .foregroundColor(HishabColor.textPrimary)
                Spacer()
                Text("Total: \(totalAvailableBalance.toBDTCurrency(useBanglaDigits: useBangla))")
                    .font(HishabFont.footnote)
                    .foregroundColor(HishabColor.textSecondary)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: HishabSpacing.sm) {
                    ForEach(accounts.filter { !$0.isArchived }) { account in
                        VStack(alignment: .leading, spacing: HishabSpacing.xs) {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(Color(hex: account.colorHex))
                                    .frame(width: 8, height: 8)
                                Text(account.name)
                                    .font(HishabFont.caption)
                                    .fontWeight(.semibold)
                                    .foregroundColor(HishabColor.textSecondary)
                            }

                            Text(account.currentBalance.toBDTCurrency(useBanglaDigits: useBangla))
                                .font(HishabFont.monospacedCurrency(size: 16, weight: .bold))
                                .foregroundColor(HishabColor.textPrimary)
                        }
                        .padding(.horizontal, HishabSpacing.md)
                        .padding(.vertical, HishabSpacing.sm)
                        .frame(minWidth: 125, alignment: .leading)
                        .hishabCard()
                    }
                }
            }
        }
    }
}

