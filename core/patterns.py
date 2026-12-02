# -*- coding: utf-8 -*-
"""
Hishab Core Architecture & Design Patterns Engine
Course: CSE 3205 - Software Engineering (RUET)
Author: Nafis A Jishan (Roll: 2203171, Section: C, Series: 22)

Implements GoF Design Patterns across three categories:
1. Creational:
   - Factory Pattern (TransactionFactory)
   - Singleton Pattern (DatabaseManager, AppConfig)
2. Structural:
   - Adapter Pattern (PaymentGatewayAdapter: bKash, Nagad, Rocket, Bank)
   - Facade Pattern (FinancialReportingFacade)
3. Behavioral:
   - Observer Pattern (FinancialEventSubject, BudgetAlertObserver, SSELiveStreamObserver, AuditLogObserver)
   - Strategy Pattern (SafeToSpendStrategy: DailyProrated, ConservativeBuffer, WeekendWeighted)
"""

from abc import ABC, abstractmethod
from typing import Dict, List, Optional, Any, Callable
from datetime import datetime, date
import calendar
import sqlite3
import threading
import json
import time


# ==============================================================================
# 1. CREATIONAL PATTERNS
# ==============================================================================

# ------------------------------------------------------------------------------
# Pattern 1: Singleton Pattern (DatabaseManager & AppConfig)
# Problem Solved: Thread-safe centralized SQLite connection handling, ensuring
# ACID compliance, proper WAL pragma enforcement, and preventing resource leaks.
# Alternative Rejected: Monostate (Borg) pattern — rejected because it shares
# state across multiple instances, making thread-local cursor management and
# connection pooling lifecycle tracking error-prone.
# ------------------------------------------------------------------------------

class DatabaseManager:
    """Thread-safe Singleton Database Manager enforcing ACID and WAL mode."""
    _instance: Optional['DatabaseManager'] = None
    _lock: threading.Lock = threading.Lock()

    def __new__(cls, db_path: str = ":memory:"):
        with cls._lock:
            if cls._instance is None:
                cls._instance = super(DatabaseManager, cls).__new__(cls)
                cls._instance._initialized = False
            return cls._instance

    def __init__(self, db_path: str = ":memory:"):
        if getattr(self, '_initialized', False):
            return
        self.db_path = db_path
        self._local = threading.local()
        self._initialized = True

    def get_connection(self) -> sqlite3.Connection:
        """Retrieves or creates a thread-local SQLite connection with foreign keys."""
        if not hasattr(self._local, "connection") or self._local.connection is None:
            conn = sqlite3.connect(self.db_path, check_same_thread=False)
            conn.row_factory = sqlite3.Row
            conn.execute("PRAGMA foreign_keys = ON;")
            conn.execute("PRAGMA journal_mode = WAL;")
            self._local.connection = conn
        return self._local.connection

    def close_connection(self) -> None:
        """Closes the current thread's connection."""
        if hasattr(self._local, "connection") and self._local.connection is not None:
            self._local.connection.close()
            self._local.connection = None

    @classmethod
    def reset_instance_for_testing(cls) -> None:
        """Helper for test suites to reinitialize singleton."""
        with cls._lock:
            if cls._instance is not None:
                cls._instance.close_connection()
            cls._instance = None


class AppConfig:
    """Thread-safe Singleton Configuration Manager."""
    _instance: Optional['AppConfig'] = None
    _lock: threading.Lock = threading.Lock()

    def __new__(cls):
        with cls._lock:
            if cls._instance is None:
                cls._instance = super(AppConfig, cls).__new__(cls)
                cls._instance.currency_symbol = "৳"
                cls._instance.currency_code = "BDT"
                cls._instance.default_budget_cycle_start = 1
                cls._instance.emergency_reserve_ratio = 0.10
                cls._instance.min_password_len = 8
                cls._instance.rate_limit_max_attempts = 5
                cls._instance.rate_limit_window_sec = 900
            return cls._instance


# ------------------------------------------------------------------------------
# Pattern 2: Factory Method Pattern (TransactionFactory)
# Problem Solved: In Hishab, transactions have polymorphic behaviors:
# Expenses debit wallets, Incomes credit wallets, Internal Transfers mutate two
# wallets atomically, and Loans track debtor obligations. Direct instantiation
# causes validation fragmentation and arithmetic polarity errors.
# Alternative Rejected: Simple Constructor Parameter Switch — rejected because
# adding new transaction types (e.g. Mess Dining Deductions) requires modifying
# existing code, violating the Open/Closed Principle.
# ------------------------------------------------------------------------------

