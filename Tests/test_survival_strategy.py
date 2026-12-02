# -*- coding: utf-8 -*-
"""TDD (red first): tests written before SurvivalModeStrategy existed."""
import pytest

from core.patterns import BudgetAdvisorContext, SurvivalModeStrategy


@pytest.mark.parametrize("balance,days,expected", [
    (6000.0, 10, 150.0),   # 6000*0.75/10 = 450 -> capped at 150
    (800.0, 10, 60.0),     # 800*0.75/10 = 60 -> below the cap
    (0.0, 10, 0.0),        # boundary: empty wallet
    (500.0, 0, 0.0),       # boundary: no days left
])
def test_survival_mode_daily_limit(balance, days, expected):
    assert SurvivalModeStrategy().calculate_daily_allowance(balance, days) == expected


def test_survival_mode_plugs_into_existing_context():
    ctx = BudgetAdvisorContext()
    ctx.set_strategy(SurvivalModeStrategy(daily_cap=100.0))
    rec = ctx.get_advisor_recommendation(available_balance=4000.0, days_remaining=10)
    assert rec["recommended_daily_limit"] == 100.0
    assert rec["strategy"].startswith("Survival Mode")
