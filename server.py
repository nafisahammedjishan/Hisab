#!/usr/bin/env python3
"""
Hishab (হিসাব) — Smart Student Expense Tracker & Financial OS
Full Backend Server with SQLite Database & Multi-User Authentication.
Zero external dependencies (uses standard library http.server, sqlite3, hashlib, json).
"""

import os
import sys
import json
import sqlite3
import hashlib
import secrets
import mimetypes
from datetime import datetime
from http.server import HTTPServer, SimpleHTTPRequestHandler
from socketserver import ThreadingMixIn

PORT = 8080
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
STATIC_DIR = os.path.join(BASE_DIR, "web-preview")
DATA_DIR = os.path.join(BASE_DIR, "data")
DB_PATH = os.path.join(DATA_DIR, "hishab.db")

os.makedirs(DATA_DIR, exist_ok=True)
os.makedirs(STATIC_DIR, exist_ok=True)

# ==============================================================================
# DATABASE INITIALIZATION & SCHEMA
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

    cursor.executescript("""
    CREATE TABLE IF NOT EXISTS users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        email TEXT UNIQUE NOT NULL,
        password_hash TEXT NOT NULL,
        salt TEXT NOT NULL,
        name TEXT NOT NULL,
        university TEXT DEFAULT 'University of Dhaka (DU)',
        mess_name TEXT DEFAULT 'Green View Mess (রুম ৩বি)',
        monthly_allowance REAL DEFAULT 8000.0,
        emergency_reserve REAL DEFAULT 1000.0,
        days_remaining INTEGER DEFAULT 10,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    );

    CREATE TABLE IF NOT EXISTS sessions (
        token TEXT PRIMARY KEY,
        user_id INTEGER NOT NULL,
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
        title TEXT NOT NULL,
        category TEXT NOT NULL,
        account_name TEXT NOT NULL,
        amount REAL NOT NULL,
        type TEXT NOT NULL, -- 'expense', 'income', 'transfer'
        notes TEXT,
        date_str TEXT DEFAULT 'Today',
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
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
        type TEXT NOT NULL, -- 'borrowed', 'lent'
        account_name TEXT DEFAULT 'Cash',
        date_str TEXT DEFAULT 'Today',
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
    );

    CREATE TABLE IF NOT EXISTS budgets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        category TEXT NOT NULL,
        limit_amount REAL NOT NULL,
        spent_amount REAL DEFAULT 0.0,
        FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
        UNIQUE(user_id, category)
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

    # Seed Default Demo Student if not present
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
        INSERT INTO users (email, password_hash, salt, name, university, mess_name, monthly_allowance, emergency_reserve, days_remaining)
        VALUES ('demo@hishab.app', ?, ?, 'Nafis Iqbal', 'University of Dhaka (DU)', 'Green View Mess (রুম ৩বি)', 8000, 1000, 10)
    """, (pwd_hash, salt))
    user_id = cursor.lastrowid

    # Seed Wallets
    wallets = [
        ('Cash', 800, 'Cash'),
        ('bKash', 1500, 'MobileWallet'),
        ('Nagad', 500, 'MobileWallet'),
        ('Rocket', 0, 'MobileWallet'),
        ('Bank', 2000, 'BankAccount')
    ]
    cursor.executemany("INSERT INTO wallets (user_id, name, balance, account_type) VALUES (?, ?, ?, ?)",
                       [(user_id, w[0], w[1], w[2]) for w in wallets])

    # Seed Sample Transactions
    txns = [
        ('Tong-er Cha & Biscuit', 'Food', 'Cash', 25, 'expense', 'Evening cha at TSC', 'Today'),
        ('Rickshaw to Campus', 'Transportation', 'Cash', 40, 'expense', 'Curzon Hall to Nilkhet', 'Today'),
        ('Mess Lunch (মিল)', 'Food', 'bKash', 110, 'expense', 'Mess dining room meal', 'Yesterday'),
        ('Tuition Payment Received', 'Income', 'Bank', 3000, 'income', 'Class 10 Physics Tuition', '8 Nov'),
        ('Photocopy & Assignment Print', 'Education', 'Cash', 80, 'expense', 'Nilkhet book print', '7 Nov')
    ]
    cursor.executemany("""
        INSERT INTO transactions (user_id, title, category, account_name, amount, type, notes, date_str)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)
    """, [(user_id, t[0], t[1], t[2], t[3], t[4], t[5], t[6]) for t in txns])

    # Seed Roommates
    roommates = [
        ('Tanvir', 'Room 3B', -300, 32, 2000),
        ('Sakib', 'Room 3B', -300, 30, 1800),
        ('Rahim', 'Room 3A', -300, 28, 1500),
        ('Nafis (Me)', 'Room 3B', 900, 30, 2500)
    ]
    cursor.executemany("""
        INSERT INTO roommates (user_id, name, room, balance, meals, deposit)
        VALUES (?, ?, ?, ?, ?, ?)
    """, [(user_id, r[0], r[1], r[2], r[3], r[4]) for r in roommates])

    # Seed Mess Expenses
    mess_exps = [
        ('Weekly Bazaar (সদাই)', 1200, 'Nafis (Me)', '9 Nov'),
        ('Mess Wi-Fi Bill', 600, 'Tanvir', '5 Nov')
    ]
    cursor.executemany("""
        INSERT INTO mess_expenses (user_id, title, total, payer, date_str)
        VALUES (?, ?, ?, ?, ?)
    """, [(user_id, m[0], m[1], m[2], m[3]) for m in mess_exps])

    # Seed Loans
    loans = [
        ('Fahim (Classmate)', 1000, 0, 'borrowed', 'bKash', '5 Nov'),
        ('Sakib (Roommate)', 500, 0, 'lent', 'Cash', '7 Nov')
    ]
    cursor.executemany("""
        INSERT INTO loans (user_id, person, amount, repaid, type, account_name, date_str)
        VALUES (?, ?, ?, ?, ?, ?, ?)
    """, [(user_id, l[0], l[1], l[2], l[3], l[4], l[5]) for l in loans])

    # Seed Budgets
    budgets = [
        ('Food', 4000, 2150),
        ('Accommodation', 2000, 1500),
        ('Transportation', 1000, 480),
        ('Education', 1000, 360)
    ]
    cursor.executemany("""
        INSERT INTO budgets (user_id, category, limit_amount, spent_amount)
        VALUES (?, ?, ?, ?)
    """, [(user_id, b[0], b[1], b[2]) for b in budgets])

    # Seed Recurring Bills
    bills = [
        ('Mess Wi-Fi Bill', 150, '15 Nov'),
        ('Hostel Rent Share', 1800, '25 Nov'),
        ('Mobile Data Pack', 198, '18 Nov')
    ]
    cursor.executemany("""
        INSERT INTO recurring_bills (user_id, name, amount, due_date)
        VALUES (?, ?, ?, ?)
    """, [(user_id, b[0], b[1], b[2]) for b in bills])

    conn.commit()
    print("✓ Seeded default Demo Student profile in SQLite database.")
    return user_id

