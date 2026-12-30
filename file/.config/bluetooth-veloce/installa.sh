#!/bin/sh
# Collegamento Bluetooth piu' rapido. Uso: sudo installa.sh   (annulla: sudo installa.sh annulla)
set -e
[ "$(id -u)" = 0 ] || { echo "Serve sudo"; exit 1; }
C=/etc/bluetooth/main.conf; O=/etc/modprobe.d/btusb-veloce.conf
if [ "${1:-}" = annulla ]; then
    sed -i 's/^FastConnectable = true$/#FastConnectable = false/' $C; rm -f $O; V=auto
else
    sed -i 's/^#FastConnectable = false$/FastConnectable = true/' $C
    grep -q '^FastConnectable = true$' $C || { echo "Riga FastConnectable non trovata in $C"; exit 1; }
    echo "options btusb enable_autosuspend=0" > $O; V=on   # l'adattatore non si addormenta
fi
for d in /sys/bus/usb/devices/*; do
    [ "$(cat $d/idVendor 2>/dev/null):$(cat $d/idProduct 2>/dev/null)" = 2357:0604 ] && echo $V > $d/power/control
done
systemctl restart bluetooth
echo "Fatto: le cuffie si scollegano un attimo, ricollegale con SUPER+SHIFT+B."
