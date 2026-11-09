import XCTest
@testable import Hishab

final class BangladeshFeaturesTests: XCTestCase {

    func testMessSplitEqualDistribution() {
        let id1 = UUID()
        let id2 = UUID()
        let id3 = UUID()
        let id4 = UUID()
        let participantIds = [id1, id2, id3, id4]

        let total: Decimal = 1200
        let result = MessSplitEngine.calculateEqualSplit(
            totalAmount: total,
            participantIds: participantIds,
            currentUserId: id1
        )

        XCTAssertTrue(result.isBalanced)
        XCTAssertEqual(result.userShare, 300)
        XCTAssertEqual(result.othersShare, 900)

        // Sum of all shares must equal exactly 1200
        let sum = result.roommateShares.values.reduce(Decimal.zero, +)
        XCTAssertEqual(sum, total)
    }

    func testOddAmountRemainderDistribution() {
        // Splitting ৳1,000 among 3 roommates: 333.33, 333.33, and 333.34
        let id1 = UUID()
        let id2 = UUID()
        let id3 = UUID()
        let participantIds = [id1, id2, id3]

        let total: Decimal = 1000
        let result = MessSplitEngine.calculateEqualSplit(
            totalAmount: total,
            participantIds: participantIds,
            currentUserId: id1
        )

        let sum = result.roommateShares.values.reduce(Decimal.zero, +)
        XCTAssertEqual(sum, total)
    }

    func testInternalTransferMath() {
        var bankBalance: Decimal = 5000
        var bkashBalance: Decimal = 1000

        let transferAmount: Decimal = 2000
        let fee: Decimal = 0 // Bank to bKash add money is free

        bankBalance -= (transferAmount + fee)
        bkashBalance += transferAmount

        XCTAssertEqual(bankBalance, 3000)
        XCTAssertEqual(bkashBalance, 3000)
        // Total across both wallets remains exactly identical (no phantom income or expense)
        XCTAssertEqual(bankBalance + bkashBalance, 6000)
    }

    func testBkashCashOutFeeCalculation() {
        let cashOutAmount: Decimal = 1000
        // Standard app rate: 1.49% -> ৳14.90
        let feeRate = Decimal(string: "0.0149")!
        let calculatedFee = (cashOutAmount * feeRate).roundedToTwoDecimals
        XCTAssertEqual(calculatedFee, Decimal(string: "14.90"))
    }
}

