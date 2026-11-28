# -*- coding: utf-8 -*-
"""
Hishab Test-Driven Development (TDD) Suite with External Dependency Mocks
Course: CSE 3205 - Software Engineering (RUET)
Author: Nafis A Jishan (Roll: 2203171, Section: C, Series: 22)

Demonstrates:
1. Test-Driven Development (TDD) lifecycle for core financial domain models
2. External dependency isolation using unittest.mock:
   - Database isolation (Mocking SQLite connections and cursors)
   - Network / SSE queue isolation (Mocking SSE broadcast streams)
   - Payment Gateway isolation (Mocking bKash / Nagad HTTP API responses)
   - Alert notification isolation
3. Verification of 6 GoF Design Patterns across 3 categories.
"""

import os
import sys
BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if BASE_DIR not in sys.path:
    sys.path.insert(0, BASE_DIR)

import unittest
from unittest.mock import Mock, MagicMock, patch
from datetime import date, datetime
import sqlite3

from core.patterns import (
    DatabaseManager,
    AppConfig,
    TransactionFactory,
    ExpenseTransaction,
    IncomeTransaction,
    TransferTransaction,
    PaymentGateway,
    BKashAdapter,
    NagadAdapter,
    BKashLegacySDK,
    NagadLegacySDK,
    FinancialReportingFacade,
    FinancialObserver,
    FinancialEventSubject,
    BudgetAlertObserver,
    SSELiveStreamObserver,
    AuditLogObserver,
    SafeToSpendStrategy,
    DailyProratedStrategy,
    ConservativeBufferStrategy,
    WeekendWeightedStrategy,
    BudgetAdvisorContext
)


# ==============================================================================
# SECTION 1: CREATIONAL DESIGN PATTERN TESTS (TDD)
# ==============================================================================

