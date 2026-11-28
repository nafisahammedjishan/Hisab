#!/usr/bin/env python3
"""
Hishab (হিসাব) — Personal Expense Tracker (single owner, SQLite)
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
import io
from datetime import datetime, timedelta
from http.server import HTTPServer, SimpleHTTPRequestHandler
from socketserver import ThreadingMixIn
import threading

PORT = int(os.environ.get("HISHAB_PORT", "8080"))
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
STATIC_DIR = os.path.join(BASE_DIR, "web-preview")
DATA_DIR = os.path.join(BASE_DIR, "data")
DB_PATH = os.path.join(DATA_DIR, "hishab.db")
BACKUP_DIR = os.path.join(DATA_DIR, "backups")
BACKUP_KEEP = 30
SESSION_DAYS = 365
# HISHAB_PUBLIC=1 when running on the internet (e.g. PythonAnywhere via wsgi.py)
PUBLIC_MODE = os.environ.get("HISHAB_PUBLIC") == "1"
INVITE_REQUIRED = os.environ.get("HISHAB_REQUIRE_INVITE") == "1"
MIN_PASSWORD = 8 if PUBLIC_MODE else 4
# Network filesystems (like PythonAnywhere's) don't support WAL's shared memory
JOURNAL_MODE = os.environ.get("HISHAB_JOURNAL_MODE", "DELETE" if PUBLIC_MODE else "WAL")

# Brute-force protection: max 5 wrong passwords per 15 minutes per IP, 20 overall
_login_failures = {}
_login_lock = threading.Lock()
LOGIN_WINDOW = 15 * 60

def login_blocked(ip):
    now = time.time()
    with _login_lock:
        for k in list(_login_failures):
            _login_failures[k] = [t for t in _login_failures[k] if now - t < LOGIN_WINDOW]
            if not _login_failures[k]:
                del _login_failures[k]
        total = sum(len(v) for v in _login_failures.values())
        return len(_login_failures.get(ip, [])) >= 5 or total >= 20

def record_login_failure(ip):
    with _login_lock:
        _login_failures.setdefault(ip, []).append(time.time())

os.makedirs(DATA_DIR, exist_ok=True)
os.makedirs(STATIC_DIR, exist_ok=True)
os.makedirs(BACKUP_DIR, exist_ok=True)

# In-memory Real-Time Event Bus (SSE per user)
active_sse_subscribers = {} # { user_id: [response_queue, ...] }
sse_lock = threading.Lock()

def broadcast_user_update(user_id, event_type="sync", payload=None):
    """Notify all connected tabs/devices of a user that data has changed."""
    with sse_lock:
        queues = active_sse_subscribers.get(user_id, [])
        body = {'type': 'sync', 'event': event_type, 'user_id': user_id, 'timestamp': time.time()}
        if payload:
            body['payload'] = payload
        msg = f"data: {json.dumps(body)}\n\n"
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
    conn.execute(f"PRAGMA journal_mode={JOURNAL_MODE};")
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

    # Mess & Dining was removed: drop its tables if an older database still has them
    cursor.execute("DROP TABLE IF EXISTS roommates")
    cursor.execute("DROP TABLE IF EXISTS mess_expenses")
    cursor.execute("CREATE TABLE IF NOT EXISTS app_settings (key TEXT PRIMARY KEY, value TEXT)")
    conn.commit()
    flag = cursor.execute("SELECT value FROM app_settings WHERE key = 'personal_mode'").fetchone()
    if not flag:
        # One-time switch to personal mode: snapshot the DB, then remove the
        # demo/test accounts that never recorded anything.
        conn.close()
        backup_database("before-personal-mode")
        conn = get_db()
        cursor = conn.cursor()
        cursor.execute("""
            DELETE FROM users WHERE id NOT IN (SELECT DISTINCT user_id FROM transactions)
              AND id NOT IN (SELECT DISTINCT user_id FROM loans)
              AND id NOT IN (SELECT DISTINCT user_id FROM savings_goals)
        """)
        removed = cursor.rowcount
        cursor.execute("INSERT OR REPLACE INTO app_settings (key, value) VALUES ('personal_mode', '1')")
        conn.commit()
        if removed:
            print(f"✓ Personal mode: removed {removed} empty demo/test account(s). Snapshot kept in data/backups/.")
    # Multi-user: every account needs a login name. Give the original owner one from their name.
    for row in conn.execute("SELECT id, full_name FROM users WHERE email = 'me@hishab.local' OR email = ''").fetchall():
        conn.execute("UPDATE users SET email = ? WHERE id = ?", (unique_login(conn, slug_login(row['full_name']), row['id']), row['id']))
    if not conn.execute("SELECT 1 FROM app_settings WHERE key = 'invite_code'").fetchone():
        conn.execute("INSERT INTO app_settings (key, value) VALUES ('invite_code', ?)", (new_invite_code(),))
    conn.commit()
    conn.close()

LOGIN_RE = re.compile(r"^[a-z0-9][a-z0-9._@+-]{2,59}$")

def slug_login(name):
    base = re.sub(r"[^a-z0-9]+", "", (name or "").lower())[:20] or "user"
    return base if len(base) >= 3 else (base + "user")[:max(3, len(base))]

def unique_login(conn, wanted, exclude_id=None):
    cand, n = wanted, 1
    while conn.execute("SELECT 1 FROM users WHERE email = ? AND id IS NOT ?", (cand, exclude_id)).fetchone():
        n += 1
        cand = f"{wanted}{n}"
    return cand

def new_invite_code():
    alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
    return "HSB-" + "".join(secrets.choice(alphabet) for _ in range(6))

def get_setting(key, default=None):
    conn = get_db()
    row = conn.execute("SELECT value FROM app_settings WHERE key = ?", (key,)).fetchone()
    conn.close()
    return row['value'] if row else default

def set_setting(key, value):
    conn = get_db()
    conn.execute("INSERT OR REPLACE INTO app_settings (key, value) VALUES (?, ?)", (key, value))
    conn.commit()
    conn.close()

def owner_id():
    conn = get_db()
    row = conn.execute("SELECT MIN(id) FROM users").fetchone()
    conn.close()
    return row[0]

def owner_count():
    conn = get_db()
    n = conn.execute("SELECT COUNT(*) FROM users").fetchone()[0]
    conn.close()
    return n

def backup_database(label=None):
    """Consistent hot copy of the SQLite DB (safe while the server is running)."""
    if not os.path.exists(DB_PATH):
        return None
    stamp = datetime.now().strftime("%Y-%m-%d") if not label else datetime.now().strftime("%Y-%m-%d_%H%M%S") + "_" + label
    dest = os.path.join(BACKUP_DIR, f"hishab-{stamp}.db")
    src = sqlite3.connect(DB_PATH)
    dst = sqlite3.connect(dest)
    with dst:
        src.backup(dst)
    dst.close()
    src.close()
    daily = sorted(f for f in os.listdir(BACKUP_DIR) if re.match(r"^hishab-\d{4}-\d{2}-\d{2}\.db$", f))
    for old in daily[:-BACKUP_KEEP]:
        try:
            os.remove(os.path.join(BACKUP_DIR, old))
        except OSError:
            pass
    return dest

def auto_backup_loop():
    while True:
        try:
            today = os.path.join(BACKUP_DIR, f"hishab-{datetime.now().strftime('%Y-%m-%d')}.db")
            if not os.path.exists(today):
                backup_database()
                print(f"✓ Daily backup saved: {today}")
        except Exception as e:
            print("Backup failed:", e)
        time.sleep(3600)

def get_lan_ip():
    import socket
    try:
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.connect(("8.8.8.8", 80))
        ip = s.getsockname()[0]
        s.close()
        return ip
    except Exception:
        return "127.0.0.1"

def clamp_cycle_day(v, default=1):
    try:
        return min(31, max(1, int(v)))
    except (TypeError, ValueError):
        return default

def cycle_bounds(day, today=None):
    """Personal 30-day cycle: from the day money arrives until the day before it next month.
    Days 29-31 fall back to the last day of shorter months. Returns (start, end_exclusive) dates."""
    import calendar
    from datetime import date
    day = clamp_cycle_day(day)
    today = today or date.today()
    def on(y, m):
        return date(y, m, min(day, calendar.monthrange(y, m)[1]))
    start = on(today.year, today.month)
    if today < start:
        y, m = (today.year - 1, 12) if today.month == 1 else (today.year, today.month - 1)
        start = on(y, m)
    y, m = (start.year + 1, 1) if start.month == 12 else (start.year, start.month + 1)
    return start, on(y, m)

def new_session(cursor, user_id):
    token = secrets.token_hex(24)
    expires_at = (datetime.now() + timedelta(days=SESSION_DAYS)).strftime("%Y-%m-%d %H:%M:%S")
    cursor.execute("INSERT INTO sessions (token, user_id, expires_at) VALUES (?, ?, ?)", (token, user_id, expires_at))
    return token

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
        VALUES ('demo@hishab.app', ?, ?, 'Nafis Iqbal', 'University of Dhaka (DU)', 'Green View Mess (রুম ৩বি)', 0, 0)
    """, (pwd_hash, salt))
    user_id = cursor.lastrowid

    # Initialize clean zero-state workspace with ৳0.00 across all accounts
    create_zero_state_workspace(conn, user_id)
    print("✓ Pre-seeded isolated Demo Student profile with ৳0 clean slate (demo@hishab.app).")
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

    def end_headers(self):
        if not self.path.startswith('/api/'):
            self.send_header('Cache-Control', 'no-cache')
        super().end_headers()

    def log_message(self, format, *args):
        msg = format % args
        if '/api/' in msg and ('"GET' not in msg or '" 4' in msg or '" 5' in msg):
            sys.stderr.write("%s  %s\n" % (self.log_date_time_string(), msg))

    def do_OPTIONS(self):
        self.send_response(200)
        self.send_header('Access-Control-Allow-Origin', '*')
        self.send_header('Access-Control-Allow-Methods', 'GET, POST, PUT, DELETE, OPTIONS')
        self.send_header('Access-Control-Allow-Headers', 'Content-Type, Authorization')
        self.end_headers()

    def send_json(self, data, status=200, clear_site=False):
        body = json.dumps(data).encode('utf-8')
        self.send_response(status)
        if clear_site:
            # Wipes stale copies cached by the old cache-first service worker,
            # plus old localStorage demo data, in browsers still running an old version.
            self.send_header('Clear-Site-Data', '"cache", "storage"')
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
        elif 'token=' in self.path and '?' in self.path:
            q = dict(p.split('=', 1) for p in self.path.split('?', 1)[1].split('&') if '=' in p)
            token = q.get('token', '')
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
        if PUBLIC_MODE:
            # Hosted behind WSGI: long-lived streams aren't possible. 204 tells the
            # browser's EventSource to stop retrying; the app re-syncs after each change.
            self.send_response(204)
            self.end_headers()
            return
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

        if path == '/api/auth/status':
            conn = get_db()
            row = conn.execute("SELECT COUNT(*) FROM users").fetchone()
            conn.close()
            return self.send_json({'hasOwner': row[0] > 0, 'ownerName': None, 'minPassword': MIN_PASSWORD,
                                   'inviteRequired': INVITE_REQUIRED and row[0] > 0})

        # Invite code (only the first account, the owner, can see or change it)
        if path == '/api/invite':
            user = self.get_authenticated_user()
            if not user:
                return self.send_json({'error': 'Unauthorized'}, 401)
            if user['id'] != owner_id():
                return self.send_json({'error': 'Only the owner can see the invite code.'}, 403)
            return self.send_json({'code': get_setting('invite_code')})

        if path == '/api/backup/download':
            user = self.get_authenticated_user()
            if not user:
                return self.send_json({'error': 'Unauthorized'}, 401)
            if user['id'] != owner_id():
                return self.send_json({'error': 'The full database backup is only for the owner. Use the JSON backup or CSV export instead.'}, 403)
            dest = backup_database("manual")
            with open(dest, 'rb') as f:
                blob = f.read()
            self.send_response(200)
            self.send_header('Content-Type', 'application/octet-stream')
            self.send_header('Content-Disposition', f'attachment; filename="hishab-backup-{datetime.now().strftime("%Y-%m-%d")}.db"')
            self.send_header('Content-Length', str(len(blob)))
            self.end_headers()
            self.wfile.write(blob)
            return

        if path == '/api/export/csv':
            user = self.get_authenticated_user()
            if not user:
                return self.send_json({'error': 'Unauthorized'}, 401)
            import csv
            buf = io.StringIO()
            w = csv.writer(buf)
            w.writerow(['id', 'date', 'type', 'title', 'category', 'account', 'to_account', 'amount', 'fee', 'notes'])
            conn = get_db()
            for r in conn.execute("""SELECT id, transaction_date, type, description, category_name, account_name,
                                            to_account_name, amount, fee_amount, notes
                                     FROM transactions WHERE user_id = ? ORDER BY transaction_date, id""", (user['id'],)):
                w.writerow(list(r))
            conn.close()
            blob = ('\ufeff' + buf.getvalue()).encode('utf-8')
            self.send_response(200)
            self.send_header('Content-Type', 'text/csv; charset=utf-8')
            self.send_header('Content-Disposition', f'attachment; filename="hishab-transactions-{datetime.now().strftime("%Y-%m-%d")}.csv"')
            self.send_header('Content-Length', str(len(blob)))
            self.end_headers()
            self.wfile.write(blob)
            return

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
                return self.send_json({'error': 'Unauthorized'}, 401, clear_site=True)

            uid = user['id']
            now = datetime.now()
            cyc_start, cyc_end = cycle_bounds(user['budget_cycle_start_day'] or 1, now.date())
            cs, ce = cyc_start.isoformat(), cyc_end.isoformat()
            # Budgets are stored under the year/month in which the cycle starts
            cur_year = cyc_start.year
            cur_month = cyc_start.month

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
                ORDER BY transaction_date DESC, id DESC LIMIT 2000
            """, (uid,))
            txns = [dict(r) for r in cursor.fetchall()]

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
                WHERE user_id = ? AND type = 'expense' AND transaction_date >= ? AND transaction_date < ?
                GROUP BY category_name
            """, (uid, cs, ce))
            spent_by_cat = {r['category_name']: r['spent'] for r in cursor.fetchall()}

            budgets = {}
            for row in b_rows:
                cat = row['category_name']
                if cat:
                    budgets[cat] = {
                        'limit': row['allocated_amount'],
                        'spent': spent_by_cat.get(cat, 0.0)
                    }

            cursor.execute("SELECT id, title, target_amount, current_amount, target_date FROM savings_goals WHERE user_id = ? ORDER BY id", (uid,))
            savings_goals = [dict(r) for r in cursor.fetchall()]

            # Recurring Bills
            cursor.execute("SELECT id, name, amount, due_date as dueDate FROM recurring_bills WHERE user_id = ? AND is_paid = 0 ORDER BY due_date", (uid,))
            bills = [dict(r) for r in cursor.fetchall()]

            # Current Month Totals
            cursor.execute("""
                SELECT COALESCE(SUM(amount), 0) as month_income
                FROM transactions
                WHERE user_id = ? AND type = 'income' AND transaction_date >= ? AND transaction_date < ?
            """, (uid, cs, ce))
            month_income = cursor.fetchone()['month_income']

            cursor.execute("""
                SELECT COALESCE(SUM(amount), 0) as month_expense
                FROM transactions
                WHERE user_id = ? AND type = 'expense' AND transaction_date >= ? AND transaction_date < ?
            """, (uid, cs, ce))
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


            conn.close()

            del user['password_hash']
            del user['salt']

            # Empty State Detection: true when user has no transactions and starting fresh
            is_empty_state = len(txns) == 0

            return self.send_json({
                'user': user,
                'wallets': wallets,
                'transactions': txns,
                'loans': loans,
                'budgets': budgets,
                'totalBudget': cur_budget_total,
                'recurringBills': bills,
                'savingsGoals': savings_goals,
                'todaySpent': today_spent,
                'monthIncome': month_income,
                'monthExpense': month_expense,
                'monthSavings': month_income - month_expense,
                'totalIncome': all_time_income,
                'totalExpense': all_time_expense,
                'totalSavings': all_time_income - all_time_expense,
                'isEmptyState': is_empty_state,
                'isOwner': uid == owner_id(),
                'cycle': {
                    'day': clamp_cycle_day(user['budget_cycle_start_day'] or 1),
                    'start': cs,
                    'end': (cyc_end - timedelta(days=1)).isoformat(),
                    'nextStart': ce,
                    'daysLeft': max(1, (cyc_end - now.date()).days)
                }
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
            university = data.get('university', '').strip()
            mess_name = data.get('mess_name', '').strip()
            try:
                allowance = max(0.0, float(data.get('monthly_allowance') or 0))
                opening = {k: max(0.0, float(v or 0)) for k, v in (data.get('opening_balances') or {}).items()}
            except (TypeError, ValueError):
                allowance, opening = 0.0, {}

            client_ip = self.client_address[0] if self.client_address else '?'
            if login_blocked(client_ip):
                return self.send_json({'error': 'Too many wrong attempts. Wait 15 minutes and try again.'}, 429)
            if INVITE_REQUIRED and owner_count() > 0:
                code = (data.get('invite_code') or '').strip().upper()
                real = (get_setting('invite_code') or '').upper()
                if not code or not real or not secrets.compare_digest(code, real):
                    record_login_failure(client_ip)
                    return self.send_json({'error': 'That invite code is not right. Ask the owner for the current code.'}, 403)
            email = (data.get('login') or email or '').strip().lower()
            if not email:
                email = slug_login(full_name)
            if not LOGIN_RE.match(email):
                return self.send_json({'error': 'Login name: 3–60 letters or numbers (you can also use . _ - @), no spaces.'}, 400)
            if not password or len(password) < MIN_PASSWORD:
                return self.send_json({'error': f'Password must be at least {MIN_PASSWORD} characters long.'}, 400)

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
                return self.send_json({'error': 'That login name is already taken. Pick another one.'}, 400)

            pwd_hash, salt = hash_password(password)
            verification_token = secrets.token_hex(16)

            cursor.execute("""
                INSERT INTO users (full_name, email, password_hash, salt, verification_token, university, mess_name)
                VALUES (?, ?, ?, ?, ?, ?, ?)
            """, (full_name, email, pwd_hash, salt, verification_token, university, mess_name))
            new_user_id = cursor.lastrowid

            # REQUIREMENTS 4: Start From Zero — Initialize clean empty workspace
            create_zero_state_workspace(conn, new_user_id)
            cursor.execute("UPDATE users SET monthly_allowance = ?, emergency_reserve = 0, budget_cycle_start_day = ? WHERE id = ?",
                           (allowance, clamp_cycle_day(data.get('cycle_day'), 1), new_user_id))
            for wname, bal in opening.items():
                cursor.execute("UPDATE wallets SET balance = ? WHERE user_id = ? AND name = ?", (bal, new_user_id, wname))
            token = new_session(cursor, new_user_id)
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

            if not password:
                return self.send_json({'error': 'Password is required.'}, 400)
            client_ip = self.client_address[0] if self.client_address else '?'
            if login_blocked(client_ip):
                return self.send_json({'error': 'Too many wrong attempts. Wait 15 minutes and try again.'}, 429)

            email = (data.get('login') or email or '').strip().lower()
            conn = get_db()
            cursor = conn.cursor()
            if email:
                cursor.execute("SELECT * FROM users WHERE email = ?", (email,))
                user = cursor.fetchone()
            elif conn.execute("SELECT COUNT(*) FROM users").fetchone()[0] == 1:
                cursor.execute("SELECT * FROM users ORDER BY id LIMIT 1")
                user = cursor.fetchone()
            else:
                conn.close()
                return self.send_json({'error': 'Enter your login name too.'}, 400)

            if not user:
                conn.close()
                return self.send_json({'error': 'Wrong login name or password.'}, 401)

            pwd_hash, _ = hash_password(password, user['salt'])
            if not secrets.compare_digest(pwd_hash, user['password_hash']):
                conn.close()
                record_login_failure(client_ip)
                return self.send_json({'error': 'Wrong login name or password.'}, 401)

            token = new_session(cursor, user['id'])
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
            return self.send_json({'error': 'Demo mode is disabled in personal mode.'}, 403, clear_site=True)
        if path == '/api/auth/demo-legacy':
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
            if txn_type not in ('expense', 'income'):
                return self.send_json({'error': 'Type must be expense or income.'}, 400)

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
            cstart, _ = cycle_bounds(user['budget_cycle_start_day'] or 1)
            year = int(data.get('year', cstart.year))
            month = int(data.get('month', cstart.month))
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
            full_name = (data.get('name') or data.get('full_name') or user['full_name'] or '').strip()
            uni = (data['university'] if 'university' in data else (user['university'] or '')).strip()
            mess = (data['mess_name'] if 'mess_name' in data else (user['mess_name'] or '')).strip()
            allowance = float(data.get('monthly_allowance', user['monthly_allowance'] or 0))
            emergency = float(data.get('emergency_reserve', user['emergency_reserve'] or 0))
            cycle_day = clamp_cycle_day(data.get('budget_cycle_start_day', user['budget_cycle_start_day'] or 1))
            new_login = (data.get('login') or '').strip().lower()
            if new_login and new_login != (user['email'] or ''):
                if not LOGIN_RE.match(new_login):
                    return self.send_json({'error': 'Login name: 3–60 letters or numbers (you can also use . _ - @), no spaces.'}, 400)
                c3 = get_db()
                if c3.execute("SELECT 1 FROM users WHERE email = ? AND id != ?", (new_login, uid)).fetchone():
                    c3.close()
                    return self.send_json({'error': 'That login name is already taken.'}, 400)
                c3.execute("UPDATE users SET email = ? WHERE id = ?", (new_login, uid))
                c3.commit()
                c3.close()
            if data.get('new_password'):
                if len(data['new_password']) < MIN_PASSWORD:
                    return self.send_json({'error': f'New password must be at least {MIN_PASSWORD} characters.'}, 400)
                ph, sl = hash_password(data['new_password'])
                c2 = get_db()
                c2.execute("UPDATE users SET password_hash = ?, salt = ? WHERE id = ?", (ph, sl, uid))
                c2.commit()
                c2.close()

            conn = get_db()
            conn.execute("""
                UPDATE users SET full_name = ?, university = ?, mess_name = ?, monthly_allowance = ?, emergency_reserve = ?,
                       budget_cycle_start_day = ?, updated_at = CURRENT_TIMESTAMP
                WHERE id = ?
            """, (full_name, uni, mess, allowance, emergency, cycle_day, uid))
            conn.commit()
            conn.close()

            broadcast_user_update(uid, "profile_updated")
            return self.send_json({'success': True})

        if path == '/api/invite/regenerate':
            if uid != owner_id():
                return self.send_json({'error': 'Only the owner can change the invite code.'}, 403)
            code = new_invite_code()
            set_setting('invite_code', code)
            return self.send_json({'success': True, 'code': code})

        # SAVINGS GOALS
        if path == '/api/savings-goals':
            title = data.get('title', '').strip()
            target = float(data.get('target_amount', 0) or 0)
            if not title or target <= 0:
                return self.send_json({'error': 'Goal title and target amount are required.'}, 400)
            conn = get_db()
            cur = conn.execute("INSERT INTO savings_goals (user_id, title, target_amount, current_amount, target_date) VALUES (?, ?, ?, 0, ?)",
                               (uid, title, target, data.get('target_date') or None))
            conn.commit()
            new_id = cur.lastrowid
            conn.close()
            broadcast_user_update(uid, "goal_added")
            return self.send_json({'success': True, 'id': new_id})

        if path == '/api/savings-goals/contribute':
            gid = int(data.get('id', 0))
            amount = float(data.get('amount', 0) or 0)
            if amount <= 0:
                return self.send_json({'error': 'Amount must be positive.'}, 400)
            conn = get_db()
            cur = conn.execute("UPDATE savings_goals SET current_amount = current_amount + ? WHERE id = ? AND user_id = ?", (amount, gid, uid))
            conn.commit()
            conn.close()
            if cur.rowcount == 0:
                return self.send_json({'error': 'Goal not found.'}, 404)
            broadcast_user_update(uid, "goal_contributed")
            return self.send_json({'success': True})

        # RECURRING BILLS
        if path == '/api/recurring-bills':
            name = data.get('name', '').strip()
            amount = float(data.get('amount', 0) or 0)
            due = (data.get('due_date') or '').strip()
            if not name or amount <= 0 or not re.match(r"^\d{4}-\d{2}-\d{2}$", due):
                return self.send_json({'error': 'Bill name, amount and due date (YYYY-MM-DD) are required.'}, 400)
            conn = get_db()
            cur = conn.execute("INSERT INTO recurring_bills (user_id, name, amount, due_date, is_paid) VALUES (?, ?, ?, ?, 0)", (uid, name, amount, due))
            conn.commit()
            new_id = cur.lastrowid
            conn.close()
            broadcast_user_update(uid, "bill_added")
            return self.send_json({'success': True, 'id': new_id})

        if path == '/api/recurring-bills/pay':
            import calendar
            bid = int(data.get('id', 0))
            acc = (data.get('account') or 'Cash').strip()
            category = (data.get('category') or 'Accommodation').strip()
            conn = get_db()
            cursor = conn.cursor()
            bill = cursor.execute("SELECT * FROM recurring_bills WHERE id = ? AND user_id = ? AND is_paid = 0", (bid, uid)).fetchone()
            if not bill:
                conn.close()
                return self.send_json({'error': 'Bill not found.'}, 404)
            now = datetime.now()
            cursor.execute("UPDATE wallets SET balance = balance - ? WHERE user_id = ? AND name = ?", (bill['amount'], uid, acc))
            cursor.execute("""
                INSERT INTO transactions (user_id, type, amount, category_name, account_name, description, notes, transaction_date, transaction_year, transaction_month)
                VALUES (?, 'expense', ?, ?, ?, ?, 'Recurring bill', ?, ?, ?)
            """, (uid, bill['amount'], category, acc, f"{bill['name']} (bill)", now.strftime("%Y-%m-%d"), now.year, now.month))
            cursor.execute("UPDATE recurring_bills SET is_paid = 1 WHERE id = ?", (bid,))
            try:
                d = datetime.strptime(bill['due_date'], "%Y-%m-%d")
                y, m = (d.year + 1, 1) if d.month == 12 else (d.year, d.month + 1)
                nd = f"{y:04d}-{m:02d}-{min(d.day, calendar.monthrange(y, m)[1]):02d}"
                cursor.execute("INSERT INTO recurring_bills (user_id, name, amount, due_date, is_paid) VALUES (?, ?, ?, ?, 0)", (uid, bill['name'], bill['amount'], nd))
            except Exception:
                pass
            conn.commit()
            conn.close()
            broadcast_user_update(uid, "bill_paid")
            return self.send_json({'success': True})

        # IMPORT a JSON backup exported from this app
        if path == '/api/import':
            txns = data.get('transactions') or []
            wallets = data.get('wallets') or {}
            conn = get_db()
            cursor = conn.cursor()
            existing = set((r[0], r[1], r[2], round(r[3], 2)) for r in cursor.execute(
                "SELECT transaction_date, description, type, amount FROM transactions WHERE user_id = ?", (uid,)))
            added = 0
            for t in txns:
                try:
                    ttype = t.get('type')
                    amt = float(t.get('amount', 0))
                    title = str(t.get('title') or t.get('description') or '').strip()
                    date = str(t.get('date') or '')
                    if ttype not in ('income', 'expense', 'transfer') or amt <= 0 or not title:
                        continue
                    if not re.match(r"^\d{4}-\d{2}-\d{2}$", date):
                        date = datetime.now().strftime("%Y-%m-%d")
                    key = (date, title, ttype, round(amt, 2))
                    if key in existing:
                        continue
                    d = datetime.strptime(date, "%Y-%m-%d")
                    cursor.execute("""
                        INSERT INTO transactions (user_id, type, amount, category_name, account_name, to_account_name, description, notes, transaction_date, transaction_year, transaction_month)
                        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """, (uid, ttype, amt, t.get('category') or 'Other', t.get('account') or 'Cash', t.get('to_account_name'),
                          title, t.get('notes') or '', date, d.year, d.month))
                    existing.add(key)
                    added += 1
                except Exception:
                    continue
            for wname, bal in wallets.items():
                try:
                    cursor.execute("UPDATE wallets SET balance = ? WHERE user_id = ? AND name = ?", (float(bal), uid, wname))
                except Exception:
                    pass
            conn.commit()
            conn.close()
            broadcast_user_update(uid, "imported")
            return self.send_json({'success': True, 'added': added})

        # WORKSPACE RESET TO ZERO AMOUNTS
        if path == '/api/workspace/reset-zero':
            backup_database("before-reset")
            conn = get_db()
            cursor = conn.cursor()
            cursor.execute("UPDATE wallets SET balance = 0.0 WHERE user_id = ?", (uid,))
            cursor.execute("DELETE FROM transactions WHERE user_id = ?", (uid,))
            cursor.execute("DELETE FROM loans WHERE user_id = ?", (uid,))
            cursor.execute("DELETE FROM savings_goals WHERE user_id = ?", (uid,))
            cursor.execute("DELETE FROM recurring_bills WHERE user_id = ?", (uid,))
            cursor.execute("DELETE FROM budgets WHERE user_id = ?", (uid,))
            cursor.execute("DELETE FROM category_budgets WHERE user_id = ?", (uid,))
            cursor.execute("UPDATE users SET monthly_allowance = 0.0, emergency_reserve = 0.0 WHERE id = ?", (uid,))
            conn.commit()
            conn.close()

            broadcast_user_update(uid, "workspace_reset_zero")
            return self.send_json({'success': True, 'message': 'All amounts reset to 0. You can now manually enter everything.'})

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

        for prefix, table in (('/api/savings-goals/', 'savings_goals'), ('/api/recurring-bills/', 'recurring_bills')):
            if path.startswith(prefix):
                try:
                    item_id = int(path.split('/')[-1])
                except ValueError:
                    return self.send_json({'error': 'Bad id'}, 400)
                conn = get_db()
                cur = conn.execute(f"DELETE FROM {table} WHERE id = ? AND user_id = ?", (item_id, uid))
                conn.commit()
                conn.close()
                if cur.rowcount == 0:
                    return self.send_json({'error': 'Not found'}, 404)
                broadcast_user_update(uid, f"{table}_deleted")
                return self.send_json({'success': True})

        self.send_error(404, "Endpoint not found")

# ==============================================================================
# MAIN RUNNER
# ==============================================================================

def reset_password_cli():
    init_db()
    import getpass
    conn = get_db()
    users = conn.execute("SELECT id, full_name, email FROM users ORDER BY id").fetchall()
    if not users:
        print("No accounts yet - just open the app and set one up.")
        return
    wanted = sys.argv[sys.argv.index('--reset-password') + 1].lower() if len(sys.argv) > sys.argv.index('--reset-password') + 1 else None
    row = next((u for u in users if u['email'] == wanted), None) if wanted else (users[0] if len(users) == 1 else None)
    if not row:
        print("Which account? Run again with the login name, e.g.  python server.py --reset-password nafis")
        for u in users:
            print(f"   {u['email']:<24} {u['full_name']}")
        return
    pw = getpass.getpass(f"New password for {row['full_name']} ({row['email']}): ")
    if len(pw) < MIN_PASSWORD:
        print(f"Password must be at least {MIN_PASSWORD} characters.")
        return
    ph, sl = hash_password(pw)
    conn.execute("UPDATE users SET password_hash = ?, salt = ? WHERE id = ?", (ph, sl, row['id']))
    conn.execute("DELETE FROM sessions WHERE user_id = ?", (row['id'],))
    conn.commit()
    conn.close()
    print("Password changed. Sign in again on each device.")

def run_server():
    if hasattr(sys.stdout, 'reconfigure'):
        try:
            sys.stdout.reconfigure(encoding='utf-8')
        except Exception:
            pass
    init_db()
    threading.Thread(target=auto_backup_loop, daemon=True).start()
    server_address = ('0.0.0.0', PORT)
    httpd = ThreadedHTTPServer(server_address, HishabRequestHandler)
    print("=" * 70)
    print("  Hishab - Personal Expense Tracker")
    print("=" * 70)
    print(f"  On this PC:          http://localhost:{PORT}")
    print(f"  On your phone:       http://{get_lan_ip()}:{PORT}   (same Wi-Fi)")
    print(f"  Database:            {DB_PATH}")
    print(f"  Daily backups:       {BACKUP_DIR}  (last {BACKUP_KEEP} days)")
    print("=" * 70)
    print("  Serving API & Web App... Press Ctrl+C to stop.")
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        print("\nShutting down server cleanly...")
        httpd.server_close()

if __name__ == '__main__':
    if '--reset-password' in sys.argv:
        reset_password_cli()
    else:
        run_server()
