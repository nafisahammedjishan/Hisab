import SwiftUI
import SwiftData

public struct ProfileView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState
    @Environment(NavigationRouter.self) private var router

    @Query private var profiles: [UserProfile]
    @Query private var accounts: [PaymentAccount]
    @Query private var roommates: [Roommate]

    @State private var isEditingAllowance: Bool = false
    @State private var allowanceText: String = ""
    @State private var isFaceIDEnabled: Bool = false
    @State private var isDailyReminderEnabled: Bool = true
    @State private var showResetAlert: Bool = false

    public init() {}

    private var profile: UserProfile {
        profiles.first ?? UserProfile()
    }

    private var useBangla: Bool {
        appState.currentLanguage == .bn
    }

    public var body: some View {
        NavigationStack {
            List {
                // Student Profile Header Section
                Section {
                    HStack(spacing: HishabSpacing.md) {
                        Circle()
                            .fill(HishabColor.primaryIndigo)
                            .frame(width: 54, height: 54)
                            .overlay(
                                Text(profile.name.prefix(1))
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundColor(.white)
                            )

                        VStack(alignment: .leading, spacing: 2) {
                            Text(profile.name)
                                .font(HishabFont.title3)
                                .fontWeight(.bold)
                                .foregroundColor(HishabColor.textPrimary)

                            if let uni = profile.university {
                                Text(uni)
                                    .font(HishabFont.subheadline)
                                    .foregroundColor(HishabColor.textSecondary)
                            }

                            Text(profile.accommodationType.displayName)
                                .font(HishabFont.caption)
                                .foregroundColor(HishabColor.softBlue)
                        }
                    }
                    .padding(.vertical, 4)
                }

                // Financial Configuration
                Section(header: Text(useBangla ? "আর্থিক সেটিংস" : "Financial Setup")) {
                    HStack {
                        Text(useBangla ? "মাসিক হাতখরচ" : "Monthly Allowance Target")
                        Spacer()
                        Text(profile.monthlyAllowance.toBDTCurrency(useBanglaDigits: useBangla))
                            .font(HishabFont.monospacedCurrency(size: 15, weight: .bold))
                            .foregroundColor(HishabColor.primaryIndigo)
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        allowanceText = "\(profile.monthlyAllowance)"
                        isEditingAllowance = true
                    }

                    HStack {
                        Text(useBangla ? "জরুরি রিজার্ভ ফান্ড" : "Emergency Reserve")
                        Spacer()
                        Text(profile.emergencyReserve.toBDTCurrency(useBanglaDigits: useBangla))
                            .font(HishabFont.monospacedCurrency(size: 15))
                            .foregroundColor(HishabColor.warningOrange)
                    }

                    HStack {
                        Text(useBangla ? "বাজেট সাইকেল শুরু" : "Cycle Start Day")
                        Spacer()
                        Text("\(profile.budgetCycleStartDay)th of Month")
                            .foregroundColor(HishabColor.textSecondary)
                    }

                    Toggle(useBangla ? "সারভাইভাল মোড" : "Financial Survival Mode", isOn: Binding(
                        get: { profile.isLowBudgetModeEnabled },
                        set: { val in
                            profile.isLowBudgetModeEnabled = val
                            try? modelContext.save()
                        }
                    ))
                }

                // Language & Display
                Section(header: Text(useBangla ? "ভাষা ও নিরাপত্তা" : "Preferences & Security")) {
                    HStack {
                        Text(useBangla ? "ভাষা" : "Language")
                        Spacer()
                        Picker("Language", selection: Binding(
                            get: { appState.currentLanguage },
                            set: { newLang in
                                appState.currentLanguage = newLang
                                profile.preferredLanguage = newLang
                                try? modelContext.save()
                            }
                        )) {
                            ForEach(AppLanguage.allCases) { lang in
                                Text(lang.displayName).tag(lang)
                            }
                        }
                        .pickerStyle(.menu)
                    }

                    Toggle(useBangla ? "ফেস আইডি দিয়ে লক করুন" : "Face ID Biometric Lock", isOn: Binding(
                        get: { profile.biometricsEnabled },
                        set: { enabled in
                            profile.biometricsEnabled = enabled
                            appState.isBiometricsEnabled = enabled
                            try? modelContext.save()
                        }
                    ))

                    Toggle(useBangla ? "প্রতিদিন রাত ৯টায় খরচ লেখার রিমাইন্ডার" : "Daily 9:00 PM Logging Reminder", isOn: $isDailyReminderEnabled)
                        .onChange(of: isDailyReminderEnabled) { _, enabled in
                            if enabled {
                                Task {
                                    await NotificationScheduler.requestAuthorization()
                                    await NotificationScheduler.scheduleDailyEveningReminder(useBangla: useBangla)
                                }
                            }
                        }
                }

                // Module Links
                Section(header: Text(useBangla ? "ম্যানেজমেন্ট শর্টকাট" : "Modules")) {
                    Button(action: { router.presentLoanManager() }) {
                        Label(useBangla ? "ঋণ ও দেনা-পাওনা" : "Loans & Debts (দেনা-পাওনা)", systemImage: "hands.sparkles.fill")
                    }

                    Button(action: { router.presentMessManager() }) {
                        Label(useBangla ? "মেস ও রুমমেট হিসাব" : "Hostel & Mess Manager", systemImage: "person.3.fill")
                    }

                    Button(action: { router.presentWalletsManager() }) {
                        Label(useBangla ? "ওয়ালেট ও ব্যাংক অ্যাকাউন্ট" : "Payment Accounts & Wallets", systemImage: "wallet.pass.fill")
                    }

                    NavigationLink(destination: CategoryManagementView()) {
                        Label(useBangla ? "খরচের ক্যাটাগরি" : "Expense Categories", systemImage: "square.grid.2x2.fill")
                    }
                }

                // Reset / Onboarding
                Section {
                    Button(role: .destructive, action: { showResetAlert = true }) {
                        Label(useBangla ? "অনবোর্ডিং আবার চালান" : "Reset & Restart Onboarding", systemImage: "arrow.counterclockwise")
                    }
                }

                // App Info
                Section {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.0 (Native Swift 6)")
                            .foregroundColor(HishabColor.textMuted)
                    }
                    HStack {
                        Text("Storage")
                        Spacer()
                        Text("Local SwiftData (Private & Offline)")
                            .foregroundColor(HishabColor.textMuted)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(useBangla ? "প্রোফাইল ও সেটিংস" : "Profile & Settings")
            .alert("Edit Monthly Allowance", isPresented: $isEditingAllowance) {
                TextField("8000", text: $allowanceText)
                    .keyboardType(.numberPad)
                Button("Save") {
                    if let amt = Decimal(string: allowanceText), amt > .zero {
                        profile.monthlyAllowance = amt
                        try? modelContext.save()
                    }
                }
                Button("Cancel", role: .cancel) {}
            }
            .alert("Reset Onboarding?", isPresented: $showResetAlert) {
                Button("Reset", role: .destructive) {
                    profile.hasCompletedOnboarding = false
                    appState.hasCompletedOnboarding = false
                    try? modelContext.save()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will take you back through the welcome setup flow.")
            }
        }
    }
}

