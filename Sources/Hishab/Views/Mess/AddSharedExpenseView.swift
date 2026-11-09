import SwiftUI
import SwiftData

public struct AddSharedExpenseView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState

    @Query private var roommates: [Roommate]
    @Query private var categories: [ExpenseCategory]
    @Query private var accounts: [PaymentAccount]

    @State private var title: String = ""
    @State private var amountText: String = ""
    @State private var selectedPayer: Roommate?
    @State private var selectedCategory: ExpenseCategory?
    @State private var selectedAccount: PaymentAccount?
    @State private var splitType: SplitType = .equal
    @State private var selectedRoommateIds: Set<UUID> = []
    @State private var customShares: [UUID: String] = [:]
    @State private var date: Date = Date()
    @State private var notes: String = ""
    @State private var errorMessage: String? = nil

    public init() {}

    private var useBangla: Bool {
        appState.currentLanguage == .bn
    }

    private var currentUser: Roommate? {
        roommates.first { $0.isCurrentUser }
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section(header: Text(useBangla ? "মেস খরচের বিবরণ" : "Shared Expense Details")) {
                    TextField(useBangla ? "খরচের বিবরণ (যেমন: মেস বাজার, ওয়াইফাই)" : "e.g. Weekly Mess Bazaar, Internet Bill", text: $title)

                    HStack {
                        Text("৳")
                            .font(HishabFont.headline)
                        TextField("Total Amount (e.g. 1200)", text: $amountText)
                            .keyboardType(.numberPad)
                            .font(HishabFont.monospacedCurrency(size: 20))
                    }

                    Picker("Category", selection: $selectedCategory) {
                        ForEach(categories.filter { $0.group == .food || $0.group == .accommodation }) { cat in
                            Text(cat.name).tag(cat as ExpenseCategory?)
                        }
                    }

                    Picker(useBangla ? "টাকা প্রদান করেছেন" : "Paid By", selection: $selectedPayer) {
                        ForEach(roommates) { rm in
                            Text(rm.isCurrentUser ? "\(rm.name) (You)" : rm.name)
                                .tag(rm as Roommate?)
                        }
                    }

                    if selectedPayer?.isCurrentUser == true {
                        Picker(useBangla ? "যে অ্যাকাউন্ট থেকে দেওয়া হয়েছে" : "Paid From Account", selection: $selectedAccount) {
                            ForEach(accounts.filter { !$0.isArchived }) { acc in
                                Text("\(acc.name) (\(acc.currentBalance.toBDTCurrency()))").tag(acc as PaymentAccount?)
                            }
                        }
                    }
                }

                Section(header: Text(useBangla ? "ভাগাভাগির পদ্ধতি" : "Split Method")) {
                    Picker("Split Type", selection: $splitType) {
                        ForEach(SplitType.allCases) { type in
                            Text(type.displayName).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section(header: Text(useBangla ? "অংশগ্রহণকারী রুমমেটগণ" : "Participants")) {
                    ForEach(roommates) { rm in
                        HStack {
                            Image(systemName: selectedRoommateIds.contains(rm.id) ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(selectedRoommateIds.contains(rm.id) ? HishabColor.primaryIndigo : HishabColor.textSecondary)

                            Text(rm.isCurrentUser ? "\(rm.name) (You)" : rm.name)
                                .font(HishabFont.body)

                            Spacer()

                            if splitType == .equal {
                                if let total = Decimal(string: amountText), !selectedRoommateIds.isEmpty, selectedRoommateIds.contains(rm.id) {
                                    let perPerson = total.safeDivided(by: Decimal(selectedRoommateIds.count))
                                    Text(perPerson.toBDTCurrency(useBanglaDigits: useBangla))
                                        .font(HishabFont.monospacedCurrency(size: 13))
                                        .foregroundColor(HishabColor.textSecondary)
                                }
                            } else {
                                HStack(spacing: 2) {
                                    Text("৳")
                                        .font(HishabFont.caption)
                                    TextField("0", text: Binding(
                                        get: { customShares[rm.id] ?? "" },
                                        set: { customShares[rm.id] = $0 }
                                    ))
                                    .keyboardType(.numberPad)
                                    .multilineTextAlignment(.trailing)
                                    .frame(width: 70)
                                }
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if selectedRoommateIds.contains(rm.id) {
                                selectedRoommateIds.remove(rm.id)
                            } else {
                                selectedRoommateIds.insert(rm.id)
                            }
                        }
                    }
                }

                Section(header: Text(useBangla ? "তারিখ ও নোট" : "Date & Notes")) {
                    DatePicker("Date", selection: $date, displayedComponents: [.date])
                    TextField("Notes (Optional)", text: $notes)
                }

                if let err = errorMessage {
                    Section {
                        Text(err)
                            .font(HishabFont.caption)
                            .foregroundColor(HishabColor.dangerRed)
                    }
                }
            }
            .navigationTitle(useBangla ? "মেস খরচ যুক্ত করুন" : "Split Mess Expense")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveSharedExpense() }
                }
            }
            .onAppear {
                selectedPayer = currentUser ?? roommates.first
                selectedAccount = accounts.first { $0.typeRaw == PaymentAccountType.cash.rawValue } ?? accounts.first
                selectedCategory = categories.first { $0.name.contains("Groceries") || $0.name.contains("Mess") }
                selectedRoommateIds = Set(roommates.map { $0.id })
            }
        }
    }

    private func saveSharedExpense() {
        guard let total = Decimal(string: amountText), total > .zero else {
            errorMessage = "Please enter a valid total amount."
            return
        }

        guard !selectedRoommateIds.isEmpty else {
            errorMessage = "Please select at least one participant."
            return
        }

        let payer = selectedPayer ?? currentUser

        // Compute shares
        let sharesMap: [UUID: Decimal]
        let userPersonalShare: Decimal

        if splitType == .equal {
            let res = MessSplitEngine.calculateEqualSplit(
                totalAmount: total,
                participantIds: Array(selectedRoommateIds),
                currentUserId: currentUser?.id
            )
            sharesMap = res.roommateShares
            userPersonalShare = res.userShare
        } else {
            var map: [UUID: Decimal] = [:]
            for id in selectedRoommateIds {
                map[id] = Decimal(string: customShares[id] ?? "0") ?? .zero
            }
            sharesMap = map
            userPersonalShare = currentUser != nil ? (map[currentUser!.id] ?? .zero) : .zero
        }

        let isUserPayer = payer?.isCurrentUser == true

        // 1. Deduct full payment from user account ONLY if user paid
        if isUserPayer {
            selectedAccount?.currentBalance -= total
        }

        // 2. Insert SharedExpense
        let finalTitle = title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "Mess Expense"
            : title

        let sharedExpense = SharedExpense(
            title: finalTitle,
            totalAmount: total,
            date: date,
            payer: payer,
            category: selectedCategory,
            splitType: splitType,
            notes: notes.isEmpty ? nil : notes
        )
        modelContext.insert(sharedExpense)

        // 3. Insert participants
        for rm in roommates where selectedRoommateIds.contains(rm.id) {
            let share = sharesMap[rm.id] ?? .zero
            let isPayerHimself = rm.id == payer?.id
            let participant = SharedExpenseParticipant(
                shareAmount: share,
                paidShareAmount: isPayerHimself ? share : .zero,
                isSettled: isPayerHimself,
                settledDate: isPayerHimself ? date : nil,
                sharedExpense: sharedExpense,
                roommate: rm
            )
            modelContext.insert(participant)
        }

        // 4. IMPORTANT FINANCIAL RULE: Prevent double counting
        // In user's personal spending analytics, ONLY the user's personal share is logged!
        if userPersonalShare > .zero {
            let personalTxn = Transaction(
                title: "\(finalTitle) (My Share)",
                amount: userPersonalShare,
                type: .expense,
                date: date,
                category: selectedCategory,
                paymentAccount: isUserPayer ? selectedAccount : nil,
                note: "Shared mess expense. Total ৳\(total)",
                isShared: true,
                sharedExpense: sharedExpense
            )
            modelContext.insert(personalTxn)
            sharedExpense.personalTransaction = personalTxn
        }

        try? modelContext.save()

        #if os(iOS)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        #endif

        dismiss()
    }
}

