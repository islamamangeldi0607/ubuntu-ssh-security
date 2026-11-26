#!/usr/bin/env bash
# Резервтік көшірме: жергілікті архив + rsync арқылы қашықтағы серверге тасымалдау.
# Қолдану: sudo ./09-backup.sh
# Күнделікті іске қосу (cron, 02:00):  0 2 * * * /opt/ssh-project/scripts/09-backup.sh
set -euo pipefail

# ---- Баптау (өз мәніңізге ауыстырыңыз) ----
SRC_DIRS=(/etc /home)                       # не көшіру керек
BACKUP_DIR=/var/backups/ssh-project         # жергілікті қалта
KEEP_DAYS=7                                 # неше күн сақтау
REMOTE_USER="${REMOTE_USER:-student}"       # қашықтағы пайдаланушы
REMOTE_HOST="${REMOTE_HOST:-}"              # бос болса, тек жергілікті
REMOTE_DIR="${REMOTE_DIR:-/home/student/backups}"
SSH_PORT="${SSH_PORT:-22}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/id_ed25519}"
# --------------------------------------------

if [[ $EUID -ne 0 ]]; then echo "sudo арқылы іске қосыңыз"; exit 1; fi

STAMP="$(date +%Y%m%d-%H%M%S)"
ARCHIVE="${BACKUP_DIR}/$(hostname)-${STAMP}.tar.gz"
mkdir -p "$BACKUP_DIR"
chmod 700 "$BACKUP_DIR"

echo "[1/4] Архив жасалуда: $ARCHIVE"
tar --exclude='*/.cache' -czf "$ARCHIVE" "${SRC_DIRS[@]}" 2>/dev/null || true
sha256sum "$ARCHIVE" > "${ARCHIVE}.sha256"

echo "[2/4] Ескі көшірмелер жойылуда (> ${KEEP_DAYS} күн)"
find "$BACKUP_DIR" -type f -name '*.tar.gz*' -mtime +"$KEEP_DAYS" -delete

if [[ -n "$REMOTE_HOST" ]]; then
  SSH_CMD="ssh -p ${SSH_PORT} -i ${SSH_KEY} -o BatchMode=yes"
  echo "[3/4] rsync арқылы ${REMOTE_HOST} серверіне жіберілуде"
  rsync -az --delete -e "$SSH_CMD" "$BACKUP_DIR"/ "${REMOTE_USER}@${REMOTE_HOST}:${REMOTE_DIR}/"
  echo "[4/4] Қашықтағы көшірмені тексеру"
  $SSH_CMD "${REMOTE_USER}@${REMOTE_HOST}" "ls -lh ${REMOTE_DIR} | tail -3"
else
  echo "[3/4] REMOTE_HOST көрсетілмеген: тек жергілікті көшірме жасалды"
  echo "[4/4] Мысал: sudo REMOTE_HOST=192.168.1.51 ./09-backup.sh"
fi

echo "Дайын: $ARCHIVE"
# Бір файлды scp арқылы жіберу мысалы:
#   scp -P ${SSH_PORT} "$ARCHIVE" ${REMOTE_USER}@${REMOTE_HOST}:${REMOTE_DIR}/
