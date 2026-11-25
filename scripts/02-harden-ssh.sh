#!/usr/bin/env bash
# SSH қауіпсіздігін күшейту: парольді және root кіруін өшіру.
# ЕСКЕРТУ: алдымен кілтпен кіре алатыныңызды тексеріңіз (ssh-copy-id),
# әйтпесе серверге кіре алмай қаласыз. Екінші терминалды ашық ұстаңыз.
set -euo pipefail

if [[ $EUID -ne 0 ]]; then echo "sudo арқылы іске қосыңыз"; exit 1; fi

TARGET_USER="${SUDO_USER:-}"
if [[ -z "$TARGET_USER" || ! -s "/home/$TARGET_USER/.ssh/authorized_keys" ]]; then
  echo "authorized_keys бос немесе жоқ. Алдымен ssh-copy-id орындаңыз."
  exit 1
fi

CONF=/etc/ssh/sshd_config.d/99-hardening.conf
cat > "$CONF" <<'EOF'
PasswordAuthentication no
PermitRootLogin no
PubkeyAuthentication yes
KbdInteractiveAuthentication no
MaxAuthTries 3
LoginGraceTime 30
X11Forwarding no
EOF

if sshd -t; then
  systemctl restart ssh
  echo "SSH баптауы қолданылды: $CONF"
else
  rm -f "$CONF"
  echo "Синтаксис қатесі, өзгеріс қайтарылды."
  exit 1
fi