# ==============================================================================
# HTTP REQUEST HANDLER & REST API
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
            SELECT u.* FROM users u
            JOIN sessions s ON u.id = s.user_id
            WHERE s.token = ?
        """, (token,))
        user = cursor.fetchone()
        conn.close()
        return dict(user) if user else None

    # --------------------------------------------------------------------------
    # ROUTING
    # --------------------------------------------------------------------------

    def do_GET(self):
        path = self.path.split('?')[0]

        if path.startswith('/api/'):
            return self.handle_api_get(path)

        # Serve Static Files
        return super().do_GET()

    def do_POST(self):
        path = self.path.split('?')[0]

        if path.startswith('/api/'):
            return self.handle_api_post(path)

        self.send_error(404, "Endpoint not found")

    def do_DELETE(self):
        path = self.path.split('?')[0]

        if path.startswith('/api/'):
            return self.handle_api_delete(path)

        self.send_error(404, "Endpoint not found")

    # --------------------------------------------------------------------------
    # API HANDLERS (GET)
    # --------------------------------------------------------------------------

    def handle_api_get(self, path):
        # Current User Profile
        if path == '/api/auth/me':
            user = self.get_authenticated_user()
            if not user:
                return self.send_json({'authenticated': False}, 401)
            del user['password_hash']
            del user['salt']
            return self.send_json({'authenticated': True, 'user': user})

        # Full Sync: Fetch user's entire state from SQLite Database
        if path == '/api/sync':
            user = self.get_authenticated_user()
            if not user:
                return self.send_json({'error': 'Unauthorized'}, 401)

            uid = user['id']
            conn = get_db()
            cursor = conn.cursor()

            # Wallets
            cursor.execute("SELECT name, balance FROM wallets WHERE user_id = ?", (uid,))
            wallets = {row['name']: row['balance'] for row in cursor.fetchall()}

            # Transactions
            cursor.execute("""
                SELECT id, title, category, account_name as account, amount, type, notes, date_str as date
                FROM transactions WHERE user_id = ? ORDER BY id DESC LIMIT 100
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

            # Budgets
            cursor.execute("SELECT category, limit_amount as [limit], spent_amount as spent FROM budgets WHERE user_id = ?", (uid,))
            budgets = {row['category']: {'limit': row['limit'], 'spent': row['spent']} for row in cursor.fetchall()}

            # Recurring Bills
            cursor.execute("SELECT id, name, amount, due_date as dueDate FROM recurring_bills WHERE user_id = ? AND is_paid = 0", (uid,))
            bills = [dict(r) for r in cursor.fetchall()]

            # Today Spent calculation
            cursor.execute("SELECT COALESCE(SUM(amount), 0) as today_spent FROM transactions WHERE user_id = ? AND type = 'expense' AND date_str = 'Today'", (uid,))
            today_spent = cursor.fetchone()['today_spent']

            # Total Bazaar
            cursor.execute("SELECT COALESCE(SUM(total), 0) as bazaar_total FROM mess_expenses WHERE user_id = ?", (uid,))
            bazaar_total = cursor.fetchone()['bazaar_total']

            conn.close()

            del user['password_hash']
            del user['salt']

            return self.send_json({
                'user': user,
                'wallets': wallets,
                'transactions': txns,
                'roommates': roommates,
                'messExpenses': mess_expenses,
                'messBazaarTotal': bazaar_total,
                'loans': loans,
                'budgets': budgets,
                'recurringBills': bills,
                'todaySpent': today_spent
            })

        # Database Backup Export
        if path == '/api/backup':
            user = self.get_authenticated_user()
            if not user:
                return self.send_json({'error': 'Unauthorized'}, 401)
            # Re-use sync data for backup JSON
            return self.handle_api_get('/api/sync')

        self.send_error(404, "API endpoint not found")

    # --------------------------------------------------------------------------
    # API HANDLERS (POST)
    # --------------------------------------------------------------------------

    def handle_api_post(self, path):
        data = self.parse_json()

        # 1. Register New Student User
        if path == '/api/auth/register':
            email = data.get('email', '').strip().lower()
            password = data.get('password', '').strip()
            name = data.get('name', '').strip() or 'Student'
            university = data.get('university', 'University of Dhaka (DU)').strip()
            mess_name = data.get('mess_name', 'Green View Mess').strip()

            if not email or not password or len(password) < 4:
                return self.send_json({'error': 'Valid email and minimum 4-character password required'}, 400)

            conn = get_db()
            cursor = conn.cursor()
            cursor.execute("SELECT id FROM users WHERE email = ?", (email,))
            if cursor.fetchone():
                conn.close()
                return self.send_json({'error': 'An account with this email already exists'}, 400)

            pwd_hash, salt = hash_password(password)
            cursor.execute("""
                INSERT INTO users (email, password_hash, salt, name, university, mess_name)
                VALUES (?, ?, ?, ?, ?, ?)
            """, (email, pwd_hash, salt, name, university, mess_name))
            user_id = cursor.lastrowid

            # Seed default wallets
            wallets = [('Cash', 0, 'Cash'), ('bKash', 0, 'MobileWallet'), ('Nagad', 0, 'MobileWallet'), ('Rocket', 0, 'MobileWallet'), ('Bank', 0, 'BankAccount')]
            cursor.executemany("INSERT INTO wallets (user_id, name, balance, account_type) VALUES (?, ?, ?, ?)",
                               [(user_id, w[0], w[1], w[2]) for w in wallets])

            # Seed default category budgets
            budgets = [('Food', 4000, 0), ('Accommodation', 2000, 0), ('Transportation', 1000, 0), ('Education', 1000, 0)]
            cursor.executemany("INSERT INTO budgets (user_id, category, limit_amount, spent_amount) VALUES (?, ?, ?, ?)",
                               [(user_id, b[0], b[1], b[2]) for b in budgets])

            # Create session token
            token = secrets.token_hex(24)
            cursor.execute("INSERT INTO sessions (token, user_id) VALUES (?, ?)", (token, user_id))
            conn.commit()
            conn.close()

            return self.send_json({'success': True, 'token': token, 'user': {'id': user_id, 'name': name, 'email': email}})

        # 2. Login User
        if path == '/api/auth/login':
            email = data.get('email', '').strip().lower()
            password = data.get('password', '').strip()

            conn = get_db()
            cursor = conn.cursor()
            cursor.execute("SELECT * FROM users WHERE email = ?", (email,))
            user = cursor.fetchone()

            if not user:
                conn.close()
                return self.send_json({'error': 'Invalid email or password'}, 401)

            pwd_hash, _ = hash_password(password, user['salt'])
            if pwd_hash != user['password_hash']:
                conn.close()
                return self.send_json({'error': 'Invalid email or password'}, 401)

            token = secrets.token_hex(24)
            cursor.execute("INSERT INTO sessions (token, user_id) VALUES (?, ?)", (token, user['id']))
            conn.commit()
            conn.close()

            u_dict = dict(user)
            del u_dict['password_hash']
            del u_dict['salt']

            return self.send_json({'success': True, 'token': token, 'user': u_dict})

        # 3. One-Click Demo Login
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
            cursor.execute("INSERT INTO sessions (token, user_id) VALUES (?, ?)", (token, user['id']))
            conn.commit()
            conn.close()

            u_dict = dict(user)
            del u_dict['password_hash']
            del u_dict['salt']

            return self.send_json({'success': True, 'token': token, 'user': u_dict})

        # 4. Logout
        if path == '/api/auth/logout':
            auth_header = self.headers.get('Authorization', '')
            if auth_header.startswith('Bearer '):
                token = auth_header[7:].strip()
                conn = get_db()
                conn.execute("DELETE FROM sessions WHERE token = ?", (token,))
                conn.commit()
                conn.close()
            return self.send_json({'success': True})

        # Authenticated operations below:
        user = self.get_authenticated_user()
        if not user:
            return self.send_json({'error': 'Unauthorized'}, 401)
        uid = user['id']

        # 5. Add Transaction (Expense / Income)
        if path == '/api/transactions':
            title = data.get('title', '').strip()
            amount = float(data.get('amount', 0))
            category = data.get('category', 'Other')
            account = data.get('account', 'Cash')
            txn_type = data.get('type', 'expense')
            notes = data.get('notes', '')

            if not title or amount <= 0:
                return self.send_json({'error': 'Invalid transaction amount or title'}, 400)

            conn = get_db()
            cursor = conn.cursor()

            # Atomically update wallet balance
            if txn_type == 'expense':
                cursor.execute("UPDATE wallets SET balance = balance - ? WHERE user_id = ? AND name = ?", (amount, uid, account))
            elif txn_type == 'income':
                cursor.execute("UPDATE wallets SET balance = balance + ? WHERE user_id = ? AND name = ?", (amount, uid, account))

            cursor.execute("""
                INSERT INTO transactions (user_id, title, category, account_name, amount, type, notes, date_str)
                VALUES (?, ?, ?, ?, ?, ?, ?, 'Today')
            """, (uid, title, category, account, amount, txn_type, notes))
            new_id = cursor.lastrowid

            conn.commit()
            conn.close()
            return self.send_json({'success': True, 'id': new_id})

        # 6. Internal Transfer
        if path == '/api/wallets/transfer':
            from_acc = data.get('from')
            to_acc = data.get('to')
            amount = float(data.get('amount', 0))
            include_fee = data.get('include_fee', False)

            if not from_acc or not to_acc or from_acc == to_acc or amount <= 0:
                return self.send_json({'error': 'Invalid transfer accounts or amount'}, 400)

            conn = get_db()
            cursor = conn.cursor()

            # Verify balance
            cursor.execute("SELECT balance FROM wallets WHERE user_id = ? AND name = ?", (uid, from_acc))
            row = cursor.fetchone()
            if not row or row['balance'] < amount:
                conn.close()
                return self.send_json({'error': f'Insufficient balance in {from_acc}'}, 400)

            # Move money
            cursor.execute("UPDATE wallets SET balance = balance - ? WHERE user_id = ? AND name = ?", (amount, uid, from_acc))
            cursor.execute("UPDATE wallets SET balance = balance + ? WHERE user_id = ? AND name = ?", (amount, uid, to_acc))

            # Optional bKash cashout fee (1.49%)
            if include_fee:
                fee = round(amount * 0.0149, 2)
                cursor.execute("UPDATE wallets SET balance = balance - ? WHERE user_id = ? AND name = ?", (fee, uid, from_acc))
                cursor.execute("""
                    INSERT INTO transactions (user_id, title, category, account_name, amount, type, notes, date_str)
                    VALUES (?, ?, 'Personal', ?, ?, 'expense', '1.49% bKash cash-out fee', 'Today')
                """, (uid, f"Cash-out Fee ({from_acc})", from_acc, fee))

            conn.commit()
            conn.close()
            return self.send_json({'success': True})

        # 7. Edit Wallet Balance (Reconciliation)
        if path == '/api/wallets/reconcile':
            acc_name = data.get('name')
            new_bal = float(data.get('balance', 0))

            conn = get_db()
            conn.execute("UPDATE wallets SET balance = ? WHERE user_id = ? AND name = ?", (new_bal, uid, acc_name))
            conn.commit()
            conn.close()
            return self.send_json({'success': True})

        # 8. Record Shared Mess Expense
        if path == '/api/mess/split':
            title = data.get('title', 'Mess Expense').strip()
            total = float(data.get('total', 0))
            payer = data.get('payer', 'Me')

            if total <= 0:
                return self.send_json({'error': 'Invalid total amount'}, 400)

            conn = get_db()
            cursor = conn.cursor()

            cursor.execute("SELECT COUNT(*) as count FROM roommates WHERE user_id = ?", (uid,))
            rm_count = cursor.fetchone()['count'] or 4
            share = round(total / rm_count, 2)

            if payer == 'Me':
                # Deduct personal share as expense
                cursor.execute("UPDATE wallets SET balance = balance - ? WHERE user_id = ? AND name = 'Cash'", (total, uid))
                cursor.execute("""
                    INSERT INTO transactions (user_id, title, category, account_name, amount, type, notes, date_str)
                    VALUES (?, ?, 'Accommodation', 'Cash', ?, 'expense', ?, 'Today')
                """, (uid, f"{title} (My Share)", share, f"1/{rm_count} share of total {total}"))

                # Roommates owe the rest
                cursor.execute("UPDATE roommates SET balance = balance - ? WHERE user_id = ? AND name NOT LIKE '%(Me)%'", (share, uid))

            cursor.execute("""
                INSERT INTO mess_expenses (user_id, title, total, payer, date_str)
                VALUES (?, ?, ?, ?, 'Today')
            """, (uid, title, total, 'Nafis (Me)' if payer == 'Me' else payer))

            conn.commit()
            conn.close()
            return self.send_json({'success': True})

        # 9. Add Roommate
        if path == '/api/roommates':
            name = data.get('name', '').strip()
            room = data.get('room', 'Room 3B').strip()
            deposit = float(data.get('deposit', 0))

            if not name:
                return self.send_json({'error': 'Name is required'}, 400)

            conn = get_db()
            cursor = conn.cursor()
            cursor.execute("""
                INSERT INTO roommates (user_id, name, room, balance, meals, deposit)
                VALUES (?, ?, ?, 0, 0, ?)
            """, (uid, name, room, deposit))
            new_id = cursor.lastrowid
            conn.commit()
            conn.close()
            return self.send_json({'success': True, 'id': new_id})

        # 10. Update Roommate Meals (Stepper)
        if path == '/api/roommates/meal':
            rm_id = int(data.get('id', 0))
            delta = int(data.get('delta', 0))

            conn = get_db()
            conn.execute("UPDATE roommates SET meals = MAX(0, meals + ?) WHERE user_id = ? AND id = ?", (delta, uid, rm_id))
            conn.commit()
            conn.close()
            return self.send_json({'success': True})

        # 11. Settle Roommate
        if path == '/api/roommates/settle':
            rm_id = int(data.get('id', 0))
            conn = get_db()
            cursor = conn.cursor()
            cursor.execute("SELECT balance, name FROM roommates WHERE user_id = ? AND id = ?", (uid, rm_id))
            row = cursor.fetchone()
            if row:
                debt = abs(row['balance'])
                # Deposit settled cash into Cash wallet
                cursor.execute("UPDATE wallets SET balance = balance + ? WHERE user_id = ? AND name = 'Cash'", (debt, uid))
                cursor.execute("UPDATE roommates SET balance = 0 WHERE user_id = ? AND id = ?", (uid, rm_id))
                conn.commit()
            conn.close()
            return self.send_json({'success': True})

        # 12. Add Loan / Debt (দেনা-পাওনা)
        if path == '/api/loans':
            person = data.get('person', '').strip()
            amount = float(data.get('amount', 0))
            loan_type = data.get('type', 'borrowed')
            acc = data.get('account', 'Cash')

            if not person or amount <= 0:
                return self.send_json({'error': 'Invalid loan person or amount'}, 400)

            conn = get_db()
            cursor = conn.cursor()

            if loan_type == 'borrowed':
                # Borrowed: cash received
                cursor.execute("UPDATE wallets SET balance = balance + ? WHERE user_id = ? AND name = ?", (amount, uid, acc))
            else:
                # Lent: cash paid out
                cursor.execute("UPDATE wallets SET balance = balance - ? WHERE user_id = ? AND name = ?", (amount, uid, acc))

            cursor.execute("""
                INSERT INTO loans (user_id, person, amount, repaid, type, account_name, date_str)
                VALUES (?, ?, ?, 0, ?, ?, 'Today')
            """, (uid, person, amount, loan_type, acc))

            conn.commit()
            conn.close()
            return self.send_json({'success': True})

        # 13. Repay Loan
        if path == '/api/loans/repay':
            loan_id = int(data.get('id', 0))
            amount = float(data.get('amount', 0))

            conn = get_db()
            cursor = conn.cursor()
            cursor.execute("SELECT * FROM loans WHERE user_id = ? AND id = ?", (uid, loan_id))
            loan = cursor.fetchone()

            if not loan or amount <= 0:
                conn.close()
                return self.send_json({'error': 'Loan not found or invalid amount'}, 400)

            cursor.execute("UPDATE loans SET repaid = MIN(amount, repaid + ?) WHERE user_id = ? AND id = ?", (amount, uid, loan_id))

            # Adjust wallet balance
            if loan['type'] == 'borrowed':
                # Paying back what I borrowed -> money leaves wallet
                cursor.execute("UPDATE wallets SET balance = balance - ? WHERE user_id = ? AND name = ?", (amount, uid, loan['account_name']))
            else:
                # Friend returns what they borrowed -> money enters wallet
                cursor.execute("UPDATE wallets SET balance = balance + ? WHERE user_id = ? AND name = ?", (amount, uid, loan['account_name']))

            conn.commit()
            conn.close()
            return self.send_json({'success': True})

        # 14. Update Profile Settings
        if path == '/api/profile':
            name = data.get('name', '').strip()
            uni = data.get('university', '').strip()
            mess = data.get('mess_name', '').strip()
            allowance = float(data.get('monthly_allowance', 8000))
            emergency = float(data.get('emergency_reserve', 1000))

            conn = get_db()
            conn.execute("""
                UPDATE users SET name = ?, university = ?, mess_name = ?, monthly_allowance = ?, emergency_reserve = ?
                WHERE id = ?
            """, (name, uni, mess, allowance, emergency, uid))
            conn.commit()
            conn.close()
            return self.send_json({'success': True})

        self.send_error(404, "Endpoint not found")

    # --------------------------------------------------------------------------
    # API HANDLERS (DELETE)
    # --------------------------------------------------------------------------

    def handle_api_delete(self, path):
        user = self.get_authenticated_user()
        if not user:
            return self.send_json({'error': 'Unauthorized'}, 401)
        uid = user['id']

        # Delete transaction & reverse wallet
        if path.startswith('/api/transactions/'):
            txn_id = int(path.split('/')[-1])
            conn = get_db()
            cursor = conn.cursor()
            cursor.execute("SELECT * FROM transactions WHERE user_id = ? AND id = ?", (uid, txn_id))
            txn = cursor.fetchone()

            if txn:
                # Revert wallet balance
                if txn['type'] == 'expense':
                    cursor.execute("UPDATE wallets SET balance = balance + ? WHERE user_id = ? AND name = ?", (txn['amount'], uid, txn['account_name']))
                elif txn['type'] == 'income':
                    cursor.execute("UPDATE wallets SET balance = balance - ? WHERE user_id = ? AND name = ?", (txn['amount'], uid, txn['account_name']))

                cursor.execute("DELETE FROM transactions WHERE user_id = ? AND id = ?", (uid, txn_id))
                conn.commit()

            conn.close()
            return self.send_json({'success': True})

        self.send_error(404, "Endpoint not found")

# ==============================================================================
# MAIN RUNNER
# ==============================================================================

def run_server():
    init_db()
    server_address = ('0.0.0.0', PORT)
    httpd = ThreadedHTTPServer(server_address, HishabRequestHandler)
    print("=" * 65)
    print("  Hishab (হিসাব) — Production SQLite Server & REST API")
    print("=" * 65)
    print(f"  Local PC URL:      http://localhost:{PORT}")
    print(f"  Mobile / iPhone:   http://192.168.0.157:{PORT}")
    print(f"  Database Engine:   SQLite 3 (WAL Mode, ACID Trans)")
    print(f"  Database File:     {DB_PATH}")
    print("=" * 65)
    print("  Serving API & Web App... Press Ctrl+C to stop.")
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        print("\nShutting down server cleanly...")
        httpd.server_close()

if __name__ == '__main__':
    run_server()
