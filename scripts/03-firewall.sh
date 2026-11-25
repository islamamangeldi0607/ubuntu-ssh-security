#!/usr/bin/env bash
# UFW брандмауэрін баптау: кіріс трафикті жауып, тек SSH-қа рұқсат беру.
set -euo pipefail

if [[ $EUID -ne 0 ]]; then echo "sudo арқылы іске қосыңыз"; exit 1; fi

ufw default deny incoming
ufw default allow outgoing
ufw allow OpenSSH        # SSH ережесі enable-ге дейін қосылады
ufw --force enable
ufw status verbose
