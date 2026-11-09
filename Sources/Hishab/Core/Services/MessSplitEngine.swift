import Foundation

public struct SplitCalculationResult: Sendable {
    public let roommateShares: [UUID: Decimal]
    public let userShare: Decimal
    public let othersShare: Decimal
    public let isBalanced: Bool
}

public struct MessSplitEngine {

    /// Calculates equal split among participants, properly distributing remainders.
    public static func calculateEqualSplit(
        totalAmount: Decimal,
        participantIds: [UUID],
        currentUserId: UUID?
    ) -> SplitCalculationResult {
        guard !participantIds.isEmpty, totalAmount > .zero else {
            return SplitCalculationResult(roommateShares: [:], userShare: .zero, othersShare: .zero, isBalanced: true)
        }

        let count = Decimal(participantIds.count)
        let baseShare = totalAmount.safeDivided(by: count)

        var shares: [UUID: Decimal] = [:]
        var runningTotal: Decimal = .zero

        for (index, id) in participantIds.enumerated() {
            if index == participantIds.count - 1 {
                // Last participant receives any fractional discrepancy
                let remainder = totalAmount - runningTotal
                shares[id] = remainder
            } else {
                shares[id] = baseShare
                runningTotal += baseShare
            }
        }

        let userShare = currentUserId != nil ? (shares[currentUserId!] ?? .zero) : .zero
        let othersShare = totalAmount - userShare

        return SplitCalculationResult(
            roommateShares: shares,
            userShare: userShare,
            othersShare: othersShare,
            isBalanced: true
        )
    }

    /// Evaluates roommate balances based on shared expenses and settlements.
    /// Positive balance = roommate is owed money.
    /// Negative balance = roommate owes money to user.
    public static func calculateRoommateBalance(
        roommate: Roommate,
        sharedExpenses: [SharedExpense],
        isCurrentUser: Bool
    ) -> Decimal {
        var netBalance: Decimal = .zero

        for expense in sharedExpenses {
            let isPayer = expense.payer?.id == roommate.id

            if isPayer {
                // Roommate paid for the expense; others owe them the non-payer portion
                let total = expense.totalAmount
                let myShare = expense.participants?
                    .first(where: { $0.roommate?.id == roommate.id })?
                    .shareAmount ?? .zero
                netBalance += (total - myShare)
            } else {
                // Roommate participated; they owe their share
                if let part = expense.participants?.first(where: { $0.roommate?.id == roommate.id }) {
                    let owed = part.remainingOwed
                    netBalance -= owed
                }
            }
        }

        return netBalance
    }
}

