#!/usr/bin/env bash
# Қауіпсіздікті тексеру. КЛИЕНТ компьютерінен іске қосылады.
# Қолдану: ./05-security-check.sh <сервер IP> [пайдаланушы] [порт]
set -uo pipefail

HOST="${1:?Сервер IP енгізіңіз}"
USER_NAME="${2:-student}"
PORT="${3:-22}"
OPTS=(-p "$PORT" -o ConnectTimeout=8 -o StrictHostKeyChecking=accept-new)

echo "== 1. Парольмен кіру (кілтсіз) =="
ssh "${OPTS[@]}" -o PubkeyAuthentication=no -o PreferredAuthentications=password \
  -o BatchMode=yes "$USER_NAME@$HOST" true 2>&1 | tail -1
echo "Күтілетін нәтиже: Permission denied (publickey)"

echo; echo "== 2. root арқылы кіру =="
ssh "${OPTS[@]}" -o BatchMode=yes "root@$HOST" true 2>&1 | tail -1
echo "Күтілетін нәтиже: Permission denied"

echo; echo "== 3. Кілтпен кіру =="
ssh "${OPTS[@]}" -o BatchMode=yes "$USER_NAME@$HOST" "echo OK: \$(whoami)@\$(hostname)" 2>&1 | tail -1

echo; echo "== 4. Ашық порттар (nmap) =="
if command -v nmap >/dev/null; then
  nmap -Pn -p 1-10000 "$HOST" | grep -E "^[0-9]+/|Host is"
  echo "Күтілетін нәтиже: тек ${PORT}/tcp open"
else
  echo "nmap орнатылмаған: sudo apt install nmap"
fi
