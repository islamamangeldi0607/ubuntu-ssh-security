#!/usr/bin/env bash
# fail2ban орнату: SSH brute-force әрекеттерін бұғаттау.
set -euo pipefail

if [[ $EUID -ne 0 ]]; then echo "sudo арқылы іске қосыңыз"; exit 1; fi

apt-get update
apt-get install -y fail2ban

cat > /etc/fail2ban/jail.d/sshd-local.conf <<'EOF'
[sshd]
enabled  = true
maxretry = 5
findtime = 10m
bantime  = 1h
EOF

systemctl enable --now fail2ban
systemctl restart fail2ban
fail2ban-client status sshd
