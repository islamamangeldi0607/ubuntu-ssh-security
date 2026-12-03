# Linux және SSH негізінде қашықтағы серверлерді қауіпсіз басқару

«DevOps инженериясы» пәнінің жобалық жұмысы (СОӨЖ). Қ.И. Сәтбаев атындағы ҚазҰТЗУ, ИАиИТ, Ақпараттық жүйе кафедрасы.

Жоба Ubuntu Server 24.04 серверін SSH-кілт, UFW, Fail2ban, auditd арқылы қорғайды, баптауды Bash/Ansible-мен автоматтандырады, SSH оқиғаларын Prometheus + Grafana арқылы бақылайды. Код Git-пен басқарылады, CI/CD GitHub Actions-та жұмыс істейді.

**Есеп:** [docs/Ubuntu_Server_SSH_esep.docx](docs/Ubuntu_Server_SSH_esep.docx) · **Мақала:** [docs/Makala_SSH_DevOps.docx](docs/Makala_SSH_DevOps.docx)

## Команда

| Қатысушы | Рөлі | Міндеттері |
| --- | --- | --- |
| Амангелді Ислам | Жоба жетекшісі, зерттеуші | Жоспар, мерзім, SSH баптауы (sshd_config), кілт, парольді өшіру, root тыйымы, порт |
| Өмірғали Даулет | Linux серверді дайындау және құқықтарды басқару, құрушы | VM, желі (IP, hostname), пайдаланушылар, топтар, sudo, UFW/iptables, жаңарту |
| Туралиев Нурдаулет | Мониторинг, автоматтандыру, құжаттама, талдаушы | auth.log, journalctl, auditd, Bash (backup, rsync/scp), тестілеу, шабуыл имитациясы |

## Репозиторий құрылымы

```
.
├── app/                    # ssh-exporter қосымшасы (Python, тек stdlib)
│   ├── ssh_exporter.py     #   /health, /metrics, /summary
│   ├── test_ssh_exporter.py#   11 unit-тест
│   └── Dockerfile
├── docker-compose.yml      # ssh-exporter + node-exporter + Prometheus + Grafana
├── monitoring/             # prometheus.yml, alerts.yml, Grafana dashboard (provisioning)
├── ansible/                # hardening.yml, inventory.ini
├── scripts/                # Bash: 00-10 қорғау, 11-13 Git, check-secrets.sh
├── .github/workflows/ci.yml# CI/CD: lint, test, docker build, smoke-test, deploy-test
├── docs/                   # Word есебі, скриншоттар
├── .env.example            # құпия сөздер .env ішінде (GitHub-қа түспейді)
└── .gitignore
```

## Git қауіпсіздігі (логин/парольсіз)

Репозиторийде логин, пароль, токен немесе жеке кілт болмайды. Кіру тек рұқсатпен:

| Скрипт | Не істейді |
| --- | --- |
| `scripts/11-git-client-setup.sh` | `user.name/email`, GitHub үшін жеке ed25519 кілт, `~/.ssh/config`. Жария кілтті GitHub-қа қосасыз |
| `scripts/12-git-server-setup.sh` | Серверде `git` пайдаланушысы (`git-shell`), bare репозиторий, тек `authorized_keys` арқылы рұқсат |
| `scripts/13-git-publish.sh` | Құпияны тексеріп, SSH URL арқылы GitHub-қа жүктейді. URL ішіндегі парольді қабылдамайды |
| `scripts/check-secrets.sh` | `pre-commit` хук: жеке кілт пен токен коммитке түспейді |

```bash
./scripts/11-git-client-setup.sh "Аты Жөні" "email@example.com"
# жария кілтті GitHub: Settings -> SSH and GPG keys -> New SSH key
ssh -T git@github.com
cp scripts/check-secrets.sh .git/hooks/pre-commit && chmod +x .git/hooks/pre-commit
./scripts/13-git-publish.sh git@github.com:<қолданушы>/<репозиторий>.git "Жобаны жаңарту"
```

Командалық жұмыс: `main` қорғалған, жұмыс `feature/*` тармақтарында, өзгерістер Pull Request арқылы CI өткеннен кейін қосылады.

## Қосымшаны іске қосу

```bash
# тесттер
python3 -m unittest discover -s app -v

# Docker стегі
cp .env.example .env        # GRAFANA_PASSWORD мәнін толтырыңыз
docker compose up -d --build
# ssh-exporter :8000, Prometheus :9090, Grafana :3000
```

## Серверді қорғау тәртібі

```bash
sudo ./scripts/00-system-prep.sh ubuntu-server
sudo ./scripts/01-add-user.sh student
sudo ./scripts/03-firewall.sh
sudo ./scripts/04-fail2ban.sh
sudo ./scripts/07-auditd.sh
sudo ./scripts/02-harden-ssh.sh          # парольді және root-ты өшіреді
sudo ./scripts/06-change-ssh-port.sh 2222  # қалауымен
# немесе Ansible:
ansible-playbook -i ansible/inventory.ini ansible/hardening.yml --ask-become-pass
```

> `02` және `06` алдында кілтпен кіре алатыныңызды тексеріп, екінші SSH терминалын ашық ұстаңыз.
> `10-attack-simulation.sh` тек өз зертханалық серверіңізге арналған.

## Лицензия

MIT
