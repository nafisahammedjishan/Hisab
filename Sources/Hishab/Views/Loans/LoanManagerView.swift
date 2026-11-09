import SwiftUI
import SwiftData

public struct LoanManagerView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState

    @Query(sort: \StudentLoan.createdAt, order: .reverse) private var loans: [StudentLoan]

    @State private var filterMode: LoanFilterMode = .all
    @State private var isAddLoanPresented: Bool = false
    @State private var selectedLoanForRepayment: StudentLoan? = nil

    public enum LoanFilterMode: String, CaseIterable, Identifiable {
        case all = "all"
        case borrowed = "borrowed"
        case lent = "lent"
        case settled = "settled"

        public var id: String { rawValue }

        public func title(useBangla: Bool) -> String {
            switch self {
            case .all: return useBangla ? "সকল" : "All"
            case .borrowed: return useBangla ? "দেনা" : "Borrowed"
            case .lent: return useBangla ? "পাওনা" : "Lent"
            case .settled: return useBangla ? "পরিশোধিত" : "Settled"
            }
        }
    }

    public init() {}

    private var useBangla: Bool {
        appState.currentLanguage == .bn
    }

    private var totalBorrowedUnsettled: Decimal {
        loans.filter { $0.type == .borrowed && !$0.isSettled }.reduce(Decimal.zero) { $0 + $1.remainingAmount }
    }

    private var totalLentUnsettled: Decimal {
        loans.filter { $0.type == .lent && !$0.isSettled }.reduce(Decimal.zero) { $0 + $1.remainingAmount }
    }

    private var netLoanPosition: Decimal {
        totalLentUnsettled - totalBorrowedUnsettled
    }

    private var filteredLoans: [StudentLoan] {
        loans.filter { loan in
            switch filterMode {
            case .all:
                return true
            case .borrowed:
                return loan.type == .borrowed && !loan.isSettled
            case .lent:
                return loan.type == .lent && !loan.isSettled
            case .settled:
                return loan.isSettled
            }
        }
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: HishabSpacing.lg) {
                    // Dena-Paona Summary Hero Card
                    denaPaonaHeroCard

                    // Segmented Filter
                    Picker("Filter", selection: $filterMode) {
                        ForEach(LoanFilterMode.allCases) { mode in
                            Text(mode.title(useBangla: useBangla)).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    // Add Button
                    Button(action: { isAddLoanPresented = true }) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text(useBangla ? "নতুন ঋণ বা ধার যোগ করুন" : "Add Loan / Debt Record")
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

                    // Loans List
                    if filteredLoans.isEmpty {
                        VStack(spacing: HishabSpacing.md) {
                            Image(systemName: "hands.sparkles.fill")
                                .font(.system(size: 40))
                                .foregroundColor(HishabColor.textMuted)
                            Text(useBangla ? "কোনো ঋণ বা ধারের হিসাব নেই" : "No loan or debt records here")
                                .font(HishabFont.headline)
                                .foregroundColor(HishabColor.textSecondary)
                            Text(useBangla ? "বন্ধু বা মেসের কারও সাথে টাকা আদান-প্রদান লিখে রাখুন।" : "Track informal student loans, borrowed tong bills, and friendly lending.")
                                .font(HishabFont.footnote)
                                .foregroundColor(HishabColor.textMuted)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, HishabSpacing.xl)
                    } else {
                        VStack(spacing: HishabSpacing.sm) {
                            ForEach(filteredLoans) { loan in
                                loanCard(loan)
                            }
                        }
                    }

                    Spacer(minLength: 40)
                }
                .padding()
            }
            .background(HishabColor.background.ignoresSafeArea())
            .navigationTitle(useBangla ? "ঋণ ও দেনা-পাওনা" : "Loans & Debts")
            .sheet(isPresented: $isAddLoanPresented) {
                AddLoanView()
            }
            .sheet(item: $selectedLoanForRepayment) { loan in
                RecordLoanRepaymentView(loan: loan)
            }
        }
    }

    // MARK: - Subviews

    private var denaPaonaHeroCard: some View {
        VStack(alignment: .leading, spacing: HishabSpacing.md) {
            HStack {
                Text(useBangla ? "দেনা-পাওনার স্থিতি" : "Net Debt Position")
                    .font(HishabFont.caption)
                    .foregroundColor(HishabColor.textSecondary)
                Spacer()
                StatusBadge(
                    netLoanPosition >= .zero ? "Receivable" : "Payable",
                    style: netLoanPosition >= .zero ? .safe : .danger
                )
            }

            Text(netLoanPosition >= .zero
                 ? "+\(netLoanPosition.toBDTCurrency(useBanglaDigits: useBangla))"
                 : netLoanPosition.toBDTCurrency(useBanglaDigits: useBangla))
                .font(HishabFont.largeTitle)
                .foregroundColor(netLoanPosition >= .zero ? HishabColor.successGreen : HishabColor.dangerRed)

            Divider()
                .background(HishabColor.border)

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(useBangla ? "আমার দেনা (পরিশোধ বাকি)" : "I Owe (Payable)")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textMuted)
                    Text(totalBorrowedUnsettled.toBDTCurrency(useBanglaDigits: useBangla))
                        .font(HishabFont.headline)
                        .foregroundColor(HishabColor.dangerRed)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(useBangla ? "আমার পাওনা (ফেরত পাব)" : "Owed to Me (Receivable)")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textMuted)
                    Text(totalLentUnsettled.toBDTCurrency(useBanglaDigits: useBangla))
                        .font(HishabFont.headline)
                        .foregroundColor(HishabColor.successGreen)
                }
            }
        }
        .padding()
        .hishabCard()
    }

    private func loanCard(_ loan: StudentLoan) -> some View {
        VStack(alignment: .leading, spacing: HishabSpacing.sm) {
            HStack {
                Image(systemName: loan.type == .borrowed ? "arrow.down.forward.circle.fill" : "arrow.up.right.circle.fill")
                    .foregroundColor(loan.type == .borrowed ? HishabColor.dangerRed : HishabColor.successGreen)
                    .font(.system(size: 20))

                VStack(alignment: .leading, spacing: 2) {
                    Text(loan.personName)
                        .font(HishabFont.headline)
                        .foregroundColor(HishabColor.textPrimary)

                    if let phone = loan.personPhone {
                        Text(phone)
                            .font(HishabFont.caption)
                            .foregroundColor(HishabColor.textMuted)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(loan.remainingAmount.toBDTCurrency(useBanglaDigits: useBangla))
                        .font(HishabFont.monospacedCurrency(size: 16, weight: .bold))
                        .foregroundColor(loan.type == .borrowed ? HishabColor.dangerRed : HishabColor.successGreen)

                    Text(loan.type == .borrowed
                         ? (useBangla ? "দেনা বাকি" : "Owed to them")
                         : (useBangla ? "পাওনা বাকি" : "Owed to you"))
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textMuted)
                }
            }

            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(HishabColor.surfaceElevated)
                        .frame(height: 6)

                    RoundedRectangle(cornerRadius: 3)
                        .fill(loan.type == .borrowed ? HishabColor.dangerRed : HishabColor.successGreen)
                        .frame(width: geo.size.width * CGFloat(loan.progressRatio), height: 6)
                }
            }
            .frame(height: 6)

            Divider()
                .background(HishabColor.border)

            HStack {
                if let due = loan.dueDate {
                    HStack(spacing: 4) {
                        Image(systemName: "clock")
                            .font(.system(size: 11))
                        Text("Due: \(due.formattedRelative(useBangla: useBangla))")
                            .font(HishabFont.caption)
                    }
                    .foregroundColor(HishabColor.textSecondary)
                } else {
                    Text("No due date set")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textMuted)
                }

                Spacer()

                if !loan.isSettled {
                    Button(loan.type == .borrowed ? (useBangla ? "পরিশোধ" : "Repay") : (useBangla ? "সংগ্রহ" : "Collect")) {
                        selectedLoanForRepayment = loan
                    }
                    .font(HishabFont.caption)
                    .fontWeight(.bold)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(loan.type == .borrowed ? HishabColor.dangerRedSubtle : HishabColor.successGreenSubtle)
                    .foregroundColor(loan.type == .borrowed ? HishabColor.dangerRed : HishabColor.successGreen)
                    .clipShape(Capsule())
                } else {
                    Text("Fully Settled")
                        .font(HishabFont.caption)
                        .fontWeight(.bold)
                        .foregroundColor(HishabColor.successGreen)
                }
            }
        }
        .padding()
        .hishabCard()
    }
}

