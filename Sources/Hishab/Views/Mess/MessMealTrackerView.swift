import SwiftUI
import SwiftData

public struct MessMealTrackerView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState

    @Query private var roommates: [Roommate]
    @Query private var mealRecords: [MessMealRecord]
    @Query(sort: \SharedExpense.date, order: .reverse) private var sharedExpenses: [SharedExpense]

    @State private var selectedDate: Date = Date()
    @State private var breakfastCounts: [UUID: Double] = [:]
    @State private var lunchCounts: [UUID: Double] = [:]
    @State private var dinnerCounts: [UUID: Double] = [:]
    @State private var copiedToClipboard: Bool = false

    public init() {}

    private var useBangla: Bool {
        appState.currentLanguage == .bn
    }

    private var bazaarExpenses: [SharedExpense] {
        sharedExpenses.filter {
            let n = $0.category?.name ?? ""
            return n.contains("Groceries") || n.contains("Bazaar") || n.contains("সদাই") || n.contains("Food")
        }
    }

    private var utilityExpenses: [SharedExpense] {
        sharedExpenses.filter {
            let n = $0.category?.name ?? ""
            return n.contains("Electricity") || n.contains("Gas") || n.contains("Water") || n.contains("Internet") || n.contains("Wi-Fi")
        }
    }

    private var mealSummary: MessMealSummary {
        MessMealEngine.calculateMealSummary(
            bazaarExpenses: bazaarExpenses,
            utilityExpenses: utilityExpenses,
            mealRecords: mealRecords,
            roommates: roommates
        )
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: HishabSpacing.lg) {
                    // Meal Rate Hero Card
                    mealRateHeroCard

                    // Messenger / WhatsApp Shareable Card
                    shareSheetCard

                    // Daily Meal Entry
                    dailyMealLogSection

                    // Monthly Roommate Meals Table
                    roommateSummaryTable

                    Spacer(minLength: 40)
                }
                .padding()
            }
            .background(HishabColor.background.ignoresSafeArea())
            .navigationTitle(useBangla ? "মেস মিল ও মিল রেট" : "Mess Meals & Rate")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(useBangla ? "বন্ধ করুন" : "Close") { dismiss() }
                }
            }
            .onAppear {
                loadTodayRecords()
            }
        }
    }

    // MARK: - Subviews

    private var mealRateHeroCard: some View {
        VStack(alignment: .leading, spacing: HishabSpacing.md) {
            HStack {
                Text(useBangla ? "চলতি মিল রেট (টাকা/মিল)" : "Current Mess Meal Rate")
                    .font(HishabFont.caption)
                    .foregroundColor(HishabColor.textSecondary)
                Spacer()
                StatusBadge("LIVE RATE", style: .safe)
            }

            HStack(alignment: .firstTextBaseline) {
                Text(mealSummary.mealRate.toBDTCurrency(includeDecimals: true, useBanglaDigits: useBangla))
                    .font(HishabFont.heroAmount)
                    .foregroundColor(HishabColor.textPrimary)
                Text(useBangla ? " / মিল" : " / meal")
                    .font(HishabFont.subheadline)
                    .foregroundColor(HishabColor.textMuted)
            }

            Divider()
                .background(HishabColor.border)

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(useBangla ? "মোট মিল বাজার" : "Total Food Bazaar")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textMuted)
                    Text(mealSummary.totalBazaarCost.toBDTCurrency(useBanglaDigits: useBangla))
                        .font(HishabFont.headline)
                        .foregroundColor(HishabColor.textPrimary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(useBangla ? "মোট খাওয়া মিল" : "Total Meals Eaten")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textMuted)
                    Text("\(String(format: "%.1f", mealSummary.totalMeals)) Meals")
                        .font(HishabFont.headline)
                        .foregroundColor(HishabColor.primaryIndigo)
                }
            }
        }
        .padding()
        .hishabCard()
    }

    private var shareSheetCard: some View {
        VStack(alignment: .leading, spacing: HishabSpacing.sm) {
            HStack {
                Image(systemName: "bubble.left.and.bubble.right.fill")
                    .foregroundColor(HishabColor.softBlue)
                Text(useBangla ? "মেসেঞ্জার ও হোয়াটসঅ্যাপে শেয়ার" : "Share with Roommates")
                    .font(HishabFont.headline)
                    .foregroundColor(HishabColor.textPrimary)
                Spacer()
            }

            Text(useBangla
                 ? "মেসের ফেসবুক মেসেঞ্জার বা হোয়াটসঅ্যাপ গ্রুপে পোস্ট করার জন্য হিসাবের কপি তৈরি করুন।"
                 : "Copy the complete meal rate breakdown and individual bills to paste directly into your mess group chat.")
                .font(HishabFont.footnote)
                .foregroundColor(HishabColor.textSecondary)

            Button(action: copyShareText) {
                HStack {
                    Image(systemName: copiedToClipboard ? "checkmark" : "doc.on.doc.fill")
                    Text(copiedToClipboard
                         ? (useBangla ? "কপি করা হয়েছে!" : "Copied to Clipboard!")
                         : (useBangla ? "মেস হিসাব কপি করুন" : "Copy Messenger Sheet"))
                }
                .font(HishabFont.subheadline)
                .fontWeight(.bold)
                .frame(maxWidth: .infinity)
                .padding(.vertical, HishabSpacing.md)
                .background(copiedToClipboard ? HishabColor.successGreen : HishabColor.softBlue)
                .foregroundColor(.white)
                .clipShape(RoundedRectangle(cornerRadius: HishabRadius.md))
            }
            .buttonStyle(.plain)
        }
        .padding()
        .hishabCard()
    }

    private var dailyMealLogSection: some View {
        VStack(alignment: .leading, spacing: HishabSpacing.sm) {
            HStack {
                Text(useBangla ? "আজকের মিল এন্ট্রি" : "Log Today's Meals")
                    .font(HishabFont.headline)
                    .foregroundColor(HishabColor.textPrimary)
                Spacer()
                DatePicker("", selection: $selectedDate, displayedComponents: [.date])
                    .labelsHidden()
            }

            ForEach(roommates) { rm in
                HStack {
                    Circle()
                        .fill(Color(hex: rm.avatarColorHex))
                        .frame(width: 32, height: 32)
                        .overlay(
                            Text(rm.name.prefix(1))
                                .font(HishabFont.caption)
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                        )

                    Text(rm.isCurrentUser ? "\(rm.name) (You)" : rm.name)
                        .font(HishabFont.subheadline)
                        .fontWeight(.semibold)

                    Spacer()

                    // Breakfast chip
                    mealChip(title: "B", value: breakfastCounts[rm.id] ?? 0.5) {
                        toggleMeal(for: rm.id, type: .breakfast)
                    }

                    // Lunch chip
                    mealChip(title: "L", value: lunchCounts[rm.id] ?? 1.0) {
                        toggleMeal(for: rm.id, type: .lunch)
                    }

                    // Dinner chip
                    mealChip(title: "D", value: dinnerCounts[rm.id] ?? 1.0) {
                        toggleMeal(for: rm.id, type: .dinner)
                    }
                }
                .padding(HishabSpacing.sm)
                .hishabCard()
            }

            Button(action: saveTodayRecords) {
                Text(useBangla ? "আজকের মিল সংরক্ষণ করুন" : "Save Today's Meals")
                    .font(HishabFont.subheadline)
                    .fontWeight(.bold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, HishabSpacing.sm)
                    .background(HishabColor.primaryIndigo)
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: HishabRadius.sm))
            }
        }
    }

    private var roommateSummaryTable: some View {
        VStack(alignment: .leading, spacing: HishabSpacing.sm) {
            Text(useBangla ? "রুমমেটদের চলতি মাসের মিল খরচ" : "Roommate Monthly Food Bill")
                .font(HishabFont.headline)
                .foregroundColor(HishabColor.textPrimary)

            ForEach(mealSummary.individualBills) { bill in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(bill.roommateName)
                            .font(HishabFont.headline)
                            .foregroundColor(HishabColor.textPrimary)
                        Text("\(String(format: "%.1f", bill.mealCount)) meals × \(mealSummary.mealRate.toBDTCurrency(includeDecimals: true, useBanglaDigits: useBangla))")
                            .font(HishabFont.caption)
                            .foregroundColor(HishabColor.textSecondary)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text(bill.totalPayable.toBDTCurrency(useBanglaDigits: useBangla))
                            .font(HishabFont.monospacedCurrency(size: 15, weight: .bold))
                            .foregroundColor(HishabColor.textPrimary)
                        Text("+ \(bill.utilityShare.toBDTCurrency()) utility")
                            .font(HishabFont.caption)
                            .foregroundColor(HishabColor.textMuted)
                    }
                }
                .padding()
                .hishabCard()
            }
        }
    }

    // MARK: - Helpers

    private enum MealSlot { case breakfast, lunch, dinner }

    private func mealChip(title: String, value: Double, onTap: @escaping () -> Void) -> some View {
        Button(action: onTap) {
            HStack(spacing: 2) {
                Text(title)
                    .font(.system(size: 10, weight: .bold))
                Text(value > 0 ? (value == 0.5 ? "½" : "1") : "0")
                    .font(.system(size: 11, weight: .bold))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(value > 0 ? HishabColor.primaryIndigo : HishabColor.surfaceElevated)
            .foregroundColor(value > 0 ? .white : HishabColor.textMuted)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func toggleMeal(for id: UUID, type: MealSlot) {
        switch type {
        case .breakfast:
            let cur = breakfastCounts[id] ?? 0.5
            breakfastCounts[id] = cur == 0 ? 0.5 : (cur == 0.5 ? 1.0 : 0)
        case .lunch:
            let cur = lunchCounts[id] ?? 1.0
            lunchCounts[id] = cur == 0 ? 1.0 : 0
        case .dinner:
            let cur = dinnerCounts[id] ?? 1.0
            dinnerCounts[id] = cur == 0 ? 1.0 : 0
        }
    }

    private func loadTodayRecords() {
        for rm in roommates {
            breakfastCounts[rm.id] = 0.5
            lunchCounts[rm.id] = 1.0
            dinnerCounts[rm.id] = 1.0
        }
    }

    private func saveTodayRecords() {
        for rm in roommates {
            let b = breakfastCounts[rm.id] ?? 0.5
            let l = lunchCounts[rm.id] ?? 1.0
            let d = dinnerCounts[rm.id] ?? 1.0

            let record = MessMealRecord(
                date: selectedDate,
                breakfastCount: b,
                lunchCount: l,
                dinnerCount: d,
                roommate: rm
            )
            modelContext.insert(record)
        }
        try? modelContext.save()
        #if os(iOS)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        #endif
    }

    private func copyShareText() {
        let text = MessMealEngine.generateMessengerShareText(
            messName: "Green View Mess",
            summary: mealSummary,
            useBangla: useBangla
        )
        #if os(iOS)
        UIPasteboard.general.string = text
        #endif
        copiedToClipboard = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            copiedToClipboard = false
        }
    }
}

