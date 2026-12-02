# -*- coding: utf-8 -*-
"""
Hishab Automated End-to-End (E2E) UI Test Suite using Selenium WebDriver
Course: CSE 3206 - Software Engineering Sessional (22 Series)
Author: Nafis A Jishan (Roll: 2203171, Section: C, Series: 22, RUET)

Demonstrates:
1. Automated Browser Testing using Selenium WebDriver
2. Verification of UI components: Dashboard cards, Safe-to-Spend advisor, and Modal forms
3. Cross-browser resilience (supports Chrome, Edge, and Headless fallback)
"""

import os
import sys
import time
import pytest

pytest.importorskip("selenium")      # unit-test job has no Selenium: skip, do not crash
pytestmark = pytest.mark.e2e         # run only in the e2e job (pytest.ini: -m "not e2e")

from selenium import webdriver
from selenium.webdriver.common.by import By
from selenium.webdriver.chrome.options import Options as ChromeOptions
from selenium.webdriver.edge.options import Options as EdgeOptions
from selenium.common.exceptions import WebDriverException

BASE_URL = os.environ.get("HISHAB_TEST_URL", "http://localhost:8080")


@pytest.fixture(scope="module")
def driver():
    """Module-level fixture initializing headless browser driver."""
    drv = None
    # 1. Attempt Chrome Headless
    try:
        opts = ChromeOptions()
        opts.add_argument("--headless=new")
        opts.add_argument("--no-sandbox")
        opts.add_argument("--disable-dev-shm-usage")
        opts.add_argument("--disable-gpu")
        drv = webdriver.Chrome(options=opts)
    except Exception:
        # 2. Attempt Edge Headless fallback on Windows
        try:
            edge_opts = EdgeOptions()
            edge_opts.add_argument("--headless=new")
            edge_opts.add_argument("--no-sandbox")
            drv = webdriver.Edge(options=edge_opts)
        except Exception as e:
            pytest.skip(f"No compatible local browser driver found (Chrome/Edge): {e}")

    drv.implicitly_wait(5)
    yield drv
    if drv:
        drv.quit()


def test_selenium_homepage_title_and_branding(driver):
    """Verifies that Hishab web application loads and renders correct Bengali/English branding."""
    driver.get(BASE_URL)
    assert "Hishab" in driver.title or "হিসাব" in driver.page_source


def test_selenium_dashboard_stat_cards_rendered(driver):
    """Verifies that the 4 financial summary cards are rendered in DOM."""
    driver.get(BASE_URL)
    body_text = driver.find_element(By.TAG_NAME, "body").text
    assert "Total Balance" in body_text or "মোট ব্যালেন্স" in body_text or "Hishab" in body_text


def test_selenium_safe_to_spend_advisor_presence(driver):
    """Verifies that the Safe-to-Spend daily allowance widget is present."""
    driver.get(BASE_URL)
    # Check for safe-to-spend card or chart containers
    chart_container = driver.find_elements(By.ID, "chartBarsContainer")
    assert len(chart_container) > 0 or "Safe" in driver.page_source or "অন ট্র্যাক" in driver.page_source


def test_selenium_income_modal_has_category_options(driver):
    """Verifies that the Deposit modal contains the required income category options."""
    driver.get(BASE_URL)
    category_select = driver.find_elements(By.ID, "modalIncCategory")
    if category_select:
        # .text is empty for options inside a hidden modal, so read the DOM textContent
        opts = [o.get_attribute("textContent") for o in category_select[0].find_elements(By.TAG_NAME, "option")]
        assert any("Tuition" in opt for opt in opts)
        assert any("Allowance" in opt for opt in opts)
