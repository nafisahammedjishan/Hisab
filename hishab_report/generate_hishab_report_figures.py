# -*- coding: utf-8 -*-
"""
High-Resolution Figure Generator for Hishab Software Engineering Project Report
Course: CSE 3205 - Software Engineering (RUET)
Author: Nafis A Jishan (Roll: 2203171, Section: C, Series: 22)
"""

import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
import matplotlib.patches as patches
from matplotlib.patches import FancyBboxPatch, ArrowStyle
import os

OUT_DIR = os.path.dirname(os.path.abspath(__file__))

# -----------------------------------------------------------------------------
# FIGURE 1: AGILE / SCRUM PROCESS MODEL & SPRINT LIFECYCLE
# -----------------------------------------------------------------------------
def generate_fig1_agile_scrum():
    fig, ax = plt.subplots(figsize=(14, 6.5), dpi=300)
    ax.set_xlim(0, 14)
    ax.set_ylim(0, 6.5)
    ax.axis('off')

    # Background canvas
    fig.patch.set_facecolor('#F8FAFC')
    ax.set_facecolor('#F8FAFC')

    title_box = FancyBboxPatch((0.5, 5.7), 13.0, 0.7, boxstyle="round,pad=0.1",
                               fc="#0F172A", ec="none")
    ax.add_patch(title_box)
    ax.text(7.0, 6.05, "Figure 1: Tailored Agile/Scrum Development Methodology for Hishab SaaS",
            ha='center', va='center', color='white', fontsize=12, fontweight='bold', fontfamily='sans-serif')

    # Step 1: Product Backlog
    box1 = FancyBboxPatch((0.6, 2.2), 2.2, 3.0, boxstyle="round,pad=0.12",
                          fc="#FFFFFF", ec="#3B82F6", lw=2)
    ax.add_patch(box1)
    ax.text(1.7, 4.8, "Product Backlog", ha='center', va='center', color='#1E3A8A', fontsize=11, fontweight='bold')
    backlog_items = [
        "• Student Epics",
        "• Hall Dining Splits",
        "• bKash/Nagad Wallets",
        "• Safe-to-Spend Rule",
        "• IDOR Security",
        "• SSE Reactive Sync",
        "• Zero-State Onboarding"
    ]
    ax.text(0.8, 3.4, "\n".join(backlog_items), ha='left', va='center', color='#334155', fontsize=8.5, linespacing=1.4)

    # Arrow 1 -> 2
    ax.annotate('', xy=(3.2, 3.7), xytext=(2.8, 3.7),
                arrowprops=dict(facecolor='#3B82F6', edgecolor='#3B82F6', width=2.5, headwidth=8))

    # Step 2: Sprint Planning & Sprint Backlog
    box2 = FancyBboxPatch((3.3, 2.2), 2.2, 3.0, boxstyle="round,pad=0.12",
                          fc="#FFFFFF", ec="#6366F1", lw=2)
    ax.add_patch(box2)
    ax.text(4.4, 4.8, "Sprint Backlog", ha='center', va='center', color='#3730A3', fontsize=11, fontweight='bold')
    sprint_items = [
        "• 2-Week Cadence",
        "• User Story Sizing",
        "• INVEST Criteria",
        "• TDD Test Definition",
        "• Mock Specifications",
        "• Capacity Planning"
    ]
    ax.text(3.5, 3.5, "\n".join(sprint_items), ha='left', va='center', color='#334155', fontsize=8.5, linespacing=1.4)

    # Arrow 2 -> 3
    ax.annotate('', xy=(5.9, 3.7), xytext=(5.5, 3.7),
                arrowprops=dict(facecolor='#6366F1', edgecolor='#6366F1', width=2.5, headwidth=8))

    # Step 3: Sprint Execution & Daily Scrum Circle
    box3 = FancyBboxPatch((6.0, 1.8), 3.5, 3.4, boxstyle="round,pad=0.12",
                          fc="#EEF2FF", ec="#4F46E5", lw=2.5)
    ax.add_patch(box3)
    ax.text(7.75, 4.8, "Sprint Execution (2 Weeks)", ha='center', va='center', color='#1E1B4B', fontsize=11, fontweight='bold')

    # Daily standup circle
    circle = patches.Circle((7.75, 3.2), 1.0, fc='#FFFFFF', ec='#10B981', lw=2.5, linestyle='--')
    ax.add_patch(circle)
    ax.text(7.75, 3.4, "Daily Scrum", ha='center', va='center', color='#065F46', fontsize=10, fontweight='bold')
    ax.text(7.75, 3.0, "(15-Min Standup)\n• What I did\n• What I'll do\n• Impediments",
            ha='center', va='center', color='#047857', fontsize=7.5, linespacing=1.2)

    # Arrow 3 -> 4
    ax.annotate('', xy=(9.9, 3.7), xytext=(9.5, 3.7),
                arrowprops=dict(facecolor='#10B981', edgecolor='#10B981', width=2.5, headwidth=8))

    # Step 4: Potentially Shippable Increment
    box4 = FancyBboxPatch((10.0, 2.2), 3.4, 3.0, boxstyle="round,pad=0.12",
                          fc="#FFFFFF", ec="#059669", lw=2)
    ax.add_patch(box4)
    ax.text(11.7, 4.8, "Working SaaS Increment", ha='center', va='center', color='#065F46', fontsize=11, fontweight='bold')
    inc_items = [
        "• Production SQLite WAL",
        "• Automated Backup Engine",
        "• 10/10 Acceptance Tests",
        "• 98% Test Coverage (TDD)",
        "• PWA Mobile Verified",
        "• Sprint Review & Demo",
        "• Sprint Retrospective"
    ]
    ax.text(10.2, 3.4, "\n".join(inc_items), ha='left', va='center', color='#334155', fontsize=8.5, linespacing=1.4)

    # Bottom Feedback Loop
    ax.annotate('Continuous Feedback & Retrospective Loop', xy=(1.7, 1.8), xytext=(11.7, 1.4),
                arrowprops=dict(arrowstyle="->", connectionstyle="arc3,rad=0.2", color='#DC2626', lw=2, linestyle=':'),
                ha='center', va='top', color='#DC2626', fontsize=9.5, fontweight='bold')

    plt.tight_layout()
    plt.savefig(os.path.join(OUT_DIR, "fig1_agile_scrum_roadmap.png"), dpi=300)
    plt.close()
    print("✓ Figure 1 saved.")

