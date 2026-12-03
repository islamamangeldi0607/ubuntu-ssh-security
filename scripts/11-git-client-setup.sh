#!/usr/bin/env bash
# Git-ты клиентте дайындау: логин/парольсіз, тек SSH-кілт арқылы рұқсатпен кіру.
# Бұл скриптте ЕШҚАНДАЙ пароль, токен немесе жеке кілт сақталмайды.
#
# Қолдану: ./11-git-client-setup.sh "Аты Жөні" "email@example.com"
set -euo pipefail

NAME="${1:?Аты-жөніңізді көрсетіңіз}"
EMAIL="${2:?Email көрсетіңіз}"
KEY="$HOME/.ssh/id_ed25519_github"

command -v git >/dev/null || { sudo apt-get update && sudo apt-get install -y git; }

# 1) Git жеке баптаулары (парольсіз)
git config --global user.name  "$NAME"
git config --global user.email "$EMAIL"
git config --global init.defaultBranch main
git config --global pull.rebase false
git config --global alias.st "status -sb"
git config --global alias.last "log -1 --stat"

# 2) GitHub үшін жеке SSH-кілт (құпия сөзбен қорғалады: passphrase сұралады)
mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh"
if [[ ! -f "$KEY" ]]; then
  ssh-keygen -t ed25519 -C "$EMAIL" -f "$KEY"
fi

# 3) ~/.ssh/config: github.com-ға тек осы кілтпен кіру
if ! grep -q "Host github.com" "$HOME/.ssh/config" 2>/dev/null; then
  cat >> "$HOME/.ssh/config" <<EOF

Host github.com
  HostName github.com
  User git
  IdentityFile $KEY
  IdentitiesOnly yes
EOF
  chmod 600 "$HOME/.ssh/config"
fi

# 4) Ашық кілтті GitHub-қа қосу керек (жабық кілт ешқайда жіберілмейді)
echo
echo "== Мына ЖАРИЯ кілтті көшіріңіз ($KEY.pub) =="
cat "$KEY.pub"
echo
echo "GitHub: Settings -> SSH and GPG keys -> New SSH key -> көшірілген жолды қойыңыз."
echo "Кілт қосылғаннан кейін тексеру: ssh -T git@github.com"
echo "Күтілетін жауап: Hi <қолданушы>! You've successfully authenticated..."
