# -*- coding: utf-8 -*-
"""EXPERIMENT: accept Bitcoin/USDT top-ups through the PaymentGateway interface.
(Submitted as a PR for review; see the review comments before merging.)"""
from typing import Any, Dict

from core.patterns import PaymentGateway


class CryptoWalletAdapter(PaymentGateway):
    """Adapts a crypto exchange API to Hishab's PaymentGateway."""
    def __init__(self, exchange_client=None, usd_to_bdt: float = 120.0):
        self.client = exchange_client
        self.usd_to_bdt = usd_to_bdt

    def get_provider_name(self) -> str:
        return "Crypto (BTC/USDT)"

    def verify_transaction(self, trx_id: str, expected_amount: float) -> Dict[str, Any]:
        tx = self.client.get_transaction(trx_id)
        amount_bdt = float(tx["amount_usd"]) * self.usd_to_bdt
        ok = tx["confirmations"] >= 3 and abs(amount_bdt - expected_amount) < 1.0
        return {"verified": ok, "provider": self.get_provider_name(),
                "transaction_id": trx_id, "amount": amount_bdt,
                "status": "VERIFIED" if ok else "MISMATCH_OR_FAILED"}
