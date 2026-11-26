#!/usr/bin/env bash
# Brute-force шабуылын ИМИТАЦИЯЛАУ: тек ӨЗ зертханалық серверіңізге қарсы.
# Мақсаты: fail2ban бұғаттауын және журналды көрсету.
# Қолдану (клиенттен): ./10-attack-simulation.sh <сервер IP> [порт] [әрекет саны]
# ЕСКЕРТУ: тек өзіңіздің сервердің. Басқа адамның жүйесіне қолдануға болмайды.
set -uo pipefail

HOST="${1:?Сервер IP енгізіңіз}"
PORT="${2:-22}"
TRIES="${3:-8}"

echo "Бұл сіздің өз зертханалық серверіңіз бе (${HOST})? Растау үшін 'yes' жазыңыз:"
read -r ANSWER
[[ "$ANSWER" == "yes" ]] || { echo "Тоқтатылды."; exit 1; }

echo "== Шабуыл алдында: байланыс тексеру =="
ssh -p "$PORT" -o ConnectTimeout=5 -o BatchMode=yes -o StrictHostKeyChecking=accept-new \
  "nouser@${HOST}" true 2>&1 | tail -1

echo
echo "== ${TRIES} сәтсіз әрекет жасалуда (жоқ пайдаланушы аттарымен) =="
for i in $(seq 1 "$TRIES"); do
  ssh -p "$PORT" -o ConnectTimeout=5 -o BatchMode=yes -o StrictHostKeyChecking=accept-new \
    -o PreferredAuthentications=password -o PubkeyAuthentication=no \
    "attacker${i}@${HOST}" true >/dev/null 2>&1
  echo "  әрекет ${i}/${TRIES}: нәтиже коды $?"
  sleep 1
done

echo
echo "== Нәтиже: байланыс әлі мүмкін бе? =="
if ssh -p "$PORT" -o ConnectTimeout=5 -o BatchMode=yes "nouser@${HOST}" true 2>&1 | tail -1; then :; fi
echo
echo "Егер fail2ban жұмыс істесе, жоғарыдағы жолда 'Connection timed out' немесе"
echo "'Connection refused' көрінеді (IP бұғатталды)."
echo
echo "Серверде тексеру:"
echo "  sudo fail2ban-client status sshd"
echo "  sudo ./08-log-analysis.sh"
echo "Бұғаттан шығару (клиент IP-ін ауыстырыңыз):"
echo "  sudo fail2ban-client set sshd unbanip <клиент IP>"
