import SwiftUI
import SwiftData

public struct AddSavingsGoalView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState

    @State private var title: String = ""
    @State private var targetAmountText: String = ""
    @State private var initialAmountText: String = "0"
    @State private var targetDate: Date = Calendar.current.date(byAdding: .month, value: 3, to: Date()) ?? Date()
    @State private var selectedIcon: String = "laptopcomputer"
    @State private var selectedColorHex: String = "#3B82F6"
    @State private var errorMessage: String? = nil

    private let goalIcons = [
        "laptopcomputer", "book.fill", "graduationcap.fill", "airplane", "cross.case.fill", "target"
    ]

    private let goalColors = [
        "#3B82F6", "#10B981", "#8B5CF6", "#F59E0B", "#EC4899", "#06B6D4"
    ]

    public init() {}

    private var useBangla: Bool {
        appState.currentLanguage == .bn
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section(header: Text(useBangla ? "লক্ষ্যের বিবরণ" : "Goal Details")) {
                    TextField(useBangla ? "লক্ষ্যের নাম (যেমন: ল্যাপটপ ফান্ড, জিআরই ফি)" : "e.g. Study Laptop, GRE/IELTS Exam Fee", text: $title)

                    HStack {
                        Text("Target: ৳")
                            .font(HishabFont.headline)
                        TextField("Target Amount (e.g. 25000)", text: $targetAmountText)
                            .keyboardType(.numberPad)
                    }

                    HStack {
                        Text("Starting Savings: ৳")
                            .font(HishabFont.subheadline)
                        TextField("0", text: $initialAmountText)
                            .keyboardType(.numberPad)
                    }

                    DatePicker("Target Date", selection: $targetDate, in: Date()..., displayedComponents: [.date])
                }

                Section(header: Text("Icon & Color")) {
                    HStack(spacing: 12) {
                        ForEach(goalIcons, id: \.self) { icon in
                            Image(systemName: icon)
                                .font(.system(size: 20))
                                .frame(width: 36, height: 36)
                                .background(selectedIcon == icon ? HishabColor.primaryIndigo : HishabColor.surfaceElevated)
                                .foregroundColor(selectedIcon == icon ? .white : HishabColor.textPrimary)
                                .clipShape(Circle())
                                .onTapGesture { selectedIcon = icon }
                        }
                    }

                    HStack(spacing: 12) {
                        ForEach(goalColors, id: \.self) { colorHex in
                            Circle()
                                .fill(Color(hex: colorHex))
                                .frame(width: 28, height: 28)
                                .overlay(Circle().stroke(Color.white, lineWidth: selectedColorHex == colorHex ? 2 : 0))
                                .onTapGesture { selectedColorHex = colorHex }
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
            .navigationTitle(useBangla ? "নতুন সঞ্চয় লক্ষ্য" : "New Savings Goal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveGoal() }
                }
            }
        }
    }

    private func saveGoal() {
        guard let target = Decimal(string: targetAmountText), target > .zero else {
            errorMessage = "Please enter a valid target amount."
            return
        }

        guard !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "Please enter a goal title."
            return
        }

        let initial = Decimal(string: initialAmountText) ?? .zero

        let goal = SavingsGoal(
            title: title,
            targetAmount: target,
            currentAmount: initial,
            targetDate: targetDate,
            iconName: selectedIcon,
            colorHex: selectedColorHex
        )

        modelContext.insert(goal)
        try? modelContext.save()

        #if os(iOS)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        #endif

        dismiss()
    }
}

