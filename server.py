#!/usr/bin/env python3
"""
Hishab (হিসাব) — Production SaaS Multi-User Expense Tracking Platform
Real-Time SQLite 3 Backend, Strict Multi-Tenancy Isolation, Monthly Summaries,
Atomic Financial Reconciliation, and Server-Sent Events (SSE).
Zero external dependencies (Python standard library only).
"""

import os
import sys
import re
import json
import time
import sqlite3
import hashlib
import secrets
import mimetypes
from datetime import datetime, timedelta
from http.server import HTTPServer, SimpleHTTPRequestHandler
from socketserver import ThreadingMixIn
import threading

PORT = 8080
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
STATIC_DIR = os.path.join(BASE_DIR, "web-preview")
DATA_DIR = os.path.join(BASE_DIR, "data")
DB_PATH = os.path.join(DATA_DIR, "hishab.db")

os.makedirs(DATA_DIR, exist_ok=True)
os.makedirs(STATIC_DIR, exist_ok=True)

# In-memory Real-Time Event Bus (SSE per user)
active_sse_subscribers = {} # { user_id: [response_queue, ...] }
sse_lock = threading.Lock()

def broadcast_user_update(user_id, event_type="sync", payload=None):
    """Notify all connected tabs/devices of a user that data has changed."""
    with sse_lock:
        queues = active_sse_subscribers.get(user_id, [])
        msg = f"event: {event_type}\ndata: {json.dumps(payload or {'timestamp': time.time()})}\n\n"
        dead_queues = []
        for q in queues:
            try:
                q.write(msg.encode('utf-8'))
                q.flush()
            except Exception:
                dead_queues.append(q)
        for dq in dead_queues:
            if dq in queues:
                queues.remove(dq)

# ==============================================================================
# DATABASE SCHEMA & INITIALIZATION
# ==============================================================================

def get_db():
    conn = sqlite3.connect(DB_PATH, check_same_thread=False)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA journal_mode=WAL;")
    conn.execute("PRAGMA foreign_keys=ON;")
    return conn

def init_db():
    conn = get_db()
    cursor = conn.cursor()

    # Check if migration is needed (legacy transactions table without transaction_year)
    cursor.execute("PRAGMA table_info(transactions)")
    txn_cols = [c[1] for c in cursor.fetchall()]
    if txn_cols and 'transaction_year' not in txn_cols:
        print("Upgrading database schema to SaaS Multi-User architecture...")
        cursor.executescript("""
            DROP TABLE IF EXISTS category_budgets;
            DROP TABLE IF EXISTS budgets;
            DROP TABLE IF EXISTS transactions;
            DROP TABLE IF EXISTS roommates;
            DROP TABLE IF EXISTS mess_expenses;
            DROP TABLE IF EXISTS loans;
            DROP TABLE IF EXISTS wallets;
            DROP TABLE IF EXISTS sessions;
            DROP TABLE IF EXISTS users;
        """)

    cursor.executescript("""
    CREATE TABLE IF NOT EXISTS users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        full_name TEXT NOT NULL,
        email TEXT UNIQUE NOT NULL,
        password_hash TEXT NOT NULL,
        salt TEXT NOT NULL,
        email_verified INTEGER DEFAULT 1,
        verification_token TEXT,
        reset_token TEXT,
        reset_token_expires TIMESTAMP,
        university TEXT DEFAULT 'University of Dhaka (DU)',
        mess_name TEXT DEFAULT 'Green View Mess (রুম ৩বি)',
        monthly_allowance REAL DEFAULT 8000.0,
        emergency_reserve REAL DEFAULT 1000.0,
        preferred_currency TEXT DEFAULT 'BDT',
        preferred_language TEXT DEFAULT 'en',
        theme TEXT DEFAULT 'light',
        budget_cycle_start_day INTEGER DEFAULT 1,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    );

    CREATE TABLE IF NOT EXISTS sessions (
        token TEXT PRIMARY KEY,
        user_id INTEGER NOT NULL,
        expires_at TIMESTAMP NOT NULL,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
    );

    CREATE TABLE IF NOT EXISTS categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER, -- NULL = System default
        name TEXT NOT NULL,
        type TEXT CHECK(type IN ('income', 'expense')) NOT NULL,
        icon TEXT DEFAULT '💳',
        color TEXT DEFAULT '#3B82F6',
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
    );

    CREATE TABLE IF NOT EXISTS wallets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        balance REAL NOT NULL DEFAULT 0.0,
        account_type TEXT DEFAULT 'Other',
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
        UNIQUE(user_id, name)
    );

    CREATE TABLE IF NOT EXISTS transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        type TEXT CHECK(type IN ('income', 'expense', 'transfer')) NOT NULL,
        amount REAL NOT NULL,
        category_name TEXT NOT NULL,
        account_name TEXT NOT NULL,
        to_account_name TEXT,
        fee_amount REAL DEFAULT 0.0,
        description TEXT NOT NULL,
        notes TEXT,
        transaction_date TEXT NOT NULL, -- YYYY-MM-DD
        transaction_year INTEGER NOT NULL,
        transaction_month INTEGER NOT NULL, -- 1 to 12
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
    );
    CREATE INDEX IF NOT EXISTS idx_txns_user_month ON transactions(user_id, transaction_year, transaction_month);

    CREATE TABLE IF NOT EXISTS budgets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        year INTEGER NOT NULL,
        month INTEGER NOT NULL,
        total_budget REAL NOT NULL DEFAULT 0.0,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
        UNIQUE(user_id, year, month)
    );

    CREATE TABLE IF NOT EXISTS category_budgets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        budget_id INTEGER NOT NULL,
        category_name TEXT NOT NULL,
        allocated_amount REAL NOT NULL,
        FOREIGN KEY(budget_id) REFERENCES budgets(id) ON DELETE CASCADE,
        FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
        UNIQUE(budget_id, category_name)
    );

    CREATE TABLE IF NOT EXISTS roommates (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        room TEXT DEFAULT 'Room 3B',
        balance REAL DEFAULT 0.0,
        meals INTEGER DEFAULT 0,
        deposit REAL DEFAULT 0.0,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
    );

    CREATE TABLE IF NOT EXISTS mess_expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        total REAL NOT NULL,
        payer TEXT NOT NULL,
        date_str TEXT DEFAULT 'Today',
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
    );

    CREATE TABLE IF NOT EXISTS loans (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        person TEXT NOT NULL,
        amount REAL NOT NULL,
        repaid REAL DEFAULT 0.0,
        type TEXT CHECK(type IN ('borrowed', 'lent')) NOT NULL,
        account_name TEXT DEFAULT 'Cash',
        date_str TEXT DEFAULT 'Today',
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
    );

    CREATE TABLE IF NOT EXISTS savings_goals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        target_amount REAL NOT NULL,
        current_amount REAL DEFAULT 0.0,
        target_date TEXT,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
    );

    CREATE TABLE IF NOT EXISTS recurring_bills (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        amount REAL NOT NULL,
        due_date TEXT NOT NULL,
        is_paid INTEGER DEFAULT 0,
        FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
    );
    """)

    conn.commit()

    # Seed isolated Demo Student if not present
    seed_demo_student(conn)
    conn.close()

