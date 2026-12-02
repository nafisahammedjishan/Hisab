# Hishab (হিসাব) — Smart Expense Tracker & Financial OS

> **"Your Money, Your Control."**  
> *(তোমার টাকা, তোমার নিয়ন্ত্রণ।)*

[![CI](https://github.com/nafisahammedjishan/Hisab/actions/workflows/ci.yml/badge.svg)](https://github.com/nafisahammedjishan/Hisab/actions/workflows/ci.yml)
[![iOS CI](https://github.com/nafisahammedjishan/Hisab/actions/workflows/ios-test.yml/badge.svg)](https://github.com/nafisahammedjishan/Hisab/actions/workflows/ios-test.yml)
[![Pages Deployment](https://github.com/nafisahammedjishan/Hisab/actions/workflows/deploy-pages.yml/badge.svg)](https://github.com/nafisahammedjishan/Hisab/actions/workflows/deploy-pages.yml)
![Platform](https://img.shields.io/badge/Platform-iOS%2017%2B%20%7C%20Web%20PWA-blue)
![Language](https://img.shields.io/badge/Swift-6.0-orange)
![Database](https://img.shields.io/badge/Database-SQLite%203%20%28WAL%29-green)
![Privacy](https://img.shields.io/badge/Privacy-Offline--First%20%2F%20Zero--Tracking-success)

---

## 🚀 Personal use — quick start

1. Install Python 3 (tick **"Add to PATH"**). No other packages are needed.
2. Double-click **`start-server.bat`**. It starts the server and opens http://localhost:8080.
3. First visit: enter your name, a password and what you have in Cash/bKash/Nagad/Bank right now. That's it.
4. On your phone (same Wi-Fi): open the "On your phone" address the server window prints, then *Add to Home Screen*.

**Where your data lives:** `data/hishab.db` (SQLite). A copy is saved every day to `data/backups/` (last 30 days kept),
and before any "Reset to ৳0". Settings → *Download Database Backup* gives you a copy any time; *Export CSV* opens in Excel.

**Forgot your password?** Run `python server.py --reset-password` on the PC.

> The server must be running on your PC for the app to save anything. If it isn't, the app shows a "server not running" notice.

---

## 📖 Overview

**Hishab (হিসাব)** is a production-quality financial operating system engineered specifically for Bangladeshi university and college students living in university halls (হল), private hostels, and shared apartments.

It bridges both **native iOS (Swift 6, SwiftUI, SwiftData, Swift Charts)** and a **production-grade responsive Web Application & PWA** backed by an ACID-compliant **SQLite 3 database backend**.

Unlike generic expense trackers, Hishab understands the authentic financial lifestyle of Bangladeshi students:
- Limited and irregular monthly allowances sent from home.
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

### 3. 🤝 Student Loans & Debts Management (দেনা-পাওনা)
Bangladeshi campus life involves frequent micro-borrowing from friends and canteens:
- **I Borrowed (আমার দেনা):** Liability ledger of money owed to classmates, seniors, or campus shops.
- **I Lent (আমার পাওনা):** Receivables ledger of money lent out to friends.
- **Partial & Full Repayments:** Supports incremental debt repayment with atomic wallet deductions or crediting.

---

### 4. ⏳ Allowance Countdown & Financial Survival Mode
- **Custom Allowance Cycles:** Designed for irregular family remittance dates (e.g. 5th, 10th, or 20th of the month).
- **Financial Survival Mode:** When funds drop below a safe threshold (or when manually engaged), Hishab:
  - Prioritizes essential expenses (meals, campus transport, medicine).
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

Three automated GitHub Actions workflows are provided:
1. [`.github/workflows/ci.yml`](.github/workflows/ci.yml): Executes the **55 PyTest & TDD unit tests with external mocks**, measures code coverage (`98%` statement coverage), verifies the **10/10 multi-tenant acceptance tests**, and then runs the **Selenium end-to-end UI tests** in headless Chrome on every push and Pull Request.
2. [`.github/workflows/ios-test.yml`](.github/workflows/ios-test.yml): Runs unit test suites and compiles the release `.app` bundle on **macOS-14 with Xcode 16**.
3. [`.github/workflows/deploy-pages.yml`](.github/workflows/deploy-pages.yml): Deploys the web application to **GitHub Pages** for free 24/7 online hosting.

---

## 🎓 Software Engineering Architecture, Design Patterns & Testing (CSE 3206)

**Author:** Nafis A Jishan (Roll: 2203171, Section: C, Series: 22, Dept. of CSE, RUET)

### 1. Implemented GoF Design Patterns (`core/patterns.py`)
Hishab implements **six classic Gang of Four (GoF) Design Patterns** across all three categories:
- **Creational Patterns:**
  - **Factory Method Pattern (`TransactionFactory`):** Encapsulates polymorphic transaction instantiation (Expense debits, Income credits, and atomic double-entry Transfer mutations).
  - **Singleton Pattern (`DatabaseManager`, `AppConfig`):** Thread-safe SQLite connection pool enforcing WAL mode and foreign key constraints.
- **Structural Patterns:**
  - **Adapter Pattern (`BKashAdapter`, `NagadAdapter`):** Normalizes heterogeneous Bangladeshi MFS merchant SDK payloads into the unified `PaymentGateway` interface.
  - **Facade Pattern (`FinancialReportingFacade`):** Unified analytical engine aggregating balances, monthly summaries, savings rates, and safe-to-spend pacing across 5+ database tables.
- **Behavioral Patterns:**
  - **Observer Pattern (`FinancialEventSubject`, `SSELiveStreamObserver`, `BudgetAlertObserver`, `AuditLogObserver`):** Decouples transaction commits from real-time SSE broadcasts and 80%/100% budget alert dispatching.
  - **Strategy Pattern (`SafeToSpendStrategy`):** Interchangeable daily allowance pacing algorithms (`DailyProratedStrategy`, `ConservativeBufferStrategy`, `WeekendWeightedStrategy`, `SurvivalModeStrategy`).

### 2. Test-Driven Development (TDD), Mocks & PyTest Coverage
Run the complete automated test suite with coverage reporting:
```bash
pytest -v --cov=core --cov-report=term-missing
```
- **55 Automated Unit Tests Passed** ([`Tests/test_hishab_pytest.py`](Tests/test_hishab_pytest.py), [`Tests/test_hishab_tdd_and_mocks.py`](Tests/test_hishab_tdd_and_mocks.py) & [`Tests/test_survival_strategy.py`](Tests/test_survival_strategy.py)).
- **External Dependency Isolation (`unittest.mock`):** Isolates SQLite database cursors, bKash/Nagad payment SDKs, and SSE network broadcast streams.
- **98% Statement Coverage** on core architecture (`100%` of executable statements).
- **10/10 End-to-End Multi-Tenant Acceptance Tests** ([`test_saas_acceptance.py`](test_saas_acceptance.py)) verifying strict user isolation and IDOR protection.
- **Automated Selenium Browser Tests** ([`Tests/test_selenium_e2e.py`](Tests/test_selenium_e2e.py)).
- **Git Workflow, Pull Requests & Merge Conflict:** see [`docs/GIT_WORKFLOW_AND_MERGE_CONFLICT.md`](docs/GIT_WORKFLOW_AND_MERGE_CONFLICT.md) and the repository's Pull Requests tab.
- **Note on the design-pattern layer:** `core/patterns.py` is the tested domain layer. `server.py` still contains its own inline versions of these rules; routing the REST handlers through `core/` is the next refactoring step.

---

## 📁 Repository Structure

```text
Hisab/
├── core/                                # Software Engineering Design Patterns Core
│   ├── __init__.py
│   └── patterns.py                      # 6 GoF Design Patterns (Factory, Singleton, Adapter, Facade, Observer, Strategy)
├── Tests/                               # Automated Verification Suites
│   ├── test_hishab_pytest.py            # PyTest Fixtures & Parametrized BVA Suite
│   ├── test_hishab_tdd_and_mocks.py     # TDD Unit Tests with External Mocks (DB, Payment, SSE)
│   ├── test_selenium_e2e.py             # Selenium WebDriver Automated UI Tests
│   └── HishabTests/                     # Swift Unit Tests
├── docs/
│   └── GIT_WORKFLOW_AND_MERGE_CONFLICT.md # Branching, PR Reviews & Merge Conflict Resolution
├── hishab_report/                       # Academic Project Report & 300 DPI Architectural Figures
│   ├── CSE3206_Hishab_Project_Report_2203171.tex
│   ├── CSE3206_Hishab_Project_Report_2203171.zip
│   └── fig1..fig5_*.png                 # Agile Scrum, UI Mockup, UML Class Diagram, TDD & Git Workflow
├── web-preview/                         # Full Responsive Web Application & PWA
│   ├── index.html                       # Single-Page Real-Time Financial Workspace
│   ├── manifest.json                    # Progressive Web App Configuration
│   └── sw.js                            # Offline Service Worker Caching
├── server.py                            # Pure Python 3 SQLite WAL Backend + SSE Real-Time Bus
├── test_saas_acceptance.py              # 10/10 Multi-Tenant E2E Acceptance Test Suite
├── pytest.ini                           # PyTest & Coverage Configuration
└── .github/workflows/ci.yml             # Automated GitHub Actions CI/CD Pipeline
```

---

## 📜 License
Hishab is open-source software licensed under the MIT License.  
Designed with ❤️ for university students in Bangladesh.
