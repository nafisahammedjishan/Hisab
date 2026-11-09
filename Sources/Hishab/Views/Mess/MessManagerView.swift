import SwiftUI
import SwiftData

public struct MessManagerView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState

    @Query private var profiles: [UserProfile]
    @Query private var roommates: [Roommate]
    @Query(sort: \SharedExpense.date, order: .reverse) private var sharedExpenses: [SharedExpense]
    @Query private var accounts: [PaymentAccount]

    @State private var isAddSplitPresented: Bool = false
    @State private var isRoommateManagerPresented: Bool = false
    @State private var roommateToSettle: Roommate? = nil
    @State private var settleDepositAccount: PaymentAccount? = nil

    public init() {}

    private var profile: UserProfile {
        profiles.first ?? UserProfile()
    }

    private var useBangla: Bool {
        appState.currentLanguage == .bn
    }

    private var currentUser: Roommate? {
        roommates.first { $0.isCurrentUser }
    }

    /// Computes net balance for a roommate
    private func netBalance(for rm: Roommate) -> Decimal {
        MessSplitEngine.calculateRoommateBalance(
            roommate: rm,
            sharedExpenses: sharedExpenses,
            isCurrentUser: rm.isCurrentUser
        )
    }

    /// Overall mess balance from the user's perspective
    private var myOverallMessBalance: Decimal {
        guard let me = currentUser else { return .zero }
        return netBalance(for: me)
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: HishabSpacing.lg) {
                    // Overall Mess Balance Hero Card
                    heroMessBalanceCard

                    // Quick Actions
                    HStack(spacing: HishabSpacing.md) {
                        Button(action: { isAddSplitPresented = true }) {
                            HStack {
                                Image(systemName: "plus.circle.fill")
                                Text(useBangla ? "নতুন মেস খরচ" : "Split Expense")
                            }
                            .font(HishabFont.subheadline)
                            .fontWeight(.bold)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, HishabSpacing.md)
                            .background(HishabColor.primaryIndigo)
                            .foregroundColor(.white)
                            .clipShape(RoundedRectangle(cornerRadius: HishabRadius.md))
                        }
                        .buttonStyle(.plain)

                        Button(action: { isRoommateManagerPresented = true }) {
                            HStack {
                                Image(systemName: "person.2.fill")
                                Text(useBangla ? "রুমমেট তালিকা" : "Roommates")
                            }
                            .font(HishabFont.subheadline)
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, HishabSpacing.md)
                            .hishabCard()
                        }
                        .buttonStyle(.plain)
                    }

                    // Mess Meal Rate & Dining Navigation Banner
                    NavigationLink(destination: MessMealTrackerView()) {
                        HStack(spacing: HishabSpacing.md) {
                            ZStack {
                                Circle()
                                    .fill(HishabColor.accentAmber.opacity(0.15))
                                    .frame(width: 44, height: 44)
                                Image(systemName: "fork.knife")
                                    .font(.headline)
                                    .foregroundColor(HishabColor.accentAmber)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(useBangla ? "মেস মিল রেট ও ডাইনিং কাউন্টার" : "Mess Meal Rate & Dining Counter")
                                    .font(HishabFont.subheadline)
                                    .fontWeight(.bold)
                                    .foregroundColor(HishabColor.textPrimary)
                                Text(useBangla ? "দৈনিক মিল গণনা, বাজার খরচ ও মিল রেট হিসাব" : "Daily meal tracking, bazaar costs & sheet")
                                    .font(HishabFont.caption)
                                    .foregroundColor(HishabColor.textSecondary)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(HishabFont.footnote)
                                .foregroundColor(HishabColor.textMuted)
                        }
                        .padding(HishabSpacing.md)
                        .hishabCard()
                    }
                    .buttonStyle(.plain)

                    // Roommates Balance Ledger
                    VStack(alignment: .leading, spacing: HishabSpacing.sm) {
                        Text(useBangla ? "রুমমেটদের দেনা-পাওনা" : "Roommate Balances")
                            .font(HishabFont.headline)
                            .foregroundColor(HishabColor.textPrimary)

                        if roommates.filter({ !$0.isCurrentUser }).isEmpty {
                            VStack(spacing: HishabSpacing.sm) {
                                Image(systemName: "person.3")
                                    .font(.system(size: 32))
                                    .foregroundColor(HishabColor.textMuted)
                                Text("No roommates added yet.")
                                    .font(HishabFont.footnote)
                                    .foregroundColor(HishabColor.textSecondary)
                                Button("+ Add Roommates") {
                                    isRoommateManagerPresented = true
                                }
                                .font(HishabFont.caption)
                                .foregroundColor(HishabColor.softBlue)
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .hishabCard()
                        } else {
                            VStack(spacing: HishabSpacing.xs) {
                                ForEach(roommates.filter { !$0.isCurrentUser }) { rm in
                                    roommateRow(rm)
                                }
                            }
                        }
                    }

                    // Shared Expenses History
                    VStack(alignment: .leading, spacing: HishabSpacing.sm) {
                        Text(useBangla ? "মেসের খরচের ইতিহাস" : "Shared Expenses History")
                            .font(HishabFont.headline)
                            .foregroundColor(HishabColor.textPrimary)

                        if sharedExpenses.isEmpty {
                            Text("No shared expenses recorded.")
                                .font(HishabFont.footnote)
                                .foregroundColor(HishabColor.textSecondary)
                                .padding()
                                .frame(maxWidth: .infinity)
                                .hishabCard()
                        } else {
                            VStack(spacing: HishabSpacing.xs) {
                                ForEach(sharedExpenses) { expense in
                                    sharedExpenseRow(expense)
                                }
                            }
                        }
                    }

                    Spacer(minLength: 40)
                }
                .padding()
            }
            .background(HishabColor.background.ignoresSafeArea())
            .navigationTitle(profile.messName ?? (useBangla ? "মেস ও হোস্টেল" : "Hostel & Mess"))
            .sheet(isPresented: $isAddSplitPresented) {
                AddSharedExpenseView()
            }
            .sheet(isPresented: $isRoommateManagerPresented) {
                RoommateManagerView()
            }
            .sheet(item: $roommateToSettle) { rm in
                settleSheet(for: rm)
            }
        }
    }

    // MARK: - Subviews

    private var heroMessBalanceCard: some View {
        VStack(alignment: .leading, spacing: HishabSpacing.md) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(useBangla ? "আমার মেস ব্যালেন্স" : "My Net Mess Balance")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textSecondary)

                    let bal = myOverallMessBalance
                    Text(bal.toBDTCurrency(useBanglaDigits: useBangla))
                        .font(HishabFont.largeTitle)
                        .foregroundColor(bal >= .zero ? HishabColor.successGreen : HishabColor.dangerRed)
                }
                Spacer()
                StatusBadge(
                    myOverallMessBalance >= .zero ? "You are Owed" : "You Owe",
                    style: myOverallMessBalance >= .zero ? .safe : .danger
                )
            }

            Text(myOverallMessBalance >= .zero
                 ? "Roommates owe you this sum for recent shared bazaar, electricity, and utilities."
                 : "You owe this sum to your roommates for your portion of shared mess expenses.")
                .font(HishabFont.footnote)
                .foregroundColor(HishabColor.textSecondary)
        }
        .padding()
        .hishabCard()
    }

    private func roommateRow(_ rm: Roommate) -> some View {
        let bal = netBalance(for: rm)

        return HStack(spacing: HishabSpacing.md) {
            Circle()
                .fill(Color(hex: rm.avatarColorHex))
                .frame(width: 36, height: 36)
                .overlay(
                    Text(rm.name.prefix(1))
                        .font(HishabFont.subheadline)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(rm.name)
                    .font(HishabFont.headline)
                    .foregroundColor(HishabColor.textPrimary)

                if let room = rm.roomNumber {
                    Text(room)
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textSecondary)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                if bal < .zero {
                    Text("Owes you \(abs(bal).toBDTCurrency(useBanglaDigits: useBangla))")
                        .font(HishabFont.monospacedCurrency(size: 13, weight: .bold))
                        .foregroundColor(HishabColor.successGreen)

                    Button("Settle Up") {
                        roommateToSettle = rm
                    }
                    .font(HishabFont.caption)
                    .fontWeight(.bold)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 3)
                    .background(HishabColor.successGreenSubtle)
                    .foregroundColor(HishabColor.successGreen)
                    .clipShape(Capsule())
                } else if bal > .zero {
                    Text("You owe \(bal.toBDTCurrency(useBanglaDigits: useBangla))")
                        .font(HishabFont.monospacedCurrency(size: 13, weight: .bold))
                        .foregroundColor(HishabColor.dangerRed)
                } else {
                    Text("Settled")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textMuted)
                }
            }
        }
        .padding()
        .hishabCard()
    }

    private func sharedExpenseRow(_ expense: SharedExpense) -> some View {
        HStack {
            let cat = expense.category
            Image(systemName: cat?.iconName ?? "cart.fill")
                .foregroundColor(Color(hex: cat?.colorHex ?? "#F59E0B"))
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text(expense.title)
                    .font(HishabFont.headline)
                    .foregroundColor(HishabColor.textPrimary)

                HStack(spacing: 4) {
                    Text("Paid by \(expense.payer?.name ?? "Roommate")")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textSecondary)
                    Text("•")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textMuted)
                    Text(expense.date.formattedRelative(useBangla: useBangla))
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textMuted)
                }
            }

            Spacer()

            Text(expense.totalAmount.toBDTCurrency(useBanglaDigits: useBangla))
                .font(HishabFont.monospacedCurrency(size: 15, weight: .bold))
                .foregroundColor(HishabColor.textPrimary)
        }
        .padding()
        .hishabCard()
    }

    private func settleSheet(for rm: Roommate) -> some View {
        NavigationStack {
            let bal = abs(netBalance(for: rm))
            VStack(spacing: HishabSpacing.lg) {
                Text("Settle Balance with \(rm.name)")
                    .font(HishabFont.title3)
                    .fontWeight(.bold)

                Text("\(rm.name) is paying you \(bal.toBDTCurrency(useBanglaDigits: useBangla))")
                    .font(HishabFont.body)
                    .foregroundColor(HishabColor.textSecondary)

                VStack(alignment: .leading, spacing: HishabSpacing.xs) {
                    Text("Receive Money Into")
                        .font(HishabFont.footnote)
                        .foregroundColor(HishabColor.textSecondary)

                    ForEach(accounts.filter { !$0.isArchived }) { acc in
                        Button(action: { settleDepositAccount = acc }) {
                            HStack {
                                Text(acc.name)
                                    .font(HishabFont.headline)
                                Spacer()
                                Text(acc.currentBalance.toBDTCurrency())
                                    .font(HishabFont.monospacedCurrency(size: 14))
                            }
                            .padding()
                            .hishabCard(
                                borderColor: settleDepositAccount?.id == acc.id ? HishabColor.primaryIndigo : HishabColor.border
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                HishabButton("Mark as Settled", icon: "checkmark.circle.fill") {
                    let targetAccount = settleDepositAccount ?? accounts.first
                    // Credit user's wallet with the returned cash/bKash
                    targetAccount?.currentBalance += bal

                    // Mark participant records as settled
                    for exp in sharedExpenses {
                        if let part = exp.participants?.first(where: { $0.roommate?.id == rm.id }) {
                            part.paidShareAmount = part.shareAmount
                            part.isSettled = true
                            part.settledDate = Date()
                        }
                    }

                    try? modelContext.save()
                    roommateToSettle = nil
                }

                Spacer()
            }
            .padding()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { roommateToSettle = nil }
                }
            }
            .onAppear {
                settleDepositAccount = accounts.first { $0.typeRaw == PaymentAccountType.cash.rawValue } ?? accounts.first
            }
        }
        .presentationDetents([.medium])
    }
}

