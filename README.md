# Hishab (হিসাব) — Smart Expense Tracker for Bangladeshi University Students

> **"Your Money, Your Control."**  
> *(তোমার টাকা, তোমার নিয়ন্ত্রণ।)*

[![iOS CI](https://github.com/nafis/Hisab/actions/workflows/ios-test.yml/badge.svg)](https://github.com/nafis/Hisab/actions/workflows/ios-test.yml)
![Platform](https://img.shields.io/badge/Platform-iOS%2017%2B-blue)
![Language](https://img.shields.io/badge/Swift-6.0-orange)
![Frameworks](https://img.shields.io/badge/Frameworks-SwiftUI%20%7C%20SwiftData%20%7C%20Swift%20Charts-indigo)
![Privacy](https://img.shields.io/badge/Privacy-Offline--First%20%2F%20Zero--Tracking-success)

---

## 📖 Overview

**Hishab (হিসাব)** is a production-quality native iOS application specifically designed for Bangladeshi university and college students living in university halls (হল), private hostels, mess accommodations (ছাত্র মেস), and shared apartments.

Unlike generic expense trackers, Hishab understands the unique financial lifestyle of Bangladeshi students:
- Limited and irregular monthly allowances sent from home.
- Shared mess bazaar (মেস বাজার) and utility bill splitting among roommates.
- Daily local transportation costs (রিকশা, লোকাল বাস, সিএনজি, লেগুনা).
- Ubiquitous mobile financial services (**bKash**, **Nagad**, **Rocket**, **Cash**, and Student Bank Accounts).
- The end-of-month financial crunch ("টাকা প্রায় শেষ") and the need to survive comfortably until the next allowance arrives.

---

## 🌟 The Five Core Differentiating Features

### 1. 🛡️ Daily Safe-to-Spend Advisor ("Can I spend today?")
The dashboard immediately tells students exactly how much money they can safely spend today:
$$\text{Daily Safe-to-Spend} = \frac{\text{Total Available Balance} - \text{Emergency Reserve} - \text{Unpaid Bills} - \text{Savings Allocations}}{\text{Days Remaining in Cycle}}$$

- **Dynamic Recalculation:** Every time an expense is logged (e.g., `৳40` for rickshaw or `৳25` for tong-er cha), the remaining daily allowance updates in real time.
- **Overspending Alerts:** If a student exceeds today's limit, Hishab immediately alerts them and adjusts subsequent days' daily limits rather than letting them exhaust their allowance prematurely.
- **Exhaustion Predictions:** Warns students if their current burn rate will cause their funds to run out before their next allowance arrives.

---

### 2. 🍲 Hostel & Mess Expense Manager ("Every mess expense under control")
- **Roommate Ledger:** Tracks individual member balances (e.g. Tanvir, Sakib, Rahim) and who owes whom.
- **Flexible Splitting:** Supports Equal splitting, Custom exact amounts, and Percentage splits.
- **Zero Double-Counting Rule:** When a student purchases groceries worth `৳1,200` for 4 roommates, their personal expense analytics records only their personal share (`৳300`). The remaining `৳900` is recorded as a receivable debt without distorting their personal budget.
- **One-Tap Settle Up:** When a roommate pays back in cash or bKash, one tap reconciles the debt and credits the student's chosen wallet.

---

### 3. ⏳ Allowance Countdown & Financial Survival Mode
- **Custom Allowance Cycles:** Designed for irregular family remittance dates (e.g. 5th, 10th, or 20th of the month).
- **Financial Survival Mode:** When funds drop below a safe threshold (or when manually engaged), Hishab:
  - Prioritizes essential expenses (mess meals, campus transport, medicine).
  - Pauses discretionary outside restaurant treats.
  - Reduces the daily safe spending target by 25%.
  - Surfaces student cost-saving tips tailored for Bangladeshi campus life.

---

### 4. 📱 Multi-Wallet & Internal Payment Tracking
- **Predefined Account Types:** Cash in Wallet, bKash (বিকাশ), Nagad (নগদ), Rocket (রকেট), Bank Account, and Debit Cards.
- **Internal Transfers with Fee Handling:** Move money between accounts (e.g. ATM cash withdrawal or Bank $\to$ bKash add money). Internal transfers are strictly excluded from income and expenses to preserve accurate financial statistics. Includes automatic bKash cash-out fee calculation (`1.49%`).
- **Real-World Balance Reconciliation:** Correct recorded balances against physical cash or mobile banking balances with a single tap.

---

### 5. 📊 Student Spending Intelligence
- **Swift Charts Visualizations:** 7-Day daily spending bars, category distribution breakdowns, and income vs. expense balance comparisons.
- **Actionable Offline Insights:** Generates real insights without sending data to external AI APIs:
  - *"You spent ৳1,200 on snacks this month. That's 18% of your total food expenses."*
  - *"Your average daily spending is ৳280."*
  - *"Outside restaurant treats exceed regular mess lunch by ৳450."*
- **No-Spend Day Streak Tracker:** Celebrates days when students spend `৳0`, tracking current and longest zero-spend streaks.

---

## 🏗️ Architecture & Technology Stack

| Layer | Technology |
|---|---|
| **Language** | Swift 6 (Strict Concurrency, `Sendable`) |
| **UI Framework** | SwiftUI (iOS 17+) |
| **Data Persistence** | SwiftData (15 Relational Entities) |
| **Charts & Trends** | Swift Charts |
| **Biometric Security** | LocalAuthentication (Face ID / Touch ID) |
| **Local Reminders** | UserNotifications (9:00 PM evening expense logging reminder) |
| **Design System** | Custom tokens inspired by Apple Wallet, Linear, and Copilot Money |
| **Financial Precision** | Strict `Decimal` arithmetic (Never `Float` or `Double`) |

---

## 🚀 Running the Project

### Option A: On Windows (Interactive Web Simulator)
You can test the entire app interactively right now on your Windows machine:
1. Double-click `open-preview.bat` or run:
   ```powershell
   Start-Process "d:\Hisab\web-preview\index.html"
   ```
2. Or serve locally:
   ```powershell
   python -m http.server 8080 -d web-preview
   ```
   Open **http://localhost:8080** to test the iPhone 16 Pro simulator with live Safe-to-Spend calculations, bKash transfers, mess splitting, and Bengali language toggling.

---

### Option B: On macOS with Xcode 15 or 16
1. **Using XcodeGen (1-second project generation):**
   ```bash
   cd Hisab
   xcodegen generate
   ```
   Double-click `Hishab.xcodeproj` and press `Cmd + R` to run in the simulator.
2. **Using Swift Package Manager:**
   Open `Package.swift` directly in Xcode. Press `Cmd + U` to execute all unit test suites.

---

### Option C: Automated Cloud CI via GitHub Actions
A complete workflow is configured at [`.github/workflows/ios-test.yml`](.github/workflows/ios-test.yml).  
Pushing your repository to GitHub triggers free macOS + Xcode 16 cloud runners that compile the Swift 6 code and execute all unit tests automatically.

---

## 🧪 Unit Test Coverage

Four test suites verify the integrity of all financial logic:
1. **`FinancialCalculationsTests`:** BDT currency formatting (`৳`), Bengali digit translation (`০-৯`), division by zero prevention, and budget cycle boundary calculations.
2. **`FinancialIntelligenceTests`:** Safe-to-Spend formula, emergency reserve and unpaid bill deductions, overspending detection, and budget rollover.
3. **`BangladeshFeaturesTests`:** Mess bill remainder distribution, roommate share isolation, internal transfer conservation, and bKash fee calculation.
4. **`AnalyticsAndSavingsTests`:** 7-day chart series generation, category percentage distributions, no-spend streak calculations, and savings goal progress ratios.

---

## 🔒 Privacy & Offline-First Principles

- **No Remote Servers Required:** All financial transactions, mess splits, and wallet balances stay strictly on the user's iPhone in encrypted local SwiftData storage.
- **No Mandatory Accounts:** Students can open the app and start tracking immediately without phone numbers, passwords, or emails.
- **Biometric Protection:** Optional Face ID / Touch ID lock screen prevents friends or roommates from viewing personal financial balances.

---

## 📜 License
Hishab is open-source under the MIT License. Designed with ❤️ for university students in Bangladesh.

