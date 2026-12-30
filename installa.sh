#!/bin/sh
# installa.sh   copia le personalizzazioni nella home. Cio' che c'era viene conservato in ~/.config/backup-cachyos-desktop-<data>
set -eu
Q="$(cd "$(dirname "$0")" && pwd)"; B="$HOME/.config/backup-cachyos-desktop-$(date +%Y%m%d-%H%M%S)"; IO="$(id -un)"
[ -f "$HOME/impasto/home/.config/quickshell/shell.qml" ] || { echo "Prima installa Impasto in ~/impasto: https://github.com/andreumassanet/impasto"; exit 1; }
cd "$Q/file"
find . -type f | while IFS= read -r f; do
    f="${f#./}"
    if [ -e "$HOME/$f" ]; then mkdir -p "$B/$(dirname "$f")"; cp -p "$HOME/$f" "$B/$f"; fi
    mkdir -p "$HOME/$(dirname "$f")"; rm -f "$HOME/$f"; cp -p "$f" "$HOME/$f"
    if grep -Iq . "$f"; then sed -i "s/@UTENTE@/$IO/g" "$HOME/$f"; fi
done
echo "File copiati. Copia di prima: $B"
cat <<T
Ora, un passo alla volta:
  1. Schermi: adatta ~/.config/hypr/custom/monitors.lua, windowrules.lua e autostart.lua ai tuoi (qui sono DP-3 e HDMI-A-5)
  2. Icone:   python3 ~/.config/pet-valstrax/icone/crea.py
  3. Barra:   ~/.config/pet-valstrax/applica.sh
  4. Giochi:  systemctl --user enable --now modalita-gioco
  5. Discord: discord-notch configura
  5b. Avvio:  ~/.config/avvio-impasto/crea.py, poi sudo ~/.config/avvio-impasto/installa.sh
  6. LED:     ~/.config/luci/compila, poi luci; systemctl --user enable --now risparmio-desktop   (dispositivi e schermo si cambiano in ~/.config/luci/luci.json)
T
