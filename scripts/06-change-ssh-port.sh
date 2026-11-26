#!/usr/bin/env bash
# SSH портын өзгерту (әдепкі 22 → 2222).
# Ескерту: бұл "жасырын болу арқылы қорғау", негізгі қорғаныс емес (кілт + UFW + fail2ban).
# Журналдағы автоматты сканерлеу шуын азайтады.
# Қолдану: sudo ./06-change-ssh-port.sh [порт]
# Екінші SSH терминалын ашық ұстаңыз!
set -euo pipefail

if [[ $EUID -ne 0 ]]; then echo "sudo арқылы іске қосыңыз"; exit 1; fi

PORT="${1:-2222}"
if ! [[ "$PORT" =~ ^[0-9]+$ ]] || (( PORT < 1024 || PORT > 65535 )); then
  echo "Порт 1024-65535 аралығында болуы керек"; exit 1
fi

# 1) Жаңа портты брандмауэрде АЛДЫН АЛА ашамыз
ufw allow "${PORT}/tcp"

# 2) sshd баптауы
echo "Port ${PORT}" > /etc/ssh/sshd_config.d/98-port.conf
sshd -t

# 3) Ubuntu 24.04: ssh.socket портты өзі тыңдайды, сондықтан қызметке ауыстырамыз
if systemctl list-unit-files | grep -q '^ssh.socket'; then
  systemctl disable --now ssh.socket || true
  systemctl enable --now ssh.service
fi
systemctl restart ssh

# 4) fail2ban жаңа портты бақылауы үшін
if [[ -d /etc/fail2ban/jail.d ]]; then
  printf '[sshd]\nport = %s\n' "$PORT" > /etc/fail2ban/jail.d/sshd-port.conf
  systemctl restart fail2ban || true
fi

ss -tlnp | grep -E ":${PORT}\b" || echo "Ескерту: порт тыңдалмай тұр"
echo "Жаңа терминалда тексеріңіз: ssh -p ${PORT} <пайдаланушы>@<IP>"
echo "Сәтті болса, ескі ережені жабыңыз: sudo ufw delete allow OpenSSH"
