import SwiftUI
import SwiftData

public struct OnboardingView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState
    @Query private var existingProfiles: [UserProfile]
    @Query private var existingAccounts: [PaymentAccount]

    @State private var step: Int = 1
    private let totalSteps: Int = 7

    // Form inputs
    @State private var studentName: String = ""
    @State private var university: String = ""
    @State private var selectedLanguage: AppLanguage = .en
    @State private var monthlyAllowance: Decimal = 8000
    @State private var allowanceText: String = "8000"
    @State private var selectedAccommodation: AccommodationType = .mess
    @State private var messOrHostelName: String = ""
    @State private var budgetCycleStartDay: Int = 1
    @State private var nextAllowanceDate: Date = Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date()
    @State private var emergencyReserve: Decimal = 1000

    // Initial Wallets
    @State private var cashBalanceText: String = "1000"
    @State private var bkashBalanceText: String = "1500"
    @State private var nagadBalanceText: String = "500"
    @State private var bankBalanceText: String = "2000"

    // Roommate Setup
    @State private var roommateNamesText: String = ""

    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            // Header Progress
            HStack {
                if step > 1 {
                    Button(action: {
                        withAnimation { step -= 1 }
                    }) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(HishabColor.primaryIndigo)
                    }
                } else {
                    Spacer().frame(width: 24)
                }

                Spacer()

                // Progress indicators
                HStack(spacing: 4) {
                    ForEach(1...totalSteps, id: \.self) { i in
                        Capsule()
                            .fill(i <= step ? HishabColor.primaryIndigo : HishabColor.border)
                            .frame(width: i == step ? 20 : 6, height: 6)
                            .animation(.spring(response: 0.3), value: step)
                    }
                }

                Spacer()

                if step > 1 && step < totalSteps {
                    Button("Skip") {
                        withAnimation { step += 1 }
                    }
                    .font(HishabFont.footnote)
                    .foregroundColor(HishabColor.textSecondary)
                } else {
                    Spacer().frame(width: 32)
                }
            }
            .padding(.horizontal, HishabSpacing.lg)
            .padding(.top, HishabSpacing.md)
            .padding(.bottom, HishabSpacing.sm)

            // Step Content
            ScrollView {
                VStack(spacing: HishabSpacing.xl) {
                    switch step {
                    case 1:
                        welcomeStep
                    case 2:
                        languageAndProfileStep
                    case 3:
                        allowanceStep
                    case 4:
                        accommodationStep
                    case 5:
                        cycleAndNextAllowanceStep
                    case 6:
                        initialWalletsStep
                    case 7:
                        roommatesStep
                    default:
                        EmptyView()
                    }
                }
                .padding(.horizontal, HishabSpacing.xl)
                .padding(.vertical, HishabSpacing.md)
            }

            // Bottom Navigation CTA
            VStack {
                HishabButton(step == totalSteps ? "Get Started" : "Continue", icon: step == totalSteps ? "checkmark" : "arrow.right") {
                    handleNextStep()
                }
            }
            .padding(.horizontal, HishabSpacing.xl)
            .padding(.vertical, HishabSpacing.md)
            .background(HishabColor.surface)
            .overlay(
                Rectangle()
                    .frame(height: 1)
                    .foregroundColor(HishabColor.border),
                alignment: .top
            )
        }
        .background(HishabColor.background.ignoresSafeArea())
    }

    // MARK: - Step 1: Welcome
    private var welcomeStep: some View {
        VStack(spacing: HishabSpacing.xl) {
            Spacer().frame(height: 20)

            ZStack {
                Circle()
                    .fill(HishabColor.primaryIndigo.opacity(0.1))
                    .frame(width: 110, height: 110)
                Image(systemName: "banknote.fill")
                    .font(.system(size: 50))
                    .foregroundColor(HishabColor.primaryIndigo)
            }

            VStack(spacing: HishabSpacing.xs) {
                Text(HishabStringKey.appName.localized(language: selectedLanguage))
                    .font(HishabFont.largeTitle)
                    .foregroundColor(HishabColor.primaryIndigo)
                Text(HishabStringKey.appTagline.localized(language: selectedLanguage))
                    .font(HishabFont.title3)
                    .foregroundColor(HishabColor.textSecondary)
                    .multilineTextAlignment(.center)
            }

            VStack(alignment: .leading, spacing: HishabSpacing.md) {
                featureBullet(
                    icon: "shield.lefthalf.filled",
                    color: HishabColor.successGreen,
                    title: "Daily Safe-to-Spend",
                    subtitle: "Know exactly how much you can spend today without running out of money."
                )
                featureBullet(
                    icon: "person.3.fill",
                    color: HishabColor.softBlue,
                    title: "Mess & Hostel Manager",
                    subtitle: "Track roommate balances, bazaar costs, and utility splits effortlessly."
                )
                featureBullet(
                    icon: "wallet.pass.fill",
                    color: HishabColor.warningOrange,
                    title: "bKash, Nagad & Cash",
                    subtitle: "Multi-account tracking tailored for Bangladeshi university life."
                )
            }
            .padding()
            .hishabCard()
        }
    }

    // MARK: - Step 2: Language & Profile
    private var languageAndProfileStep: some View {
        VStack(alignment: .leading, spacing: HishabSpacing.lg) {
            Text("Language & Profile")
                .font(HishabFont.title2)
                .foregroundColor(HishabColor.textPrimary)
            Text("Select your preferred language and tell us a bit about yourself.")
                .font(HishabFont.subheadline)
                .foregroundColor(HishabColor.textSecondary)

            // Language Selector
            HStack(spacing: HishabSpacing.md) {
                ForEach(AppLanguage.allCases) { lang in
                    Button(action: {
                        selectedLanguage = lang
                        appState.currentLanguage = lang
                    }) {
                        HStack {
                            Image(systemName: lang == selectedLanguage ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(lang == selectedLanguage ? HishabColor.primaryIndigo : HishabColor.textSecondary)
                            Text(lang.displayName)
                                .font(HishabFont.headline)
                                .foregroundColor(HishabColor.textPrimary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .hishabCard(
                            borderColor: lang == selectedLanguage ? HishabColor.primaryIndigo : HishabColor.border,
                            showShadow: lang == selectedLanguage
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            // Student Name Input
            VStack(alignment: .leading, spacing: HishabSpacing.xs) {
                Text("Your Name")
                    .font(HishabFont.footnote)
                    .foregroundColor(HishabColor.textSecondary)
                TextField("e.g. Nafis / তানভীর", text: $studentName)
                    .padding()
                    .background(HishabColor.surface)
                    .clipShape(RoundedRectangle(cornerRadius: HishabRadius.md))
                    .overlay(RoundedRectangle(cornerRadius: HishabRadius.md).stroke(HishabColor.border, lineWidth: 1))
            }

            // University Name Input
            VStack(alignment: .leading, spacing: HishabSpacing.xs) {
                Text("University / College")
                    .font(HishabFont.footnote)
                    .foregroundColor(HishabColor.textSecondary)
                TextField("e.g. University of Dhaka, BUET, NSU", text: $university)
                    .padding()
                    .background(HishabColor.surface)
                    .clipShape(RoundedRectangle(cornerRadius: HishabRadius.md))
                    .overlay(RoundedRectangle(cornerRadius: HishabRadius.md).stroke(HishabColor.border, lineWidth: 1))
            }
        }
    }

    // MARK: - Step 3: Allowance
    private var allowanceStep: some View {
        VStack(alignment: .leading, spacing: HishabSpacing.lg) {
            Text("Monthly Allowance")
                .font(HishabFont.title2)
                .foregroundColor(HishabColor.textPrimary)
            Text("How much money do you typically receive from home or earn each month?")
                .font(HishabFont.subheadline)
                .foregroundColor(HishabColor.textSecondary)

            // Big Currency Display
            HStack {
                Text("৳")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundColor(HishabColor.primaryIndigo)
                TextField("8000", text: $allowanceText)
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                    .keyboardType(.numberPad)
                    .onChange(of: allowanceText) { _, newVal in
                        if let dec = Decimal(string: newVal) {
                            monthlyAllowance = dec
                        }
                    }
            }
            .padding()
            .hishabCard()

            // Quick Selection Chips
            Text("Popular Options:")
                .font(HishabFont.footnote)
                .foregroundColor(HishabColor.textSecondary)

            HStack(spacing: HishabSpacing.sm) {
                ForEach([5000, 8000, 10000, 12000, 15000], id: \.self) { amt in
                    Button("৳\(amt)") {
                        monthlyAllowance = Decimal(amt)
                        allowanceText = "\(amt)"
                    }
                    .font(HishabFont.subheadline)
                    .padding(.horizontal, HishabSpacing.md)
                    .padding(.vertical, HishabSpacing.sm)
                    .background(monthlyAllowance == Decimal(amt) ? HishabColor.primaryIndigo : HishabColor.surface)
                    .foregroundColor(monthlyAllowance == Decimal(amt) ? .white : HishabColor.textPrimary)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(HishabColor.border, lineWidth: 1))
                }
            }

            // Emergency Reserve
            VStack(alignment: .leading, spacing: HishabSpacing.xs) {
                Text("Emergency Reserve Target (Saved Aside)")
                    .font(HishabFont.footnote)
                    .foregroundColor(HishabColor.textSecondary)
                HStack {
                    Text("৳")
                        .font(HishabFont.headline)
                        .foregroundColor(HishabColor.warningOrange)
                    Text("1,000")
                        .font(HishabFont.headline)
                    Spacer()
                    Text("Safe cushion")
                        .font(HishabFont.caption)
                        .foregroundColor(HishabColor.textMuted)
                }
                .padding()
                .hishabCard()
            }
        }
    }

    // MARK: - Step 4: Accommodation
    private var accommodationStep: some View {
        VStack(alignment: .leading, spacing: HishabSpacing.lg) {
            Text("Accommodation")
                .font(HishabFont.title2)
                .foregroundColor(HishabColor.textPrimary)
            Text("Where do you stay during your university semesters?")
                .font(HishabFont.subheadline)
                .foregroundColor(HishabColor.textSecondary)

            VStack(spacing: HishabSpacing.sm) {
                ForEach(AccommodationType.allCases) { acc in
                    Button(action: {
                        selectedAccommodation = acc
                    }) {
                        HStack(spacing: HishabSpacing.md) {
                            Image(systemName: acc.iconName)
                                .font(.system(size: 20))
                                .foregroundColor(selectedAccommodation == acc ? .white : HishabColor.primaryIndigo)
                                .frame(width: 36, height: 36)
                                .background(selectedAccommodation == acc ? HishabColor.primaryIndigo : HishabColor.surfaceElevated)
                                .clipShape(Circle())

                            VStack(alignment: .leading, spacing: 2) {
                                Text(acc.displayName)
                                    .font(HishabFont.headline)
                                    .foregroundColor(HishabColor.textPrimary)
                                Text(acc.banglaName)
                                    .font(HishabFont.caption)
                                    .foregroundColor(HishabColor.textSecondary)
                            }

                            Spacer()

                            if selectedAccommodation == acc {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(HishabColor.primaryIndigo)
                            }
                        }
                        .padding()
                        .hishabCard(
                            borderColor: selectedAccommodation == acc ? HishabColor.primaryIndigo : HishabColor.border,
                            showShadow: selectedAccommodation == acc
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            if selectedAccommodation == .mess || selectedAccommodation == .privateHostel || selectedAccommodation == .universityHall {
                VStack(alignment: .leading, spacing: HishabSpacing.xs) {
                    Text("Hall / Mess / Hostel Name (Optional)")
                        .font(HishabFont.footnote)
                        .foregroundColor(HishabColor.textSecondary)
                    TextField("e.g. Shahidullah Hall, Green View Mess", text: $messOrHostelName)
                        .padding()
                        .background(HishabColor.surface)
                        .clipShape(RoundedRectangle(cornerRadius: HishabRadius.md))
                        .overlay(RoundedRectangle(cornerRadius: HishabRadius.md).stroke(HishabColor.border, lineWidth: 1))
                }
            }
        }
    }

    // MARK: - Step 5: Budget Cycle
    private var cycleAndNextAllowanceStep: some View {
        VStack(alignment: .leading, spacing: HishabSpacing.lg) {
            Text("Budget Cycle & Allowance Date")
                .font(HishabFont.title2)
                .foregroundColor(HishabColor.textPrimary)
            Text("Bangladeshi families often send allowances on specific dates. Configure when your month resets.")
                .font(HishabFont.subheadline)
                .foregroundColor(HishabColor.textSecondary)

            VStack(alignment: .leading, spacing: HishabSpacing.xs) {
                Text("Monthly Budget Cycle Starts On")
                    .font(HishabFont.footnote)
                    .foregroundColor(HishabColor.textSecondary)

                Picker("Cycle Start Day", selection: $budgetCycleStartDay) {
                    Text("1st of Month").tag(1)
                    Text("5th of Month").tag(5)
                    Text("10th of Month").tag(10)
                    Text("15th of Month").tag(15)
                }
                .pickerStyle(.segmented)
            }
            .padding()
            .hishabCard()

            VStack(alignment: .leading, spacing: HishabSpacing.xs) {
                Text("Expected Next Allowance Date")
                    .font(HishabFont.footnote)
                    .foregroundColor(HishabColor.textSecondary)

                DatePicker(
                    "Allowance Arrival",
                    selection: $nextAllowanceDate,
                    in: Date()...,
                    displayedComponents: [.date]
                )
                .datePickerStyle(.graphical)
            }
            .padding()
            .hishabCard()
        }
    }

    // MARK: - Step 6: Initial Wallets
    private var initialWalletsStep: some View {
        VStack(alignment: .leading, spacing: HishabSpacing.lg) {
            Text("Current Wallet Balances")
                .font(HishabFont.title2)
                .foregroundColor(HishabColor.textPrimary)
            Text("Enter what you currently have across your accounts to immediately calculate your Daily Safe-to-Spend limit.")
                .font(HishabFont.subheadline)
                .foregroundColor(HishabColor.textSecondary)

            walletInputRow(title: "Cash in Wallet", icon: "banknote.fill", color: "#10B981", text: $cashBalanceText)
            walletInputRow(title: "bKash (বিকাশ)", icon: "iphone.gen2.circle.fill", color: "#E2136E", text: $bkashBalanceText)
            walletInputRow(title: "Nagad (নগদ)", icon: "iphone.gen1.circle.fill", color: "#F7941D", text: $nagadBalanceText)
            walletInputRow(title: "Bank Account", icon: "building.columns.fill", color: "#2563EB", text: $bankBalanceText)
        }
    }

    // MARK: - Step 7: Roommates
    private var roommatesStep: some View {
        VStack(alignment: .leading, spacing: HishabSpacing.lg) {
            Text("Mess & Roommates (Optional)")
                .font(HishabFont.title2)
                .foregroundColor(HishabColor.textPrimary)
            Text("If you live with roommates, add their names separated by commas so you can split groceries and mess bills right away.")
                .font(HishabFont.subheadline)
                .foregroundColor(HishabColor.textSecondary)

            VStack(alignment: .leading, spacing: HishabSpacing.xs) {
                Text("Roommates (comma-separated)")
                    .font(HishabFont.footnote)
                    .foregroundColor(HishabColor.textSecondary)
                TextField("e.g. Tanvir, Sakib, Rahim", text: $roommateNamesText)
                    .padding()
                    .background(HishabColor.surface)
                    .clipShape(RoundedRectangle(cornerRadius: HishabRadius.md))
                    .overlay(RoundedRectangle(cornerRadius: HishabRadius.md).stroke(HishabColor.border, lineWidth: 1))
            }

            VStack(alignment: .leading, spacing: HishabSpacing.sm) {
                HStack {
                    Image(systemName: "info.circle.fill")
                        .foregroundColor(HishabColor.softBlue)
                    Text("You can always add or edit roommates later from the Profile or Mess tab.")
                        .font(HishabFont.footnote)
                        .foregroundColor(HishabColor.textSecondary)
                }
            }
            .padding()
            .hishabCard()
        }
    }

    // MARK: - Helpers & Actions
    private func walletInputRow(title: String, icon: String, color: String, text: Binding<String>) -> some View {
        HStack {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(Color(hex: color))
                .frame(width: 32)

            Text(title)
                .font(HishabFont.headline)
                .foregroundColor(HishabColor.textPrimary)

            Spacer()

            HStack(spacing: 2) {
                Text("৳")
                    .font(HishabFont.headline)
                    .foregroundColor(HishabColor.textSecondary)
                TextField("0", text: text)
                    .font(HishabFont.monospacedCurrency(size: 16))
                    .keyboardType(.numberPad)
                    .frame(width: 80)
                    .multilineTextAlignment(.trailing)
            }
        }
        .padding()
        .hishabCard()
    }

    private func featureBullet(icon: String, color: Color, title: String, subtitle: String) -> some View {
        HStack(alignment: .top, spacing: HishabSpacing.md) {
            Image(systemName: icon)
                .font(.system(size: 22))
                .foregroundColor(color)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(HishabFont.headline)
                    .foregroundColor(HishabColor.textPrimary)
                Text(subtitle)
                    .font(HishabFont.footnote)
                    .foregroundColor(HishabColor.textSecondary)
            }
        }
    }

    private func handleNextStep() {
        #if os(iOS)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        #endif

        if step < totalSteps {
            withAnimation { step += 1 }
        } else {
            completeOnboarding()
        }
    }

    private func completeOnboarding() {
        let name = studentName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Student" : studentName

        // Update or create UserProfile
        let profile: UserProfile
        if let existing = existingProfiles.first {
            profile = existing
        } else {
            profile = UserProfile()
            modelContext.insert(profile)
        }

        profile.name = name
        profile.university = university.isEmpty ? nil : university
        profile.accommodationType = selectedAccommodation
        profile.messName = messOrHostelName.isEmpty ? nil : messOrHostelName
        profile.monthlyAllowance = monthlyAllowance
        profile.budgetCycleStartDay = budgetCycleStartDay
        profile.nextAllowanceDate = nextAllowanceDate
        profile.emergencyReserve = emergencyReserve
        profile.preferredLanguage = selectedLanguage
        profile.hasCompletedOnboarding = true
        profile.updatedAt = Date()

        // Setup Accounts if none exist
        if existingAccounts.isEmpty {
            let cashVal = Decimal(string: cashBalanceText) ?? 1000
            let bkashVal = Decimal(string: bkashBalanceText) ?? 1500
            let nagadVal = Decimal(string: nagadBalanceText) ?? 500
            let bankVal = Decimal(string: bankBalanceText) ?? 2000

            let cash = PaymentAccount(name: "Cash", type: .cash, openingBalance: cashVal, currentBalance: cashVal)
            let bkash = PaymentAccount(name: "bKash", type: .bKash, openingBalance: bkashVal, currentBalance: bkashVal)
            let nagad = PaymentAccount(name: "Nagad", type: .nagad, openingBalance: nagadVal, currentBalance: nagadVal)
            let bank = PaymentAccount(name: "Bank Account", type: .bankAccount, openingBalance: bankVal, currentBalance: bankVal)

            modelContext.insert(cash)
            modelContext.insert(bkash)
            modelContext.insert(nagad)
            modelContext.insert(bank)
        }

        // Roommates
        let names = roommateNamesText.components(separatedBy: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        // Ensure "Me" exists as a Roommate
        let meRoommate = Roommate(name: "\(name) (Me)", isCurrentUser: true)
        modelContext.insert(meRoommate)

        for rName in names {
            let rm = Roommate(name: rName, isCurrentUser: false)
            modelContext.insert(rm)
        }

        try? modelContext.save()

        withAnimation {
            appState.hasCompletedOnboarding = true
        }
    }
}

