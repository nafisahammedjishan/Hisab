import SwiftUI
import SwiftData

public struct AddExpenseView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState

    @Query private var categories: [ExpenseCategory]
    @Query private var accounts: [PaymentAccount]

    @State private var amountText: String = ""
    @State private var title: String = ""
    @State private var selectedCategory: ExpenseCategory?
    @State private var selectedAccount: PaymentAccount?
    @State private var date: Date = Date()
    @State private var note: String = ""
    @State private var isRecurring: Bool = false
    @State private var errorMessage: String? = nil

    public var initialAmount: Decimal?

    public init(initialAmount: Decimal? = nil) {
        self.initialAmount = initialAmount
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
                        Text("Expense Amount")
                            .font(HishabFont.caption)
                            .foregroundColor(HishabColor.textSecondary)

                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text("৳")
                                .font(.system(size: 36, weight: .bold))
                                .foregroundColor(HishabColor.primaryIndigo)

                            TextField("0", text: $amountText)
                                .font(.system(size: 42, weight: .bold, design: .rounded))
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.center)
                                .frame(minWidth: 120)
                        }
                    }
                    .padding(.vertical, HishabSpacing.md)

                    // Quick Amount Chips for 3-Second Flow
                    QuickAmountBar(
                        selectedAmount: Decimal(string: amountText),
                        useBanglaDigits: appState.currentLanguage == .bn
                    ) { amt in
                        amountText = "\(amt)"
                    }

                    // Title / Description
                    VStack(alignment: .leading, spacing: HishabSpacing.xs) {
                        Text("Title / Purpose")
                            .font(HishabFont.footnote)
                            .foregroundColor(HishabColor.textSecondary)

                        TextField("e.g. Tong-er Cha, Rickshaw, Mess Meal", text: $title)
                            .padding()
                            .background(HishabColor.surface)
                            .clipShape(RoundedRectangle(cornerRadius: HishabRadius.md))
                            .overlay(RoundedRectangle(cornerRadius: HishabRadius.md).stroke(HishabColor.border, lineWidth: 1))
                    }

                    // Category Picker
                    VStack(alignment: .leading, spacing: HishabSpacing.xs) {
                        Text("Category")
                            .font(HishabFont.footnote)
                            .foregroundColor(HishabColor.textSecondary)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: HishabSpacing.sm) {
                                ForEach(categories) { cat in
                                    Button(action: {
                                        selectedCategory = cat
                                        if title.isEmpty {
                                            title = appState.currentLanguage == .bn ? cat.banglaName : cat.name
                                        }
                                    }) {
                                        HStack(spacing: 6) {
                                            Image(systemName: cat.iconName)
                                                .font(.system(size: 13))
                                            Text(appState.currentLanguage == .bn ? cat.banglaName : cat.name)
                                                .font(HishabFont.caption)
                                                .fontWeight(.semibold)
                                        }
                                        .padding(.horizontal, HishabSpacing.md)
                                        .padding(.vertical, HishabSpacing.sm)
                                        .background(selectedCategory?.id == cat.id ? Color(hex: cat.colorHex) : HishabColor.surface)
                                        .foregroundColor(selectedCategory?.id == cat.id ? .white : HishabColor.textPrimary)
                                        .clipShape(Capsule())
                                        .overlay(Capsule().stroke(HishabColor.border, lineWidth: 1))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    // Paid From Account
                    VStack(alignment: .leading, spacing: HishabSpacing.xs) {
                        Text("Paid From Account")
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
                                        Text(acc.currentBalance.toBDTCurrency())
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
                                            .stroke(selectedAccount?.id == acc.id ? HishabColor.primaryIndigo : HishabColor.border, lineWidth: 1.5)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // Date & Optional Note
                    DatePicker("Date & Time", selection: $date)
                        .padding()
                        .hishabCard()

                    if let err = errorMessage {
                        Text(err)
                            .font(HishabFont.caption)
                            .foregroundColor(HishabColor.dangerRed)
                    }

                    // Submit Button
                    HishabButton("Save Expense", icon: "checkmark") {
                        saveExpense()
                    }
                }
                .padding()
            }
            .background(HishabColor.background.ignoresSafeArea())
            .navigationTitle("Record Expense")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear {
                if let initial = initialAmount {
                    amountText = "\(initial)"
                }
                if selectedAccount == nil {
                    // Default to Cash or first active account
                    selectedAccount = activeAccounts.first { $0.typeRaw == PaymentAccountType.cash.rawValue } ?? activeAccounts.first
                }
                if selectedCategory == nil {
                    selectedCategory = categories.first { $0.name == "Snacks" || $0.name == "Breakfast" } ?? categories.first
                }
            }
        }
    }

    private func saveExpense() {
        guard let amount = Decimal(string: amountText), amount > .zero else {
            errorMessage = "Please enter a valid amount greater than 0."
            return
        }

        let finalTitle = title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? (selectedCategory?.name ?? "Expense")
            : title

        let account = selectedAccount ?? activeAccounts.first

        // Deduct from account balance
        account?.currentBalance -= amount

        let transaction = Transaction(
            title: finalTitle,
            amount: amount,
            type: .expense,
            date: date,
            category: selectedCategory,
            paymentAccount: account,
            note: note.isEmpty ? nil : note,
            isRecurring: isRecurring
        )

        modelContext.insert(transaction)
        try? modelContext.save()

        #if os(iOS)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        #endif

        dismiss()
    }
}