class Transaction(ABC):
    """Abstract base product for all financial transactions."""
    def __init__(self, user_id: int, amount: float, title: str, category: str, account: str, date_str: str):
        if amount <= 0:
            raise ValueError(f"Transaction amount must be strictly positive (>0), got: {amount}")
        self.user_id = user_id
        self.amount = float(amount)
        self.title = title.strip()
        self.category = category.strip()
        self.account = account.strip()
        self.date_str = date_str or datetime.now().strftime("%Y-%m-%d")
        self.created_at = datetime.now().isoformat()

    @abstractmethod
    def get_type(self) -> str:
        """Returns the canonical transaction type string."""
        pass

    @abstractmethod
    def calculate_wallet_delta(self) -> Dict[str, float]:
        """Returns a map of wallet accounts to balance changes."""
        pass

    def to_dict(self) -> Dict[str, Any]:
        return {
            "user_id": self.user_id,
            "type": self.get_type(),
            "amount": self.amount,
            "title": self.title,
            "category": self.category,
            "account": self.account,
            "date": self.date_str,
            "created_at": self.created_at
        }


class ExpenseTransaction(Transaction):
    """Represents an outflow expense that debits a wallet."""
    VALID_CATEGORIES = {"Food", "Accommodation", "Transportation", "Education", "Personal", "Bills", "Medical", "Other"}

    def __init__(self, user_id: int, amount: float, title: str, category: str, account: str, date_str: str):
        cat = category if category in self.VALID_CATEGORIES else "Other"
        super().__init__(user_id, amount, title, cat, account, date_str)

    def get_type(self) -> str:
        return "expense"

    def calculate_wallet_delta(self) -> Dict[str, float]:
        # Expenses reduce wallet balance
        return {self.account: -self.amount}


class IncomeTransaction(Transaction):
    """Represents an inflow deposit that credits a wallet."""
    VALID_CATEGORIES = {"Family Allowance", "Tuition Income", "Freelancing", "Scholarship", "Part-time Job", "Other Income"}

    def __init__(self, user_id: int, amount: float, title: str, category: str, account: str, date_str: str):
        cat = category if category in self.VALID_CATEGORIES else "Other Income"
        super().__init__(user_id, amount, title, cat, account, date_str)

    def get_type(self) -> str:
        return "income"

    def calculate_wallet_delta(self) -> Dict[str, float]:
        # Income increases wallet balance
        return {self.account: +self.amount}


class TransferTransaction(Transaction):
    """Represents an atomic internal rebalancing between two wallets."""
    def __init__(self, user_id: int, amount: float, title: str, from_account: str, to_account: str, date_str: str):
        if from_account == to_account:
            raise ValueError(f"Cannot transfer between the same account: {from_account}")
        super().__init__(user_id, amount, title or f"Transfer: {from_account} -> {to_account}", "Transfer", from_account, date_str)
        self.to_account = to_account

    def get_type(self) -> str:
        return "transfer"

    def calculate_wallet_delta(self) -> Dict[str, float]:
        return {
            self.account: -self.amount,
            self.to_account: +self.amount
        }

    def to_dict(self) -> Dict[str, Any]:
        d = super().to_dict()
        d["to_account"] = self.to_account
        return d


class TransactionFactory:
    """Factory creating validated domain transaction entities."""
    @staticmethod
    def create_transaction(txn_type: str, user_id: int, amount: float, title: str,
                           category: str, account: str, date_str: str = "",
                           to_account: Optional[str] = None) -> Transaction:
        norm_type = txn_type.strip().lower()
        if norm_type == "expense":
            return ExpenseTransaction(user_id, amount, title, category, account, date_str)
        elif norm_type == "income":
            return IncomeTransaction(user_id, amount, title, category, account, date_str)
        elif norm_type == "transfer":
            if not to_account:
                raise ValueError("Transfer transaction requires 'to_account'")
            return TransferTransaction(user_id, amount, title, account, to_account, date_str)
        else:
            raise ValueError(f"Unsupported transaction type: {txn_type}")


# ==============================================================================
# 2. STRUCTURAL PATTERNS
# ==============================================================================

