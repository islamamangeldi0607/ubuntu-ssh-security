#!/usr/bin/env bash
# pre-commit хук: жеке кілт, токен немесе пароль коммитке түспеуін қамтамасыз етеді.
# Орнату:  cp scripts/check-secrets.sh .git/hooks/pre-commit && chmod +x .git/hooks/pre-commit
set -uo pipefail

PATTERN='BEGIN (OPENSSH|RSA|EC|DSA) PRIVATE KEY|ghp_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{30,}|AKIA[0-9A-Z]{16}'

# тек коммитке қосылатын (staged) файлдарды тексереміз, осы скриптті қоспағанда
FILES=$(git diff --cached --name-only --diff-filter=ACM | grep -v 'check-secrets.sh' || true)
[[ -z "$FILES" ]] && exit 0

BAD=$(echo "$FILES" | xargs -d '\n' grep -nIE "$PATTERN" -- 2>/dev/null || true)
if [[ -n "$BAD" ]]; then
  echo "Коммит тоқтатылды: құпия деректер табылды:"
  echo "$BAD"
  exit 1
fi

# жеке кілт файлдарының аттары
if echo "$FILES" | grep -E '(^|/)id_(rsa|ed25519|ecdsa)(_[a-z]+)?$|\.pem$' >/dev/null; then
  echo "Коммит тоқтатылды: жеке кілт файлы қосылған."
  exit 1
fi
exit 0
