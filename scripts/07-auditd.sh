#!/usr/bin/env bash
# auditd орнату және маңызды файлдарды бақылау ережелері.
set -euo pipefail

if [[ $EUID -ne 0 ]]; then echo "sudo арқылы іске қосыңыз"; exit 1; fi

apt-get install -y auditd audispd-plugins

cat > /etc/audit/rules.d/99-ssh-project.rules <<'EOF'
# SSH баптауы өзгерсе
-w /etc/ssh/sshd_config   -p wa -k sshd_config
-w /etc/ssh/sshd_config.d/ -p wa -k sshd_config
# Пайдаланушылар мен құқықтар
-w /etc/passwd  -p wa -k identity
-w /etc/shadow  -p wa -k identity
-w /etc/group   -p wa -k identity
-w /etc/sudoers   -p wa -k sudoers
-w /etc/sudoers.d/ -p wa -k sudoers
# Брандмауэр баптауы
-w /etc/ufw/ -p wa -k firewall
# Кірулер
-w /var/log/lastlog -p wa -k logins
EOF

augenrules --load
systemctl enable --now auditd
auditctl -l

cat <<'EOF'

Нәтижені қарау:
  sudo ausearch -k sshd_config -i        # sshd баптауының өзгерістері
  sudo ausearch -k sudoers -i            # sudoers өзгерістері
  sudo aureport --auth --summary         # аутентификация қорытындысы
  sudo aureport --auth --failed          # сәтсіз кірулер
EOF
