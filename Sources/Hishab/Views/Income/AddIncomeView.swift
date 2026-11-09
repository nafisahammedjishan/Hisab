import SwiftUI
import SwiftData

public struct AddIncomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState

    @Query private var accounts: [PaymentAccount]

    @State private var amountText: String = ""
    @State private var title: String = ""
    @State private var selectedSource: IncomeSource = .familyAllowance
    @State private var selectedAccount: PaymentAccount?
    @State private var date: Date = Date()
    @State private var note: String = ""
    @State private var errorMessage: String? = nil

    public init() {}

    private var useBangla: Bool {
        appState.currentLanguage == .bn
    }

    private var activeAccounts: [PaymentAccount] {
        accounts.filter { !$0.isArchived }
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: HishabSpacing.lg) {
                    // Big Amount Input
                    VStack(spacing: HishabSpacing.xs) {
                        Text(useBangla ? "আয়ের পরিমাণ" : "Income Amount")
                            .font(HishabFont.caption)
                            .foregroundColor(HishabColor.textSecondary)

                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text("৳")
                                .font(.system(size: 36, weight: .bold))
                                .foregroundColor(HishabColor.successGreen)

                            TextField("0", text: $amountText)
                                .font(.system(size: 42, weight: .bold, design: .rounded))
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.center)
                                .frame(minWidth: 120)
                        }
                    }
                    .padding(.vertical, HishabSpacing.md)

                    // Quick Chips for Student Income
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: HishabSpacing.sm) {
                            ForEach([1000, 2000, 3000, 5000, 8000, 10000], id: \.self) { amt in
                                Button("৳\(amt)") {
                                    amountText = "\(amt)"
                                }
                                .font(HishabFont.subheadline)
                                .padding(.horizontal, HishabSpacing.md)
                                .padding(.vertical, HishabSpacing.sm)
                                .background(amountText == "\(amt)" ? HishabColor.successGreen : HishabColor.surface)
                                .foregroundColor(amountText == "\(amt)" ? .white : HishabColor.textPrimary)
                                .clipShape(Capsule())
                                .overlay(Capsule().stroke(HishabColor.border, lineWidth: 1))
                            }
                        }
                    }

                    // Income Source Picker
                    VStack(alignment: .leading, spacing: HishabSpacing.xs) {
                        Text(useBangla ? "আয়ের উৎস" : "Income Source")
                            .font(HishabFont.footnote)
                            .foregroundColor(HishabColor.textSecondary)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: HishabSpacing.sm) {
                                ForEach(IncomeSource.allCases) { source in
                                    Button(action: {
                                        selectedSource = source
                                        if title.isEmpty {
                                            title = useBangla ? source.banglaName : source.displayName
                                        }
                                    }) {
                                        HStack(spacing: 6) {
                                            Image(systemName: source.iconName)
                                                .font(.system(size: 13))
                                            Text(useBangla ? source.banglaName : source.displayName)
                                                .font(HishabFont.caption)
                                                .fontWeight(.semibold)
                                        }
                                        .padding(.horizontal, HishabSpacing.md)
                                        .padding(.vertical, HishabSpacing.sm)
                                        .background(selectedSource == source ? Color(hex: source.defaultColorHex) : HishabColor.surface)
                                        .foregroundColor(selectedSource == source ? .white : HishabColor.textPrimary)
                                        .clipShape(Capsule())
                                        .overlay(Capsule().stroke(HishabColor.border, lineWidth: 1))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    // Title
                    VStack(alignment: .leading, spacing: HishabSpacing.xs) {
                        Text(useBangla ? "বিবরণ" : "Title / Description")
                            .font(HishabFont.footnote)
                            .foregroundColor(HishabColor.textSecondary)

                        TextField(useBangla ? "যেমন: বাড়ি থেকে পাঠানো টাকা, টিউশনি" : "e.g. Monthly allowance from Abbu, Class 10 Tuition", text: $title)
                            .padding()
                            .background(HishabColor.surface)
                            .clipShape(RoundedRectangle(cornerRadius: HishabRadius.md))
                            .overlay(RoundedRectangle(cornerRadius: HishabRadius.md).stroke(HishabColor.border, lineWidth: 1))
                    }

                    // Deposit Into Account
                    VStack(alignment: .leading, spacing: HishabSpacing.xs) {
                        Text(useBangla ? "জমা হবে যে অ্যাকাউন্টে" : "Deposit Into Account")
                            .font(HishabFont.footnote)
                            .foregroundColor(HishabColor.textSecondary)

                        HStack(spacing: HishabSpacing.sm) {
                            ForEach(activeAccounts) { acc in
                                Button(action: {
                                    selectedAccount = acc
                                }) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        HStack {
                                            Circle()
                                                .fill(Color(hex: acc.colorHex))
                                                .frame(width: 8, height: 8)
                                            Text(acc.name)
                                                .font(HishabFont.caption)
                                                .fontWeight(.semibold)
                                        }
                                        Text(acc.currentBalance.toBDTCurrency(useBanglaDigits: useBangla))
                                            .font(HishabFont.monospacedCurrency(size: 11))
                                            .foregroundColor(HishabColor.textSecondary)
                                    }
                                    .padding(.horizontal, HishabSpacing.sm)
                                    .padding(.vertical, HishabSpacing.xs)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(selectedAccount?.id == acc.id ? HishabColor.surfaceElevated : HishabColor.surface)
                                    .clipShape(RoundedRectangle(cornerRadius: HishabRadius.sm))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: HishabRadius.sm)
                                            .stroke(selectedAccount?.id == acc.id ? HishabColor.successGreen : HishabColor.border, lineWidth: 1.5)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // Date
                    DatePicker("Received On", selection: $date)
                        .padding()
                        .hishabCard()

                    if let err = errorMessage {
                        Text(err)
                            .font(HishabFont.caption)
                            .foregroundColor(HishabColor.dangerRed)
                    }

                    // Submit
                    HishabButton(useBangla ? "আয় যুক্ত করুন" : "Record Income", icon: "arrow.down.left", style: .primary) {
                        saveIncome()
                    }
                }
                .padding()
            }
            .background(HishabColor.background.ignoresSafeArea())
            .navigationTitle(useBangla ? "আয় লিখুন" : "Record Income")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear {
                if selectedAccount == nil {
                    selectedAccount = activeAccounts.first { $0.typeRaw == PaymentAccountType.bKash.rawValue } ?? activeAccounts.first
                }
                if title.isEmpty {
                    title = useBangla ? selectedSource.banglaName : selectedSource.displayName
                }
            }
        }
    }

    private func saveIncome() {
        guard let amount = Decimal(string: amountText), amount > .zero else {
            errorMessage = "Please enter a valid amount greater than 0."
            return
        }

        let finalTitle = title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? selectedSource.displayName
            : title

        let account = selectedAccount ?? activeAccounts.first

        // Credit selected account
        account?.currentBalance += amount

        // Save Income entity
        let income = Income(
            title: finalTitle,
            amount: amount,
            source: selectedSource,
            date: date,
            note: note.isEmpty ? nil : note,
            paymentAccount: account
        )
        modelContext.insert(income)

        // Also save as Transaction with type .income
        let transaction = Transaction(
            title: finalTitle,
            amount: amount,
            type: .income,
            date: date,
            paymentAccount: account,
            note: note.isEmpty ? nil : note
        )
        modelContext.insert(transaction)

        try? modelContext.save()

        #if os(iOS)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        #endif

        dismiss()
    }
}