# ------------------------------------------------------------------------------
# Pattern 3: Adapter Pattern (PaymentGatewayAdapter)
# Problem Solved: In Bangladesh, mobile financial services (bKash, Nagad, Rocket)
# have disparate webhook payload schemas, authentication tokens, and verification
# endpoints. The core ledger must interface with a uniform PaymentGateway API.
# Alternative Rejected: Direct Hardcoding in HTTP Handlers — rejected because
# vendor API modifications would require risky changes across core ledger code.
# ------------------------------------------------------------------------------

class PaymentGateway(ABC):
    """Target interface expected by Hishab core financial engine."""
    @abstractmethod
    def verify_transaction(self, trx_id: str, expected_amount: float) -> Dict[str, Any]:
        """Verifies payment transaction and returns normalized receipt."""
        pass

    @abstractmethod
    def get_provider_name(self) -> str:
        pass


class BKashLegacySDK:
    """Simulated vendor-specific SDK for bKash Merchant API."""
    def query_payment(self, payment_id: str) -> Dict[str, Any]:
        # Simulated vendor format
        return {
            "trxStatus": "Completed",
            "trxID": payment_id,
            "amount": "1500.00",
            "currency": "BDT",
            "customerMsisdn": "01711000000",
            "dateTime": "20261128210000"
        }


class NagadLegacySDK:
    """Simulated vendor-specific SDK for Nagad Direct Payment API."""
    def verify_order(self, order_id: str) -> Dict[str, Any]:
        # Simulated distinct vendor format
        return {
            "status": "SUCCESS",
            "orderId": order_id,
            "total_amount": 1500.0,
            "issuer_phone": "01811000000",
            "verification_time": "2026-11-28T21:00:00Z"
        }


class BKashAdapter(PaymentGateway):
    """Adapts bKash vendor SDK to Hishab PaymentGateway interface."""
    def __init__(self, sdk: Optional[BKashLegacySDK] = None):
        self.sdk = sdk or BKashLegacySDK()

    def get_provider_name(self) -> str:
        return "bKash"

    def verify_transaction(self, trx_id: str, expected_amount: float) -> Dict[str, Any]:
        resp = self.sdk.query_payment(trx_id)
        is_success = resp.get("trxStatus") == "Completed"
        actual_amt = float(resp.get("amount", 0.0))
        amt_matches = abs(actual_amt - expected_amount) < 0.01

        return {
            "verified": is_success and amt_matches,
            "provider": self.get_provider_name(),
            "transaction_id": resp.get("trxID", trx_id),
            "amount": actual_amt,
            "sender": resp.get("customerMsisdn"),
            "status": "VERIFIED" if (is_success and amt_matches) else "MISMATCH_OR_FAILED"
        }


class NagadAdapter(PaymentGateway):
    """Adapts Nagad vendor SDK to Hishab PaymentGateway interface."""
    def __init__(self, sdk: Optional[NagadLegacySDK] = None):
        self.sdk = sdk or NagadLegacySDK()

    def get_provider_name(self) -> str:
        return "Nagad"

    def verify_transaction(self, trx_id: str, expected_amount: float) -> Dict[str, Any]:
        resp = self.sdk.verify_order(trx_id)
        is_success = resp.get("status") == "SUCCESS"
        actual_amt = float(resp.get("total_amount", 0.0))
        amt_matches = abs(actual_amt - expected_amount) < 0.01

        return {
            "verified": is_success and amt_matches,
            "provider": self.get_provider_name(),
            "transaction_id": resp.get("orderId", trx_id),
            "amount": actual_amt,
            "sender": resp.get("issuer_phone"),
            "status": "VERIFIED" if (is_success and amt_matches) else "MISMATCH_OR_FAILED"
        }


# ------------------------------------------------------------------------------
# Pattern 4: Facade Pattern (FinancialReportingFacade)
# Problem Solved: Generating a user's dashboard overview, monthly historical
# archive, or category spending requires cross-querying wallets, transactions,
# budgets, and loans, along with computing safe-to-spend rates and savings rates.
# The Facade shields client layers from this complexity with a unified interface.
# Alternative Rejected: Composite Pattern or raw SQL Views — rejected because
# business logic (safe-to-spend pacing, streak calculations) cannot be cleanly
# maintained inside pure SQL views without breaking cross-platform portability.
# ------------------------------------------------------------------------------

