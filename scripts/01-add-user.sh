#!/usr/bin/env bash
# Жаңа пайдаланушы қосу және оған SSH-кілтті беру.
# Қолдану: sudo ./01-add-user.sh student
# Алдын ала: ағымдағы пайдаланушыда ~/.ssh/authorized_keys болуы керек.
set -euo pipefail

USER_NAME="${1:-student}"
SRC_KEYS="${SUDO_USER:+/home/$SUDO_USER}/.ssh/authorized_keys"

if [[ $EUID -ne 0 ]]; then echo "sudo арқылы іске қосыңыз"; exit 1; fi
if [[ ! -f "$SRC_KEYS" ]]; then echo "Кілт табылмады: $SRC_KEYS"; exit 1; fi

if ! id "$USER_NAME" &>/dev/null; then
  adduser --disabled-password --gecos "" "$USER_NAME"
  echo "Пайдаланушы жасалды: $USER_NAME (пароль орнатылмаған, тек кілтпен кіреді)"
fi

usermod -aG sudo "$USER_NAME"
install -d -m 700 -o "$USER_NAME" -g "$USER_NAME" "/home/$USER_NAME/.ssh"
install -m 600 -o "$USER_NAME" -g "$USER_NAME" "$SRC_KEYS" "/home/$USER_NAME/.ssh/authorized_keys"

# sudo үшін пароль керек болса: sudo passwd student
echo "Дайын. Тексеру: ssh $USER_NAME@<сервер IP>"
