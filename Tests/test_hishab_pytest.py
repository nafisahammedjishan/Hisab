# -*- coding: utf-8 -*-
"""
Hishab Pytest Test Suite: TDD & Mocking with Pytest Fixtures
Course: CSE 3205 - Software Engineering (RUET)
Author: Nafis A Jishan (Roll: 2203171, Section: C, Series: 22)

Demonstrates idiomatic Pytest capabilities:
1. Pytest Fixtures (@pytest.fixture) for dependency injection and state isolation
2. Parametrized Testing (@pytest.mark.parametrize) for boundary value analysis (BVA)
3. Idiomatic pythonic assertions (`assert`)
4. Mocking external dependencies (Database, Payment Gateways, Network SSE queues) via pytest-mock
5. Exception validation via `pytest.raises()`
"""

import os
import sys
import pytest
from datetime import date, datetime
from unittest.mock import Mock, MagicMock

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if BASE_DIR not in sys.path:
    sys.path.insert(0, BASE_DIR)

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
# PYTEST FIXTURES (STATE SETUP & TEARDOWN)
# ==============================================================================

@pytest.fixture(autouse=True)
def clean_database_singleton():
    """Autouse fixture resetting DatabaseManager singleton before and after each test."""
    DatabaseManager.reset_instance_for_testing()
    yield
    DatabaseManager.reset_instance_for_testing()


@pytest.fixture
def mock_bkash_sdk():
    """Fixture supplying a mocked bKash Merchant SDK."""
    sdk = Mock(spec=BKashLegacySDK)
    sdk.query_payment.return_value = {
        "trxStatus": "Completed",
        "trxID": "BKH_TEST_999",
        "amount": "2500.00",
        "currency": "BDT",
        "customerMsisdn": "01712345678",
        "dateTime": "20261128220000"
    }
    return sdk


@pytest.fixture
def mock_nagad_sdk():
    """Fixture supplying a mocked Nagad Direct Payment SDK."""
    sdk = Mock(spec=NagadLegacySDK)
    sdk.verify_order.return_value = {
        "status": "SUCCESS",
        "orderId": "NGD_TEST_888",
        "total_amount": 1800.0,
        "issuer_phone": "01887654321",
        "verification_time": "2026-11-28T22:00:00Z"
    }
    return sdk


@pytest.fixture
def mock_db_manager():
    """Fixture providing a mocked DatabaseManager with isolated SQLite cursor."""
    db_mgr = Mock(spec=DatabaseManager)
    conn = MagicMock()
    db_mgr.get_connection.return_value = conn
    return db_mgr, conn


@pytest.fixture
def financial_event_subject():
    """Fixture supplying an active FinancialEventSubject publisher."""
    return FinancialEventSubject()


# ==============================================================================
# 1. CREATIONAL PATTERNS: PYTEST UNIT TESTS
# ==============================================================================

def test_singleton_database_manager_identity():
    """Pytest verifies DatabaseManager maintains strict singleton identity across requests."""
    db1 = DatabaseManager("hishab_db1.db")
    db2 = DatabaseManager("hishab_db2.db")
    assert db1 is db2
    assert db1.db_path == "hishab_db1.db"


def test_singleton_app_config_currency_and_security():
    """Pytest verifies AppConfig enforces Bangladeshi currency and security defaults."""
    cfg = AppConfig()
    assert cfg.currency_symbol == "৳"
    assert cfg.currency_code == "BDT"
    assert cfg.min_password_len >= 8
    assert cfg.emergency_reserve_ratio == 0.10


@pytest.mark.parametrize("txn_type,expected_class,amount,expected_delta", [
    ("expense", ExpenseTransaction, 350.0, {"Cash": -350.0}),
    ("income", IncomeTransaction, 4500.0, {"bKash": +4500.0}),
])
def test_factory_creates_correct_polymorphic_transactions(txn_type, expected_class, amount, expected_delta):
    """Parametrized test verifying Factory Method polarity and class resolution."""
    acc = "Cash" if txn_type == "expense" else "bKash"
    cat = "Food" if txn_type == "expense" else "Tuition Income"
    txn = TransactionFactory.create_transaction(
        txn_type=txn_type,
        user_id=10,
        amount=amount,
        title="Test Transaction",
        category=cat,
        account=acc
    )
    assert isinstance(txn, expected_class)
    assert txn.get_type() == txn_type
    assert txn.calculate_wallet_delta() == expected_delta


def test_factory_transfer_dual_wallet_mutation():
    """Pytest verifies TransferTransaction mutates source and destination accounts atomically."""
    xfer = TransactionFactory.create_transaction(
        txn_type="transfer",
        user_id=1,
        amount=1500.0,
        title="ATM Cash Out",
        category="Transfer",
        account="Bank",
        to_account="Cash"
    )
    assert isinstance(xfer, TransferTransaction)
    assert xfer.calculate_wallet_delta() == {"Bank": -1500.0, "Cash": +1500.0}
    d = xfer.to_dict()
    assert d["to_account"] == "Cash"