# -----------------------------------------------------------------------------
# FIGURE 2: HISHAB UI PROTOTYPE & DASHBOARD ARCHITECTURE MOCK-UP
# -----------------------------------------------------------------------------
def generate_fig2_prototype_mockup():
    fig, ax = plt.subplots(figsize=(14, 7.5), dpi=300)
    ax.set_xlim(0, 14)
    ax.set_ylim(0, 7.5)
    ax.axis('off')
    fig.patch.set_facecolor('#F1F5F9')
    ax.set_facecolor('#F1F5F9')

    # Main browser frame
    frame = FancyBboxPatch((0.5, 0.5), 13.0, 6.5, boxstyle="round,pad=0.08",
                           fc="#FFFFFF", ec="#CBD5E1", lw=2)
    ax.add_patch(frame)

    # Top App Bar
    app_bar = FancyBboxPatch((0.5, 6.2), 13.0, 0.8, boxstyle="square,pad=0.0",
                             fc="#0F172A", ec="none")
    ax.add_patch(app_bar)
    ax.text(0.9, 6.6, "Hishab", color='#38BDF8', fontsize=14, fontweight='bold', va='center')
    ax.text(2.1, 6.6, "- Student Financial Workspace", color='#94A3B8', fontsize=11, va='center')
    ax.text(11.0, 6.6, "[LIVE SYNC | BDT]", color='#4ADE80', fontsize=10, va='center', fontweight='bold')
    ax.text(12.8, 6.6, "Nafis", color='#F8FAFC', fontsize=10, va='center', fontweight='bold')

    # Sidebar Mockup
    sidebar = FancyBboxPatch((0.5, 0.5), 2.4, 5.7, boxstyle="square,pad=0.0",
                             fc="#1E293B", ec="none")
    ax.add_patch(sidebar)
    menu_items = [
        ("Dashboard", True),
        ("Expenses", False),
        ("Income", False),
        ("Monthly Summary", False),
        ("Budgets", False),
        ("Analytics", False),
        ("Wallets", False),
        ("Loans & Debts", False),
        ("Settings", False)
    ]
    for idx, (item, active) in enumerate(menu_items):
        y = 5.7 - idx * 0.55
        if active:
            active_pill = FancyBboxPatch((0.6, y - 0.2), 2.2, 0.4, boxstyle="round,pad=0.04", fc="#334155", ec="none")
            ax.add_patch(active_pill)
            ax.text(0.8, y, f"> {item}", color='#38BDF8', fontsize=9.5, fontweight='bold', va='center')
        else:
            ax.text(0.8, y, f"  {item}", color='#94A3B8', fontsize=9, va='center')

    # Main Content Area: 4 Stat Cards
    cards_data = [
        ("Total Liquid Balance", "BDT 12,000", "#10B981", 3.2),
        ("Month Inflow", "BDT 20,000", "#3B82F6", 5.8),
        ("Month Outflow", "BDT 8,000", "#EF4444", 8.4),
        ("Net Savings Rate", "60.0% (12k)", "#8B5CF6", 11.0)
    ]
    for title, val, col, x in cards_data:
        c_box = FancyBboxPatch((x - 0.2, 4.8), 2.4, 1.2, boxstyle="round,pad=0.08", fc="#F8FAFC", ec="#E2E8F0", lw=1.5)
        ax.add_patch(c_box)
        ax.text(x, 5.7, title, color='#64748B', fontsize=8, fontweight='bold')
        ax.text(x, 5.2, val, color=col, fontsize=11.5, fontweight='bold')

    # Safe-to-Spend Advisor Card
    adv_box = FancyBboxPatch((3.0, 2.9), 5.0, 1.7, boxstyle="round,pad=0.08", fc="#EFF6FF", ec="#BFDBFE", lw=1.5)
    ax.add_patch(adv_box)
    ax.text(3.3, 4.3, "[Safe-to-Spend Advisor]", color='#1E40AF', fontsize=10, fontweight='bold')
    ax.text(3.3, 3.8, "Recommended Daily Limit: BDT 2,000 / day", color='#1E3A8A', fontsize=11, fontweight='bold')
    ax.text(3.3, 3.3, "Formula: Remaining Liquid Balance (BDT 12k) / 6 Days Left\nStatus: ON TRACK (Expenditure within safe boundaries)",
            color='#3B82F6', fontsize=8, linespacing=1.3)

    # Weekly Chart Mock
    chart_box = FancyBboxPatch((8.2, 2.9), 5.1, 1.7, boxstyle="round,pad=0.08", fc="#FFFFFF", ec="#E2E8F0", lw=1.5)
    ax.add_patch(chart_box)
    ax.text(8.5, 4.3, "7-Day Spending Pacing", color='#0F172A', fontsize=9.5, fontweight='bold')
    days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
    heights = [0.2, 0.5, 0.3, 0.8, 0.4, 0.9, 0.3]
    for i, (d, h) in enumerate(zip(days, heights)):
        bx = 8.6 + i * 0.65
        bar = patches.Rectangle((bx, 3.2), 0.35, h * 0.7, fc='#3B82F6', ec='none')
        ax.add_patch(bar)
        ax.text(bx + 0.17, 3.05, d, ha='center', color='#64748B', fontsize=7.5)

    # Wallets & Transactions Table Mockup
    tx_box = FancyBboxPatch((3.0, 0.7), 10.3, 2.0, boxstyle="round,pad=0.08", fc="#FFFFFF", ec="#E2E8F0", lw=1.5)
    ax.add_patch(tx_box)
    ax.text(3.3, 2.4, "Recent Verified Financial Transactions (Multi-Wallet Ledger)", color='#0F172A', fontsize=9.5, fontweight='bold')
    rows = [
        ("Nov 28, 2026", "Tuition Honorarium (Dhaka)", "Tuition Income", "bKash", "+BDT 5,000", "#10B981"),
        ("Nov 27, 2026", "Hostel Hall Dining Fee", "Food", "Cash", "-BDT 1,200", "#EF4444"),
        ("Nov 26, 2026", "Library Book Xerox & Print", "Education", "Cash", "-BDT 150", "#EF4444")
    ]
    for idx, (dt, title, cat, acc_w, amt, clr) in enumerate(rows):
        ry = 2.0 - idx * 0.4
        ax.text(3.3, ry, dt, color='#64748B', fontsize=8)
        ax.text(5.0, ry, title, color='#0F172A', fontsize=8.5, fontweight='bold')
        ax.text(8.2, ry, cat, color='#6366F1', fontsize=8)
        ax.text(10.2, ry, acc_w, color='#0284C7', fontsize=8)
        ax.text(12.6, ry, amt, color=clr, fontsize=9, fontweight='bold', ha='right')

    plt.tight_layout()
    plt.savefig(os.path.join(OUT_DIR, "fig2_hishab_prototype_mockup.png"), dpi=300)
    plt.close()
    print("✓ Figure 2 saved.")

