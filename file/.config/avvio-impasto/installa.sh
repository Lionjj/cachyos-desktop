#!/bin/bash
# Installa la schermata di avvio. Con "annulla" rimette quella di prima.
set -eu
[ "$(id -u)" = 0 ] || { echo "Va avviato con sudo"; exit 1; }
QUI=$(dirname "$(readlink -f "$0")"); T=/usr/share/plymouth/themes; PRIMA=/var/lib/plymouth-prima-di-impasto
if [ "${1:-}" = annulla ]; then
    [ -s "$PRIMA" ] || { echo "Non era installata"; exit 1; }
    plymouth-set-default-theme -R "$(cat "$PRIMA")"; rm -rf "$T/impasto" "$PRIMA"; echo "Schermata precedente ripristinata."; exit 0
fi
[ "$(ls "$QUI"/immagini/throbber-*.png | wc -l)" = 60 ] || { echo "Prima esegui crea.py"; exit 1; }
[ -e "$PRIMA" ] || plymouth-set-default-theme > "$PRIMA"
mkdir -p "$T/impasto"
# Riquadri per password e tastiera dal tema di base di Plymouth
for f in bullet capslock entry keyboard keymap-render lock; do [ ! -e "$T/spinner/$f.png" ] || cp "$T/spinner/$f.png" "$T/impasto/"; done
install -m 644 "$QUI/impasto.plymouth" "$QUI"/immagini/throbber-*.png "$T/impasto/"
plymouth-set-default-theme -R impasto      # rigenera anche l'immagine di avvio
[ "$(plymouth-set-default-theme)" = impasto ] && echo "Fatto: la vedrai al prossimo avvio."