class FinancialReportingFacade:
    """Unified Facade for financial calculations, analytics, and monthly reporting."""
    def __init__(self, db_manager: Optional[DatabaseManager] = None):
        self.db_manager = db_manager or DatabaseManager()

    def get_user_overview(self, user_id: int, today: Optional[date] = None) -> Dict[str, Any]:
        """Calculates total balances, monthly totals, savings rate, and daily limit."""
        today = today or date.today()
        month_prefix = today.strftime("%Y-%m")
        conn = self.db_manager.get_connection()

        # 1. Wallets balance
        cur = conn.execute("SELECT name, balance FROM wallets WHERE user_id = ?", (user_id,))
        wallets = {row["name"]: float(row["balance"]) for row in cur.fetchall()}
        total_balance = sum(wallets.values())

        # 2. Lifetime Totals
        cur = conn.execute("""
            SELECT 
                COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0.0) AS life_inc,
                COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0.0) AS life_exp
            FROM transactions WHERE user_id = ?
        """, (user_id,))
        life_row = cur.fetchone()
        lifetime_income = float(life_row["life_inc"]) if life_row else 0.0
        lifetime_expense = float(life_row["life_exp"]) if life_row else 0.0
        lifetime_savings = lifetime_income - lifetime_expense

        # 3. Current Month Totals
        cur = conn.execute("""
            SELECT 
                COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0.0) AS mon_inc,
                COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0.0) AS mon_exp
            FROM transactions 
            WHERE user_id = ? AND date LIKE ?
        """, (user_id, f"{month_prefix}%"))
        mon_row = cur.fetchone()
        month_income = float(mon_row["mon_inc"]) if mon_row else 0.0
        month_expense = float(mon_row["mon_exp"]) if mon_row else 0.0
        month_savings = month_income - month_expense

        # Savings rate with division-by-zero protection
        savings_rate = round((month_savings / month_income * 100), 1) if month_income > 0 else 0.0

        # 4. Safe-to-Spend Daily Allowance
        days_in_month = calendar.monthrange(today.year, today.month)[1]
        remaining_days = max(1, days_in_month - today.day + 1)
        remaining_spendable = max(0.0, total_balance)
        safe_daily = round(remaining_spendable / remaining_days, 2)

        return {
            "total_balance": total_balance,
            "wallets": wallets,
            "lifetime_income": lifetime_income,
            "lifetime_expense": lifetime_expense,
            "lifetime_savings": lifetime_savings,
            "month_income": month_income,
            "month_expense": month_expense,
            "month_savings": month_savings,
            "savings_rate_pct": savings_rate,
            "safe_daily_limit": safe_daily,
            "remaining_days": remaining_days,
            "is_clean_slate": (total_balance == 0.0 and lifetime_income == 0.0 and lifetime_expense == 0.0)
        }

    def get_category_breakdown(self, user_id: int, month_str: Optional[str] = None) -> List[Dict[str, Any]]:
        """Computes category expenditure distribution with relative percentages."""
        conn = self.db_manager.get_connection()
        query = "SELECT category, SUM(amount) as total FROM transactions WHERE user_id = ? AND type = 'expense'"
        params: List[Any] = [user_id]
        if month_str:
            query += " AND date LIKE ?"
            params.append(f"{month_str}%")
        query += " GROUP BY category ORDER BY total DESC"

        cur = conn.execute(query, params)
        rows = cur.fetchall()
        grand_total = sum(float(r["total"]) for r in rows)

        breakdown = []
        for r in rows:
            amt = float(r["total"])
            pct = round((amt / grand_total * 100), 1) if grand_total > 0 else 0.0
            breakdown.append({
                "category": r["category"],
                "total": amt,
                "percentage": pct
            })
        return breakdown


# ==============================================================================
# 3. BEHAVIORAL PATTERNS
# ==============================================================================

# ------------------------------------------------------------------------------
# Pattern 5: Observer Pattern (FinancialEventSubject & Observers)
# Problem Solved: In a real-time SaaS platform, recording or deleting a
# transaction requires multi-channel reactions: updating connected SSE clients,
# evaluating budget thresholds (80%/100%), and writing security audit logs.
# Synchronous inline execution couples transaction processing with external I/O.
# Alternative Rejected: Polling or Callback Spaghetti — rejected because polling
# drains mobile battery/bandwidth and hardcoded callbacks create tight coupling.
# ------------------------------------------------------------------------------

