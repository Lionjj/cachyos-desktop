#!/bin/bash
# installa.sh NOME     installa l'animazione di avvio immagini/NOME (preparata da crea.py)
# installa.sh annulla  rimette la schermata che c'era prima di queste
set -eu
[ "$(id -u)" = 0 ] || { echo "Va avviato con sudo (oppure usa il comando: avvio)"; exit 1; }
QUI=$(dirname "$(readlink -f "$0")"); T=/usr/share/plymouth/themes; PRIMA=/var/lib/plymouth-prima-di-impasto; N=${1:-}
if [ "$N" = annulla ]; then
    [ -s "$PRIMA" ] || { echo "Non era installata"; exit 1; }
    plymouth-set-default-theme -R "$(cat "$PRIMA")"; rm -rf "$T/impasto" "$PRIMA"; echo "Schermata precedente ripristinata."; exit 0
fi
[[ "$N" =~ ^[a-z-]+$ ]] && [ -s "$QUI/immagini/$N/dati.script" ] || { echo "Animazione '$N' non trovata: prima esegui crea.py $N"; exit 1; }
[ -e "$PRIMA" ] || plymouth-set-default-theme > "$PRIMA"
NUOVO=$(mktemp -d "$T/.impasto.XXXX"); trap 'rm -rf "$NUOVO"' EXIT; chmod 755 "$NUOVO"
install -m 644 "$QUI/impasto.plymouth" "$QUI/immagini/$N/"*.png "$NUOVO/"
cat "$QUI/immagini/$N/dati.script" "$QUI/impasto.script" > "$NUOVO/impasto.script"; echo "$N" > "$NUOVO/scelta"; chmod 644 "$NUOVO"/*
rm -rf "$T/impasto"; mv "$NUOVO" "$T/impasto"
plymouth-set-default-theme -R impasto      # rigenera anche l'immagine di avvio
[ "$(plymouth-set-default-theme)" = impasto ] && echo "Fatto: vedrai '$N' al prossimo avvio."
