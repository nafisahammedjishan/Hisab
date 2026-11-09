import SwiftUI
import SwiftData
import Charts

public struct AnalyticsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState

    @Query private var profiles: [UserProfile]
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @Query private var savingsGoals: [SavingsGoal]

    @State private var isSavingsSheetPresented: Bool = false

    public init() {}

    private var profile: UserProfile {
        profiles.first ?? UserProfile()
    }

    private var useBangla: Bool {
        appState.currentLanguage == .bn
    }

    private var cycleBounds: (start: Date, end: Date, daysRemaining: Int) {
        Date.currentCycleBounds(cycleStartDay: profile.budgetCycleStartDay)
    }

    private var cycleExpenses: [Transaction] {
        let (start, end, _) = cycleBounds
        return transactions.filter { $0.date >= start && $0.date <= end && $0.type == .expense }
    }

    private var cycleIncomes: [Transaction] {
        let (start, end, _) = cycleBounds
        return transactions.filter { $0.date >= start && $0.date <= end && $0.type == .income }
    }

    private var weeklyPoints: [DailySpendPoint] {
        AnalyticsEngine.generateLast7DaysSeries(from: transactions)
    }

    private var categoryPoints: [CategorySpendPoint] {
        AnalyticsEngine.evaluateCategorySpending(from: cycleExpenses)
    }

    private var noSpendStats: NoSpendStats {
        AnalyticsEngine.calculateNoSpendStats(
            expenses: cycleExpenses,
            cycleStartDate: cycleBounds.start,
            cycleEndDate: cycleBounds.end
        )
    }

    private var insights: [SpendingInsight] {
        AnalyticsEngine.generateInsights(
            expenses: cycleExpenses,
            incomes: cycleIncomes,
            cycleDaysRemaining: cycleBounds.daysRemaining
        )
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: HishabSpacing.lg) {
                    // Weekly Spending Chart (Swift Charts)
                    weeklyChartCard

                    // Actionable Insights Cards
                    insightsSection

                    // No-Spend Day Tracker (Feature 5.G)
                    noSpendTrackerCard

                    // Category Breakdown
                    categoryBreakdownCard

                    // Savings Goals Preview
                    savingsGoalsBanner

                    Spacer(minLength: 40)
                }
                .padding()
            }
            .background(HishabColor.background.ignoresSafeArea())
            .navigationTitle(useBangla ? "খরচ ও সঞ্চয় বিশ্লেষণ" : "Spending Intelligence")
            .sheet(isPresented: $isSavingsSheetPresented) {
                SavingsGoalsView()
            }
        }
    }

    // MARK: - Subviews

    private var weeklyChartCard: some View {
        VStack(alignment: .leading, spacing: HishabSpacing.md) {
            HStack {
                Text(useBangla ? "গত ৭ দিনের খরচের ধারা" : "Last 7 Days Spending")
                    .font(HishabFont.headline)
                    .foregroundColor(HishabColor.textPrimary)
                Spacer()
                let total7 = weeklyPoints.reduce(Decimal.zero) { $0 + $1.amount }
                Text("Total: \(total7.toBDTCurrency(useBanglaDigits: useBangla))")
                    .font(HishabFont.footnote)
                    .foregroundColor(HishabColor.textSecondary)
            }

            Chart {
                ForEach(weeklyPoints) { point in
                    BarMark(
                        x: .value("Day", point.dayLabel),
                        y: .value("Spent", NSDecimalNumber(decimal: point.amount).doubleValue)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [HishabColor.primaryIndigoLight, HishabColor.primaryIndigo],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .cornerRadius(6)
                }
            }
            .frame(height: 180)
            .chartYAxis {
                AxisMarks(position: .leading)
            }
        }
        .padding()
        .hishabCard()
    }

    private var insightsSection: some View {
        VStack(alignment: .leading, spacing: HishabSpacing.sm) {
            HStack {
                Image(systemName: "sparkles")
                    .foregroundColor(HishabColor.softBlue)
                Text(useBangla ? "স্মার্ট পর্যবেক্ষণ" : "Actionable Insights")
                    .font(HishabFont.headline)
                    .foregroundColor(HishabColor.textPrimary)
            }

            VStack(spacing: HishabSpacing.sm) {
                ForEach(insights) { item in
                    HStack(alignment: .top, spacing: HishabSpacing.md) {
                        Image(systemName: item.iconName)
                            .foregroundColor(item.isPositive ? HishabColor.successGreen : HishabColor.warningOrange)
                            .frame(width: 24)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(useBangla ? item.titleBn : item.title)
                                .font(HishabFont.subheadline)
                                .fontWeight(.bold)
                                .foregroundColor(HishabColor.textPrimary)

                            Text(useBangla ? item.detailBn : item.detail)
                                .font(HishabFont.footnote)
                                .foregroundColor(HishabColor.textSecondary)
                                .lineLimit(3)
                        }
                    }
                    .padding()
                    .hishabCard()
                }
            }
        }
    }

    private var noSpendTrackerCard: some View {
        VStack(alignment: .leading, spacing: HishabSpacing.md) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "flame.circle.fill")
                        .foregroundColor(HishabColor.warningOrange)
                    Text(useBangla ? "জিরো-স্পেন্ড ট্র্যাকার" : "No-Spend Day Streak")
                        .font(HishabFont.headline)
                        .foregroundColor(HishabColor.textPrimary)
                }
                Spacer()
                Text("\(noSpendStats.totalNoSpendDays) days total")
                    .font(HishabFont.caption)
                    .foregroundColor(HishabColor.textSecondary)
            }

            HStack(spacing: HishabSpacing.xl) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Current Streak")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textMuted)
                    Text("\(noSpendStats.currentStreak) Days")
                        .font(HishabFont.title2)
                        .fontWeight(.bold)
                        .foregroundColor(HishabColor.successGreen)
                }

                Spacer()

                VStack(alignment: .leading, spacing: 2) {
                    Text("Longest Streak")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textMuted)
                    Text("\(noSpendStats.longestStreak) Days")
                        .font(HishabFont.title2)
                        .fontWeight(.bold)
                        .foregroundColor(HishabColor.primaryIndigo)
                }
            }
        }
        .padding()
        .hishabCard()
    }

    private var categoryBreakdownCard: some View {
        VStack(alignment: .leading, spacing: HishabSpacing.md) {
            Text(useBangla ? "খাতভিত্তিক ব্যয় বণ্টন" : "Category Breakdown")
                .font(HishabFont.headline)
                .foregroundColor(HishabColor.textPrimary)

            if categoryPoints.isEmpty {
                Text("No categorized expenses in this cycle.")
                    .font(HishabFont.footnote)
                    .foregroundColor(HishabColor.textSecondary)
            } else {
                VStack(spacing: HishabSpacing.sm) {
                    ForEach(categoryPoints.prefix(6)) { cat in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Image(systemName: cat.iconName)
                                    .foregroundColor(Color(hex: cat.colorHex))
                                    .frame(width: 18)

                                Text(useBangla ? cat.banglaName : cat.categoryName)
                                    .font(HishabFont.footnote)
                                    .fontWeight(.semibold)

                                Spacer()

                                Text("\(cat.amount.toBDTCurrency(useBanglaDigits: useBangla)) (\(Int(cat.percentage))%)")
                                    .font(HishabFont.caption)
                                    .foregroundColor(HishabColor.textSecondary)
                            }

                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    RoundedRectangle(cornerRadius: 3)
                                        .fill(HishabColor.surfaceElevated)
                                        .frame(height: 6)

                                    RoundedRectangle(cornerRadius: 3)
                                        .fill(Color(hex: cat.colorHex))
                                        .frame(width: geo.size.width * CGFloat(min(cat.percentage / 100.0, 1.0)), height: 6)
                                }
                            }
                            .frame(height: 6)
                        }
                    }
                }
            }
        }
        .padding()
        .hishabCard()
    }

    private var savingsGoalsBanner: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(useBangla ? "সঞ্চয় লক্ষ্য" : "Savings Goals Tracker")
                    .font(HishabFont.headline)
                    .foregroundColor(HishabColor.textPrimary)
                Text("\(savingsGoals.count) active student goals")
                    .font(HishabFont.caption)
                    .foregroundColor(HishabColor.textSecondary)
            }

            Spacer()

            Button("View Goals") {
                isSavingsSheetPresented = true
            }
            .font(HishabFont.caption)
            .fontWeight(.bold)
            .padding(.horizontal, HishabSpacing.md)
            .padding(.vertical, 6)
            .background(HishabColor.primaryIndigo)
            .foregroundColor(.white)
            .clipShape(Capsule())
        }
        .padding()
        .hishabCard()
    }
}