@pytest.mark.parametrize("invalid_args", [
    ("expense", 1, -100.0, "Negative", "Food", "Cash", None),
    ("income", 1, 0.0, "Zero", "Income", "Cash", None),
    ("transfer", 1, 500.0, "Missing Dest", "Transfer", "Cash", None),
    ("transfer", 1, 500.0, "Same Account", "Transfer", "Cash", "Cash"),
    ("invalid_type", 1, 500.0, "Unknown", "Food", "Cash", None)
])
def test_factory_validation_raises_value_errors(invalid_args):
    """Pytest verifies input validation raises ValueError on corrupt domain parameters."""
    t_type, uid, amt, title, cat, acc, to_acc = invalid_args
    with pytest.raises(ValueError):
        TransactionFactory.create_transaction(
            txn_type=t_type,
            user_id=uid,
            amount=amt,
            title=title,
            category=cat,
            account=acc,
            to_account=to_acc
        )


# ==============================================================================
# 2. STRUCTURAL PATTERNS: PYTEST MOCK TESTS
# ==============================================================================

def test_bkash_adapter_with_mocked_sdk(mock_bkash_sdk):
    """MOCK: Pytest uses mock_bkash_sdk fixture to verify bKash payment verification."""
    adapter = BKashAdapter(sdk=mock_bkash_sdk)
    receipt = adapter.verify_transaction(trx_id="BKH_TEST_999", expected_amount=2500.0)

    mock_bkash_sdk.query_payment.assert_called_once_with("BKH_TEST_999")
    assert receipt["verified"] is True
    assert receipt["provider"] == "bKash"
    assert receipt["amount"] == 2500.0
    assert receipt["sender"] == "01712345678"
    assert receipt["status"] == "VERIFIED"


def test_bkash_adapter_detects_amount_fraud(mock_bkash_sdk):
    """MOCK: Pytest verifies adapter detects amount manipulation."""
    adapter = BKashAdapter(sdk=mock_bkash_sdk)
    # SDK returns 2500.00, but student claims 10000.00
    receipt = adapter.verify_transaction(trx_id="BKH_TEST_999", expected_amount=10000.0)
    assert receipt["verified"] is False
    assert receipt["status"] == "MISMATCH_OR_FAILED"


def test_nagad_adapter_with_mocked_sdk(mock_nagad_sdk):
    """MOCK: Pytest uses mock_nagad_sdk fixture to verify Nagad direct payment verification."""
    adapter = NagadAdapter(sdk=mock_nagad_sdk)
    receipt = adapter.verify_transaction(trx_id="NGD_TEST_888", expected_amount=1800.0)

    mock_nagad_sdk.verify_order.assert_called_once_with("NGD_TEST_888")
    assert receipt["verified"] is True
    assert receipt["provider"] == "Nagad"
    assert receipt["amount"] == 1800.0


def test_financial_reporting_facade_clean_slate_with_mock(mock_db_manager):
    """MOCK: Pytest isolates SQLite DB to test zero-state clean workspace logic."""
    db_mgr, conn = mock_db_manager

    cur_wallets = MagicMock()
    cur_wallets.fetchall.return_value = [{"name": "Cash", "balance": 0.0}]

    cur_life = MagicMock()
    cur_life.fetchone.return_value = {"life_inc": 0.0, "life_exp": 0.0}

    cur_mon = MagicMock()
    cur_mon.fetchone.return_value = {"mon_inc": 0.0, "mon_exp": 0.0}

    conn.execute.side_effect = [cur_wallets, cur_life, cur_mon]

    facade = FinancialReportingFacade(db_manager=db_mgr)
    overview = facade.get_user_overview(user_id=1, today=date(2026, 11, 28))

    assert overview["is_clean_slate"] is True
    assert overview["total_balance"] == 0.0
    assert overview["month_savings"] == 0.0
    assert overview["savings_rate_pct"] == 0.0
    assert overview["safe_daily_limit"] == 0.0


def test_financial_reporting_facade_category_breakdown_with_mock(mock_db_manager):
    """MOCK: Pytest verifies category aggregation and percentage distribution."""
    db_mgr, conn = mock_db_manager

    cur = MagicMock()
    cur.fetchall.return_value = [
        {"category": "Food", "total": 4500.0},
        {"category": "Accommodation", "total": 1500.0}
    ]
    conn.execute.return_value = cur

    facade = FinancialReportingFacade(db_manager=db_mgr)
    breakdown = facade.get_category_breakdown(user_id=1, month_str="2026-11")

    assert len(breakdown) == 2
    assert breakdown[0]["category"] == "Food"
    assert breakdown[0]["percentage"] == 75.0
    assert breakdown[1]["category"] == "Accommodation"
    assert breakdown[1]["percentage"] == 25.0


