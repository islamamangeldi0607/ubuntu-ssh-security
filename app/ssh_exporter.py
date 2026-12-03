#!/usr/bin/env python3
"""SSH журналын талдап, Prometheus метрикаларын беретін шағын HTTP қызметі.

Тек стандартты кітапхана қолданылады (сыртқы тәуелділік жоқ).

Эндпоинттер:
    GET /health   - қызмет тірі ме (JSON)
    GET /metrics  - Prometheus форматындағы метрикалар
    GET /summary  - талдау нәтижесі (JSON)

Орта айнымалылары:
    AUTH_LOG  - талданатын журнал файлы (әдепкі /var/log/auth.log)
    PORT      - тыңдайтын порт (әдепкі 8000)
"""
import json
import os
import re
from collections import Counter
from http.server import BaseHTTPRequestHandler, HTTPServer

FAILED_RE = re.compile(
    r"Failed password for (?:invalid user )?(?P<user>\S+) from (?P<ip>\d{1,3}(?:\.\d{1,3}){3})"
)
INVALID_RE = re.compile(
    r"Invalid user (?P<user>\S+) from (?P<ip>\d{1,3}(?:\.\d{1,3}){3})"
)
ACCEPTED_RE = re.compile(
    r"Accepted (?P<method>publickey|password) for (?P<user>\S+) from (?P<ip>\d{1,3}(?:\.\d{1,3}){3})"
)
BANNED_RE = re.compile(r"fail2ban\.actions.*Ban (?P<ip>\d{1,3}(?:\.\d{1,3}){3})")


def parse_lines(lines):
    """Журнал жолдарын санап, нәтижені сөздік ретінде қайтарады."""
    failed_by_ip = Counter()
    invalid_users = Counter()
    accepted = Counter()
    banned = set()
    failed_total = 0

    for line in lines:
        m = FAILED_RE.search(line)
        if m:
            failed_total += 1
            failed_by_ip[m.group("ip")] += 1
            continue
        m = INVALID_RE.search(line)
        if m:
            invalid_users[m.group("user")] += 1
            continue
        m = ACCEPTED_RE.search(line)
        if m:
            accepted[m.group("method")] += 1
            continue
        m = BANNED_RE.search(line)
        if m:
            banned.add(m.group("ip"))

    return {
        "failed_total": failed_total,
        "failed_by_ip": dict(failed_by_ip),
        "invalid_users": dict(invalid_users),
        "accepted_publickey": accepted.get("publickey", 0),
        "accepted_password": accepted.get("password", 0),
        "banned_ips": sorted(banned),
    }


def read_log(path):
    try:
        with open(path, "r", encoding="utf-8", errors="replace") as f:
            return f.readlines()
    except OSError:
        return None


def render_metrics(summary, log_readable=True):
    """Нәтижені Prometheus мәтіндік форматына айналдырады."""
    out = [
        "# HELP ssh_log_readable 1 болса, журнал файлы оқылды",
        "# TYPE ssh_log_readable gauge",
        f"ssh_log_readable {1 if log_readable else 0}",
        "# HELP ssh_failed_logins_total Сәтсіз пароль әрекеттерінің саны",
        "# TYPE ssh_failed_logins_total gauge",
        f"ssh_failed_logins_total {summary['failed_total']}",
        "# HELP ssh_accepted_logins_total Сәтті кірулер саны (әдіс бойынша)",
        "# TYPE ssh_accepted_logins_total gauge",
        f'ssh_accepted_logins_total{{method="publickey"}} {summary["accepted_publickey"]}',
        f'ssh_accepted_logins_total{{method="password"}} {summary["accepted_password"]}',
        "# HELP ssh_banned_ips Fail2ban бұғаттаған IP саны",
        "# TYPE ssh_banned_ips gauge",
        f"ssh_banned_ips {len(summary['banned_ips'])}",
        "# HELP ssh_failed_logins_by_ip IP бойынша сәтсіз әрекеттер",
        "# TYPE ssh_failed_logins_by_ip gauge",
    ]
    for ip, n in sorted(summary["failed_by_ip"].items()):
        out.append(f'ssh_failed_logins_by_ip{{ip="{ip}"}} {n}')
    return "\n".join(out) + "\n"


class Handler(BaseHTTPRequestHandler):
    log_path = os.environ.get("AUTH_LOG", "/var/log/auth.log")

    def _send(self, code, body, ctype):
        data = body.encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):  # noqa: N802 (http.server атауы)
        if self.path == "/health":
            self._send(200, json.dumps({"status": "ok"}), "application/json")
            return
        lines = read_log(self.log_path)
        summary = parse_lines(lines or [])
        if self.path == "/metrics":
            self._send(200, render_metrics(summary, lines is not None),
                       "text/plain; version=0.0.4; charset=utf-8")
        elif self.path == "/summary":
            self._send(200, json.dumps(summary, ensure_ascii=False), "application/json")
        else:
            self._send(404, json.dumps({"error": "not found"}), "application/json")

    def log_message(self, fmt, *args):  # консольды артық шуылдан тазарту
        return


def main():
    port = int(os.environ.get("PORT", "8000"))
    server = HTTPServer(("0.0.0.0", port), Handler)
    print(f"ssh_exporter тыңдауда: :{port}, журнал: {Handler.log_path}", flush=True)
    server.serve_forever()


if __name__ == "__main__":
    main()