def hash_password(password, salt=None):
    if not salt:
        salt = secrets.token_hex(16)
    key = hashlib.pbkdf2_hmac('sha256', password.encode('utf-8'), salt.encode('utf-8'), 100000)
    return key.hex(), salt

def seed_demo_student(conn):
    cursor = conn.cursor()
    cursor.execute("SELECT id FROM users WHERE email = 'demo@hishab.app'")
    row = cursor.fetchone()
    if row:
        return row['id']

    pwd_hash, salt = hash_password('demo123')
    cursor.execute("""
        INSERT INTO users (email, password_hash, salt, full_name, university, mess_name, monthly_allowance, emergency_reserve)
        VALUES ('demo@hishab.app', ?, ?, 'Nafis Iqbal', 'University of Dhaka (DU)', 'Green View Mess (রুম ৩বি)', 8000, 1000)
    """, (pwd_hash, salt))
    user_id = cursor.lastrowid

    # Wallets for demo
    wallets = [
        ('Cash', 800.0, 'Cash'),
        ('bKash', 1500.0, 'MobileWallet'),
        ('Nagad', 500.0, 'MobileWallet'),
        ('Rocket', 0.0, 'MobileWallet'),
        ('Bank', 2000.0, 'BankAccount')
    ]
    cursor.executemany("INSERT INTO wallets (user_id, name, balance, account_type) VALUES (?, ?, ?, ?)",
                       [(user_id, w[0], w[1], w[2]) for w in wallets])

    # Sample demo transactions for current month
    now = datetime.now()
    cur_year = now.year
    cur_month = now.month
    today_str = now.strftime('%Y-%m-%d')
    yesterday_str = (now - timedelta(days=1)).strftime('%Y-%m-%d')
    three_days_ago = (now - timedelta(days=3)).strftime('%Y-%m-%d')

    txns = [
        ('expense', 25.0, 'Food', 'Cash', 'Tong-er Cha & Biscuit', 'Evening tea at TSC', today_str, cur_year, cur_month),
        ('expense', 40.0, 'Transportation', 'Cash', 'Rickshaw to Campus', 'Nilkhet to Curzon Hall', today_str, cur_year, cur_month),
        ('expense', 110.0, 'Food', 'bKash', 'Mess Lunch (মিল)', 'Mess dining meal', yesterday_str, cur_year, cur_month),
        ('income', 3000.0, 'Income', 'Bank', 'Tuition Payment Received', 'Class 10 Physics Tuition', three_days_ago, cur_year, cur_month),
        ('expense', 80.0, 'Education', 'Cash', 'Photocopy & Assignment Print', 'Assignment sheet print', three_days_ago, cur_year, cur_month)
    ]
    cursor.executemany("""
        INSERT INTO transactions (user_id, type, amount, category_name, account_name, description, notes, transaction_date, transaction_year, transaction_month)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    """, [(user_id, t[0], t[1], t[2], t[3], t[4], t[5], t[6], t[7], t[8]) for t in txns])

    # Demo Roommates
    roommates = [
        ('Tanvir', 'Room 3B', -300.0, 32, 2000.0),
        ('Sakib', 'Room 3B', -300.0, 30, 1800.0),
        ('Rahim', 'Room 3A', -300.0, 28, 1500.0),
        ('Nafis (Me)', 'Room 3B', 900.0, 30, 2500.0)
    ]
    cursor.executemany("""
        INSERT INTO roommates (user_id, name, room, balance, meals, deposit)
        VALUES (?, ?, ?, ?, ?, ?)
    """, [(user_id, r[0], r[1], r[2], r[3], r[4]) for r in roommates])

    # Demo Mess Expenses
    mess_exps = [
        ('Weekly Bazaar (সদাই)', 1200.0, 'Nafis (Me)', today_str),
        ('Mess Wi-Fi Bill', 600.0, 'Tanvir', yesterday_str)
    ]
    cursor.executemany("""
        INSERT INTO mess_expenses (user_id, title, total, payer, date_str)
        VALUES (?, ?, ?, ?, ?)
    """, [(user_id, m[0], m[1], m[2], m[3]) for m in mess_exps])

    # Demo Loans
    loans = [
        ('Fahim (Classmate)', 1000.0, 0.0, 'borrowed', 'bKash', yesterday_str),
        ('Sakib (Roommate)', 500.0, 0.0, 'lent', 'Cash', three_days_ago)
    ]
    cursor.executemany("""
        INSERT INTO loans (user_id, person, amount, repaid, type, account_name, date_str)
        VALUES (?, ?, ?, ?, ?, ?, ?)
    """, [(user_id, l[0], l[1], l[2], l[3], l[4], l[5]) for l in loans])

    # Demo Budgets for current month
    cursor.execute("INSERT OR IGNORE INTO budgets (user_id, year, month, total_budget) VALUES (?, ?, ?, 8000.0)", (user_id, cur_year, cur_month))
    b_id = cursor.lastrowid
    cat_budgets = [
        ('Food', 4000.0),
        ('Accommodation', 2000.0),
        ('Transportation', 1000.0),
        ('Education', 1000.0)
    ]
    cursor.executemany("INSERT OR IGNORE INTO category_budgets (user_id, budget_id, category_name, allocated_amount) VALUES (?, ?, ?, ?)",
                       [(user_id, b_id, cb[0], cb[1]) for cb in cat_budgets])

    # Demo Recurring Bills
    bills = [
        ('Mess Wi-Fi Bill', 150.0, '15 Nov'),
        ('Hostel Rent Share', 1800.0, '25 Nov'),
        ('Mobile Data Pack', 198.0, '18 Nov')
    ]
    cursor.executemany("""
        INSERT INTO recurring_bills (user_id, name, amount, due_date)
        VALUES (?, ?, ?, ?)
    """, [(user_id, b[0], b[1], b[2]) for b in bills])

    conn.commit()
    print("✓ Pre-seeded isolated Demo Student profile (demo@hishab.app).")
    return user_id

def create_zero_state_workspace(conn, user_id):
    """
    Requirements 4: First-Time User Experience — Start From Zero.
    Every newly registered user gets an independent workspace starting strictly with ৳0.
    Zero transactions, zero fake records.
    """
    cursor = conn.cursor()
    # 5 standard accounts with exact 0.00 balance
    wallets = [
        ('Cash', 0.0, 'Cash'),
        ('bKash', 0.0, 'MobileWallet'),
        ('Nagad', 0.0, 'MobileWallet'),
        ('Rocket', 0.0, 'MobileWallet'),
        ('Bank', 0.0, 'BankAccount')
    ]
    cursor.executemany("INSERT INTO wallets (user_id, name, balance, account_type) VALUES (?, ?, ?, ?)",
                       [(user_id, w[0], w[1], w[2]) for w in wallets])

    # Create current month initial budget record with 0.00
    now = datetime.now()
    cursor.execute("""
        INSERT OR IGNORE INTO budgets (user_id, year, month, total_budget)
        VALUES (?, ?, ?, 0.0)
    """, (user_id, now.year, now.month))

    conn.commit()

# ==============================================================================
# HTTP SERVER & API ROUTER
# ==============================================================================

class ThreadedHTTPServer(ThreadingMixIn, HTTPServer):
    daemon_threads = True