# ==============================================================================
# 3. BEHAVIORAL PATTERNS: PYTEST OBSERVER & STRATEGY TESTS
# ==============================================================================

def test_observer_publish_subscribe_lifecycle(financial_event_subject):
    """Pytest verifies attachment, notification, and detachment of observers."""
    obs1 = Mock(spec=FinancialObserver)
    obs2 = Mock(spec=FinancialObserver)

    financial_event_subject.attach(obs1)
    financial_event_subject.attach(obs2)

    payload = {"amount": 750.0, "type": "expense"}
    financial_event_subject.notify("transaction_created", user_id=42, payload=payload)

    obs1.on_financial_event.assert_called_once_with("transaction_created", 42, payload)
    obs2.on_financial_event.assert_called_once_with("transaction_created", 42, payload)

    financial_event_subject.detach(obs1)
    financial_event_subject.notify("transaction_deleted", user_id=42, payload={"id": 5})

    assert obs1.on_financial_event.call_count == 1
    assert obs2.on_financial_event.call_count == 2


def test_sse_live_stream_observer_mocked_network_queue(financial_event_subject):
    """MOCK: Pytest isolates SSE socket queue to test real-time event broadcasting."""
    mock_broadcaster = Mock()
    sse_obs = SSELiveStreamObserver(sse_broadcaster=mock_broadcaster)

    financial_event_subject.attach(sse_obs)
    event_data = {"transaction_id": 204, "amount": 600.0, "type": "expense"}
    financial_event_subject.notify("transaction_created", user_id=7, payload=event_data)

    mock_broadcaster.assert_called_once_with(7, "transaction_created", event_data)
    assert len(sse_obs.broadcast_history) == 1


@pytest.mark.parametrize("spent,limit,expected_level,expected_alert_count", [
    (850.0, 1000.0, "WARNING", 1),
    (1150.0, 1000.0, "DANGER", 1),
    (500.0, 1000.0, None, 0)
])
def test_budget_alert_thresholds_with_mock_db(mock_db_manager, spent, limit, expected_level, expected_alert_count):
    """MOCK & PARAMETRIZE: Pytest verifies 80% WARNING and 100% DANGER budget limits."""
    db_mgr, conn = mock_db_manager
    cur = MagicMock()
    cur.fetchone.return_value = {"limit_amount": limit, "total_spent": spent}
    conn.execute.return_value = cur

    alert_obs = BudgetAlertObserver(db_manager=db_mgr)
    alert_obs.on_financial_event("transaction_created", user_id=1, payload={
        "type": "expense",
        "category": "Food",
        "amount": 200.0,
        "date": "2026-11-28"
    })

    assert len(alert_obs.dispatched_alerts) == expected_alert_count
    if expected_level:
        assert alert_obs.dispatched_alerts[0]["level"] == expected_level


def test_audit_log_observer_records_trail():
    """Pytest verifies AuditLogObserver appends immutable chronological events."""
    audit = AuditLogObserver()
    audit.on_financial_event("transaction_created", 1, {"amount": 200, "type": "expense"})
    audit.on_financial_event("transaction_deleted", 1, {"amount": 200, "type": "expense"})

    assert len(audit.audit_log) == 2
    assert audit.audit_log[0]["event"] == "transaction_created"
    assert audit.audit_log[1]["event"] == "transaction_deleted"


@pytest.mark.parametrize("strategy,balance,days,is_weekend,expected_allowance", [
    (DailyProratedStrategy(), 6000.0, 10, False, 600.0),
    (DailyProratedStrategy(), 0.0, 10, False, 0.0),
    (DailyProratedStrategy(), 6000.0, 0, False, 0.0),
    (ConservativeBufferStrategy(reserve_ratio=0.15), 6000.0, 10, False, 510.0),
    (WeekendWeightedStrategy(), 6000.0, 10, False, 600.0)
])
def test_safe_to_spend_strategy_calculations(strategy, balance, days, is_weekend, expected_allowance):
    """PARAMETRIZED: Pytest verifies daily spending limit strategy math and boundary guards."""
    res = strategy.calculate_daily_allowance(balance, days, is_weekend)
    assert res == expected_allowance


def test_budget_advisor_context_dynamic_strategy_swap():
    """Pytest verifies runtime strategy switching in BudgetAdvisorContext."""
    ctx = BudgetAdvisorContext(DailyProratedStrategy())
    rec1 = ctx.get_advisor_recommendation(available_balance=4000.0, days_remaining=10)
    assert rec1["recommended_daily_limit"] == 400.0

    # Swap strategy at runtime
    ctx.set_strategy(ConservativeBufferStrategy(reserve_ratio=0.25))
    rec2 = ctx.get_advisor_recommendation(available_balance=4000.0, days_remaining=10)
    # 4000 * 0.75 / 10 = 300.0
    assert rec2["recommended_daily_limit"] == 300.0