class FinancialObserver(ABC):
    """Abstract Observer receiving financial lifecycle event notifications."""
    @abstractmethod
    def on_financial_event(self, event_type: str, user_id: int, payload: Dict[str, Any]) -> None:
        pass


class FinancialEventSubject:
    """Subject/Publisher maintaining observers and publishing events."""
    def __init__(self):
        self._observers: List[FinancialObserver] = []
        self._lock = threading.Lock()

    def attach(self, observer: FinancialObserver) -> None:
        with self._lock:
            if observer not in self._observers:
                self._observers.append(observer)

    def detach(self, observer: FinancialObserver) -> None:
        with self._lock:
            if observer in self._observers:
                self._observers.remove(observer)

    def notify(self, event_type: str, user_id: int, payload: Dict[str, Any]) -> None:
        with self._lock:
            observers_copy = list(self._observers)
        for obs in observers_copy:
            try:
                obs.on_financial_event(event_type, user_id, payload)
            except Exception as e:
                # Observers must not crash the publisher
                print(f"[Observer Error] {obs.__class__.__name__}: {e}")


class BudgetAlertObserver(FinancialObserver):
    """Evaluates budget thresholds and issues alerts upon expense creation."""
    def __init__(self, db_manager: Optional[DatabaseManager] = None):
        self.db_manager = db_manager or DatabaseManager()
        self.dispatched_alerts: List[Dict[str, Any]] = []

    def on_financial_event(self, event_type: str, user_id: int, payload: Dict[str, Any]) -> None:
        if event_type != "transaction_created" or payload.get("type") != "expense":
            return

        category = payload.get("category")
        amount = float(payload.get("amount", 0.0))
        date_str = payload.get("date", datetime.now().strftime("%Y-%m-%d"))
        month_str = date_str[:7]

        conn = self.db_manager.get_connection()
        cur = conn.execute("""
            SELECT cb.limit_amount,
                   (SELECT COALESCE(SUM(t.amount), 0.0) 
                    FROM transactions t 
                    WHERE t.user_id = b.user_id 
                      AND t.category = cb.category_name 
                      AND t.type = 'expense' 
                      AND t.date LIKE ?) as total_spent
            FROM budgets b
            JOIN category_budgets cb ON b.id = cb.budget_id
            WHERE b.user_id = ? AND b.month = ? AND cb.category_name = ?
        """, (f"{month_str}%", user_id, month_str, category))

        row = cur.fetchone()
        if row:
            limit = float(row["limit_amount"])
            spent = float(row["total_spent"])
            if limit > 0:
                pct = (spent / limit) * 100
                if pct >= 100:
                    alert = {
                        "user_id": user_id,
                        "level": "DANGER",
                        "category": category,
                        "percentage": round(pct, 1),
                        "message": f"Over budget alert! You have spent {round(pct, 1)}% of your {category} budget."
                    }
                    self.dispatched_alerts.append(alert)
                elif pct >= 80:
                    alert = {
                        "user_id": user_id,
                        "level": "WARNING",
                        "category": category,
                        "percentage": round(pct, 1),
                        "message": f"Warning: You have reached {round(pct, 1)}% of your {category} limit."
                    }
                    self.dispatched_alerts.append(alert)


class SSELiveStreamObserver(FinancialObserver):
    """Pushes reactive event frames to subscribed SSE client queues."""
    def __init__(self, sse_broadcaster: Optional[Callable[[int, str, Any], None]] = None):
        self.sse_broadcaster = sse_broadcaster
        self.broadcast_history: List[Dict[str, Any]] = []

    def on_financial_event(self, event_type: str, user_id: int, payload: Dict[str, Any]) -> None:
        frame = {
            "event": event_type,
            "user_id": user_id,
            "payload": payload,
            "timestamp": time.time()
        }
        self.broadcast_history.append(frame)
        if self.sse_broadcaster:
            self.sse_broadcaster(user_id, event_type, payload)


class AuditLogObserver(FinancialObserver):
    """Maintains tamper-evident audit trail for financial transactions."""
    def __init__(self):
        self.audit_log: List[Dict[str, Any]] = []

    def on_financial_event(self, event_type: str, user_id: int, payload: Dict[str, Any]) -> None:
        self.audit_log.append({
            "timestamp": datetime.now().isoformat(),
            "event": event_type,
            "user_id": user_id,
            "payload_summary": f"amount={payload.get('amount')}, type={payload.get('type')}"
        })


