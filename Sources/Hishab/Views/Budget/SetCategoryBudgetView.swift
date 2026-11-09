import SwiftUI
import SwiftData

public struct SetCategoryBudgetView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState

    @Query private var categories: [ExpenseCategory]
    @Query private var budgets: [Budget]

    @State private var totalLimitText: String = "8000"
    @State private var categoryAmounts: [UUID: String] = [:]
    @State private var errorMessage: String? = nil

    public init() {}

    private var currentBudget: Budget? {
        budgets.first
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Monthly Total Budget Limit")) {
                    HStack {
                        Text("৳")
                            .font(HishabFont.headline)
                        TextField("8000", text: $totalLimitText)
                            .keyboardType(.numberPad)
                            .font(HishabFont.monospacedCurrency(size: 20))
                    }
                    Button("Auto-Distribute Student Percentages") {
                        autoDistribute()
                    }
                    .font(HishabFont.caption)
                    .foregroundColor(HishabColor.softBlue)
                }

                Section(header: Text("Category Limits")) {
                    ForEach(categories) { cat in
                        HStack {
                            Image(systemName: cat.iconName)
                                .foregroundColor(Color(hex: cat.colorHex))
                                .frame(width: 24)

                            Text(appState.currentLanguage == .bn ? cat.banglaName : cat.name)
                                .font(HishabFont.body)

                            Spacer()

                            HStack(spacing: 2) {
                                Text("৳")
                                    .font(HishabFont.caption)
                                    .foregroundColor(HishabColor.textSecondary)
                                TextField("0", text: Binding(
                                    get: { categoryAmounts[cat.id] ?? "" },
                                    set: { categoryAmounts[cat.id] = $0 }
                                ))
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 70)
                            }
                        }
                    }
                }

                if let err = errorMessage {
                    Section {
                        Text(err)
                            .font(HishabFont.caption)
                            .foregroundColor(HishabColor.dangerRed)
                    }
                }
            }
            .navigationTitle("Configure Budgets")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveBudgets() }
                }
            }
            .onAppear {
                loadExisting()
            }
        }
    }

    private func loadExisting() {
        if let b = currentBudget {
            totalLimitText = "\(b.totalLimit)"
            if let catBudgets = b.categoryBudgets {
                for cb in catBudgets {
                    if let catId = cb.category?.id {
                        categoryAmounts[catId] = "\(cb.allocatedAmount)"
                    }
                }
            }
        }
    }

    private func autoDistribute() {
        guard let total = Decimal(string: totalLimitText), total > .zero else { return }
        let map = BudgetManager.defaultAllocations(for: total)

        for cat in categories {
            if let amt = map[cat.group] {
                // Approximate share for this subcategory
                let share = (amt * Decimal(string: "0.5")!).roundedToTwoDecimals
                categoryAmounts[cat.id] = "\(share)"
            }
        }
    }

    private func saveBudgets() {
        guard let total = Decimal(string: totalLimitText), total > .zero else {
            errorMessage = "Please enter a valid total limit."
            return
        }

        let budget: Budget
        if let existing = currentBudget {
            budget = existing
            budget.totalLimit = total
        } else {
            let now = Date()
            let year = Calendar.current.component(.year, from: now)
            let month = Calendar.current.component(.month, from: now)
            budget = Budget(year: year, month: month, totalLimit: total)
            modelContext.insert(budget)
        }

        // Save category budgets
        for cat in categories {
            let amtStr = categoryAmounts[cat.id] ?? "0"
            let amt = Decimal(string: amtStr) ?? .zero

            if let existingCb = budget.categoryBudgets?.first(where: { $0.category?.id == cat.id }) {
                existingCb.allocatedAmount = amt
            } else if amt > .zero {
                let cb = CategoryBudget(allocatedAmount: amt, budget: budget, category: cat)
                modelContext.insert(cb)
            }
        }

        try? modelContext.save()
        dismiss()
    }
}