# -----------------------------------------------------------------------------
# FIGURE 3: UML CLASS DIAGRAM (6 GOF DESIGN PATTERNS)
# -----------------------------------------------------------------------------
def generate_fig3_uml_diagram():
    fig, ax = plt.subplots(figsize=(15, 9.5), dpi=300)
    ax.set_xlim(0, 15)
    ax.set_ylim(0, 9.5)
    ax.axis('off')
    fig.patch.set_facecolor('#F8FAFC')
    ax.set_facecolor('#F8FAFC')

    title_box = FancyBboxPatch((0.5, 8.8), 14.0, 0.6, boxstyle="round,pad=0.1", fc="#0F172A", ec="none")
    ax.add_patch(title_box)
    ax.text(7.5, 9.1, "Figure 3: Comprehensive UML Class Diagram — 6 GoF Design Patterns in Hishab",
            ha='center', va='center', color='white', fontsize=12, fontweight='bold')

    # Category 1: Creational (Left column)
    cat1_hdr = FancyBboxPatch((0.5, 8.1), 4.3, 0.45, boxstyle="round,pad=0.05", fc="#1E3A8A", ec="none")
    ax.add_patch(cat1_hdr)
    ax.text(2.65, 8.32, "CREATIONAL PATTERNS", ha='center', va='center', color='white', fontsize=9.5, fontweight='bold')

    # Singleton DatabaseManager
    box_db = FancyBboxPatch((0.5, 6.2), 4.3, 1.7, boxstyle="square,pad=0.0", fc="#FFFFFF", ec="#1E3A8A", lw=1.5)
    ax.add_patch(box_db)
    ax.text(2.65, 7.65, "«Singleton»\nDatabaseManager", ha='center', color='#0F172A', fontsize=9, fontweight='bold')
    ax.text(0.65, 7.15, "- _instance: DatabaseManager\n- _lock: threading.Lock\n- db_path: str", fontsize=7.5, color='#334155')
    ax.plot([0.5, 4.8], [7.0, 7.0], color='#CBD5E1', lw=1)
    ax.text(0.65, 6.55, "+ __new__(db_path): DatabaseManager\n+ get_connection(): sqlite3.Connection\n+ close_connection(): void", fontsize=7.5, color='#334155')

    # Factory Pattern
    box_fact = FancyBboxPatch((0.5, 3.8), 4.3, 2.2, boxstyle="square,pad=0.0", fc="#FFFFFF", ec="#1E3A8A", lw=1.5)
    ax.add_patch(box_fact)
    ax.text(2.65, 5.75, "«Factory»\nTransactionFactory", ha='center', color='#0F172A', fontsize=9, fontweight='bold')
    ax.plot([0.5, 4.8], [5.5, 5.5], color='#CBD5E1', lw=1)
    ax.text(0.65, 5.1, "+ create_transaction(type, user_id,\n  amount, title, category, account):\n  Transaction", fontsize=7.5, color='#334155')
    ax.plot([0.5, 4.8], [4.6, 4.6], color='#CBD5E1', lw=1)
    ax.text(0.65, 4.15, "Creates: ExpenseTransaction,\nIncomeTransaction, TransferTransaction", fontsize=7.5, color='#1E40AF', fontstyle='italic')

    # Category 2: Structural (Middle column)
    cat2_hdr = FancyBboxPatch((5.3, 8.1), 4.4, 0.45, boxstyle="round,pad=0.05", fc="#065F46", ec="none")
    ax.add_patch(cat2_hdr)
    ax.text(7.5, 8.32, "STRUCTURAL PATTERNS", ha='center', va='center', color='white', fontsize=9.5, fontweight='bold')

    # Adapter Pattern
    box_adp = FancyBboxPatch((5.3, 5.7), 4.4, 2.2, boxstyle="square,pad=0.0", fc="#FFFFFF", ec="#065F46", lw=1.5)
    ax.add_patch(box_adp)
    ax.text(7.5, 7.65, "«Target Interface»\nPaymentGateway", ha='center', color='#065F46', fontsize=9, fontweight='bold')
    ax.plot([5.3, 9.7], [7.35, 7.35], color='#CBD5E1', lw=1)
    ax.text(5.45, 6.8, "+ verify_transaction(trx_id, amt): Dict\n+ get_provider_name(): str", fontsize=7.5, color='#334155')
    ax.plot([5.3, 9.7], [6.45, 6.45], color='#CBD5E1', lw=1)
    ax.text(5.45, 6.0, "Realized by: BKashAdapter, NagadAdapter\nAdapts: BKashLegacySDK, NagadLegacySDK", fontsize=7.5, color='#047857', fontstyle='italic')

    # Facade Pattern
    box_facade = FancyBboxPatch((5.3, 3.0), 4.4, 2.5, boxstyle="square,pad=0.0", fc="#FFFFFF", ec="#065F46", lw=1.5)
    ax.add_patch(box_facade)
    ax.text(7.5, 5.25, "«Facade»\nFinancialReportingFacade", ha='center', color='#065F46', fontsize=9, fontweight='bold')
    ax.text(5.45, 4.7, "- db_manager: DatabaseManager", fontsize=7.5, color='#334155')
    ax.plot([5.3, 9.7], [4.5, 4.5], color='#CBD5E1', lw=1)
    ax.text(5.45, 3.65, "+ get_user_overview(user_id): Dict\n+ get_category_breakdown(user_id): List\n+ calculate_safe_daily_limit(): float\n+ compute_savings_rate(): float", fontsize=7.5, color='#334155')

    # Category 3: Behavioral (Right column)
    cat3_hdr = FancyBboxPatch((10.2, 8.1), 4.3, 0.45, boxstyle="round,pad=0.05", fc="#6B21A8", ec="none")
    ax.add_patch(cat3_hdr)
    ax.text(12.35, 8.32, "BEHAVIORAL PATTERNS", ha='center', va='center', color='white', fontsize=9.5, fontweight='bold')

    # Observer Pattern
    box_obs = FancyBboxPatch((10.2, 5.4), 4.3, 2.5, boxstyle="square,pad=0.0", fc="#FFFFFF", ec="#6B21A8", lw=1.5)
    ax.add_patch(box_obs)
    ax.text(12.35, 7.65, "«Subject»\nFinancialEventSubject", ha='center', color='#6B21A8', fontsize=9, fontweight='bold')
    ax.text(10.35, 7.05, "- _observers: List[FinancialObserver]", fontsize=7.5, color='#334155')
    ax.plot([10.2, 14.5], [6.85, 6.85], color='#CBD5E1', lw=1)
    ax.text(10.35, 6.1, "+ attach(obs: FinancialObserver)\n+ detach(obs: FinancialObserver)\n+ notify(event, user_id, payload)", fontsize=7.5, color='#334155')
    ax.plot([10.2, 14.5], [5.95, 5.95], color='#CBD5E1', lw=1)
    ax.text(10.35, 5.55, "Observers: BudgetAlertObserver,\nSSELiveStreamObserver, AuditLogObserver", fontsize=7, color='#7E22CE', fontstyle='italic')

    # Strategy Pattern
    box_strat = FancyBboxPatch((10.2, 2.4), 4.3, 2.8, boxstyle="square,pad=0.0", fc="#FFFFFF", ec="#6B21A8", lw=1.5)
    ax.add_patch(box_strat)
    ax.text(12.35, 4.95, "«Strategy Interface»\nSafeToSpendStrategy", ha='center', color='#6B21A8', fontsize=9, fontweight='bold')
    ax.plot([10.2, 14.5], [4.65, 4.65], color='#CBD5E1', lw=1)
    ax.text(10.35, 3.9, "+ calculate_daily_allowance(\n    balance, days_left, weekend): float\n+ get_strategy_name(): str", fontsize=7.5, color='#334155')
    ax.plot([10.2, 14.5], [3.6, 3.6], color='#CBD5E1', lw=1)
    ax.text(10.35, 2.7, "Strategies: DailyProratedStrategy,\nConservativeBufferStrategy (15% Res),\nWeekendWeightedStrategy (1.5x)\nContext: BudgetAdvisorContext", fontsize=7, color='#7E22CE', fontstyle='italic')

    # Association Connectors
    ax.annotate('', xy=(5.3, 4.3), xytext=(4.8, 4.8), arrowprops=dict(arrowstyle="->", color='#64748B', lw=1.5, linestyle='--'))
    ax.annotate('', xy=(10.2, 6.5), xytext=(9.7, 4.3), arrowprops=dict(arrowstyle="->", color='#64748B', lw=1.5, linestyle='--'))

    plt.tight_layout()
    plt.savefig(os.path.join(OUT_DIR, "fig3_uml_class_diagram.png"), dpi=300)
    plt.close()
    print("✓ Figure 3 saved.")

