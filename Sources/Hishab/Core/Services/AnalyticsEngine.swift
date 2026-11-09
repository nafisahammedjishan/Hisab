import Foundation

public struct DailySpendPoint: Identifiable, Sendable {
    public var id: String { dayLabel }
    public let dayLabel: String
    public let date: Date
    public let amount: Decimal
}

public struct CategorySpendPoint: Identifiable, Sendable {
    public var id: String { categoryName }
    public let categoryName: String
    public let banglaName: String
    public let colorHex: String
    public let iconName: String
    public let amount: Decimal
    public let percentage: Double
}

public struct NoSpendStats: Sendable {
    public let totalNoSpendDays: Int
    public let currentStreak: Int
    public let longestStreak: Int
}

public struct SpendingInsight: Identifiable, Sendable {
    public let id = UUID()
    public let title: String
    public let titleBn: String
    public let detail: String
    public let detailBn: String
    public let iconName: String
    public let isPositive: Bool
}

public struct AnalyticsEngine {

    /// Generates daily spending series for the last 7 days.
    public static func generateLast7DaysSeries(from transactions: [Transaction]) -> [DailySpendPoint] {
        let calendar = Calendar.current
        let today = Date().startOfDay
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"

        var points: [DailySpendPoint] = []
        for offset in (0..<7).reversed() {
            guard let targetDate = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            let dayStart = targetDate.startOfDay
            let dayEnd = targetDate.endOfDay

            let dayExpenses = transactions.filter {
                $0.date >= dayStart && $0.date <= dayEnd && $0.type == .expense
            }
            let total = dayExpenses.reduce(Decimal.zero) { $0 + $1.amount }
            let label = formatter.string(from: targetDate)

            points.append(DailySpendPoint(dayLabel: label, date: targetDate, amount: total))
        }

        return points
    }

    /// Evaluates category-wise spending distribution.
    public static func evaluateCategorySpending(from expenses: [Transaction]) -> [CategorySpendPoint] {
        let totalExpense = expenses.reduce(Decimal.zero) { $0 + $1.amount }
        guard totalExpense > .zero else { return [] }

        let grouped = Dictionary(grouping: expenses, by: { $0.category?.name ?? "Other" })

        return grouped.map { (catName, txns) in
            let catTotal = txns.reduce(Decimal.zero) { $0 + $1.amount }
            let firstCat = txns.first?.category
            let bnName = firstCat?.banglaName ?? catName
            let color = firstCat?.colorHex ?? "#6B7280"
            let icon = firstCat?.iconName ?? "square.grid.2x2.fill"

            let cDouble = NSDecimalNumber(decimal: catTotal).doubleValue
            let tDouble = NSDecimalNumber(decimal: totalExpense).doubleValue
            let pct = (cDouble / tDouble) * 100

            return CategorySpendPoint(
                categoryName: catName,
                banglaName: bnName,
                colorHex: color,
                iconName: icon,
                amount: catTotal,
                percentage: pct
            )
        }.sorted(by: { $0.amount > $1.amount })
    }

    /// Calculates no-spend day streak and stats.
    public static func calculateNoSpendStats(
        expenses: [Transaction],
        cycleStartDate: Date,
        cycleEndDate: Date
    ) -> NoSpendStats {
        let calendar = Calendar.current
        let today = Date().startOfDay
        let start = cycleStartDate.startOfDay

        var currentDate = start
        var totalNoSpend = 0
        var currentStreak = 0
        var maxStreak = 0
        var runningStreak = 0

        while currentDate <= today {
            let dayStart = currentDate.startOfDay
            let dayEnd = currentDate.endOfDay
            let hasExpense = expenses.contains { $0.date >= dayStart && $0.date <= dayEnd && $0.type == .expense }

            if !hasExpense {
                totalNoSpend += 1
                runningStreak += 1
                maxStreak = max(maxStreak, runningStreak)
            } else {
                runningStreak = 0
            }

            guard let nextDay = calendar.date(byAdding: .day, value: 1, to: currentDate) else { break }
            currentDate = nextDay
        }

        currentStreak = runningStreak
        return NoSpendStats(totalNoSpendDays: totalNoSpend, currentStreak: currentStreak, longestStreak: maxStreak)
    }

