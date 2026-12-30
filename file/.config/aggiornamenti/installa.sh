#!/bin/bash
# Permette all'automazione di installare gli aggiornamenti. "annulla" toglie tutto.
set -eu
[ "$(id -u)" = 0 ] || { echo "Va avviato con sudo"; exit 1; }
Q=$(dirname "$(readlink -f "$0")"); U=/etc/systemd/system/aggiornamento-sistema.service; R=/etc/polkit-1/rules.d/49-aggiornamento-sistema.rules
if [ "${1:-}" = annulla ]; then rm -f "$U" "$R"; systemctl daemon-reload; echo "Tolto."; exit 0; fi
install -o root -g root -m 644 "$Q/aggiornamento-sistema.service" "$U"
install -o root -g root -m 644 "$Q/49-aggiornamento-sistema.rules" "$R"
systemctl daemon-reload
echo "Fatto: da ora gli aggiornamenti si installano da soli."
