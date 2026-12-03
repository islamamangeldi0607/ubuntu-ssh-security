import json
import os
import tempfile
import threading
import unittest
import urllib.request
from http.server import HTTPServer

import ssh_exporter

SAMPLE = [
    "Dec  3 10:00:01 srv sshd[1]: Failed password for invalid user admin from 203.0.113.7 port 5555 ssh2",
    "Dec  3 10:00:03 srv sshd[1]: Failed password for root from 203.0.113.7 port 5556 ssh2",
    "Dec  3 10:00:05 srv sshd[1]: Invalid user test from 198.51.100.4 port 4444",
    "Dec  3 10:01:00 srv sshd[2]: Accepted publickey for student from 192.168.1.51 port 6000 ssh2",
    "Dec  3 10:02:00 srv sshd[3]: Accepted password for admin from 192.168.1.10 port 6001 ssh2",
    "Dec  3 10:03:00 srv fail2ban.actions: NOTICE [sshd] Ban 203.0.113.7",
    "Dec  3 10:04:00 srv CRON[9]: unrelated line",
]


class ParseTests(unittest.TestCase):
    def test_counts_failed_and_ip(self):
        r = ssh_exporter.parse_lines(SAMPLE)
        self.assertEqual(r["failed_total"], 2)
        self.assertEqual(r["failed_by_ip"], {"203.0.113.7": 2})

    def test_invalid_users(self):
        r = ssh_exporter.parse_lines(SAMPLE)
        self.assertEqual(r["invalid_users"], {"test": 1})

    def test_accepted_by_method(self):
        r = ssh_exporter.parse_lines(SAMPLE)
        self.assertEqual(r["accepted_publickey"], 1)
        self.assertEqual(r["accepted_password"], 1)

    def test_banned(self):
        r = ssh_exporter.parse_lines(SAMPLE)
        self.assertEqual(r["banned_ips"], ["203.0.113.7"])

    def test_empty_log(self):
        r = ssh_exporter.parse_lines([])
        self.assertEqual(r["failed_total"], 0)
        self.assertEqual(r["banned_ips"], [])


class MetricsTests(unittest.TestCase):
    def test_prometheus_format(self):
        text = ssh_exporter.render_metrics(ssh_exporter.parse_lines(SAMPLE))
        self.assertIn("ssh_failed_logins_total 2", text)
        self.assertIn('ssh_accepted_logins_total{method="publickey"} 1', text)
        self.assertIn("ssh_banned_ips 1", text)
        self.assertIn('ssh_failed_logins_by_ip{ip="203.0.113.7"} 2', text)

    def test_unreadable_log_flag(self):
        text = ssh_exporter.render_metrics(ssh_exporter.parse_lines([]), log_readable=False)
        self.assertIn("ssh_log_readable 0", text)


class HttpTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.NamedTemporaryFile("w", suffix=".log", delete=False)
        cls.tmp.write("\n".join(SAMPLE))
        cls.tmp.close()
        ssh_exporter.Handler.log_path = cls.tmp.name
        cls.server = HTTPServer(("127.0.0.1", 0), ssh_exporter.Handler)
        cls.port = cls.server.server_address[1]
        threading.Thread(target=cls.server.serve_forever, daemon=True).start()

    @classmethod
    def tearDownClass(cls):
        cls.server.shutdown()
        cls.server.server_close()
        os.unlink(cls.tmp.name)

    def get(self, path):
        return urllib.request.urlopen(f"http://127.0.0.1:{self.port}{path}", timeout=5)

    def test_health(self):
        r = self.get("/health")
        self.assertEqual(r.status, 200)
        self.assertEqual(json.loads(r.read())["status"], "ok")

    def test_metrics(self):
        body = self.get("/metrics").read().decode()
        self.assertIn("ssh_failed_logins_total 2", body)

    def test_summary(self):
        data = json.loads(self.get("/summary").read())
        self.assertEqual(data["failed_total"], 2)

    def test_404(self):
        with self.assertRaises(urllib.error.HTTPError) as ctx:
            self.get("/nope")
        self.assertEqual(ctx.exception.code, 404)


if __name__ == "__main__":
    unittest.main()