    /// Derives authentic, explainable spending intelligence insights from transaction records.
    public static func generateInsights(
        expenses: [Transaction],
        incomes: [Transaction],
        cycleDaysRemaining: Int
    ) -> [SpendingInsight] {
        var insights: [SpendingInsight] = []
        let totalExpense = expenses.reduce(Decimal.zero) { $0 + $1.amount }

        guard totalExpense > .zero else {
            return [
                SpendingInsight(
                    title: "Welcome to Hishab",
                    titleBn: "হিসাব-এ স্বাগতম",
                    detail: "Log your daily rickshaw, tea, and mess expenses to unlock personalized spending intelligence.",
                    detailBn: "প্রতিদিনের মেস ও যাতায়াত খরচ লিখতে থাকুন। আপনার খরচের ধরণ বিশ্লেষণ করে দিকনির্দেশনা দেওয়া হবে।",
                    iconName: "sparkles",
                    isPositive: true
                )
            ]
        }

        // 1. Average Daily Spending Insight
        let daysPassed = max(1, 30 - cycleDaysRemaining)
        let avgDaily = totalExpense.safeDivided(by: Decimal(daysPassed))
        insights.append(SpendingInsight(
            title: "Average Daily Spending: \(avgDaily.toBDTCurrency())",
            titleBn: "দৈনিক গড় খরচ: \(avgDaily.toBDTCurrency(useBanglaDigits: true))",
            detail: "You are spending an average of \(avgDaily.toBDTCurrency()) per day across your food, transport and personal expenses.",
            detailBn: "মেস খাবার, যাতায়াত ও ব্যক্তিগত প্রয়োজন মিলিয়ে আপনার দৈনিক গড়ে এই পরিমাণ টাকা খরচ হচ্ছে।",
            iconName: "chart.line.uptrend.xyaxis",
            isPositive: true
        ))

        // 2. Snacks & Tea Spending vs Total Food
        let foodExpenses = expenses.filter { $0.category?.group == .food }
        let totalFood = foodExpenses.reduce(Decimal.zero) { $0 + $1.amount }
        let snacksExpenses = expenses.filter {
            let n = $0.category?.name ?? ""
            return n.contains("Snacks") || n.contains("Tea")
        }.reduce(Decimal.zero) { $0 + $1.amount }

        if totalFood > .zero && snacksExpenses > .zero {
            let ratio = Int((NSDecimalNumber(decimal: snacksExpenses).doubleValue / NSDecimalNumber(decimal: totalFood).doubleValue) * 100)
            insights.append(SpendingInsight(
                title: "Snacks & Tong-er Cha: \(ratio)% of Food",
                titleBn: "টংয়ের চা ও নাস্তায় খাবারের \(ratio)%",
                detail: "You spent \(snacksExpenses.toBDTCurrency()) on tea and evening snacks this cycle. That's \(ratio)% of your total food budget.",
                detailBn: "চলতি মাসে চা ও বিকালের নাস্তায় মোট \(snacksExpenses.toBDTCurrency(useBanglaDigits: true)) খরচ হয়েছে, যা মেসের খাবার বাজেটের \(ratio)%।",
                iconName: "cup.and.saucer.fill",
                isPositive: ratio < 25
            ))
        }

        // 3. Net Savings Insight
        let totalIncome = incomes.reduce(Decimal.zero) { $0 + $1.amount }
        if totalIncome > .zero {
            let netSaved = totalIncome - totalExpense
            if netSaved > .zero {
                insights.append(SpendingInsight(
                    title: "Positive Net Savings: \(netSaved.toBDTCurrency())",
                    titleBn: "উদ্বৃত্ত সঞ্চয়: \(netSaved.toBDTCurrency(useBanglaDigits: true))",
                    detail: "Great job! Your income and family allowance exceeds your expenses by \(netSaved.toBDTCurrency()).",
                    detailBn: "চমৎকার! আপনার হাতখরচ ও আয়ের তুলনায় খরচের চেয়ে \(netSaved.toBDTCurrency(useBanglaDigits: true)) বেশি সঞ্চয় রয়েছে।",
                    iconName: "leaf.fill",
                    isPositive: true
                ))
            }
        }

        return insights
    }
}