class TestCreationalPatterns(unittest.TestCase):
    """Unit tests for Singleton and Factory Method patterns."""

    def setUp(self):
        DatabaseManager.reset_instance_for_testing()

    def tearDown(self):
        DatabaseManager.reset_instance_for_testing()

    def test_database_manager_singleton_identity(self):
        """Verifies DatabaseManager enforces exactly one instance across calls."""
        mgr1 = DatabaseManager("test_db1.db")
        mgr2 = DatabaseManager("test_db2.db")
        self.assertIs(mgr1, mgr2, "DatabaseManager should maintain strict singleton identity.")
        self.assertEqual(mgr1.db_path, "test_db1.db", "First initialized db_path should be retained.")

    def test_app_config_singleton_invariants(self):
        """Verifies AppConfig singleton defaults for Bangladeshi currency and security."""
        cfg1 = AppConfig()
        cfg2 = AppConfig()
        self.assertIs(cfg1, cfg2, "AppConfig must be a singleton.")
        self.assertEqual(cfg1.currency_symbol, "৳")
        self.assertEqual(cfg1.currency_code, "BDT")
        self.assertGreaterEqual(cfg1.min_password_len, 8)

    def test_database_manager_real_connection_and_close(self):
        """Verifies DatabaseManager creates active connection and closes properly."""
        mgr = DatabaseManager(":memory:")
        conn = mgr.get_connection()
        self.assertIsNotNone(conn)
        # Execute basic query
        cur = conn.execute("SELECT 1 as num")
        self.assertEqual(cur.fetchone()["num"], 1)
        mgr.close_connection()
        # Closing when none
        mgr.close_connection()

    def test_transaction_to_dict_serialization(self):
        """Verifies to_dict serialization for all transaction types."""
        exp = TransactionFactory.create_transaction("expense", 1, 100, "Snack", "Food", "Cash")
        d_exp = exp.to_dict()
        self.assertEqual(d_exp["type"], "expense")
        self.assertEqual(d_exp["amount"], 100.0)

        inc = TransactionFactory.create_transaction("income", 1, 2000, "Allowance", "Family Allowance", "bKash")
        d_inc = inc.to_dict()
        self.assertEqual(d_inc["type"], "income")

        xfer = TransactionFactory.create_transaction("transfer", 1, 500, "Xfer", "Transfer", "bKash", to_account="Cash")
        d_xfer = xfer.to_dict()
        self.assertEqual(d_xfer["type"], "transfer")
        self.assertEqual(d_xfer["to_account"], "Cash")

    def test_factory_creates_expense_transaction_with_wallet_debit(self):
        """TDD: Factory creates ExpenseTransaction which computes correct debit delta."""
        txn = TransactionFactory.create_transaction(
            txn_type="expense",
            user_id=101,
            amount=250.0,
            title="Dining Hall Meal",
            category="Food",
            account="Cash",
            date_str="2026-11-28"
        )
        self.assertIsInstance(txn, ExpenseTransaction)
        self.assertEqual(txn.get_type(), "expense")
        self.assertEqual(txn.amount, 250.0)
        self.assertEqual(txn.category, "Food")
        # Wallet delta must be negative (debit)
        delta = txn.calculate_wallet_delta()
        self.assertEqual(delta, {"Cash": -250.0})

    def test_factory_creates_income_transaction_with_wallet_credit(self):
        """TDD: Factory creates IncomeTransaction which computes correct credit delta."""
        txn = TransactionFactory.create_transaction(
            txn_type="income",
            user_id=101,
            amount=5000.0,
            title="Tuition Stipend",
            category="Tuition Income",
            account="bKash",
            date_str="2026-11-28"
        )
        self.assertIsInstance(txn, IncomeTransaction)
        self.assertEqual(txn.get_type(), "income")
        self.assertEqual(txn.amount, 5000.0)
        # Wallet delta must be positive (credit)
        delta = txn.calculate_wallet_delta()
        self.assertEqual(delta, {"bKash": +5000.0})

    def test_factory_creates_transfer_transaction_dual_wallet_mutation(self):
        """TDD: Factory creates TransferTransaction mutating two wallets atomically."""
        txn = TransactionFactory.create_transaction(
            txn_type="transfer",
            user_id=101,
            amount=1000.0,
            title="Cash Out from bKash",
            category="Transfer",
            account="bKash",
            to_account="Cash",
            date_str="2026-11-28"
        )
        self.assertIsInstance(txn, TransferTransaction)
        self.assertEqual(txn.get_type(), "transfer")
        delta = txn.calculate_wallet_delta()
        # Source debited, destination credited
        self.assertEqual(delta, {"bKash": -1000.0, "Cash": +1000.0})

    def test_factory_validation_errors(self):
        """TDD: Factory rejects non-positive amounts and circular transfers."""
        # Non-positive amount
        with self.assertRaises(ValueError):
            TransactionFactory.create_transaction("expense", 1, -50.0, "Invalid", "Food", "Cash")

        with self.assertRaises(ValueError):
            TransactionFactory.create_transaction("income", 1, 0.0, "Zero", "Other Income", "Cash")

        # Missing or identical to_account in transfer
        with self.assertRaises(ValueError):
            TransactionFactory.create_transaction("transfer", 1, 100.0, "No Dest", "Transfer", "Cash")

        with self.assertRaises(ValueError):
            TransactionFactory.create_transaction("transfer", 1, 100.0, "Same", "Transfer", "Cash", to_account="Cash")

        # Unsupported type
        with self.assertRaises(ValueError):
            TransactionFactory.create_transaction("unsupported_type", 1, 100.0, "Err", "Food", "Cash")


# ==============================================================================
# SECTION 2: STRUCTURAL DESIGN PATTERN TESTS WITH MOCKS
# ==============================================================================

