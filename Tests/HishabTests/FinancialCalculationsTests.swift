import XCTest
@testable import Hishab

final class FinancialCalculationsTests: XCTestCase {
    
    func testBDTCurrencyFormatting() {
        let amount1: Decimal = 350
        XCTAssertEqual(amount1.toBDTCurrency(), "৳350")
        
        let amount2: Decimal = 1250.50
        XCTAssertEqual(amount2.toBDTCurrency(includeDecimals: true), "৳1,250.50")
        
        let amount3: Decimal = 8000
        let banglaFormatted = amount3.toBDTCurrency(useBanglaDigits: true)
        XCTAssertTrue(banglaFormatted.contains("৳৮,০০০") || banglaFormatted.contains("৳৮০০০"))
    }
    
    func testSafeDivision() {
        let remainingBudget: Decimal = 3500
        let days: Decimal = 10
        let dailyLimit = remainingBudget.safeDivided(by: days)
        XCTAssertEqual(dailyLimit, 350)
        
        // Zero days division protection
        let zeroDivResult = remainingBudget.safeDivided(by: .zero)
        XCTAssertEqual(zeroDivResult, .zero)
    }
    
    func testBanglaDigitConversion() {
        let input = "Today is 20 November, ৳8,000"
        let converted = input.convertingToBanglaDigits()
        XCTAssertEqual(converted, "Today is ২০ November, ৳৮,০০০")
    }
    
    func testCycleBoundsCalculation() {
        let calendar = Calendar.current
        var comps = DateComponents()
        comps.year = 2026
        comps.month = 11
        comps.day = 10
        let testDate = calendar.date(from: comps)!
        
        let bounds = Date.currentCycleBounds(cycleStartDay: 1, referenceDate: testDate)
        XCTAssertGreaterThan(bounds.daysRemaining, 0)
        XCTAssertLessThanOrEqual(bounds.daysRemaining, 31)
    }
    
    func testCategorySeedingCompleteness() {
        let categories = CategorySeed.defaultItems
        XCTAssertFalse(categories.isEmpty)
        
        // Ensure food, accommodation, and transportation exist
        XCTAssertTrue(categories.contains { $0.group == .food })
        XCTAssertTrue(categories.contains { $0.group == .accommodation })
        XCTAssertTrue(categories.contains { $0.group == .transportation })
        XCTAssertTrue(categories.contains { $0.group == .education })
        XCTAssertTrue(categories.contains { $0.group == .personal })
        XCTAssertTrue(categories.contains { $0.group == .social })
    }
    
    func testSharedExpenseEqualSplitMath() {
        let totalAmount: Decimal = 1200
        let numberOfRoommates: Decimal = 4
        let share = totalAmount.safeDivided(by: numberOfRoommates)
        XCTAssertEqual(share, 300)
    }
}