# -----------------------------------------------------------------------------
# FIGURE 4: TDD METHODOLOGY & MOCK ISOLATION ARCHITECTURE
# -----------------------------------------------------------------------------
def generate_fig4_tdd_mocking():
    fig, ax = plt.subplots(figsize=(14, 6.5), dpi=300)
    ax.set_xlim(0, 14)
    ax.set_ylim(0, 6.5)
    ax.axis('off')
    fig.patch.set_facecolor('#F8FAFC')
    ax.set_facecolor('#F8FAFC')

    title_box = FancyBboxPatch((0.5, 5.7), 13.0, 0.7, boxstyle="round,pad=0.1", fc="#0F172A", ec="none")
    ax.add_patch(title_box)
    ax.text(7.0, 6.05, "Figure 4: Test-Driven Development (TDD) Lifecycle & External Mock Isolation Architecture",
            ha='center', va='center', color='white', fontsize=12, fontweight='bold')

    # Left: TDD Cycle (Red -> Green -> Refactor)
    tdd_frame = FancyBboxPatch((0.6, 1.0), 5.8, 4.4, boxstyle="round,pad=0.1", fc="#FFFFFF", ec="#CBD5E1", lw=1.5)
    ax.add_patch(tdd_frame)
    ax.text(3.5, 5.1, "Test-Driven Development (TDD) Cycle", ha='center', color='#0F172A', fontsize=11, fontweight='bold')

    # Red Box
    red_box = FancyBboxPatch((1.0, 3.8), 2.2, 0.9, boxstyle="round,pad=0.08", fc="#FEE2E2", ec="#DC2626", lw=2)
    ax.add_patch(red_box)
    ax.text(2.1, 4.35, "1. RED PHASE", ha='center', color='#991B1B', fontsize=9.5, fontweight='bold')
    ax.text(2.1, 4.0, "Write failing unit test\n(e.g., negative debit polarity)", ha='center', color='#7F1D1D', fontsize=7.5)

    # Green Box
    grn_box = FancyBboxPatch((3.8, 3.8), 2.2, 0.9, boxstyle="round,pad=0.08", fc="#DCFCE7", ec="#16A34A", lw=2)
    ax.add_patch(grn_box)
    ax.text(4.9, 4.35, "2. GREEN PHASE", ha='center', color='#166534', fontsize=9.5, fontweight='bold')
    ax.text(4.9, 4.0, "Write minimal logic to pass\n(ExpenseTransaction class)", ha='center', color='#14532D', fontsize=7.5)

    # Refactor Box
    ref_box = FancyBboxPatch((2.4, 1.6), 2.2, 0.9, boxstyle="round,pad=0.08", fc="#E0E7FF", ec="#4F46E5", lw=2)
    ax.add_patch(ref_box)
    ax.text(3.5, 2.15, "3. REFACTOR", ha='center', color='#3730A3', fontsize=9.5, fontweight='bold')
    ax.text(3.5, 1.8, "Clean code, add validation,\nensure 98% coverage", ha='center', color='#312E81', fontsize=7.5)

    # Circular arrows
    ax.annotate('', xy=(3.7, 4.25), xytext=(3.3, 4.25), arrowprops=dict(facecolor='#16A34A', edgecolor='#16A34A', width=2, headwidth=6))
    ax.annotate('', xy=(4.2, 2.6), xytext=(4.6, 3.7), arrowprops=dict(facecolor='#4F46E5', edgecolor='#4F46E5', width=2, headwidth=6))
    ax.annotate('', xy=(2.4, 3.7), xytext=(2.8, 2.6), arrowprops=dict(facecolor='#DC2626', edgecolor='#DC2626', width=2, headwidth=6))

    # Right: External Mock Isolation
    mock_frame = FancyBboxPatch((7.0, 1.0), 6.4, 4.4, boxstyle="round,pad=0.1", fc="#FFFFFF", ec="#CBD5E1", lw=1.5)
    ax.add_patch(mock_frame)
    ax.text(10.2, 5.1, "External Dependency Isolation via unittest.mock", ha='center', color='#0F172A', fontsize=11, fontweight='bold')

    mocks = [
        ("SQLite Database Mock", "Mock(DatabaseManager)\nIsolates disk I/O, mocks cursor queries,\ntests clean-slate & zero-balance", "#1E3A8A", "#DBEAFE", 4.0),
        ("Payment Gateway Mock", "Mock(BKashLegacySDK), Mock(NagadLegacySDK)\nIsolates HTTP API calls, simulates webhook,\ntests fraud/amount-mismatch detection", "#065F46", "#D1FAE5", 2.9),
        ("Network / SSE Stream Mock", "Mock(sse_broadcaster)\nIsolates async HTTP socket streams,\ntests reactive queue event delivery", "#6B21A8", "#F3E8FF", 1.8)
    ]
    for m_title, m_desc, border_col, bg_col, y in mocks:
        mb = FancyBboxPatch((7.3, y - 0.35), 5.8, 0.85, boxstyle="round,pad=0.06", fc=bg_col, ec=border_col, lw=1.5)
        ax.add_patch(mb)
        ax.text(7.5, y + 0.25, m_title, color=border_col, fontsize=8.5, fontweight='bold')
        ax.text(7.5, y - 0.15, m_desc, color='#334155', fontsize=7.2, linespacing=1.2)

    plt.tight_layout()
    plt.savefig(os.path.join(OUT_DIR, "fig4_tdd_mocking_architecture.png"), dpi=300)
    plt.close()
    print("✓ Figure 4 saved.")

