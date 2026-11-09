# Hishab (হিসাব) — Smart Expense Tracker & Financial OS

> **"Your Money, Your Control."**  
> *(তোমার টাকা, তোমার নিয়ন্ত্রণ।)*

[![iOS CI](https://github.com/nafis/Hisab/actions/workflows/ios-test.yml/badge.svg)](https://github.com/nafis/Hisab/actions/workflows/ios-test.yml)
[![Pages Deployment](https://github.com/nafis/Hisab/actions/workflows/deploy-pages.yml/badge.svg)](https://github.com/nafis/Hisab/actions/workflows/deploy-pages.yml)
![Platform](https://img.shields.io/badge/Platform-iOS%2017%2B%20%7C%20Web%20PWA-blue)
![Language](https://img.shields.io/badge/Swift-6.0-orange)
![Database](https://img.shields.io/badge/Database-SQLite%203%20%28WAL%29-green)
![Privacy](https://img.shields.io/badge/Privacy-Offline--First%20%2F%20Zero--Tracking-success)

---

## 📖 Overview

**Hishab (হিসাব)** is a production-quality financial operating system engineered specifically for Bangladeshi university and college students living in university halls (হল), private hostels, mess accommodations (ছাত্র মেস), and shared apartments.

It bridges both **native iOS (Swift 6, SwiftUI, SwiftData, Swift Charts)** and a **production-grade responsive Web Application & PWA** backed by an ACID-compliant **SQLite 3 database backend**.

Unlike generic expense trackers, Hishab understands the authentic financial lifestyle of Bangladeshi students:
- Limited and irregular monthly allowances sent from home.
- Shared mess bazaar (মেস বাজার) and dining meal calculations (মিল রেট).
- Student loans and debts with classmates and canteen managers (দেনা-পাওনা).
- Daily local transportation costs (রিকশা, লোকাল বাস, সিএনজি, লেগুনা).
- Mobile financial services (**bKash**, **Nagad**, **Rocket**, **Cash**, and Student Bank Accounts).
- The end-of-month financial crunch ("টাকা প্রায় শেষ") and the need to survive comfortably until the next allowance arrives.

---

## 🌟 The Core Differentiating Features

### 1. 🛡️ Daily Safe-to-Spend Advisor ("Can I spend today?")
The dashboard immediately tells students exactly how much money they can safely spend today:
$$\text{Daily Safe-to-Spend} = \frac{\text{Total Available Balance} - \text{Emergency Reserve} - \text{Unpaid Bills} - \text{Savings Allocations}}{\text{Days Remaining in Cycle}}$$

- **Dynamic Recalculation:** Every time an expense is logged (e.g., `৳40` for rickshaw or `৳25` for tong-er cha), the remaining daily allowance updates in real time.
- **3-Second Rapid Log Chips:** Instant micro-expense logging: `৳10 Cha`, `৳20 Singara`, `৳50 Rickshaw`, `৳100 Meal`, `৳200 Print`, `৳500 Bazaar`.
- **Overspending Alerts:** If a student exceeds today's limit, Hishab immediately alerts them and adjusts subsequent days' daily limits rather than letting them exhaust their allowance prematurely.

---

### 2. 🍲 Hostel & Mess Expense Manager + Dining Meal Rate Counter
- **Roommate Balances Ledger:** Tracks individual member balances (e.g. Tanvir, Sakib, Rahim) and who owes whom.
- **Mess Meal Rate Tracker & Dining Counter:**
  - Tracks daily breakfast, lunch, dinner, and guest meals consumed per roommate.
  - Computes the live Mess Meal Rate:
    $$\text{Mess Meal Rate} = \frac{\text{Total Mess Bazaar Expenses}}{\text{Total Meals Consumed}}$$
  - Calculates individual meal costs and net deposit balance (Credit / Due).
  - **1-Tap WhatsApp / Messenger Sheet:** Formats and copies a complete formatted Bengali mess dining sheet to the clipboard.
- **Zero Double-Counting Rule:** When a student purchases groceries worth `৳1,200` for 4 roommates, their personal expense analytics records only their personal share (`৳300`). The remaining `৳900` is recorded as a receivable debt without distorting personal budgets.
- **One-Tap Settle Up:** When a roommate pays back in cash or bKash, one tap reconciles the debt and credits the student's chosen wallet.

---

### 3. 🤝 Student Loans & Debts Management (দেনা-পাওনা)
Bangladeshi campus life involves frequent micro-borrowing from friends, mess managers, and canteens:
- **I Borrowed (আমার দেনা):** Liability ledger of money owed to classmates, seniors, or campus shops.
- **I Lent (আমার পাওনা):** Receivables ledger of money lent out to friends.
- **Partial & Full Repayments:** Supports incremental debt repayment with atomic wallet deductions or crediting.

---

### 4. ⏳ Allowance Countdown & Financial Survival Mode
- **Custom Allowance Cycles:** Designed for irregular family remittance dates (e.g. 5th, 10th, or 20th of the month).
- **Financial Survival Mode:** When funds drop below a safe threshold (or when manually engaged), Hishab:
  - Prioritizes essential expenses (mess meals, campus transport, medicine).
  - Pauses discretionary outside restaurant treats.
  - Surfaces student cost-saving tips tailored for Bangladeshi campus life.

---

### 5. 📱 Multi-Wallet & Internal Payment Tracking
- **Predefined Account Types:** Cash in Wallet, bKash (বিকাশ), Nagad (নগদ), Rocket (রকেট), Bank Account.
- **Internal Transfers with Fee Handling:** Move money between accounts (e.g. Bank $\to$ bKash add money or bKash cash-out). Internal transfers are strictly excluded from income and expenses. Includes automatic bKash cash-out fee calculation (`1.49%`).
- **Real-World Balance Reconciliation:** Correct recorded balances against physical cash or mobile banking balances with a single tap.

---

### 6. 📊 Student Spending Intelligence
- **Spending Trajectory Charts:** 7-Day daily spending bars, category distribution breakdowns, and income vs. expense balance comparisons.
- **Actionable Offline Insights:** Generates real insights without sending data to external AI APIs:
  - *"You spent ৳1,200 on snacks this month. That's 18% of your total food expenses."*
  - *"Your average daily spending is ৳280."*
- **No-Spend Day Streak Tracker:** Celebrates days when students spend `৳0` or under ৳30 (`🔥 3 Days`).

---

## 🏗️ Architecture & Technology Stack

```
Hishab Ecosystem
├── Native iOS App (Swift 6, SwiftUI, SwiftData, Swift Charts, Face ID)
├── Web Application & PWA (HTML5, Responsive CSS, Service Worker, Vanilla JS)
├── Database Engine (SQLite 3 with WAL Mode, ACID Transactions, data/hishab.db)
└── Backend REST Server (Python Threaded HTTP Server, PBKDF2-SHA256 Auth, server.py)
```

| Layer | Native iOS App | Full Web Application |
|---|---|---|
| **Language** | Swift 6 | JavaScript (ES6+) / Python 3 |
| **User Interface** | SwiftUI (iOS 17+) | Responsive Modern Web (Desktop & Mobile) |
| **Database** | SwiftData (15 Relational Models) | SQLite 3 (`data/hishab.db`) in WAL Mode |
| **Authentication** | Face ID / Touch ID Biometrics | PBKDF2-SHA256 Password Hashing & Bearer Tokens |
| **Offline Support** | 100% Native Offline-First | Service Worker (`sw.js`) + PWA Manifest |
| **Financial Precision** | Strict `Decimal` Arithmetic | Exact Monetary Rounding & Zero Double-Counting |

---

## 🚀 Running the Project

### Option A: Web Application with SQLite Database (Windows / Mac / Linux)

The project includes an integrated SQLite 3 database and REST API backend.

1. **Launch the server:**
   - Double-click `open-preview.bat` (or run `python server.py`).
2. **Access the application:**
   - On your PC: [http://localhost:8080](http://localhost:8080)
   - On your iPhone (same Wi-Fi): `http://192.168.0.157:8080`
3. **Multi-User Accounts:**
   - Click **👤 Account** in the top navigation bar to log in with the pre-seeded demo account (`demo@hishab.app`) or register a new student account.

---

### Option B: On an iPhone (Instant PWA Install)

1. Connect your iPhone to the same Wi-Fi network as your PC.
2. Open Safari on iPhone and navigate to:
   ```text
   http://192.168.0.157:8080
   ```
3. Tap the **Share** button (`⎋` / `↑`) $\to$ tap **"Add to Home Screen"**.
4. The app installs as a standalone, full-screen iOS application with custom app icon and offline caching.

---

### Option C: Native iOS App with Xcode (macOS)

1. **Generate Xcode Project via XcodeGen:**
   ```bash
   brew install xcodegen
   xcodegen generate
   open Hishab.xcodeproj
   ```
2. Connect your iPhone via USB, select your Apple Developer Team in **Signing & Capabilities**, and press **`Cmd + R`**.
3. **Execute Unit Tests:**
   Press **`Cmd + U`** in Xcode to run all test suites across `Tests/HishabTests/`.

---

### Option D: Automated Cloud CI via GitHub Actions

Two automated GitHub Actions workflows are provided:
1. [`.github/workflows/ios-test.yml`](.github/workflows/ios-test.yml): Runs unit test suites and compiles the release `.app` bundle on **macOS-14 with Xcode 16**.
2. [`.github/workflows/deploy-pages.yml`](.github/workflows/deploy-pages.yml): Deploys the web application to **GitHub Pages** for free 24/7 online hosting.

---

## 📁 Repository Structure

```text
d:\Hisab\
├── Sources\Hishab\             # Native Swift 6 Application
│   ├── Core\                   # Design Tokens, Extensions, Currency Formatter
│   │   └── Services\           # SafeToSpend, MessSplit, MessMealEngine, Analytics
│   ├── Models\                 # SwiftData Relational Entities
│   └── Views\                  # SwiftUI Views (Dashboard, Mess, Wallets, Loans)
├── Tests\HishabTests\          # 5 Comprehensive Unit Test Suites
├── web-preview\                # Full Responsive Web Application & PWA
│   ├── index.html              # Modern Web Application (Desktop & Mobile)
│   ├── manifest.json           # Progressive Web App Configuration
│   ├── sw.js                   # Offline Service Worker Caching
│   ├── apple-touch-icon.png    # High-resolution iOS App Icon
│   └── icon-192.png / 512.png  # PWA Icons
├── data\                       # SQLite Database Storage
│   └── hishab.db               # Live ACID SQLite Database (WAL Mode)
├── server.py                   # Python SQLite REST API Backend Server
├── open-preview.bat            # One-click browser & server launcher
├── start-server.bat            # Dedicated backend server launcher
├── Package.swift               # Swift 6 Package Definition
├── project.yml                 # XcodeGen Configuration
└── .github\workflows\          # Cloud CI & Pages Deployment
```

---

## 📜 License
Hishab is open-source software licensed under the MIT License.  
Designed with ❤️ for university students in Bangladesh.
