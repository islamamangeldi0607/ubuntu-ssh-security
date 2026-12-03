#!/usr/bin/env bash
# Ubuntu Server-де өз Git-серверін құру: git пайдаланушысы, git-shell, bare репозиторий.
# Кіру ТЕК SSH-кілтпен (пароль жоқ), git пайдаланушысы тек Git командаларын орындай алады.
#
# Қолдану (серверде): sudo ./12-git-server-setup.sh ubuntu-ssh-security [жария_кілт.pub]
set -euo pipefail

REPO="${1:?Репозиторий атын көрсетіңіз (мысалы ubuntu-ssh-security)}"
PUBKEY_FILE="${2:-}"

if [[ $EUID -ne 0 ]]; then echo "sudo арқылы іске қосыңыз"; exit 1; fi
apt-get install -y git

# 1) Жүйелік git пайдаланушысы, shell = git-shell (SSH арқылы басқа команда орындалмайды)
if ! id git &>/dev/null; then
  adduser --system --shell /usr/bin/git-shell --group --home /home/git git
fi
grep -q "$(command -v git-shell)" /etc/shells || command -v git-shell >> /etc/shells
usermod -s "$(command -v git-shell)" git

# 2) SSH рұқсаты: тек authorized_keys ішіндегі жария кілттер
install -d -m 700 -o git -g git /home/git/.ssh
touch /home/git/.ssh/authorized_keys
chown git:git /home/git/.ssh/authorized_keys
chmod 600 /home/git/.ssh/authorized_keys
if [[ -n "$PUBKEY_FILE" ]]; then
  cat "$PUBKEY_FILE" >> /home/git/.ssh/authorized_keys
fi

# 3) Орталық (bare) репозиторий
install -d -o git -g git /srv/git
sudo -u git -H bash -c "cd /srv/git && git init --bare '${REPO}.git' -b main"

# 4) post-receive: main-ға push болғанда журналға жазу (қарапайым хук)
HOOK="/srv/git/${REPO}.git/hooks/post-receive"
cat > "$HOOK" <<'EOF'
#!/usr/bin/env bash
while read -r oldrev newrev ref; do
  echo "$(date -Is) push: $ref $oldrev -> $newrev" >> /srv/git/push.log
done
EOF
chown git:git "$HOOK"
chmod +x "$HOOK"

echo "Дайын. Клиентте:"
echo "  git remote add server ssh://git@<сервер IP>/srv/git/${REPO}.git"
echo "  git push -u server main"
echo "Жаңа адамға рұқсат беру: оның жария кілтін /home/git/.ssh/authorized_keys файлына қосыңыз."
echo "Рұқсатты алу: сол кілт жолын файлдан өшіріңіз."