public struct SavingsGoalsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState

    @Query(sort: \SavingsGoal.createdAt, order: .reverse) private var goals: [SavingsGoal]

    @State private var isAddSheetPresented: Bool = false
    @State private var goalToDeposit: SavingsGoal? = nil
    @State private var depositAmountText: String = ""

    public init() {}

    private var useBangla: Bool {
        appState.currentLanguage == .bn
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: HishabSpacing.lg) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(useBangla ? "মোট সঞ্চয়" : "Total Saved Towards Goals")
                                .font(HishabFont.caption)
                                .foregroundColor(HishabColor.textSecondary)

                            let totalSaved = goals.reduce(Decimal.zero) { $0 + $1.currentAmount }
                            Text(totalSaved.toBDTCurrency(useBanglaDigits: useBangla))
                                .font(HishabFont.title2)
                                .fontWeight(.bold)
                                .foregroundColor(HishabColor.successGreen)
                        }
                        Spacer()
                        Button(action: { isAddSheetPresented = true }) {
                            Label(useBangla ? "নতুন লক্ষ্য" : "Add Goal", systemImage: "plus")
                                .font(HishabFont.subheadline)
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                                .padding(.horizontal, HishabSpacing.md)
                                .padding(.vertical, HishabSpacing.sm)
                                .background(HishabColor.primaryIndigo)
                                .clipShape(Capsule())
                        }
                    }
                    .padding()
                    .hishabCard()

                    if goals.isEmpty {
                        VStack(spacing: HishabSpacing.sm) {
                            Image(systemName: "target")
                                .font(.system(size: 36))
                                .foregroundColor(HishabColor.textMuted)
                            Text("No savings goals created yet.")
                                .font(HishabFont.subheadline)
                                .foregroundColor(HishabColor.textSecondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, HishabSpacing.xl)
                    } else {
                        VStack(spacing: HishabSpacing.sm) {
                            ForEach(goals) { goal in
                                goalRow(goal)
                            }
                        }
                    }
                }
                .padding()
            }
            .background(HishabColor.background.ignoresSafeArea())
            .navigationTitle(useBangla ? "সঞ্চয় লক্ষ্যসমূহ" : "Savings Goals")
            .sheet(isPresented: $isAddSheetPresented) {
                AddSavingsGoalView()
            }
            .sheet(item: $goalToDeposit) { goal in
                depositSheet(for: goal)
            }
        }
    }

    private func goalRow(_ goal: SavingsGoal) -> some View {
        VStack(alignment: .leading, spacing: HishabSpacing.sm) {
            HStack {
                Image(systemName: goal.iconName)
                    .foregroundColor(Color(hex: goal.colorHex))
                    .frame(width: 24)

                Text(goal.title)
                    .font(HishabFont.headline)
                    .foregroundColor(HishabColor.textPrimary)

                Spacer()

                Button("+ Deposit") {
                    goalToDeposit = goal
                    depositAmountText = ""
                }
                .font(HishabFont.caption)
                .fontWeight(.bold)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(HishabColor.successGreenSubtle)
                .foregroundColor(HishabColor.successGreen)
                .clipShape(Capsule())
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(HishabColor.surfaceElevated)
                        .frame(height: 8)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(hex: goal.colorHex))
                        .frame(width: geo.size.width * CGFloat(goal.progressRatio), height: 8)
                }
            }
            .frame(height: 8)

            HStack {
                Text("\(goal.currentAmount.toBDTCurrency(useBanglaDigits: useBangla)) of \(goal.targetAmount.toBDTCurrency(useBanglaDigits: useBangla))")
                    .font(HishabFont.caption)
                    .foregroundColor(HishabColor.textSecondary)

                Spacer()

                Text("\(Int(goal.progressRatio * 100))%")
                    .font(HishabFont.caption)
                    .fontWeight(.bold)
                    .foregroundColor(Color(hex: goal.colorHex))
            }
        }
        .padding()
        .hishabCard()
    }

    private func depositSheet(for goal: SavingsGoal) -> some View {
        NavigationStack {
            VStack(spacing: HishabSpacing.lg) {
                Text("Deposit to \(goal.title)")
                    .font(HishabFont.title3)
                    .fontWeight(.bold)

                HStack {
                    Text("৳")
                        .font(HishabFont.title2)
                    TextField("Amount (e.g. 500)", text: $depositAmountText)
                        .keyboardType(.numberPad)
                        .font(HishabFont.monospacedCurrency(size: 26))
                }
                .padding()
                .hishabCard()

                HishabButton("Save Deposit", icon: "checkmark") {
                    if let amt = Decimal(string: depositAmountText), amt > .zero {
                        goal.currentAmount += amt
                        if goal.currentAmount >= goal.targetAmount {
                            goal.isCompleted = true
                        }
                        try? modelContext.save()
                    }
                    goalToDeposit = nil
                }

                Spacer()
            }
            .padding()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { goalToDeposit = nil }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