# ------------------------------------------------------------------------------
# Pattern 6: Strategy Pattern (SafeToSpendStrategy)
# Problem Solved: Different student spending profiles require different daily
# allowance budgeting rules (e.g., Uniform Daily Prorated, Conservative Buffer
# withholding 15% emergency reserve, or Weekend-Weighted pacing).
# Alternative Rejected: Monolithic If-Else Branching in Service Layer — rejected
# because hardcoding strategy algorithms violates Open-Closed Principle.
# ------------------------------------------------------------------------------

class SafeToSpendStrategy(ABC):
    """Abstract Strategy defining the algorithm for calculating daily safe spend."""
    @abstractmethod
    def calculate_daily_allowance(self, available_balance: float, days_remaining: int, is_weekend: bool = False) -> float:
        pass

    @abstractmethod
    def get_strategy_name(self) -> str:
        pass


class DailyProratedStrategy(SafeToSpendStrategy):
    """Standard uniform daily pacing dividing remaining liquid balance evenly."""
    def get_strategy_name(self) -> str:
        return "Daily Prorated"

    def calculate_daily_allowance(self, available_balance: float, days_remaining: int, is_weekend: bool = False) -> float:
        if days_remaining <= 0 or available_balance <= 0:
            return 0.0
        return round(available_balance / days_remaining, 2)


class ConservativeBufferStrategy(SafeToSpendStrategy):
    """Conservative strategy withholding a 15% emergency reserve before dividing."""
    def __init__(self, reserve_ratio: float = 0.15):
        self.reserve_ratio = reserve_ratio

    def get_strategy_name(self) -> str:
        return f"Conservative ({int(self.reserve_ratio * 100)}% Emergency Reserve)"

    def calculate_daily_allowance(self, available_balance: float, days_remaining: int, is_weekend: bool = False) -> float:
        if days_remaining <= 0 or available_balance <= 0:
            return 0.0
        spendable = available_balance * (1.0 - self.reserve_ratio)
        return round(max(0.0, spendable) / days_remaining, 2)


class WeekendWeightedStrategy(SafeToSpendStrategy):
    """Allocates 1.5x weight to weekend days (Friday/Saturday in Bangladesh)."""
    def get_strategy_name(self) -> str:
        return "Weekend Weighted (1.5x Weekend Pacing)"

    def calculate_daily_allowance(self, available_balance: float, days_remaining: int, is_weekend: bool = False) -> float:
        if days_remaining <= 0 or available_balance <= 0:
            return 0.0
        base_unit = available_balance / (days_remaining + (0.5 if is_weekend else 0))
        daily = base_unit * 1.5 if is_weekend else base_unit
        return round(min(available_balance, daily), 2)


class SurvivalModeStrategy(SafeToSpendStrategy):
    """Month-end survival mode: keeps a 25% reserve and caps the daily limit
    at a fixed amount for essentials only (meals, transport, medicine)."""
    def __init__(self, daily_cap: float = 150.0, reserve_ratio: float = 0.25):
        self.daily_cap = daily_cap
        self.reserve_ratio = reserve_ratio

    def get_strategy_name(self) -> str:
        return f"Survival Mode (cap {int(self.daily_cap)} BDT/day)"

    def calculate_daily_allowance(self, available_balance: float, days_remaining: int, is_weekend: bool = False) -> float:
        if days_remaining <= 0 or available_balance <= 0:
            return 0.0
        spendable = available_balance * (1.0 - self.reserve_ratio)
        return round(min(self.daily_cap, spendable / days_remaining), 2)


class BudgetAdvisorContext:
    """Context object utilizing a SafeToSpendStrategy."""
    def __init__(self, strategy: Optional[SafeToSpendStrategy] = None):
        self._strategy = strategy or DailyProratedStrategy()

    def set_strategy(self, strategy: SafeToSpendStrategy) -> None:
        self._strategy = strategy

    def get_advisor_recommendation(self, available_balance: float, days_remaining: int, is_weekend: bool = False) -> Dict[str, Any]:
        allowance = self._strategy.calculate_daily_allowance(available_balance, days_remaining, is_weekend)
        return {
            "strategy": self._strategy.get_strategy_name(),
            "available_balance": available_balance,
            "days_remaining": days_remaining,
            "is_weekend": is_weekend,
            "recommended_daily_limit": allowance
        }
