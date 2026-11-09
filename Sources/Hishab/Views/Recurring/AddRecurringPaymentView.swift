import SwiftUI
import SwiftData

public struct AddRecurringPaymentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState

    @Query private var categories: [ExpenseCategory]

    @State private var title: String = ""
    @State private var amountText: String = ""
    @State private var selectedCategory: ExpenseCategory?
    @State private var dueDay: Int = 10
    @State private var frequency: RecurrenceFrequency = .monthly
    @State private var isEssential: Bool = true
    @State private var reminderEnabled: Bool = true
    @State private var reminderDaysAhead: Int = 3
    @State private var errorMessage: String? = nil

    public init() {}

    private var useBangla: Bool {
        appState.currentLanguage == .bn
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section(header: Text(useBangla ? "বিলের তথ্য" : "Bill Details")) {
                    TextField(useBangla ? "বিলের নাম (যেমন: মেস বিল, সিট ভাড়া)" : "e.g. Mess Bill, Hostel Seat Rent, WiFi", text: $title)

                    HStack {
                        Text("৳")
                            .font(HishabFont.headline)
                        TextField("Amount (e.g. 2000)", text: $amountText)
                            .keyboardType(.numberPad)
                    }

                    Picker("Category", selection: $selectedCategory) {
                        Text("None").tag(nil as ExpenseCategory?)
                        ForEach(categories) { cat in
                            Text(cat.name).tag(cat as ExpenseCategory?)
                        }
                    }
                }

                Section(header: Text(useBangla ? "সময়সূচি ও পুনরাবৃত্তি" : "Schedule")) {
                    Picker("Frequency", selection: $frequency) {
                        ForEach(RecurrenceFrequency.allCases) { freq in
                            Text(freq.displayName).tag(freq)
                        }
                    }

                    Stepper("Due Day: \(dueDay)th of month", value: $dueDay, in: 1...31)

                    Toggle("Reminder Ahead", isOn: $reminderEnabled)

                    if reminderEnabled {
                        Stepper("Remind \(reminderDaysAhead) days before due date", value: $reminderDaysAhead, in: 1...7)
                    }

                    Toggle("Essential Bill (Impacts Safe-to-Spend)", isOn: $isEssential)
                }

                if let err = errorMessage {
                    Section {
                        Text(err)
                            .font(HishabFont.caption)
                            .foregroundColor(HishabColor.dangerRed)
                    }
                }
            }
            .navigationTitle(useBangla ? "নতুন বিল যুক্ত করুন" : "Add Recurring Bill")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveRecurring() }
                }
            }
            .onAppear {
                if selectedCategory == nil {
                    selectedCategory = categories.first { $0.group == .accommodation }
                }
            }
        }
    }

    private func saveRecurring() {
        guard let amount = Decimal(string: amountText), amount > .zero else {
            errorMessage = "Please enter a valid amount."
            return
        }

        guard !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "Please enter a title."
            return
        }

        let isMess = title.localizedCaseInsensitiveContains("mess") || title.localizedCaseInsensitiveContains("মেস")

        let recurring = RecurringPayment(
            title: title,
            amount: amount,
            frequency: frequency,
            dueDay: dueDay,
            reminderEnabled: reminderEnabled,
            reminderDaysAhead: reminderDaysAhead,
            isEssential: isEssential,
            isMessBill: isMess,
            category: selectedCategory
        )

        modelContext.insert(recurring)
        try? modelContext.save()

        #if os(iOS)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        #endif

        dismiss()
    }
}

