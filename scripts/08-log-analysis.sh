#!/usr/bin/env bash
# SSH журналын талдау: сәтсіз әрекеттер, жиі кездесетін IP, сәтті кірулер.
# Қолдану: sudo ./08-log-analysis.sh [соңғы N күн, әдепкі 1]
set -uo pipefail

DAYS="${1:-1}"
SINCE="${DAYS} days ago"

LOG() { journalctl -u ssh -u sshd --since "$SINCE" --no-pager 2>/dev/null; }

echo "=== Соңғы ${DAYS} күн: SSH журналы (journalctl) ==="
echo
echo "-- Сәтсіз әрекеттер саны --"
LOG | grep -Ec "Failed password|Invalid user|authentication failure|Connection closed by (invalid|authenticating) user"

echo
echo "-- Ең жиі кездесетін IP (топ 10) --"
LOG | grep -E "Failed password|Invalid user|Connection closed by (invalid|authenticating) user" \
  | grep -oE "from [0-9]{1,3}(\.[0-9]{1,3}){3}" | awk '{print $2}' \
  | sort | uniq -c | sort -rn | head -10

echo
echo "-- Жиі қолданылған жоқ пайдаланушы аттары (топ 10) --"
LOG | grep -oE "Invalid user [^ ]+" | awk '{print $3}' | sort | uniq -c | sort -rn | head -10

echo
echo "-- Сәтті кірулер --"
LOG | grep -E "Accepted (publickey|password)" | tail -10

echo
if [[ -r /var/log/auth.log ]]; then
  echo "-- /var/log/auth.log: sudo қолдану (соңғы 10) --"
  grep -E "sudo: .*COMMAND" /var/log/auth.log | tail -10
fi

echo
if command -v fail2ban-client >/dev/null; then
  echo "-- fail2ban күйі --"
  fail2ban-client status sshd 2>/dev/null || true
fi
