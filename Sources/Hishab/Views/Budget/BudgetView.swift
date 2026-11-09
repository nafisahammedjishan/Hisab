import SwiftUI
import SwiftData

public struct BudgetView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState

    @Query private var profiles: [UserProfile]
    @Query private var budgets: [Budget]
    @Query private var categoryBudgets: [CategoryBudget]
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @Query private var recurringPayments: [RecurringPayment]

    @State private var isConfigSheetPresented: Bool = false
    @State private var isRecurringSheetPresented: Bool = false

    public init() {}

    private var profile: UserProfile {
        profiles.first ?? UserProfile()
    }

    private var useBangla: Bool {
        appState.currentLanguage == .bn
    }

    private var activeBudget: Budget? {
        budgets.first
    }

    private var totalLimit: Decimal {
        activeBudget?.totalLimit ?? profile.monthlyAllowance
    }

    private var cycleBounds: (start: Date, end: Date, daysRemaining: Int) {
        Date.currentCycleBounds(cycleStartDay: profile.budgetCycleStartDay)
    }

    private var cycleExpenses: [Transaction] {
        let (start, end, _) = cycleBounds
        return transactions.filter { $0.date >= start && $0.date <= end && $0.type == .expense }
    }

    private var totalSpent: Decimal {
        cycleExpenses.reduce(Decimal.zero) { $0 + $1.amount }
    }

    private var evaluatedCategories: [CategoryBudgetProgress] {
        BudgetManager.evaluateCategoryBudgets(
            allocations: categoryBudgets,
            transactionsInCycle: cycleExpenses
        )
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: HishabSpacing.lg) {
                    // Overall Monthly Budget Hero Card
                    heroBudgetCard

                    // Quick Actions (Configure Limits & View Bills)
                    HStack(spacing: HishabSpacing.md) {
                        Button(action: { isConfigSheetPresented = true }) {
                            HStack {
                                Image(systemName: "slider.horizontal.3")
                                Text(useBangla ? "বাজেট সীমা নির্ধারণ" : "Edit Limits")
                            }
                            .font(HishabFont.subheadline)
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, HishabSpacing.md)
                            .hishabCard()
                        }
                        .buttonStyle(.plain)

                        Button(action: { isRecurringSheetPresented = true }) {
                            HStack {
                                Image(systemName: "calendar.badge.clock")
                                Text(useBangla ? "স্থায়ী বিলসমূহ" : "Recurring Bills")
                            }
                            .font(HishabFont.subheadline)
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, HishabSpacing.md)
                            .hishabCard()
                        }
                        .buttonStyle(.plain)
                    }

                    // Category Budgets List
                    VStack(alignment: .leading, spacing: HishabSpacing.sm) {
                        HStack {
                            Text(useBangla ? "খাতভিত্তিক বাজেট" : "Category Spending Limits")
                                .font(HishabFont.headline)
                                .foregroundColor(HishabColor.textPrimary)
                            Spacer()
                            Text("\(evaluatedCategories.count) Set")
                                .font(HishabFont.caption)
                                .foregroundColor(HishabColor.textSecondary)
                        }

                        if evaluatedCategories.isEmpty {
                            VStack(spacing: HishabSpacing.sm) {
                                Image(systemName: "chart.pie")
                                    .font(.system(size: 32))
                                    .foregroundColor(HishabColor.textMuted)
                                Text("No category limits configured.")
                                    .font(HishabFont.subheadline)
                                    .foregroundColor(HishabColor.textSecondary)
                                Button("Auto-Distribute Student Budget") {
                                    isConfigSheetPresented = true
                                }
                                .font(HishabFont.caption)
                                .foregroundColor(HishabColor.softBlue)
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .hishabCard()
                        } else {
                            VStack(spacing: HishabSpacing.sm) {
                                ForEach(evaluatedCategories) { item in
                                    categoryProgressRow(item)
                                }
                            }
                        }
                    }

                    // Financial Survival Mode & Student Cost-Saving Tips
                    survivalTipsSection

                    Spacer(minLength: 40)
                }
                .padding()
            }
            .background(HishabColor.background.ignoresSafeArea())
            .navigationTitle(useBangla ? "বাজেট ও খরচ পরিকল্পনা" : "Budget & Planning")
            .sheet(isPresented: $isConfigSheetPresented) {
                SetCategoryBudgetView()
            }
            .sheet(isPresented: $isRecurringSheetPresented) {
                RecurringPaymentsView()
            }
        }
    }

    // MARK: - Subviews

    private var heroBudgetCard: some View {
        VStack(alignment: .leading, spacing: HishabSpacing.md) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(useBangla ? "চলতি মাসের বাজেট" : "Current Cycle Budget")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textSecondary)
                    Text(totalLimit.toBDTCurrency(useBanglaDigits: useBangla))
                        .font(HishabFont.largeTitle)
                        .foregroundColor(HishabColor.textPrimary)
                }
                Spacer()
                let spentRatio = totalLimit > .zero ? (NSDecimalNumber(decimal: totalSpent).doubleValue / NSDecimalNumber(decimal: totalLimit).doubleValue) : 0
                StatusBadge(
                    spentRatio >= 1.0 ? "Over Budget" : "\(Int(spentRatio * 100))% Spent",
                    style: spentRatio >= 0.9 ? .danger : (spentRatio >= 0.75 ? .warning : .safe)
                )
            }

            // Progress Bar
            GeometryReader { geo in
                let ratio = totalLimit > .zero ? min(1.0, NSDecimalNumber(decimal: totalSpent).doubleValue / NSDecimalNumber(decimal: totalLimit).doubleValue) : 0
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(HishabColor.surfaceElevated)
                        .frame(height: 10)
                    RoundedRectangle(cornerRadius: 6)
                        .fill(ratio >= 0.9 ? HishabColor.dangerRed : (ratio >= 0.75 ? HishabColor.warningOrange : HishabColor.primaryIndigo))
                        .frame(width: geo.size.width * CGFloat(ratio), height: 10)
                }
            }
            .frame(height: 10)

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Total Spent")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textSecondary)
                    Text(totalSpent.toBDTCurrency(useBanglaDigits: useBangla))
                        .font(HishabFont.headline)
                        .foregroundColor(HishabColor.textPrimary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Remaining")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textSecondary)
                    let rem = max(.zero, totalLimit - totalSpent)
                    Text(rem.toBDTCurrency(useBanglaDigits: useBangla))
                        .font(HishabFont.headline)
                        .foregroundColor(rem > .zero ? HishabColor.successGreen : HishabColor.dangerRed)
                }
            }
        }
        .padding()
        .hishabCard()
    }

    private func categoryProgressRow(_ item: CategoryBudgetProgress) -> some View {
        VStack(alignment: .leading, spacing: HishabSpacing.xs) {
            HStack {
                Image(systemName: item.iconName)
                    .foregroundColor(Color(hex: item.colorHex))
                    .frame(width: 20)

                Text(useBangla ? item.banglaName : item.categoryName)
                    .font(HishabFont.headline)
                    .foregroundColor(HishabColor.textPrimary)

                Spacer()

                StatusBadge(
                    item.warningThreshold.badgeText,
                    style: item.warningThreshold == .exceeded100 || item.warningThreshold == .reached90
                        ? .danger
                        : (item.warningThreshold == .reached75 ? .warning : .safe)
                )
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(HishabColor.surfaceElevated)
                        .frame(height: 6)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(hex: item.colorHex))
                        .frame(width: geo.size.width * CGFloat(item.progressRatio), height: 6)
                }
            }
            .frame(height: 6)

            HStack {
                Text("\(item.spentAmount.toBDTCurrency(useBanglaDigits: useBangla)) spent")
                    .font(HishabFont.caption)
                    .foregroundColor(HishabColor.textSecondary)
                Spacer()
                Text("Limit: \(item.allocatedAmount.toBDTCurrency(useBanglaDigits: useBangla))")
                    .font(HishabFont.caption)
                    .foregroundColor(HishabColor.textMuted)
            }
        }
        .padding()
        .hishabCard()
    }

    private var survivalTipsSection: some View {
        VStack(alignment: .leading, spacing: HishabSpacing.sm) {
            HStack {
                Image(systemName: "lightbulb.fill")
                    .foregroundColor(HishabColor.warningOrange)
                Text(useBangla ? "ছাত্র-ছাত্রীদের খরচ বাঁচানোর পরামর্শ" : "Student Cost-Saving Tips")
                    .font(HishabFont.headline)
                    .foregroundColor(HishabColor.textPrimary)
            }

            VStack(spacing: HishabSpacing.sm) {
                ForEach(SurvivalAdvisor.studentTips) { tip in
                    HStack(alignment: .top, spacing: HishabSpacing.md) {
                        Image(systemName: tip.iconName)
                            .foregroundColor(HishabColor.softBlue)
                            .frame(width: 24)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(useBangla ? tip.titleBn : tip.title)
                                .font(HishabFont.subheadline)
                                .fontWeight(.bold)
                                .foregroundColor(HishabColor.textPrimary)
                            Text(useBangla ? tip.detailBn : tip.detail)
                                .font(HishabFont.footnote)
                                .foregroundColor(HishabColor.textSecondary)
                        }
                    }
                    .padding()
                    .hishabCard()
                }
            }
        }
    }
}