# -----------------------------------------------------------------------------
# FIGURE 5: GIT CONFIGURATION MANAGEMENT, PULL REQUESTS & MERGE CONFLICT
# -----------------------------------------------------------------------------
def generate_fig5_git_workflow():
    fig, ax = plt.subplots(figsize=(15, 7.5), dpi=300)
    ax.set_xlim(0, 15)
    ax.set_ylim(0, 7.5)
    ax.axis('off')
    fig.patch.set_facecolor('#F8FAFC')
    ax.set_facecolor('#F8FAFC')

    title_box = FancyBboxPatch((0.5, 6.7), 14.0, 0.65, boxstyle="round,pad=0.1", fc="#0F172A", ec="none")
    ax.add_patch(title_box)
    ax.text(7.5, 7.02, "Figure 5: Git Configuration Management — Feature Branches, PR Code Reviews, and Merge Conflict Resolution",
            ha='center', va='center', color='white', fontsize=11.5, fontweight='bold')

    # Main Branch Line (Blue)
    ax.plot([1.0, 14.0], [5.5, 5.5], color='#2563EB', lw=4, zorder=1)
    ax.text(0.8, 5.5, "main", ha='right', va='center', color='#1D4ED8', fontsize=11, fontweight='bold')

    main_commits = [(1.5, "c1: init"), (3.5, "c2: auth"), (7.5, "m1: PR#101"), (10.5, "m2: PR#102"), (13.5, "m3: conflict resolved")]
    for cx, lbl in main_commits:
        dot = patches.Circle((cx, 5.5), 0.16, fc='#FFFFFF', ec='#2563EB', lw=3, zorder=2)
        ax.add_patch(dot)
        ax.text(cx, 5.85, lbl, ha='center', va='bottom', color='#1E40AF', fontsize=7.5, fontweight='bold')

    # Feature Branch 1: feature/safe-to-spend-advisor (Green - Accepted PR #101)
    ax.plot([3.5, 4.5, 6.5, 7.5], [5.5, 4.2, 4.2, 5.5], color='#16A34A', lw=2.5, linestyle='-', zorder=1)
    dot_f1 = patches.Circle((5.5, 4.2), 0.14, fc='#FFFFFF', ec='#16A34A', lw=2.5, zorder=2)
    ax.add_patch(dot_f1)
    ax.text(5.5, 3.85, "feat: daily safe-to-spend", ha='center', color='#15803D', fontsize=7.5)

    pr1_box = FancyBboxPatch((4.0, 4.5), 3.0, 0.65, boxstyle="round,pad=0.06", fc="#DCFCE7", ec="#16A34A", lw=1.5)
    ax.add_patch(pr1_box)
    ax.text(5.5, 4.82, "PR #101: Safe-to-Spend [ACCEPTED]\nReview: Clean code, verified in TDD", ha='center', va='center', color='#14532D', fontsize=7)

    # Feature Branch 2: feature/peer-loan-ledger (Purple - Accepted PR #102)
    ax.plot([7.5, 8.5, 9.8, 10.5], [5.5, 4.2, 4.2, 5.5], color='#7C3AED', lw=2.5, linestyle='-', zorder=1)
    dot_f2 = patches.Circle((9.0, 4.2), 0.14, fc='#FFFFFF', ec='#7C3AED', lw=2.5, zorder=2)
    ax.add_patch(dot_f2)
    ax.text(9.0, 3.85, "feat: peer debt tracking", ha='center', color='#6D28D9', fontsize=7.5)

    pr2_box = FancyBboxPatch((8.0, 4.5), 2.5, 0.65, boxstyle="round,pad=0.06", fc="#F3E8FF", ec="#7C3AED", lw=1.5)
    ax.add_patch(pr2_box)
    ax.text(9.25, 4.82, "PR #102: Loans [ACCEPTED]\nReview: ACID rollback confirmed", ha='center', va='center', color='#581C87', fontsize=7)

    # Feature Branch 3: feature/experimental-crypto-payments (Red - REJECTED / REVISED PR #103)
    ax.plot([3.5, 4.5, 7.0], [5.5, 6.3, 6.3], color='#DC2626', lw=2.5, linestyle='--', zorder=1)
    cross = patches.Circle((7.0, 6.3), 0.16, fc='#FEE2E2', ec='#DC2626', lw=2.5, zorder=2)
    ax.add_patch(cross)
    ax.text(7.0, 6.3, "X", ha='center', va='center', color='#DC2626', fontsize=9, fontweight='bold', zorder=3)

    pr3_box = FancyBboxPatch((7.4, 5.95), 4.2, 0.75, boxstyle="round,pad=0.06", fc="#FEE2E2", ec="#DC2626", lw=1.5)
    ax.add_patch(pr3_box)
    ax.text(9.5, 6.32, "PR #103: Crypto Payments [REJECTED/REVISED]\nReview: Regulatory violation in BD (FERA 1947).\nAction: Revised to standard bKash/Nagad MFS.",
            ha='center', va='center', color='#991B1B', fontsize=7, linespacing=1.2)

    # Bottom Area: Merge Conflict Scenario & Resolution Box
    conflict_box = FancyBboxPatch((0.8, 0.6), 13.4, 2.7, boxstyle="round,pad=0.08", fc="#FFFFFF", ec="#F59E0B", lw=2)
    ax.add_patch(conflict_box)
    ax.text(1.1, 3.0, "Real Merge Conflict Scenario & Step-by-Step Resolution", color='#B45309', fontsize=10, fontweight='bold')

    ax.text(1.1, 2.3, "Concurrent Branches:\n1. feature/wallet-atomic-transfer (mutated balance via SQL UPDATE)\n2. feature/wallet-multi-currency (altered balance schema to JSON currency dict)\n\nConflict File: server.py (reconcile_wallets() function)",
            color='#334155', fontsize=8, linespacing=1.3)

    # Conflict snippet box
    snip_box = FancyBboxPatch((7.2, 0.8), 6.8, 2.1, boxstyle="round,pad=0.06", fc="#FEF3C7", ec="#F59E0B", lw=1)
    ax.add_patch(snip_box)
    snip_code = [
        "<<<<<<< HEAD (feature/wallet-atomic-transfer)",
        "cursor.execute('UPDATE wallets SET balance = balance + ? WHERE name = ?', (amt, acc))",
        "=======",
        "cursor.execute('UPDATE wallets SET currency_json = ? WHERE name = ?', (json_str, acc))",
        ">>>>>>> feature/wallet-multi-currency",
        "Resolution: Maintained BDT currency float + added atomic multi-wallet reconciliation."
    ]
    ax.text(7.4, 1.85, "\n".join(snip_code), color='#78350F', fontsize=7, fontfamily='monospace', linespacing=1.3)

    plt.tight_layout()
    plt.savefig(os.path.join(OUT_DIR, "fig5_git_branching_workflow.png"), dpi=300)
    plt.close()
    print("✓ Figure 5 saved.")

if __name__ == '__main__':
    generate_fig1_agile_scrum()
    generate_fig2_prototype_mockup()
    generate_fig3_uml_diagram()
    generate_fig4_tdd_mocking()
    generate_fig5_git_workflow()
    print("All 5 figures generated successfully!")
