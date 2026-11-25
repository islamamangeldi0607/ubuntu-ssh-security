# Ubuntu Server қауіпсіздігі: SSH, SSH-кілт, UFW

Университет жобасы: Ubuntu Server 24.04 құрып, оны SSH-кілт, UFW және fail2ban арқылы қауіпсіз қашықтан басқару.

**Толық есеп:** [REPORT.md](REPORT.md)

## Құрылымы

| Жол | Мазмұны |
| --- | --- |
| [REPORT.md](REPORT.md) | Қазақ тіліндегі толық есеп |
| `scripts/01-add-user.sh` | Пайдаланушы қосу, кілтті беру |
| `scripts/02-harden-ssh.sh` | Парольді және root кіруін өшіру |
| `scripts/03-firewall.sh` | UFW баптау |
| `scripts/04-fail2ban.sh` | fail2ban орнату |
| `scripts/05-security-check.sh` | Клиенттен қауіпсіздікті тексеру |
| `docs/screenshots/` | Есепке арналған скриншоттар |

## Жылдам бастау

Серверде (Ubuntu Server 24.04, OpenSSH орнатылған) клиенттен алдымен кілт көшіріңіз:

```bash
# клиентте
ssh-keygen -t ed25519
ssh-copy-id admin@<сервер IP>
```

```bash
# серверде
git clone https://github.com/<қолданушы>/<репозиторий>.git
cd <репозиторий>/scripts
sudo ./01-add-user.sh student
sudo ./03-firewall.sh
sudo ./04-fail2ban.sh
sudo ./02-harden-ssh.sh     # соңында: парольді өшіреді
```

```bash
# клиентте: тексеру
./scripts/05-security-check.sh <сервер IP> student
```

> `02-harden-ssh.sh` алдында кілтпен кіре алатыныңызға көз жеткізіңіз және екінші терминалды ашық ұстаңыз.

## Лицензия

MIT