class TestStructuralPatternsWithMocks(unittest.TestCase):
    """Unit tests for Adapter and Facade patterns using unittest.mock."""

    def test_bkash_adapter_with_mocked_sdk_success(self):
        """MOCK: Isolates external bKash payment API via mocked SDK response."""
        mock_sdk = Mock(spec=BKashLegacySDK)
        mock_sdk.query_payment.return_value = {
            "trxStatus": "Completed",
            "trxID": "BKH9827364",
            "amount": "1200.00",
            "currency": "BDT",
            "customerMsisdn": "01700123456",
            "dateTime": "20261128120000"
        }

        adapter = BKashAdapter(sdk=mock_sdk)
        result = adapter.verify_transaction(trx_id="BKH9827364", expected_amount=1200.0)

        # Verify SDK was queried with exact transaction ID
        mock_sdk.query_payment.assert_called_once_with("BKH9827364")

        # Verify standardized adapter output
        self.assertTrue(result["verified"])
        self.assertEqual(result["provider"], "bKash")
        self.assertEqual(result["transaction_id"], "BKH9827364")
        self.assertEqual(result["amount"], 1200.0)
        self.assertEqual(result["status"], "VERIFIED")

    def test_bkash_adapter_with_mocked_sdk_amount_mismatch(self):
        """MOCK: Verifies adapter detects fraud / mismatched transaction amounts."""
        mock_sdk = Mock(spec=BKashLegacySDK)
        mock_sdk.query_payment.return_value = {
            "trxStatus": "Completed",
            "trxID": "BKH_FRAUD",
            "amount": "50.00",  # Expected was 5000.00
            "currency": "BDT"
        }

        adapter = BKashAdapter(sdk=mock_sdk)
        result = adapter.verify_transaction(trx_id="BKH_FRAUD", expected_amount=5000.0)

        self.assertFalse(result["verified"])
        self.assertEqual(result["status"], "MISMATCH_OR_FAILED")

    def test_nagad_adapter_with_mocked_sdk_success(self):
        """MOCK: Isolates external Nagad direct payment API via mocked SDK."""
        mock_sdk = Mock(spec=NagadLegacySDK)
        mock_sdk.verify_order.return_value = {
            "status": "SUCCESS",
            "orderId": "NGD882731",
            "total_amount": 750.0,
            "issuer_phone": "01811223344"
        }

        adapter = NagadAdapter(sdk=mock_sdk)
        result = adapter.verify_transaction(trx_id="NGD882731", expected_amount=750.0)

        mock_sdk.verify_order.assert_called_once_with("NGD882731")
        self.assertTrue(result["verified"])
        self.assertEqual(result["provider"], "Nagad")
        self.assertEqual(result["amount"], 750.0)

    def test_financial_facade_clean_slate_with_mocked_database(self):
        """MOCK: Isolates SQLite database to test zero-state clean slate logic."""
        mock_db_mgr = Mock(spec=DatabaseManager)
        mock_conn = MagicMock()
        mock_db_mgr.get_connection.return_value = mock_conn

        # Mock query 1: wallets (all zero)
        mock_cur1 = MagicMock()
        mock_cur1.fetchall.return_value = [
            {"name": "Cash", "balance": 0.0},
            {"name": "bKash", "balance": 0.0}
        ]

        # Mock query 2: lifetime totals (0, 0)
        mock_cur2 = MagicMock()
        mock_cur2.fetchone.return_value = {"life_inc": 0.0, "life_exp": 0.0}

        # Mock query 3: month totals (0, 0)
        mock_cur3 = MagicMock()
        mock_cur3.fetchone.return_value = {"mon_inc": 0.0, "mon_exp": 0.0}

        mock_conn.execute.side_effect = [mock_cur1, mock_cur2, mock_cur3]

        facade = FinancialReportingFacade(db_manager=mock_db_mgr)
        overview = facade.get_user_overview(user_id=42, today=date(2026, 11, 28))

        self.assertTrue(overview["is_clean_slate"])
        self.assertEqual(overview["total_balance"], 0.0)
        self.assertEqual(overview["month_income"], 0.0)
        self.assertEqual(overview["month_expense"], 0.0)
        self.assertEqual(overview["month_savings"], 0.0)
        self.assertEqual(overview["savings_rate_pct"], 0.0)  # Safe from division by zero
        self.assertEqual(overview["safe_daily_limit"], 0.0)

    def test_financial_facade_monthly_safe_to_spend_with_mocked_database(self):
        """MOCK: Verifies monthly savings rate and safe-to-spend calculation with active finances."""
        mock_db_mgr = Mock(spec=DatabaseManager)
        mock_conn = MagicMock()
        mock_db_mgr.get_connection.return_value = mock_conn

        # Wallets: ৳10,000 in bKash, ৳2,000 in Cash = ৳12,000 total
        mock_cur1 = MagicMock()
        mock_cur1.fetchall.return_value = [
            {"name": "bKash", "balance": 10000.0},
            {"name": "Cash", "balance": 2000.0}
        ]

        # Lifetime: ৳30,000 income, ৳18,000 expense
        mock_cur2 = MagicMock()
        mock_cur2.fetchone.return_value = {"life_inc": 30000.0, "life_exp": 18000.0}

        # Month: ৳20,000 income, ৳8,000 expense -> ৳12,000 net savings (60% savings rate)
        mock_cur3 = MagicMock()
        mock_cur3.fetchone.return_value = {"mon_inc": 20000.0, "mon_exp": 8000.0}

        mock_conn.execute.side_effect = [mock_cur1, mock_cur2, mock_cur3]

        facade = FinancialReportingFacade(db_manager=mock_db_mgr)
        # Date: Nov 25, 2026 (November has 30 days -> 30 - 25 + 1 = 6 remaining days)
        overview = facade.get_user_overview(user_id=42, today=date(2026, 11, 25))

        self.assertFalse(overview["is_clean_slate"])
        self.assertEqual(overview["total_balance"], 12000.0)
        self.assertEqual(overview["month_savings"], 12000.0)
        self.assertEqual(overview["savings_rate_pct"], 60.0)
        self.assertEqual(overview["remaining_days"], 6)
        # Safe daily = 12000 / 6 = 2000.0
        self.assertEqual(overview["safe_daily_limit"], 2000.0)

    def test_financial_facade_category_breakdown_with_mocked_db(self):
        """MOCK: Verifies category breakdown percentage calculations with and without month filter."""
        mock_db_mgr = Mock(spec=DatabaseManager)
        mock_conn = MagicMock()
        mock_db_mgr.get_connection.return_value = mock_conn

        # Mock rows: Food 3000, Accommodation 2000 (Total = 5000: Food 60%, Accom 40%)
        mock_cur = MagicMock()
        mock_cur.fetchall.return_value = [
            {"category": "Food", "total": 3000.0},
            {"category": "Accommodation", "total": 2000.0}
        ]
        mock_conn.execute.return_value = mock_cur

        facade = FinancialReportingFacade(db_manager=mock_db_mgr)
        breakdown = facade.get_category_breakdown(user_id=10, month_str="2026-11")

        self.assertEqual(len(breakdown), 2)
        self.assertEqual(breakdown[0]["category"], "Food")
        self.assertEqual(breakdown[0]["percentage"], 60.0)
        self.assertEqual(breakdown[1]["category"], "Accommodation")
        self.assertEqual(breakdown[1]["percentage"], 40.0)

    def test_default_sdks_and_adapter_initialization(self):
        """Verifies adapters work with default SDKs and return verified status."""
        bkash = BKashAdapter()
        res_b = bkash.verify_transaction("BKH123", 1500.0)
        self.assertTrue(res_b["verified"])
        self.assertEqual(bkash.get_provider_name(), "bKash")

        nagad = NagadAdapter()
        res_n = nagad.verify_transaction("NGD123", 1500.0)
        self.assertTrue(res_n["verified"])
        self.assertEqual(nagad.get_provider_name(), "Nagad")


