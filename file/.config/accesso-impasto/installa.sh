#!/bin/bash
# Installa l'aspetto della schermata di accesso. Con "annulla" rimette quello di prima.
set -eu
[ "$(id -u)" = 0 ] || { echo "Va avviato con sudo"; exit 1; }
QUI=$(dirname "$(readlink -f "$0")"); DEST=/var/lib/noctalia-greeter; COPIA=$DEST/greeter.toml.prima-di-impasto
[ -d "$DEST" ] || { echo "Manca $DEST: non cambio nulla"; exit 1; }
if [ "${1:-}" = annulla ]; then
    if [ -e "$COPIA" ]; then mv "$COPIA" "$DEST/greeter.toml"; else rm -f "$DEST/greeter.toml"; fi
    echo "Aspetto precedente ripristinato."; exit 0
fi
if [ -e "$DEST/greeter.toml" ] && [ ! -e "$COPIA" ] && ! cmp -s "$QUI/greeter.toml" "$DEST/greeter.toml"; then
    cp -a "$DEST/greeter.toml" "$COPIA"
fi
install -o greeter -g greeter -m 644 "$QUI/greeter.toml" "$QUI"/wilds-*.png "$DEST/"
mkdir -p "$DEST/icons"; cp -rL "$QUI/../../.local/share/icons/Bibata-Modern-Ice" "$DEST/icons/"
chown -R greeter:greeter "$DEST/icons"
echo "Fatto: la vedrai al prossimo avvio."
