import XCTest
@testable import Hishab

final class FinancialIntelligenceTests: XCTestCase {

    func testSafeToSpendBasicCalculation() {
        let allowanceDate = Calendar.current.date(byAdding: .day, value: 10, to: Date())!
        let result = SafeToSpendEngine.calculate(
            availableBalance: 3500,
            todaySpent: 0,
            emergencyReserve: 0,
            unpaidEssentialBills: 0,
            daysRemainingInCycle: 10,
            nextAllowanceDate: allowanceDate,
            averageDailySpent: 200
        )

        XCTAssertEqual(result.dailySafeLimit, 350)
        XCTAssertEqual(result.remainingForToday, 350)
        XCTAssertFalse(result.isOverDailyLimit)
        XCTAssertEqual(result.status, .safe)
    }

    func testSafeToSpendWithObligationsDeductions() {
        let allowanceDate = Calendar.current.date(byAdding: .day, value: 10, to: Date())!
        // Available: ৳5,000. Emergency: ৳1,000. Mess Bill: ৳1,500. Net: ৳2,500. Days: 10 -> ৳250/day.
        let result = SafeToSpendEngine.calculate(
            availableBalance: 5000,
            todaySpent: 100,
            emergencyReserve: 1000,
            unpaidEssentialBills: 1500,
            daysRemainingInCycle: 10,
            nextAllowanceDate: allowanceDate,
            averageDailySpent: 250
        )

        XCTAssertEqual(result.dailySafeLimit, 250)
        XCTAssertEqual(result.remainingForToday, 150)
        XCTAssertFalse(result.isOverDailyLimit)
    }

    func testOverspendingDetection() {
        let allowanceDate = Calendar.current.date(byAdding: .day, value: 10, to: Date())!
        let result = SafeToSpendEngine.calculate(
            availableBalance: 3500,
            todaySpent: 450,
            emergencyReserve: 0,
            unpaidEssentialBills: 0,
            daysRemainingInCycle: 10,
            nextAllowanceDate: allowanceDate,
            averageDailySpent: 350
        )

        XCTAssertEqual(result.dailySafeLimit, 350)
        XCTAssertTrue(result.isOverDailyLimit)
        XCTAssertEqual(result.overspendDelta, 100)
        XCTAssertEqual(result.status, .warning)
    }

    func testBudgetRolloverCalculation() {
        let rollover = BudgetManager.calculateRollover(
            previousBudgetLimit: 8000,
            previousActualSpent: 7200
        )
        XCTAssertEqual(rollover, 800)

        // When overspent, rollover should be zero
        let overspentRollover = BudgetManager.calculateRollover(
            previousBudgetLimit: 8000,
            previousActualSpent: 8500
        )
        XCTAssertEqual(overspentRollover, .zero)
    }

    func testSurvivalAdvisorCriteria() {
        // Balance ৳1,200 with ৳1,000 emergency reserve -> should recommend survival
        let shouldEngage = SurvivalAdvisor.shouldRecommendSurvivalMode(
            availableBalance: 1200,
            emergencyReserve: 1000,
            unpaidBills: 0
        )
        XCTAssertTrue(shouldEngage)

        // Balance ৳6,000 -> normal
        let normal = SurvivalAdvisor.shouldRecommendSurvivalMode(
            availableBalance: 6000,
            emergencyReserve: 1000,
            unpaidBills: 0
        )
        XCTAssertFalse(normal)
    }
}