# ==============================================================================
# SECTION 3: BEHAVIORAL DESIGN PATTERN TESTS WITH MOCKS
# ==============================================================================

class TestBehavioralPatternsWithMocks(unittest.TestCase):
    """Unit tests for Observer and Strategy patterns with external mocks."""

    def test_observer_attachment_and_broadcast(self):
        """Verifies FinancialEventSubject correctly attaches, notifies, and detaches observers."""
        subject = FinancialEventSubject()
        mock_observer1 = Mock(spec=FinancialObserver)
        mock_observer2 = Mock(spec=FinancialObserver)

        subject.attach(mock_observer1)
        subject.attach(mock_observer2)

        # Notify
        payload = {"amount": 500.0, "type": "expense"}
        subject.notify("transaction_created", user_id=1, payload=payload)

        mock_observer1.on_financial_event.assert_called_once_with("transaction_created", 1, payload)
        mock_observer2.on_financial_event.assert_called_once_with("transaction_created", 1, payload)

        # Detach observer 1
        subject.detach(mock_observer1)
        subject.notify("transaction_deleted", user_id=1, payload={"id": 99})

        self.assertEqual(mock_observer1.on_financial_event.call_count, 1)
        self.assertEqual(mock_observer2.on_financial_event.call_count, 2)

    def test_observer_exception_resilience(self):
        """Verifies that an error in one observer does not break notification of others."""
        subject = FinancialEventSubject()
        faulty_observer = Mock(spec=FinancialObserver)
        faulty_observer.on_financial_event.side_effect = RuntimeError("Observer network timeout")
        healthy_observer = Mock(spec=FinancialObserver)

        subject.attach(faulty_observer)
        subject.attach(healthy_observer)

        subject.notify("transaction_created", user_id=1, payload={"amount": 100})
        # Healthy observer must still receive notification
        healthy_observer.on_financial_event.assert_called_once()

    def test_sse_live_stream_observer_with_mocked_network_queue(self):
        """MOCK: Isolates SSE network socket queue to test reactive event pushing."""
        mock_broadcaster = Mock()
        sse_observer = SSELiveStreamObserver(sse_broadcaster=mock_broadcaster)

        subject = FinancialEventSubject()
        subject.attach(sse_observer)

        test_payload = {"transaction_id": 105, "amount": 350.0, "type": "expense"}
        subject.notify("transaction_created", user_id=99, payload=test_payload)

        # Verify broadcaster received packet for network dispatch
        mock_broadcaster.assert_called_once_with(99, "transaction_created", test_payload)
        self.assertEqual(len(sse_observer.broadcast_history), 1)

    def test_budget_alert_observer_warning_and_danger_thresholds_with_mock_db(self):
        """MOCK: Isolates database to test 80% warning and 100% danger alert triggering."""
        mock_db_mgr = Mock(spec=DatabaseManager)
        mock_conn = MagicMock()
        mock_db_mgr.get_connection.return_value = mock_conn

        # Scenario 1: 85% spent (850 / 1000) -> WARNING
        mock_cur_warning = MagicMock()
        mock_cur_warning.fetchone.return_value = {"limit_amount": 1000.0, "total_spent": 850.0}

        mock_conn.execute.return_value = mock_cur_warning

        alert_obs = BudgetAlertObserver(db_manager=mock_db_mgr)
        alert_obs.on_financial_event("transaction_created", user_id=5, payload={
            "type": "expense",
            "category": "Food",
            "amount": 150.0,
            "date": "2026-11-28"
        })

        self.assertEqual(len(alert_obs.dispatched_alerts), 1)
        self.assertEqual(alert_obs.dispatched_alerts[0]["level"], "WARNING")
        self.assertEqual(alert_obs.dispatched_alerts[0]["percentage"], 85.0)

        # Scenario 2: 110% spent (1100 / 1000) -> DANGER
        mock_cur_danger = MagicMock()
        mock_cur_danger.fetchone.return_value = {"limit_amount": 1000.0, "total_spent": 1100.0}
        mock_conn.execute.return_value = mock_cur_danger

        alert_obs.on_financial_event("transaction_created", user_id=5, payload={
            "type": "expense",
            "category": "Food",
            "amount": 250.0,
            "date": "2026-11-28"
        })

        self.assertEqual(len(alert_obs.dispatched_alerts), 2)
        self.assertEqual(alert_obs.dispatched_alerts[1]["level"], "DANGER")
        self.assertEqual(alert_obs.dispatched_alerts[1]["percentage"], 110.0)

    def test_audit_log_observer_records_immutable_trail(self):
        """Verifies AuditLogObserver maintains an audit trail of transactions."""
        audit_obs = AuditLogObserver()
        audit_obs.on_financial_event("transaction_created", user_id=7, payload={"amount": 450, "type": "expense"})
        audit_obs.on_financial_event("transaction_deleted", user_id=7, payload={"amount": 450, "type": "expense"})

        self.assertEqual(len(audit_obs.audit_log), 2)
        self.assertEqual(audit_obs.audit_log[0]["event"], "transaction_created")
        self.assertEqual(audit_obs.audit_log[1]["event"], "transaction_deleted")

    def test_safe_to_spend_strategies(self):
        """Verifies Strategy pattern algorithms for daily allowance calculation."""
        # 1. Daily Prorated Strategy
        prorated = DailyProratedStrategy()
        # ৳6,000 over 10 days = ৳600.0/day
        self.assertEqual(prorated.calculate_daily_allowance(6000.0, 10), 600.0)
        # Edge cases: 0 days or 0 balance
        self.assertEqual(prorated.calculate_daily_allowance(6000.0, 0), 0.0)
        self.assertEqual(prorated.calculate_daily_allowance(0.0, 10), 0.0)
        self.assertEqual(prorated.calculate_daily_allowance(-100.0, 10), 0.0)
        self.assertEqual(prorated.get_strategy_name(), "Daily Prorated")

        # 2. Conservative Buffer Strategy (15% reserve)
        # ৳6,000 * 0.85 = ৳5,100 / 10 days = ৳510.0/day
        conservative = ConservativeBufferStrategy(reserve_ratio=0.15)
        self.assertEqual(conservative.calculate_daily_allowance(6000.0, 10), 510.0)
        self.assertEqual(conservative.calculate_daily_allowance(0.0, 10), 0.0)
        self.assertEqual(conservative.calculate_daily_allowance(6000.0, 0), 0.0)
        self.assertIn("Conservative", conservative.get_strategy_name())

        # 3. Weekend Weighted Strategy (1.5x on weekends)
        weekend_strat = WeekendWeightedStrategy()
        # Weekday: base = 6000 / 10 = 600
        weekday_allowance = weekend_strat.calculate_daily_allowance(6000.0, 10, is_weekend=False)
        self.assertEqual(weekday_allowance, 600.0)
        # Weekend: 6000 / 10.5 * 1.5 ~= 857.14
        weekend_allowance = weekend_strat.calculate_daily_allowance(6000.0, 10, is_weekend=True)
        self.assertGreater(weekend_allowance, weekday_allowance)
        self.assertEqual(weekend_strat.calculate_daily_allowance(0.0, 10), 0.0)
        self.assertEqual(weekend_strat.calculate_daily_allowance(6000.0, 0), 0.0)
        self.assertIn("Weekend Weighted", weekend_strat.get_strategy_name())

    def test_budget_alert_observer_ignores_non_expense(self):
        """Verifies BudgetAlertObserver ignores income and deletion events."""
        alert_obs = BudgetAlertObserver()
        alert_obs.on_financial_event("transaction_created", 1, {"type": "income", "amount": 500})
        alert_obs.on_financial_event("transaction_deleted", 1, {"id": 10})
        self.assertEqual(len(alert_obs.dispatched_alerts), 0)

    def test_budget_advisor_context_dynamic_switching(self):
        """Verifies runtime strategy switching within BudgetAdvisorContext."""
        context = BudgetAdvisorContext(DailyProratedStrategy())
        res1 = context.get_advisor_recommendation(available_balance=3000.0, days_remaining=10)
        self.assertEqual(res1["recommended_daily_limit"], 300.0)

        # Switch to Conservative Strategy at runtime
        context.set_strategy(ConservativeBufferStrategy(reserve_ratio=0.20))
        res2 = context.get_advisor_recommendation(available_balance=3000.0, days_remaining=10)
        # 3000 * 0.80 / 10 = 240.0
        self.assertEqual(res2["recommended_daily_limit"], 240.0)


# ==============================================================================
# MAIN TEST RUNNER
# ==============================================================================

if __name__ == "__main__":
    unittest.main(verbosity=2)
