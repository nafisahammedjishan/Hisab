import XCTest
@testable import Hishab

final class LoanManagementTests: XCTestCase {

    func testBorrowedLoanRepayment() {
        let loan = StudentLoan(
            personName: "Tanvir",
            amount: 1000,
            repaidAmount: 0,
            type: .borrowed
        )

        XCTAssertFalse(loan.isSettled)
        XCTAssertEqual(loan.remainingAmount, 1000)
        XCTAssertEqual(loan.progressRatio, 0.0)

        // Make partial repayment of ৳400
        loan.repaidAmount += 400
        XCTAssertEqual(loan.remainingAmount, 600)
        XCTAssertEqual(loan.progressRatio, 0.4)
        XCTAssertFalse(loan.isSettled)

        // Complete remaining repayment of ৳600
        loan.repaidAmount += 600
        XCTAssertEqual(loan.remainingAmount, 0)
        XCTAssertEqual(loan.progressRatio, 1.0)
    }

    func testLentMoneySettlement() {
        let loan = StudentLoan(
            personName: "Fahim",
            amount: 500,
            repaidAmount: 500,
            type: .lent,
            isSettled: true
        )

        XCTAssertTrue(loan.isSettled)
        XCTAssertEqual(loan.remainingAmount, 0)
        XCTAssertEqual(loan.progressRatio, 1.0)
    }

    func testWalletBalanceAfterBorrowingAndRepaying() {
        var cashBalance: Decimal = 1000
        let borrowedAmount: Decimal = 500

        // 1. Borrowed from friend -> cash balance increases
        cashBalance += borrowedAmount
        XCTAssertEqual(cashBalance, 1500)

        // 2. Repaying the debt in cash -> cash balance decreases
        cashBalance -= borrowedAmount
        XCTAssertEqual(cashBalance, 1000)
    }
}

