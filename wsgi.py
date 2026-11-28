"""
Hishab on PythonAnywhere (or any WSGI host).

PythonAnywhere's WSGI configuration file only needs these two lines
(replace YOURNAME with your PythonAnywhere username):

    import sys; sys.path.insert(0, '/home/YOURNAME/hishab')
    from wsgi import application

This adapter feeds each WSGI request through the same request handler that
server.py uses on your PC, so the app behaves identically online.
"""
import io
import os
import sys
import time
import threading

os.environ.setdefault("HISHAB_PUBLIC", "1")
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import server  # noqa: E402

server.init_db()

_backup_lock = threading.Lock()
_last_backup_check = [0.0]


def _maybe_daily_backup():
    """No background threads on PythonAnywhere: check once an hour during requests."""
    now = time.time()
    if now - _last_backup_check[0] < 3600:
        return
    with _backup_lock:
        if now - _last_backup_check[0] < 3600:
            return
        _last_backup_check[0] = now
        try:
            today = os.path.join(server.BACKUP_DIR, "hishab-%s.db" % time.strftime("%Y-%m-%d"))
            if not os.path.exists(today):
                server.backup_database()
        except Exception as e:  # never break a request because of a backup
            print("Backup failed:", e, file=sys.stderr)


class _FakeServer:
    server_name = "hishab"
    server_port = 443


def application(environ, start_response):
    _maybe_daily_backup()

    method = environ.get("REQUEST_METHOD", "GET")
    path = environ.get("PATH_INFO", "/") or "/"
    query = environ.get("QUERY_STRING", "")
    target = path + ("?" + query if query else "")

    try:
        length = int(environ.get("CONTENT_LENGTH") or 0)
    except ValueError:
        length = 0
    body = environ["wsgi.input"].read(length) if length > 0 else b""

    # Rebuild the raw HTTP request for the existing handler
    lines = ["%s %s HTTP/1.1" % (method, target)]
    for key, value in environ.items():
        if key.startswith("HTTP_"):
            name = key[5:].replace("_", "-").title()
            lines.append("%s: %s" % (name, value))
    if environ.get("CONTENT_TYPE"):
        lines.append("Content-Type: %s" % environ["CONTENT_TYPE"])
    lines.append("Content-Length: %d" % len(body))
    raw = ("\r\n".join(lines) + "\r\n\r\n").encode("latin-1", "replace") + body

    h = server.HishabRequestHandler.__new__(server.HishabRequestHandler)
    h.directory = server.STATIC_DIR
    h.rfile = io.BytesIO(raw)
    h.wfile = io.BytesIO()
    ip = (environ.get("HTTP_X_REAL_IP") or environ.get("HTTP_X_FORWARDED_FOR", "").split(",")[0].strip()
          or environ.get("REMOTE_ADDR") or "0.0.0.0")
    h.client_address = (ip, 0)
    h.server = _FakeServer()
    h.request = None
    h.close_connection = True
    try:
        h.handle_one_request()
    except Exception as e:
        print("Request failed:", e, file=sys.stderr)
        start_response("500 Internal Server Error", [("Content-Type", "text/plain")])
        return [b"Internal error"]

    out = h.wfile.getvalue()
    head, _, payload = out.partition(b"\r\n\r\n")
    head_lines = head.decode("latin-1").split("\r\n")
    status_parts = head_lines[0].split(" ", 1)
    status = status_parts[1] if len(status_parts) > 1 else "500 Internal Server Error"
    headers = []
    for line in head_lines[1:]:
        if ":" in line:
            k, v = line.split(":", 1)
            if k.strip().lower() in ("connection", "server", "date", "transfer-encoding"):
                continue
            headers.append((k.strip(), v.strip()))
    if not any(k.lower() == "strict-transport-security" for k, _ in headers):
        headers.append(("Strict-Transport-Security", "max-age=31536000"))
    start_response(status, headers)
    return [payload]