class HishabRequestHandler(SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=STATIC_DIR, **kwargs)

    def do_OPTIONS(self):
        self.send_response(200)
        self.send_header('Access-Control-Allow-Origin', '*')
        self.send_header('Access-Control-Allow-Methods', 'GET, POST, PUT, DELETE, OPTIONS')
        self.send_header('Access-Control-Allow-Headers', 'Content-Type, Authorization')
        self.end_headers()

    def send_json(self, data, status=200):
        body = json.dumps(data).encode('utf-8')
        self.send_response(status)
        self.send_header('Content-Type', 'application/json; charset=utf-8')
        self.send_header('Content-Length', str(len(body)))
        self.send_header('Access-Control-Allow-Origin', '*')
        self.end_headers()
        self.wfile.write(body)

    def parse_json(self):
        try:
            content_length = int(self.headers.get('Content-Length', 0))
            if content_length > 0:
                raw = self.rfile.read(content_length)
                return json.loads(raw.decode('utf-8'))
        except Exception as e:
            print("Error parsing JSON:", e)
        return {}

    def get_authenticated_user(self):
        """
        Derives authenticated ownership strictly from token.
        Never trusts user_id from frontend parameters.
        Checks session expiry.
        """
        auth_header = self.headers.get('Authorization', '')
        token = ''
        if auth_header.startswith('Bearer '):
            token = auth_header[7:].strip()
        elif 'token=' in self.headers.get('Cookie', ''):
            cookies = dict(c.strip().split('=', 1) for c in self.headers.get('Cookie', '').split(';') if '=' in c)
            token = cookies.get('token', '')

        if not token:
            return None

        conn = get_db()
        cursor = conn.cursor()
        cursor.execute("""
            SELECT u.*, s.expires_at FROM users u
            JOIN sessions s ON u.id = s.user_id
            WHERE s.token = ?
        """, (token,))
        row = cursor.fetchone()
        conn.close()

        if not row:
            return None

        # Check session expiration
        try:
            exp = datetime.strptime(row['expires_at'], "%Y-%m-%d %H:%M:%S")
            if datetime.now() > exp:
                return None
        except Exception:
            pass

        user = dict(row)
        user['name'] = user['full_name']
        return user

    # --------------------------------------------------------------------------
    # ROUTING
    # --------------------------------------------------------------------------

    def do_GET(self):
        path_parts = self.path.split('?')
        path = path_parts[0]
        query_string = path_parts[1] if len(path_parts) > 1 else ''

        # Real-time Server-Sent Events (SSE)
        if path == '/api/events':
            return self.handle_sse_stream()

        if path.startswith('/api/'):
            return self.handle_api_get(path, query_string)

        return super().do_GET()

    def do_POST(self):
        path = self.path.split('?')[0]
        if path.startswith('/api/'):
            return self.handle_api_post(path)
        self.send_error(404, "Endpoint not found")

    def do_PUT(self):
        path = self.path.split('?')[0]
        if path.startswith('/api/'):
            return self.handle_api_put(path)
        self.send_error(404, "Endpoint not found")

    def do_DELETE(self):
        path = self.path.split('?')[0]
        if path.startswith('/api/'):
            return self.handle_api_delete(path)
        self.send_error(404, "Endpoint not found")

    # --------------------------------------------------------------------------
    # REAL-TIME SERVER-SENT EVENTS (SSE)
    # --------------------------------------------------------------------------

    def handle_sse_stream(self):
        user = self.get_authenticated_user()
        if not user:
            self.send_error(401, "Unauthorized")
            return

        user_id = user['id']
        self.send_response(200)
        self.send_header('Content-Type', 'text/event-stream')
        self.send_header('Cache-Control', 'no-cache')
        self.send_header('Connection', 'keep-alive')
        self.send_header('Access-Control-Allow-Origin', '*')
        self.end_headers()

        # Register subscriber
        with sse_lock:
            if user_id not in active_sse_subscribers:
                active_sse_subscribers[user_id] = []
            active_sse_subscribers[user_id].append(self.wfile)

        # Initial keepalive handshake
        try:
            self.wfile.write(b"event: connected\ndata: {}\n\n")
            self.wfile.flush()
            # Keep stream open while client is connected
            while True:
                time.sleep(25)
                self.wfile.write(b": keepalive\n\n")
                self.wfile.flush()
        except Exception:
            pass
        finally:
            with sse_lock:
                if user_id in active_sse_subscribers and self.wfile in active_sse_subscribers[user_id]:
                    active_sse_subscribers[user_id].remove(self.wfile)

    # --------------------------------------------------------------------------
    # API HANDLERS (GET)
    # --------------------------------------------------------------------------

    def handle_api_get(self, path, query_string):
        params = dict(p.split('=', 1) for p in query_string.split('&') if '=' in p)

        # Current User Identity
        if path == '/api/auth/me':
            user = self.get_authenticated_user()
            if not user:
                return self.send_json({'authenticated': False}, 401)
            del user['password_hash']
            del user['salt']
            return self.send_json({'authenticated': True, 'user': user})

        # Main Sync: Returns isolated data for the authenticated user
        if path == '/api/sync':
            user = self.get_authenticated_user()
            if not user:
                return self.send_json({'error': 'Unauthorized'}, 401)

            uid = user['id']
            now = datetime.now()
            cur_year = now.year
            cur_month = now.month

            conn = get_db()
            cursor = conn.cursor()

            # Wallets
            cursor.execute("SELECT name, balance FROM wallets WHERE user_id = ?", (uid,))
            wallets = {row['name']: row['balance'] for row in cursor.fetchall()}

            # All Transactions (most recent first)
            cursor.execute("""
                SELECT id, type, amount, category_name as category, account_name as account,
                       to_account_name, description as title, notes, transaction_date as date,
                       transaction_year, transaction_month
                FROM transactions WHERE user_id = ?
                ORDER BY transaction_date DESC, id DESC LIMIT 200
            """, (uid,))
            txns = [dict(r) for r in cursor.fetchall()]

            # Roommates
            cursor.execute("SELECT id, name, room, balance, meals, deposit FROM roommates WHERE user_id = ?", (uid,))
            roommates = [dict(r) for r in cursor.fetchall()]

            # Mess Expenses
            cursor.execute("SELECT id, title, total, payer, date_str as date FROM mess_expenses WHERE user_id = ? ORDER BY id DESC LIMIT 50", (uid,))
            mess_expenses = [dict(r) for r in cursor.fetchall()]

            # Loans
            cursor.execute("SELECT id, person, amount, repaid, type, account_name as account, date_str as date FROM loans WHERE user_id = ? ORDER BY id DESC", (uid,))
            loans = [dict(r) for r in cursor.fetchall()]

            # Budgets for Current Month
            cursor.execute("""
                SELECT b.total_budget, cb.category_name, cb.allocated_amount
                FROM budgets b
                LEFT JOIN category_budgets cb ON b.id = cb.budget_id
                WHERE b.user_id = ? AND b.year = ? AND b.month = ?
            """, (uid, cur_year, cur_month))
            b_rows = cursor.fetchall()
            cur_budget_total = b_rows[0]['total_budget'] if b_rows else 0.0

            # Dynamic Budget spent calculation for current month
            cursor.execute("""
                SELECT category_name, COALESCE(SUM(amount), 0) as spent
                FROM transactions
                WHERE user_id = ? AND type = 'expense' AND transaction_year = ? AND transaction_month = ?
                GROUP BY category_name
            """, (uid, cur_year, cur_month))
            spent_by_cat = {r['category_name']: r['spent'] for r in cursor.fetchall()}

            budgets = {}
            for row in b_rows:
                cat = row['category_name']
                if cat:
                    budgets[cat] = {
                        'limit': row['allocated_amount'],
                        'spent': spent_by_cat.get(cat, 0.0)
                    }

            # Recurring Bills
            cursor.execute("SELECT id, name, amount, due_date as dueDate FROM recurring_bills WHERE user_id = ? AND is_paid = 0", (uid,))
            bills = [dict(r) for r in cursor.fetchall()]

            # Current Month Totals
            cursor.execute("""
                SELECT COALESCE(SUM(amount), 0) as month_income
                FROM transactions
                WHERE user_id = ? AND type = 'income' AND transaction_year = ? AND transaction_month = ?
            """, (uid, cur_year, cur_month))
            month_income = cursor.fetchone()['month_income']

            cursor.execute("""
                SELECT COALESCE(SUM(amount), 0) as month_expense
                FROM transactions
                WHERE user_id = ? AND type = 'expense' AND transaction_year = ? AND transaction_month = ?
            """, (uid, cur_year, cur_month))
            month_expense = cursor.fetchone()['month_expense']

            # All-time Totals
            cursor.execute("SELECT COALESCE(SUM(amount), 0) as total_income FROM transactions WHERE user_id = ? AND type = 'income'", (uid,))
            all_time_income = cursor.fetchone()['total_income']

            cursor.execute("SELECT COALESCE(SUM(amount), 0) as total_expense FROM transactions WHERE user_id = ? AND type = 'expense'", (uid,))
            all_time_expense = cursor.fetchone()['total_expense']

            # Today Spent calculation
            today_str = now.strftime('%Y-%m-%d')
            cursor.execute("""
                SELECT COALESCE(SUM(amount), 0) as today_spent
                FROM transactions
                WHERE user_id = ? AND type = 'expense' AND transaction_date = ?
            """, (uid, today_str))
            today_spent = cursor.fetchone()['today_spent']

            # Total Bazaar
            cursor.execute("SELECT COALESCE(SUM(total), 0) as bazaar_total FROM mess_expenses WHERE user_id = ?", (uid,))
            bazaar_total = cursor.fetchone()['bazaar_total']

            conn.close()

            del user['password_hash']
            del user['salt']

            # Empty State Detection: true when user has no transactions and starting fresh
            is_empty_state = len(txns) == 0

            return self.send_json({
                'user': user,
                'wallets': wallets,
                'transactions': txns,
                'roommates': roommates,
                'messExpenses': mess_expenses,
                'messBazaarTotal': bazaar_total,
                'loans': loans,
                'budgets': budgets,
                'totalBudget': cur_budget_total,
                'recurringBills': bills,
                'todaySpent': today_spent,
                'monthIncome': month_income,
                'monthExpense': month_expense,
                'monthSavings': month_income - month_expense,
                'totalIncome': all_time_income,
                'totalExpense': all_time_expense,
                'totalSavings': all_time_income - all_time_expense,
                'isEmptyState': is_empty_state
            })

        # ======================================================================
        # FEATURE 6: MONTHLY SUMMARY & HISTORICAL ARCHIVE SYSTEM
        # ======================================================================
        if path == '/api/summary/monthly':
            user = self.get_authenticated_user()
            if not user:
                return self.send_json({'error': 'Unauthorized'}, 401)

            uid = user['id']
            now = datetime.now()
            year = int(params.get('year', now.year))
            month = int(params.get('month', now.month))

            conn = get_db()
            cursor = conn.cursor()

            # Monthly Income
            cursor.execute("""
                SELECT COALESCE(SUM(amount), 0) as income
                FROM transactions
                WHERE user_id = ? AND type = 'income' AND transaction_year = ? AND transaction_month = ?
            """, (uid, year, month))
            income = cursor.fetchone()['income']

            # Monthly Expenses
            cursor.execute("""
                SELECT COALESCE(SUM(amount), 0) as expense
                FROM transactions
                WHERE user_id = ? AND type = 'expense' AND transaction_year = ? AND transaction_month = ?
            """, (uid, year, month))
            expense = cursor.fetchone()['expense']

            net_savings = income - expense
            # Safe division: handle zero income without division by zero
            savings_rate = round((net_savings / income) * 100, 1) if income > 0 else 0.0

            # Category-wise expenses for this specific month
            cursor.execute("""
                SELECT category_name, COALESCE(SUM(amount), 0) as total, COUNT(*) as count
                FROM transactions
                WHERE user_id = ? AND type = 'expense' AND transaction_year = ? AND transaction_month = ?
                GROUP BY category_name
                ORDER BY total DESC
            """, (uid, year, month))
            categories = []
            for row in cursor.fetchall():
                pct = round((row['total'] / expense) * 100, 1) if expense > 0 else 0.0
                categories.append({
                    'category': row['category_name'],
                    'total': row['total'],
                    'count': row['count'],
                    'percentage': pct
                })

            # Transactions within this month
            cursor.execute("""
                SELECT id, type, amount, category_name as category, account_name as account,
                       description as title, notes, transaction_date as date
                FROM transactions
                WHERE user_id = ? AND transaction_year = ? AND transaction_month = ?
                ORDER BY transaction_date DESC, id DESC
            """, (uid, year, month))
            txns = [dict(r) for r in cursor.fetchall()]

            # Daily breakdown within this month
            cursor.execute("""
                SELECT transaction_date as date, COALESCE(SUM(amount), 0) as spent
                FROM transactions
                WHERE user_id = ? AND type = 'expense' AND transaction_year = ? AND transaction_month = ?
                GROUP BY transaction_date
                ORDER BY transaction_date ASC
            """, (uid, year, month))
            daily = [dict(r) for r in cursor.fetchall()]

            conn.close()

            month_names = ["", "January", "February", "March", "April", "May", "June",
                           "July", "August", "September", "October", "November", "December"]

            return self.send_json({
                'year': year,
                'month': month,
                'monthName': month_names[month] if 1 <= month <= 12 else '',
                'income': income,
                'expense': expense,
                'netSavings': net_savings,
                'savingsRate': savings_rate,
                'categories': categories,
                'daily': daily,
                'transactions': txns
            })

        # Monthly History Archive: lists all past months with non-zero activity
        if path == '/api/summary/history':
            user = self.get_authenticated_user()
            if not user:
                return self.send_json({'error': 'Unauthorized'}, 401)

            uid = user['id']
            conn = get_db()
            cursor = conn.cursor()
            cursor.execute("""
                SELECT transaction_year as year, transaction_month as month,
                       COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) as income,
                       COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) as expense
                FROM transactions
                WHERE user_id = ?
                GROUP BY transaction_year, transaction_month
                ORDER BY transaction_year DESC, transaction_month DESC
            """, (uid,))
            rows = cursor.fetchall()
            conn.close()

            month_names = ["", "January", "February", "March", "April", "May", "June",
                           "July", "August", "September", "October", "November", "December"]

            history = []
            for r in rows:
                net = r['income'] - r['expense']
                rate = round((net / r['income']) * 100, 1) if r['income'] > 0 else 0.0
                history.append({
                    'year': r['year'],
                    'month': r['month'],
                    'monthName': month_names[r['month']],
                    'income': r['income'],
                    'expense': r['expense'],
                    'netSavings': net,
                    'savingsRate': rate
                })

            return self.send_json({'history': history})

        # Compare Two Months
        if path == '/api/summary/compare':
            user = self.get_authenticated_user()
            if not user:
                return self.send_json({'error': 'Unauthorized'}, 401)

            uid = user['id']
            y1 = int(params.get('y1', datetime.now().year))
            m1 = int(params.get('m1', datetime.now().month))
            y2 = int(params.get('y2', y1))
            m2 = int(params.get('m2', max(1, m1 - 1)))

            conn = get_db()
            cursor = conn.cursor()

            def get_month_totals(y, m):
                cursor.execute("""
                    SELECT COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) as income,
                           COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) as expense
                    FROM transactions
                    WHERE user_id = ? AND transaction_year = ? AND transaction_month = ?
                """, (uid, y, m))
                r = cursor.fetchone()
                inc = r['income']
                exp = r['expense']
                net = inc - exp
                rate = round((net / inc) * 100, 1) if inc > 0 else 0.0
                return {'year': y, 'month': m, 'income': inc, 'expense': exp, 'netSavings': net, 'savingsRate': rate}

            m1_data = get_month_totals(y1, m1)
            m2_data = get_month_totals(y2, m2)
            conn.close()

            return self.send_json({'month1': m1_data, 'month2': m2_data})

        self.send_error(404, "Endpoint not found")

    # --------------------------------------------------------------------------
    # API HANDLERS (POST)
    # --------------------------------------------------------------------------

    def handle_api_post(self, path):
        data = self.parse_json()

        # ======================================================================
        # AUTHENTICATION: REGISTER
        # ======================================================================
        if path == '/api/auth/register':
            full_name = data.get('name', '').strip() or data.get('full_name', '').strip()
            email = data.get('email', '').strip().lower()
            password = data.get('password', '').strip()
            confirm_password = data.get('confirm_password', '').strip()
            university = data.get('university', 'University of Dhaka (DU)').strip()
            mess_name = data.get('mess_name', 'Green View Mess').strip()

            # Email Validation
            if not email or not re.match(r"^[^@\s]+@[^@\s]+\.[^@\s]+$", email):
                return self.send_json({'error': 'Please provide a valid email address.'}, 400)

            # Password Strength Requirement (min 6 characters)
            if not password or len(password) < 6:
                return self.send_json({'error': 'Password must be at least 6 characters long.'}, 400)

            # Confirm Password Check (if provided)
            if confirm_password and password != confirm_password:
                return self.send_json({'error': 'Password and Confirm Password do not match.'}, 400)

            if not full_name:
                return self.send_json({'error': 'Please enter your full name.'}, 400)

            conn = get_db()
            cursor = conn.cursor()
            cursor.execute("SELECT id FROM users WHERE email = ?", (email,))
            if cursor.fetchone():
                conn.close()
                return self.send_json({'error': 'An account with this email address already exists.'}, 400)

            pwd_hash, salt = hash_password(password)
            verification_token = secrets.token_hex(16)

            cursor.execute("""
                INSERT INTO users (full_name, email, password_hash, salt, verification_token, university, mess_name)
                VALUES (?, ?, ?, ?, ?, ?, ?)
            """, (full_name, email, pwd_hash, salt, verification_token, university, mess_name))
            new_user_id = cursor.lastrowid

            # REQUIREMENTS 4: Start From Zero — Initialize clean empty workspace
            create_zero_state_workspace(conn, new_user_id)

            # Create authenticated session token
            token = secrets.token_hex(24)
            expires_at = (datetime.now() + timedelta(days=30)).strftime("%Y-%m-%d %H:%M:%S")
            cursor.execute("INSERT INTO sessions (token, user_id, expires_at) VALUES (?, ?, ?)", (token, new_user_id, expires_at))
            conn.commit()
            conn.close()

            print(f"✓ New User Registered: {full_name} ({email}) -> Starting with ৳0 Clean Slate")

            return self.send_json({
                'success': True,
                'token': token,
                'user': {
                    'id': new_user_id,
                    'name': full_name,
                    'email': email,
                    'university': university,
                    'mess_name': mess_name,
                    'isNewUser': True
                }
            })

        # ======================================================================
        # AUTHENTICATION: LOGIN
        # ======================================================================
        if path == '/api/auth/login':
            email = data.get('email', '').strip().lower()
            password = data.get('password', '').strip()
            remember_me = data.get('remember_me', True)

            if not email or not password:
                return self.send_json({'error': 'Email and password are required.'}, 400)

            conn = get_db()
            cursor = conn.cursor()
            cursor.execute("SELECT * FROM users WHERE email = ?", (email,))
            user = cursor.fetchone()

            if not user:
                conn.close()
                return self.send_json({'error': 'Invalid email address or password.'}, 401)

            pwd_hash, _ = hash_password(password, user['salt'])
            if pwd_hash != user['password_hash']:
                conn.close()
                return self.send_json({'error': 'Invalid email address or password.'}, 401)

            token = secrets.token_hex(24)
            duration_days = 30 if remember_me else 1
            expires_at = (datetime.now() + timedelta(days=duration_days)).strftime("%Y-%m-%d %H:%M:%S")

            cursor.execute("INSERT INTO sessions (token, user_id, expires_at) VALUES (?, ?, ?)", (token, user['id'], expires_at))
            conn.commit()
            conn.close()

            u_dict = dict(user)
            u_dict['name'] = u_dict['full_name']
            del u_dict['password_hash']
            del u_dict['salt']

            return self.send_json({'success': True, 'token': token, 'user': u_dict})

        # ======================================================================
        # AUTHENTICATION: ONE-CLICK DEMO LOGIN
        # ======================================================================
        if path == '/api/auth/demo':
            conn = get_db()
            cursor = conn.cursor()
            cursor.execute("SELECT * FROM users WHERE email = 'demo@hishab.app'")
            user = cursor.fetchone()
            if not user:
                user_id = seed_demo_student(conn)
                cursor.execute("SELECT * FROM users WHERE id = ?", (user_id,))
                user = cursor.fetchone()

            token = secrets.token_hex(24)
            expires_at = (datetime.now() + timedelta(days=7)).strftime("%Y-%m-%d %H:%M:%S")
            cursor.execute("INSERT INTO sessions (token, user_id, expires_at) VALUES (?, ?, ?)", (token, user['id'], expires_at))
            conn.commit()
            conn.close()

            u_dict = dict(user)
            u_dict['name'] = u_dict['full_name']
            del u_dict['password_hash']
            del u_dict['salt']

            return self.send_json({'success': True, 'token': token, 'user': u_dict})

        # ======================================================================
        # AUTHENTICATION: FORGOT & RESET PASSWORD
        # ======================================================================
        if path == '/api/auth/forgot-password':
            email = data.get('email', '').strip().lower()
            conn = get_db()
            cursor = conn.cursor()
            cursor.execute("SELECT id FROM users WHERE email = ?", (email,))
            user = cursor.fetchone()
            if user:
                reset_token = secrets.token_hex(20)
                expires = (datetime.now() + timedelta(hours=1)).strftime("%Y-%m-%d %H:%M:%S")
                cursor.execute("UPDATE users SET reset_token = ?, reset_token_expires = ? WHERE id = ?", (reset_token, expires, user['id']))
                conn.commit()
                # In production, send email; in local dev, provide token for convenience
                conn.close()
                return self.send_json({'success': True, 'message': 'Password reset instructions have been generated.', 'reset_token': reset_token})
            conn.close()
            return self.send_json({'success': True, 'message': 'If that email is registered, instructions have been sent.'})

        if path == '/api/auth/reset-password':
            token = data.get('token', '').strip()
            new_password = data.get('password', '').strip()
            if not token or not new_password or len(new_password) < 6:
                return self.send_json({'error': 'Valid reset token and minimum 6-character password required.'}, 400)

            conn = get_db()
            cursor = conn.cursor()
            cursor.execute("SELECT id, reset_token_expires FROM users WHERE reset_token = ?", (token,))
            user = cursor.fetchone()
            if not user:
                conn.close()
                return self.send_json({'error': 'Invalid or expired password reset token.'}, 400)

            pwd_hash, salt = hash_password(new_password)
            cursor.execute("""
                UPDATE users SET password_hash = ?, salt = ?, reset_token = NULL, reset_token_expires = NULL
                WHERE id = ?
            """, (pwd_hash, salt, user['id']))
            # Invalidate existing sessions
            cursor.execute("DELETE FROM sessions WHERE user_id = ?", (user['id'],))
            conn.commit()
            conn.close()
            return self.send_json({'success': True, 'message': 'Password has been successfully updated. Please sign in.'})

        # Logout
        if path == '/api/auth/logout':
            auth_header = self.headers.get('Authorization', '')
            if auth_header.startswith('Bearer '):
                t = auth_header[7:].strip()
                conn = get_db()
                conn.execute("DELETE FROM sessions WHERE token = ?", (t,))
                conn.commit()
                conn.close()
            return self.send_json({'success': True})

        # ----------------------------------------------------------------------
        # PROTECTED ENDPOINTS (Strict User Authorization)
        # ----------------------------------------------------------------------
        user = self.get_authenticated_user()
        if not user:
            return self.send_json({'error': 'Unauthorized. Please sign in.'}, 401)
        uid = user['id']

        # ======================================================================
        # FEATURE 7: ADD TRANSACTION (Income / Expense / Transfer)
        # ======================================================================
        if path == '/api/transactions':
            title = data.get('title', '').strip() or data.get('description', '').strip()
            amount = float(data.get('amount', 0))
            category = data.get('category', 'Other').strip()
            account = data.get('account', 'Cash').strip()
            txn_type = data.get('type', 'expense').strip()
            notes = data.get('notes', '').strip()
            date_str = data.get('date', '').strip()

            if not title or amount <= 0:
                return self.send_json({'error': 'Valid transaction title and amount are required.'}, 400)

            # Date handling
            if date_str and re.match(r"^\d{4}-\d{2}-\d{2}$", date_str):
                txn_date = datetime.strptime(date_str, "%Y-%m-%d")
            else:
                txn_date = datetime.now()
                date_str = txn_date.strftime("%Y-%m-%d")

            year = txn_date.year
            month = txn_date.month

            conn = get_db()
            cursor = conn.cursor()

            # Atomic Wallet Balance Update
            if txn_type == 'expense':
                cursor.execute("UPDATE wallets SET balance = balance - ? WHERE user_id = ? AND name = ?", (amount, uid, account))
            elif txn_type == 'income':
                cursor.execute("UPDATE wallets SET balance = balance + ? WHERE user_id = ? AND name = ?", (amount, uid, account))

            cursor.execute("""
                INSERT INTO transactions (user_id, type, amount, category_name, account_name, description, notes, transaction_date, transaction_year, transaction_month)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """, (uid, txn_type, amount, category, account, title, notes, date_str, year, month))
            new_id = cursor.lastrowid

            conn.commit()
            conn.close()

            # Broadcast real-time update to all tabs of this user
            broadcast_user_update(uid, "transaction_added", {'id': new_id, 'amount': amount})
            return self.send_json({'success': True, 'id': new_id})

        # ======================================================================
        # INTERNAL WALLET TRANSFERS
        # ======================================================================
        if path == '/api/wallets/transfer':
            from_acc = data.get('from', '').strip()
            to_acc = data.get('to', '').strip()
            amount = float(data.get('amount', 0))
            include_fee = data.get('include_fee', False)

            if not from_acc or not to_acc or from_acc == to_acc or amount <= 0:
                return self.send_json({'error': 'Invalid transfer source, destination, or amount.'}, 400)

            conn = get_db()
            cursor = conn.cursor()
            cursor.execute("SELECT balance FROM wallets WHERE user_id = ? AND name = ?", (uid, from_acc))
            row = cursor.fetchone()
            if not row or row['balance'] < amount:
                conn.close()
                return self.send_json({'error': f'Insufficient balance in {from_acc}.'}, 400)

            # Move funds without affecting income/expense totals
            cursor.execute("UPDATE wallets SET balance = balance - ? WHERE user_id = ? AND name = ?", (amount, uid, from_acc))
            cursor.execute("UPDATE wallets SET balance = balance + ? WHERE user_id = ? AND name = ?", (amount, uid, to_acc))

            today_str = datetime.now().strftime("%Y-%m-%d")
            now = datetime.now()

            # Log internal transfer record
            cursor.execute("""
                INSERT INTO transactions (user_id, type, amount, category_name, account_name, to_account_name, description, notes, transaction_date, transaction_year, transaction_month)
                VALUES (?, 'transfer', ?, 'Transfer', ?, ?, ?, 'Internal balance transfer', ?, ?, ?)
            """, (uid, amount, from_acc, to_acc, f"Transfer: {from_acc} → {to_acc}", today_str, now.year, now.month))

            # Optional bKash / Nagad cash-out fee (1.49%)
            if include_fee:
                fee = round(amount * 0.0149, 2)
                cursor.execute("UPDATE wallets SET balance = balance - ? WHERE user_id = ? AND name = ?", (fee, uid, from_acc))
                cursor.execute("""
                    INSERT INTO transactions (user_id, type, amount, category_name, account_name, description, notes, transaction_date, transaction_year, transaction_month)
                    VALUES (?, 'expense', ?, 'Personal', ?, ?, '1.49% bKash cash-out fee', ?, ?, ?)
                """, (uid, fee, from_acc, f"Cash-out Fee ({from_acc})", today_str, now.year, now.month))

            conn.commit()
            conn.close()

            broadcast_user_update(uid, "transfer_completed")
            return self.send_json({'success': True})

        # Reconcile Wallet Balance
        if path == '/api/wallets/reconcile':
            acc_name = data.get('name')
            new_bal = float(data.get('balance', 0))
            conn = get_db()
            conn.execute("UPDATE wallets SET balance = ? WHERE user_id = ? AND name = ?", (new_bal, uid, acc_name))
            conn.commit()
            conn.close()
            broadcast_user_update(uid, "wallet_reconciled")
            return self.send_json({'success': True})

        # ======================================================================
        # FEATURE 2: MESS & HOSTEL EXPENSE SPLITTING
        # ======================================================================
        if path == '/api/mess/split':
            title = data.get('title', 'Mess Expense').strip()
            total = float(data.get('total', 0))
            payer = data.get('payer', 'Me')

            if total <= 0:
                return self.send_json({'error': 'Invalid mess expense amount.'}, 400)

            conn = get_db()
            cursor = conn.cursor()
            cursor.execute("SELECT COUNT(*) as count FROM roommates WHERE user_id = ?", (uid,))
            rm_count = cursor.fetchone()['count'] or 4
            share = round(total / rm_count, 2)
            now = datetime.now()
            today_str = now.strftime("%Y-%m-%d")

            if payer == 'Me':
                # Personal share logged as food expense, remaining is receivable
                cursor.execute("UPDATE wallets SET balance = balance - ? WHERE user_id = ? AND name = 'Cash'", (total, uid))
                cursor.execute("""
                    INSERT INTO transactions (user_id, type, amount, category_name, account_name, description, notes, transaction_date, transaction_year, transaction_month)
                    VALUES (?, 'expense', ?, 'Food', 'Cash', ?, ?, ?, ?, ?)
                """, (uid, share, f"{title} (My Share 1/{rm_count})", f"Full bazaar was {total}", today_str, now.year, now.month))

                cursor.execute("UPDATE roommates SET balance = balance - ? WHERE user_id = ? AND name NOT LIKE '%(Me)%'", (share, uid))

            cursor.execute("""
                INSERT INTO mess_expenses (user_id, title, total, payer, date_str)
                VALUES (?, ?, ?, ?, ?)
            """, (uid, title, total, 'Nafis (Me)' if payer == 'Me' else payer, today_str))

            conn.commit()
            conn.close()

            broadcast_user_update(uid, "mess_updated")
            return self.send_json({'success': True})

        # Roommate Management
        if path == '/api/roommates':
            name = data.get('name', '').strip()
            room = data.get('room', 'Room 3B').strip()
            deposit = float(data.get('deposit', 0))
            if not name:
                return self.send_json({'error': 'Roommate name is required.'}, 400)

            conn = get_db()
            cursor = conn.cursor()
            cursor.execute("""
                INSERT INTO roommates (user_id, name, room, balance, meals, deposit)
                VALUES (?, ?, ?, 0, 0, ?)
            """, (uid, name, room, deposit))
            new_id = cursor.lastrowid
            conn.commit()
            conn.close()

            broadcast_user_update(uid, "roommate_added")
            return self.send_json({'success': True, 'id': new_id})

        if path == '/api/roommates/meal':
            rm_id = int(data.get('id', 0))
            delta = int(data.get('delta', 0))
            conn = get_db()
            # Enforce user_id ownership
            conn.execute("UPDATE roommates SET meals = MAX(0, meals + ?) WHERE user_id = ? AND id = ?", (delta, uid, rm_id))
            conn.commit()
            conn.close()

            broadcast_user_update(uid, "meal_stepped")
            return self.send_json({'success': True})

        if path == '/api/roommates/settle':
            rm_id = int(data.get('id', 0))
            conn = get_db()
            cursor = conn.cursor()
            cursor.execute("SELECT balance, name FROM roommates WHERE user_id = ? AND id = ?", (uid, rm_id))
            row = cursor.fetchone()
            if row:
                debt = abs(row['balance'])
                cursor.execute("UPDATE wallets SET balance = balance + ? WHERE user_id = ? AND name = 'Cash'", (debt, uid))
                cursor.execute("UPDATE roommates SET balance = 0 WHERE user_id = ? AND id = ?", (uid, rm_id))
                conn.commit()
            conn.close()

            broadcast_user_update(uid, "roommate_settled")
            return self.send_json({'success': True})

        # ======================================================================
        # FEATURE 3: STUDENT LOANS & DEBTS (দেনা-পাওনা)
        # ======================================================================
        if path == '/api/loans':
            person = data.get('person', '').strip()
            amount = float(data.get('amount', 0))
            loan_type = data.get('type', 'borrowed')
            acc = data.get('account', 'Cash')

            if not person or amount <= 0:
                return self.send_json({'error': 'Valid person and amount are required.'}, 400)

            conn = get_db()
            cursor = conn.cursor()

            if loan_type == 'borrowed':
                cursor.execute("UPDATE wallets SET balance = balance + ? WHERE user_id = ? AND name = ?", (amount, uid, acc))
            else:
                if cursor.execute("SELECT balance FROM wallets WHERE user_id = ? AND name = ?", (uid, acc)).fetchone()['balance'] < amount:
                    conn.close()
                    return self.send_json({'error': f'Insufficient balance in {acc}.'}, 400)
                cursor.execute("UPDATE wallets SET balance = balance - ? WHERE user_id = ? AND name = ?", (amount, uid, acc))

            today_str = datetime.now().strftime("%Y-%m-%d")
            cursor.execute("""
                INSERT INTO loans (user_id, person, amount, repaid, type, account_name, date_str)
                VALUES (?, ?, ?, 0, ?, ?, ?)
            """, (uid, person, amount, loan_type, acc, today_str))

            conn.commit()
            conn.close()

            broadcast_user_update(uid, "loan_added")
            return self.send_json({'success': True})

        if path == '/api/loans/repay':
            loan_id = int(data.get('id', 0))
            amount = float(data.get('amount', 0))

            conn = get_db()
            cursor = conn.cursor()
            cursor.execute("SELECT * FROM loans WHERE user_id = ? AND id = ?", (uid, loan_id))
            loan = cursor.fetchone()

            if not loan or amount <= 0:
                conn.close()
                return self.send_json({'error': 'Loan not found or invalid amount.'}, 400)

            cursor.execute("UPDATE loans SET repaid = MIN(amount, repaid + ?) WHERE user_id = ? AND id = ?", (amount, uid, loan_id))

            if loan['type'] == 'borrowed':
                cursor.execute("UPDATE wallets SET balance = balance - ? WHERE user_id = ? AND name = ?", (amount, uid, loan['account_name']))
            else:
                cursor.execute("UPDATE wallets SET balance = balance + ? WHERE user_id = ? AND name = ?", (amount, uid, loan['account_name']))

            conn.commit()
            conn.close()

            broadcast_user_update(uid, "loan_repaid")
            return self.send_json({'success': True})

        # ======================================================================
        # FEATURE 9: MONTHLY BUDGET MANAGEMENT
        # ======================================================================
        if path == '/api/budgets':
            now = datetime.now()
            year = int(data.get('year', now.year))
            month = int(data.get('month', now.month))
            total_budget = float(data.get('total_budget', 0))
            categories = data.get('categories', {}) # { "Food": 4000, "Transport": 1000 }

            conn = get_db()
            cursor = conn.cursor()
            cursor.execute("""
                INSERT INTO budgets (user_id, year, month, total_budget)
                VALUES (?, ?, ?, ?)
                ON CONFLICT(user_id, year, month) DO UPDATE SET total_budget = excluded.total_budget, updated_at = CURRENT_TIMESTAMP
            """, (uid, year, month, total_budget))
            cursor.execute("SELECT id FROM budgets WHERE user_id = ? AND year = ? AND month = ?", (uid, year, month))
            b_id = cursor.fetchone()['id']

            for cat_name, alloc in categories.items():
                cursor.execute("""
                    INSERT INTO category_budgets (user_id, budget_id, category_name, allocated_amount)
                    VALUES (?, ?, ?, ?)
                    ON CONFLICT(budget_id, category_name) DO UPDATE SET allocated_amount = excluded.allocated_amount
                """, (uid, b_id, cat_name, float(alloc)))

            conn.commit()
            conn.close()

            broadcast_user_update(uid, "budget_updated")
            return self.send_json({'success': True})

        # Profile Update
        if path == '/api/profile':
            full_name = data.get('name', '').strip() or data.get('full_name', '').strip()
            uni = data.get('university', '').strip()
            mess = data.get('mess_name', '').strip()
            allowance = float(data.get('monthly_allowance', 8000))
            emergency = float(data.get('emergency_reserve', 1000))

            conn = get_db()
            conn.execute("""
                UPDATE users SET full_name = ?, university = ?, mess_name = ?, monthly_allowance = ?, emergency_reserve = ?, updated_at = CURRENT_TIMESTAMP
                WHERE id = ?
            """, (full_name, uni, mess, allowance, emergency, uid))
            conn.commit()
            conn.close()

            broadcast_user_update(uid, "profile_updated")
            return self.send_json({'success': True})

        self.send_error(404, "Endpoint not found")

    # --------------------------------------------------------------------------
    # API HANDLERS (PUT) — Transaction & Budget Editing
    # --------------------------------------------------------------------------

    def handle_api_put(self, path):
        user = self.get_authenticated_user()
        if not user:
            return self.send_json({'error': 'Unauthorized'}, 401)
        uid = user['id']
        data = self.parse_json()

        # EDIT TRANSACTION WITH ATOMIC RECONCILIATION
        if path.startswith('/api/transactions/'):
            txn_id = int(path.split('/')[-1])
            new_title = data.get('title', '').strip() or data.get('description', '').strip()
            new_amount = float(data.get('amount', 0))
            new_cat = data.get('category', 'Other').strip()
            new_acc = data.get('account', 'Cash').strip()
            new_date = data.get('date', '').strip()
            new_notes = data.get('notes', '').strip()

            if not new_title or new_amount <= 0:
                return self.send_json({'error': 'Invalid title or amount.'}, 400)

            conn = get_db()
            cursor = conn.cursor()

            # Strict Ownership & IDOR Protection: only select where user_id = uid
            cursor.execute("SELECT * FROM transactions WHERE id = ? AND user_id = ?", (txn_id, uid))
            old_txn = cursor.fetchone()
            if not old_txn:
                conn.close()
                return self.send_json({'error': 'Transaction not found or access denied.'}, 404)

            # Revert old transaction effect on old wallet
            if old_txn['type'] == 'expense':
                cursor.execute("UPDATE wallets SET balance = balance + ? WHERE user_id = ? AND name = ?", (old_txn['amount'], uid, old_txn['account_name']))
            elif old_txn['type'] == 'income':
                cursor.execute("UPDATE wallets SET balance = balance - ? WHERE user_id = ? AND name = ?", (old_txn['amount'], uid, old_txn['account_name']))

            # Apply new transaction effect on new wallet
            if old_txn['type'] == 'expense':
                cursor.execute("UPDATE wallets SET balance = balance - ? WHERE user_id = ? AND name = ?", (new_amount, uid, new_acc))
            elif old_txn['type'] == 'income':
                cursor.execute("UPDATE wallets SET balance = balance + ? WHERE user_id = ? AND name = ?", (new_amount, uid, new_acc))

            # Date parsing
            if new_date and re.match(r"^\d{4}-\d{2}-\d{2}$", new_date):
                dt = datetime.strptime(new_date, "%Y-%m-%d")
            else:
                dt = datetime.now()
                new_date = dt.strftime("%Y-%m-%d")

            cursor.execute("""
                UPDATE transactions
                SET description = ?, amount = ?, category_name = ?, account_name = ?,
                    transaction_date = ?, transaction_year = ?, transaction_month = ?,
                    notes = ?, updated_at = CURRENT_TIMESTAMP
                WHERE id = ? AND user_id = ?
            """, (new_title, new_amount, new_cat, new_acc, new_date, dt.year, dt.month, new_notes, txn_id, uid))

            conn.commit()
            conn.close()

            broadcast_user_update(uid, "transaction_updated", {'id': txn_id})
            return self.send_json({'success': True})

        self.send_error(404, "Endpoint not found")

    # --------------------------------------------------------------------------
    # API HANDLERS (DELETE) — Transaction Deletion with Atomic Balance Reversal
    # --------------------------------------------------------------------------

    def handle_api_delete(self, path):
        user = self.get_authenticated_user()
        if not user:
            return self.send_json({'error': 'Unauthorized'}, 401)
        uid = user['id']

        if path.startswith('/api/transactions/'):
            txn_id = int(path.split('/')[-1])
            conn = get_db()
            cursor = conn.cursor()

            # Strict Ownership & IDOR Protection: only query where user_id = uid
            cursor.execute("SELECT * FROM transactions WHERE id = ? AND user_id = ?", (txn_id, uid))
            txn = cursor.fetchone()

            if not txn:
                conn.close()
                return self.send_json({'error': 'Transaction not found or access denied.'}, 404)

            # Atomically reverse wallet balance
            if txn['type'] == 'expense':
                cursor.execute("UPDATE wallets SET balance = balance + ? WHERE user_id = ? AND name = ?", (txn['amount'], uid, txn['account_name']))
            elif txn['type'] == 'income':
                cursor.execute("UPDATE wallets SET balance = balance - ? WHERE user_id = ? AND name = ?", (txn['amount'], uid, txn['account_name']))
            elif txn['type'] == 'transfer':
                cursor.execute("UPDATE wallets SET balance = balance + ? WHERE user_id = ? AND name = ?", (txn['amount'], uid, txn['account_name']))
                if txn['to_account_name']:
                    cursor.execute("UPDATE wallets SET balance = balance - ? WHERE user_id = ? AND name = ?", (txn['amount'], uid, txn['to_account_name']))

            cursor.execute("DELETE FROM transactions WHERE id = ? AND user_id = ?", (txn_id, uid))
            conn.commit()
            conn.close()

            broadcast_user_update(uid, "transaction_deleted", {'id': txn_id})
            return self.send_json({'success': True})

        self.send_error(404, "Endpoint not found")

# ==============================================================================
# MAIN RUNNER
# ==============================================================================

def run_server():
    init_db()
    server_address = ('0.0.0.0', PORT)
    httpd = ThreadedHTTPServer(server_address, HishabRequestHandler)
    print("=" * 70)
    print("  Hishab (হিসাব) — Production SaaS Multi-User Financial Platform")
    print("=" * 70)
    print(f"  Local PC URL:        http://localhost:{PORT}")
    print(f"  Mobile / iPhone:     http://192.168.0.157:{PORT}")
    print(f"  Database Engine:     SQLite 3 (ACID, WAL Mode, Strict Multi-Tenancy)")
    print(f"  Database Location:   {DB_PATH}")
    print(f"  Real-Time Engine:    Server-Sent Events (SSE) Bus Active")
    print("=" * 70)
    print("  Serving API & Web App... Press Ctrl+C to stop.")
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        print("\nShutting down server cleanly...")
        httpd.server_close()

if __name__ == '__main__':
    run_server()
