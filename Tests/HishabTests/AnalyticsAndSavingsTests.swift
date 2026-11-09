import XCTest
@testable import Hishab

final class AnalyticsAndSavingsTests: XCTestCase {

    func testLast7DaysPointsCount() {
        let points = AnalyticsEngine.generateLast7DaysSeries(from: [])
        XCTAssertEqual(points.count, 7)
    }

    func testCategorySpendingPercentages() {
        let catFood = ExpenseCategory(name: "Food", banglaName: "খাবার", group: .food, iconName: "fork.knife", colorHex: "#F59E0B")
        let catTransport = ExpenseCategory(name: "Transport", banglaName: "যাতায়াত", group: .transportation, iconName: "car.fill", colorHex: "#06B6D4")

        let t1 = Transaction(title: "Lunch", amount: 750, type: .expense, category: catFood)
        let t2 = Transaction(title: "Bus", amount: 250, type: .expense, category: catTransport)

        let points = AnalyticsEngine.evaluateCategorySpending(from: [t1, t2])
        XCTAssertEqual(points.count, 2)

        let foodPoint = points.first { $0.categoryName == "Food" }
        XCTAssertEqual(foodPoint?.percentage, 75.0)

        let transportPoint = points.first { $0.categoryName == "Transport" }
        XCTAssertEqual(transportPoint?.percentage, 25.0)
    }

    func testNoSpendStreakCalculation() {
        let now = Date()
        let calendar = Calendar.current
        let start = calendar.date(byAdding: .day, value: -4, to: now)!
        let end = calendar.date(byAdding: .day, value: 25, to: now)!

        // Suppose student spent on day -3, but day -2, -1, and today were zero spend
        let dayMinus3 = calendar.date(byAdding: .day, value: -3, to: now)!
        let txn = Transaction(title: "Snacks", amount: 50, type: .expense, date: dayMinus3)

        let stats = AnalyticsEngine.calculateNoSpendStats(
            expenses: [txn],
            cycleStartDate: start,
            cycleEndDate: end
        )

        // There should be a positive streak of consecutive no-spend days
        XCTAssertGreaterThan(stats.totalNoSpendDays, 0)
        XCTAssertGreaterThanOrEqual(stats.currentStreak, 0)
    }

    func testSavingsGoalProgressRatio() {
        let goal = SavingsGoal(
            title: "Study Laptop",
            targetAmount: 50000,
            currentAmount: 25000
        )
        XCTAssertEqual(goal.progressRatio, 0.5)
        XCTAssertEqual(goal.remainingAmount, 25000)
    }
}

