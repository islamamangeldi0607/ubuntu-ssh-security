#!/usr/bin/env bash
# Жобаны GitHub-қа жариялау. Кіру: SSH-кілт (SSH URL), логин/пароль енгізілмейді.
# Жүктемес бұрын репозиторийде құпиялар жоқ екенін тексереді.
#
# Қолдану: ./13-git-publish.sh git@github.com:<қолданушы>/<репозиторий>.git ["Коммит хабары"]
set -euo pipefail

REMOTE_URL="${1:?SSH сілтемесін көрсетіңіз: git@github.com:<қолданушы>/<репозиторий>.git}"
MSG="${2:-Жобаны жаңарту}"

# Парольді URL ішіне жазуға тыйым (https://user:pass@... түрі)
if [[ "$REMOTE_URL" =~ ^https?://[^/@]+@ ]]; then
  echo "URL ішінде логин/пароль болмауы керек. SSH сілтемесін қолданыңыз."; exit 1
fi

[[ -d .git ]] || git init -b main

# 1) Құпияларды тексеру (жеке кілттер, токендер, parol= жолдары)
echo "== Құпияларды тексеру =="
PATTERN='BEGIN (OPENSSH|RSA|EC|DSA) PRIVATE KEY|ghp_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{30,}|password[[:space:]]*=[[:space:]]*[^[:space:]]+|AKIA[0-9A-Z]{16}'
FOUND=$(git ls-files -co --exclude-standard -z | xargs -0 grep -nIE "$PATTERN" -- 2>/dev/null \
        | grep -v -e '13-git-publish.sh' -e 'check-secrets' || true)
if [[ -n "$FOUND" ]]; then
  echo "ТОҚТАТЫЛДЫ: ықтимал құпия табылды:"; echo "$FOUND"; exit 1
fi
echo "Құпия табылған жоқ."

# 2) Remote және push
if git remote get-url origin >/dev/null 2>&1; then
  git remote set-url origin "$REMOTE_URL"
else
  git remote add origin "$REMOTE_URL"
fi

git add -A
git commit -m "$MSG" || echo "Өзгеріс жоқ, коммит жасалмады."

# 3) SSH-кілт арқылы рұқсатты тексеру, содан кейін жүктеу
ssh -T git@github.com 2>&1 | head -1 || true
git push -u origin main
echo "Дайын: $REMOTE_URL"
