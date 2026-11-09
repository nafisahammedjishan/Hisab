import SwiftUI
import SwiftData

public struct RecurringPaymentsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState

    @Query(sort: \RecurringPayment.dueDay) private var recurringPayments: [RecurringPayment]
    @Query private var accounts: [PaymentAccount]

    @State private var isAddSheetPresented: Bool = false
    @State private var paymentToPay: RecurringPayment? = nil
    @State private var selectedPaymentAccount: PaymentAccount? = nil

    public init() {}

    private var useBangla: Bool {
        appState.currentLanguage == .bn
    }

    private var totalMonthlyRecurring: Decimal {
        recurringPayments.filter { $0.isActive }.reduce(Decimal.zero) { $0 + $1.amount }
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: HishabSpacing.lg) {
                    // Summary Banner
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(useBangla ? "মাসিক স্থায়ী খরচসমূহ" : "Monthly Recurring Obligations")
                                .font(HishabFont.caption)
                                .foregroundColor(HishabColor.textSecondary)
                            Text(totalMonthlyRecurring.toBDTCurrency(useBanglaDigits: useBangla))
                                .font(HishabFont.title2)
                                .fontWeight(.bold)
                                .foregroundColor(HishabColor.textPrimary)
                        }
                        Spacer()
                        Button(action: { isAddSheetPresented = true }) {
                            Label(useBangla ? "বিল যোগ করুন" : "Add Bill", systemImage: "plus")
                                .font(HishabFont.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.white)
                                .padding(.horizontal, HishabSpacing.md)
                                .padding(.vertical, HishabSpacing.sm)
                                .background(HishabColor.primaryIndigo)
                                .clipShape(Capsule())
                        }
                    }
                    .padding()
                    .hishabCard()

                    // Bills List
                    if recurringPayments.isEmpty {
                        VStack(spacing: HishabSpacing.md) {
                            Image(systemName: "calendar.badge.clock")
                                .font(.system(size: 40))
                                .foregroundColor(HishabColor.textMuted)
                            Text(useBangla ? "কোনো স্থায়ী বিল যুক্ত করা হয়নি" : "No recurring payments tracked yet")
                                .font(HishabFont.headline)
                                .foregroundColor(HishabColor.textSecondary)
                            Text(useBangla ? "মেস বিল, হল সিট ভাড়া বা ওয়াইফাই বিল যোগ করুন" : "Add hostel rent, mess bills, or Wi-Fi to keep your Daily Safe-to-Spend accurate.")
                                .font(HishabFont.footnote)
                                .foregroundColor(HishabColor.textMuted)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, HishabSpacing.xxl)
                    } else {
                        VStack(spacing: HishabSpacing.md) {
                            ForEach(recurringPayments) { bill in
                                billCard(bill)
                            }
                        }
                    }
                }
                .padding()
            }
            .background(HishabColor.background.ignoresSafeArea())
            .navigationTitle(useBangla ? "স্থায়ী বিল ও খরচ" : "Recurring Payments")
            .sheet(isPresented: $isAddSheetPresented) {
                AddRecurringPaymentView()
            }
            .sheet(item: $paymentToPay) { bill in
                payBillSheet(bill)
            }
        }
    }

    private func billCard(_ bill: RecurringPayment) -> some View {
        VStack(alignment: .leading, spacing: HishabSpacing.md) {
            HStack {
                let cat = bill.category
                Image(systemName: cat?.iconName ?? "doc.plaintext.fill")
                    .foregroundColor(Color(hex: cat?.colorHex ?? "#4F46E5"))
                    .frame(width: 28)

                VStack(alignment: .leading, spacing: 2) {
                    Text(bill.title)
                        .font(HishabFont.headline)
                        .foregroundColor(HishabColor.textPrimary)

                    HStack(spacing: 6) {
                        Text(bill.frequency.displayName)
                            .font(HishabFont.caption)
                            .foregroundColor(HishabColor.textMuted)
                        Text("•")
                            .font(HishabFont.caption)
                            .foregroundColor(HishabColor.textMuted)
                        Text("Due on \(bill.dueDay)th")
                            .font(HishabFont.caption)
                            .foregroundColor(HishabColor.textSecondary)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(bill.amount.toBDTCurrency(useBanglaDigits: useBangla))
                        .font(HishabFont.monospacedCurrency(size: 16, weight: .bold))
                        .foregroundColor(HishabColor.textPrimary)

                    if bill.isEssential {
                        Text("Essential")
                            .font(HishabFont.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(HishabColor.warningOrange)
                    }
                }
            }

            Divider()
                .background(HishabColor.border)

            HStack {
                if let lastPaid = bill.lastPaidDate {
                    Text("Paid: \(lastPaid.formattedRelative(useBangla: useBangla))")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.successGreen)
                } else {
                    Text("Unpaid this cycle")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.dangerRed)
                }

                Spacer()

                Button("Pay Now") {
                    paymentToPay = bill
                }
                .font(HishabFont.caption)
                .fontWeight(.bold)
                .padding(.horizontal, HishabSpacing.md)
                .padding(.vertical, 6)
                .background(HishabColor.primaryIndigo)
                .foregroundColor(.white)
                .clipShape(Capsule())
            }
        }
        .padding()
        .hishabCard()
    }

    private func payBillSheet(_ bill: RecurringPayment) -> some View {
        NavigationStack {
            VStack(spacing: HishabSpacing.lg) {
                Text("Confirm Bill Payment")
                    .font(HishabFont.title3)
                    .fontWeight(.bold)

                Text("Paying \(bill.amount.toBDTCurrency(useBanglaDigits: useBangla)) for \(bill.title)")
                    .font(HishabFont.body)
                    .foregroundColor(HishabColor.textSecondary)

                VStack(alignment: .leading, spacing: HishabSpacing.xs) {
                    Text("Select Account to Deduct From")
                        .font(HishabFont.footnote)
                        .foregroundColor(HishabColor.textSecondary)

                    ForEach(accounts.filter { !$0.isArchived }) { acc in
                        Button(action: { selectedPaymentAccount = acc }) {
                            HStack {
                                Text(acc.name)
                                    .font(HishabFont.headline)
                                Spacer()
                                Text(acc.currentBalance.toBDTCurrency())
                                    .font(HishabFont.monospacedCurrency(size: 14))
                            }
                            .padding()
                            .hishabCard(
                                borderColor: selectedPaymentAccount?.id == acc.id ? HishabColor.primaryIndigo : HishabColor.border
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                HishabButton("Confirm & Record", icon: "checkmark") {
                    let acc = selectedPaymentAccount ?? accounts.first
                    acc?.currentBalance -= bill.amount

                    bill.lastPaidDate = Date()

                    let txn = Transaction(
                        title: bill.title,
                        amount: bill.amount,
                        type: .expense,
                        date: Date(),
                        category: bill.category,
                        paymentAccount: acc,
                        isRecurring: true
                    )
                    modelContext.insert(txn)
                    try? modelContext.save()

                    paymentToPay = nil
                }

                Spacer()
            }
            .padding()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { paymentToPay = nil }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

