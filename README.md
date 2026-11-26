# Ubuntu Server қауіпсіздігі: SSH, SSH-кілт, UFW, мониторинг

Университет жобасы: Ubuntu Server 24.04 құрып, оны SSH-кілт, UFW, fail2ban және auditd арқылы қауіпсіз қашықтан басқару, резервтік көшірме мен мониторингті автоматтандыру.

**Толық есеп:** [REPORT.md](REPORT.md) және [Word нұсқасы](docs/Ubuntu_Server_SSH_esep.docx)

## Жоба тобы

| Қатысушы | Рөлі | Міндеттері |
| --- | --- | --- |
| Амангелді Ислам | Жоба жетекшісі, зерттеуші | Жоспар, міндеттерді бөлу, мерзімді бақылау. SSH орнату және баптау (sshd_config). SSH-кілт, парольді өшіру. Root-қа тыйым, портты өзгерту |
| Өмірғали Даулет | Linux серверді дайындау және құқықтарды басқару, құрушы | VM құру. Желі (IP, hostname). Пайдаланушылар, топтар, sudo. Файрвол (UFW/iptables), порттарды жабу. Жүйені жаңарту, пакеттер |
| Туралиев Нурдаулет | Мониторинг, автоматтандыру, құжаттама, талдаушы | Журналдарды талдау (auth.log, journalctl), auditd. Bash-скрипттер: резервтік көшірме, scp/rsync. Қашықтан басқаруды тестілеу, шабуыл имитациясы |

## Құрылымы

| Жол | Мазмұны | Жауапты |
| --- | --- | --- |
| [REPORT.md](REPORT.md) | Қазақ тіліндегі есеп (қысқаша) | Туралиев Н. |
| `docs/Ubuntu_Server_SSH_esep.docx` | Толық есеп (Word) | Туралиев Н. |
| `scripts/00-system-prep.sh` | Hostname, жаңарту, пакеттер, топтар | Өмірғали Д. |
| `scripts/01-add-user.sh` | Пайдаланушы қосу, кілтті беру | Өмірғали Д. |
| `scripts/02-harden-ssh.sh` | Парольді және root кіруін өшіру | Амангелді И. |
| `scripts/03-firewall.sh` | UFW баптау | Өмірғали Д. |
| `scripts/04-fail2ban.sh` | fail2ban орнату | Өмірғали Д. |
| `scripts/05-security-check.sh` | Клиенттен қауіпсіздікті тексеру | Туралиев Н. |
| `scripts/06-change-ssh-port.sh` | SSH портын өзгерту | Амангелді И. |
| `scripts/07-auditd.sh` | auditd ережелері | Туралиев Н. |
| `scripts/08-log-analysis.sh` | auth.log / journalctl талдауы | Туралиев Н. |
| `scripts/09-backup.sh` | Резервтік көшірме, rsync/scp | Туралиев Н. |
| `scripts/10-attack-simulation.sh` | Шабуыл имитациясы (тек зертхана) | Туралиев Н. |
| `docs/screenshots/` | Есепке арналған скриншоттар | Барлығы |

## Жылдам бастау

Клиентте алдымен кілт жасап, серверге көшіріңіз (пароль әлі қосулы кезде):

```bash
ssh-keygen -t ed25519
ssh-copy-id admin@<сервер IP>
```

Серверде:

```bash
git clone https://github.com/<қолданушы>/<репозиторий>.git
cd <репозиторий>/scripts
sudo ./00-system-prep.sh ubuntu-server
sudo ./01-add-user.sh student
sudo ./03-firewall.sh
sudo ./04-fail2ban.sh
sudo ./07-auditd.sh
sudo ./02-harden-ssh.sh          # парольді және root-ты өшіреді
sudo ./06-change-ssh-port.sh 2222   # қалауымен
```

Клиентте тексеру және шабуыл имитациясы (тек өз серверіңізге):

```bash
./scripts/05-security-check.sh <сервер IP> student 2222
./scripts/10-attack-simulation.sh <сервер IP> 2222 8
```

Серверде мониторинг пен резервтік көшірме:

```bash
sudo ./scripts/08-log-analysis.sh
sudo REMOTE_HOST=<басқа машина IP> ./scripts/09-backup.sh
```

> `02-harden-ssh.sh` және `06-change-ssh-port.sh` алдында кілтпен кіре алатыныңызға көз жеткізіңіз және екінші SSH терминалын ашық ұстаңыз.
>
> `10-attack-simulation.sh` тек өзіңіздің зертханалық серверіңізге арналған.

## Лицензия

MIT
