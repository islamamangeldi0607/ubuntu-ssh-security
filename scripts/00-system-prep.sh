#!/usr/bin/env bash
# Серверді дайындау: hostname, жүйені жаңарту, қажетті пакеттер, топтар.
# Қолдану: sudo ./00-system-prep.sh [hostname]
set -euo pipefail

if [[ $EUID -ne 0 ]]; then echo "sudo арқылы іске қосыңыз"; exit 1; fi

HOSTNAME_NEW="${1:-ubuntu-server}"
hostnamectl set-hostname "$HOSTNAME_NEW"

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get -y full-upgrade
apt-get install -y openssh-server ufw fail2ban auditd audispd-plugins rsync nmap curl git \
  unattended-upgrades

# Автоматты қауіпсіздік жаңартулары
dpkg-reconfigure -f noninteractive unattended-upgrades || true

# Топтар: sshusers (SSH-қа кіретіндер), admins (sudo құқығы)
getent group sshusers >/dev/null || groupadd sshusers
getent group admins   >/dev/null || groupadd admins
# admins тобына sudo құқығын беру (қолмен тексеріп қосыңыз):
echo '%admins ALL=(ALL:ALL) ALL' > /etc/sudoers.d/90-admins
chmod 440 /etc/sudoers.d/90-admins
visudo -cf /etc/sudoers.d/90-admins

echo "Дайын. Hostname: $(hostname). Топтар: sshusers, admins."
echo "Пайдаланушыны топқа қосу: sudo usermod -aG sshusers,admins <аты>"
