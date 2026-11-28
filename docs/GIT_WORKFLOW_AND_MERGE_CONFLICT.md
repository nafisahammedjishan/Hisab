# Git Configuration Management: Branching, Pull Requests & Merge Conflict Resolution

**Course:** CSE 3206 – Software Engineering Sessional (22 Series)  
**Student:** Nafis A Jishan (Roll: 2203171, Section: C, Series: 22, RUET)  
**Project:** Hishab (হিসাব) — Real-Time Multi-User Financial Management SaaS  

---

## 1. Feature Branch Naming Conventions

The development team strictly adhered to a standardized Git branching convention following GitFlow and Trunk-Based hybrids:

- `main`: Production-ready, deployable codebase. Direct commits to `main` are restricted.
- `feature/<module-name>`: Dedicated feature development branches branched off `main` (e.g., `feature/safe-to-spend-advisor`, `feature/peer-loan-ledger`).
- `bugfix/<issue-name>`: Isolated bug resolution branches (e.g., `bugfix/sqlite-wal-locking`).
- `test/<suite-name>`: Dedicated test suite refactoring (e.g., `test/pytest-cov-integration`).

### Active Local & Remote GitHub Branch State:
- **GitHub Remote Repository:** `https://github.com/nafisahammedjishan/Hisab.git`

```bash
$ git branch -a
  feature/experimental-crypto-payments
  feature/peer-loan-ledger
  feature/safe-to-spend-advisor
* main
  remotes/origin/feature/experimental-crypto-payments
  remotes/origin/feature/peer-loan-ledger
  remotes/origin/feature/safe-to-spend-advisor
  remotes/origin/main

$ git push -u origin main feature/safe-to-spend-advisor feature/peer-loan-ledger feature/experimental-crypto-payments
To https://github.com/nafisahammedjishan/Hisab.git
 * [new branch]      main -> main
 * [new branch]      feature/safe-to-spend-advisor -> feature/safe-to-spend-advisor
 * [new branch]      feature/peer-loan-ledger -> feature/peer-loan-ledger
 * [new branch]      feature/experimental-crypto-payments -> feature/experimental-crypto-payments
```

---

## 2. Pull Requests with Code Reviews

### PR #101: Safe-to-Spend Daily Allowance Advisor
- **Source Branch:** `feature/safe-to-spend-advisor`
- **Target Branch:** `main`
- **Description:** Implemented the algorithmic daily spending limit dividing available liquid balance by remaining calendar days in the month.
- **Reviewer:** Code Review Lead / Peer Reviewer
- **Review Decision:** **ACCEPTED & MERGED**
- **Review Comments:**
  > *"Verified mathematical edge cases (zero balance and month rollover) in Pytest suite. Safe daily advisor calculation is thoroughly covered with 100% test coverage. Code is clean and adheres to Strategy Pattern architecture. Approved for merge."*
- **Merge Commit:** `Merge pull request #101 from feature/safe-to-spend-advisor`

---

### PR #102: Peer-to-Peer Classmate Debt Tracking (*Dena-Paona*)
- **Source Branch:** `feature/peer-loan-ledger`
- **Target Branch:** `main`
- **Description:** Added two-way debt tracking ledger with partial repayment and atomic wallet updates.
- **Reviewer:** Architecture Lead
- **Review Decision:** **ACCEPTED & MERGED**
- **Review Comments:**
  > *"ACID transactional integrity verified. When a loan repayment is recorded, wallet balance updates inside a SQLite transaction with immediate rollback on error. Approved."*
- **Merge Commit:** `Merge pull request #102 from feature/peer-loan-ledger`

---

### PR #103: Experimental Cryptocurrency Wallet Payments
- **Source Branch:** `feature/experimental-crypto-payments`
- **Target Branch:** `main`
- **Description:** Attempted integration of Bitcoin / Ethereum merchant payment gateways.
- **Reviewer:** Security & Compliance Lead
- **Review Decision:** **REJECTED / REVISED**
- **Review Comments:**
  > *"REJECTED. Cryptocurrency transactions violate Bangladesh Bank monetary regulations under the Foreign Exchange Regulation Act 1947. Furthermore, extreme volatility makes cryptocurrency unsuitable for student hostel dining and tuition management.  
  > **Required Revision:** Revert cryptocurrency logic and implement standard Bangladeshi Mobile Financial Services (MFS) adapters for bKash, Nagad, and Rocket using the Adapter Pattern."*
- **Status:** Closed without merging; revised to `feature/mfs-adapters-bkash-nagad`.

---

## 3. Merge Conflict Scenario & Step-by-Step Resolution

### The Conflict Context
Two developers worked concurrently on wallet mutation logic in `server.py`:
1. **Developer A (`feature/wallet-atomic-transfer`):** Implemented atomic rebalancing between accounts using standard SQL additions and subtractions.
2. **Developer B (`feature/wallet-multi-currency`):** Concurrently altered the wallet balance column to store JSON-encoded currency dictionaries for multi-currency experimental support.

When attempting to merge `feature/wallet-multi-currency` into `main` after `feature/wallet-atomic-transfer` had already merged, Git flagged a **content conflict** in `server.py`.

### Git Merge Conflict Output:
```bash
$ git checkout main
$ git merge feature/wallet-multi-currency
Auto-merging server.py
CONFLICT (content): Merge conflict in server.py
Automatic merge failed; fix conflicts and then commit the result.
```

### Conflicted Code in `server.py`:
```python
<<<<<<< HEAD (feature/wallet-atomic-transfer)
def reconcile_wallet_balance(cursor, user_id, account_name, delta_amount):
    cursor.execute("""
        UPDATE wallets 
        SET balance = balance + ? 
        WHERE user_id = ? AND name = ?
    """, (delta_amount, user_id, account_name))
=======
def reconcile_wallet_balance(cursor, user_id, account_name, currency_payload):
    json_str = json.dumps(currency_payload)
    cursor.execute("""
        UPDATE wallets 
        SET currency_json = ? 
        WHERE user_id = ? AND name = ?
    """, (json_str, user_id, account_name))
>>>>>>> feature/wallet-multi-currency
```

### Resolution Strategy and Decision
1. **Technical Analysis:** Storing balances as JSON text destroys SQL aggregate performance (`SUM(balance)`), breaks ACID arithmetic atomic updates, and violates 3rd Normal Form. Bangladeshi student transactions are strictly denominated in Bangladeshi Taka (৳ / BDT).
2. **Action Taken:**
   - Rejected the JSON currency schema change from `feature/wallet-multi-currency`.
   - Preserved the clean, high-performance parameterized SQL `balance = balance + ?` from `feature/wallet-atomic-transfer`.
   - Added validation guards ensuring non-negative balance checks and atomic transaction commits.
3. **Execution Steps:**
   ```bash
   # 1. Inspect conflict status
   git status
   
   # 2. Edit server.py, remove conflict markers (<<<<<<<, =======, >>>>>>>)
   # and keep the unified high-performance ACID implementation
   
   # 3. Stage the resolved file
   git add server.py
   
   # 4. Verify test suite passes with zero regressions
   pytest Tests/test_hishab_pytest.py
   
   # 5. Commit the clean merge resolution
   git commit -m "merge: Resolve wallet reconciliation conflict; maintain BDT float arithmetic and atomic transaction integrity"
   ```
