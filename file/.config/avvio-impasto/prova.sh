#!/bin/bash
# prova.sh NOME secondi uscita.mp4 [shutdown]   fa girare il vero Plymouth in uno schermo nascosto e lo registra
QUI=$(dirname "$(readlink -f "$0")"); N=$1; SEC=$2; OUT=$3; W=${W:-1920}; A=${A:-1080}; MODO=${4:-boot-up}; T=$(mktemp -d); mkdir -p "$T/tema" "$T/run"; chmod 700 "$T/run"
cp "$QUI/immagini/$N/"*.png "$T/tema/"; cat "$QUI/immagini/$N/dati.script" "$QUI/impasto.script" > "$T/tema/impasto.script"; cp "$QUI/impasto.plymouth" "$T/tema/"
cat > "$T/dentro.sh" <<F
mount --bind "$T/tema" /usr/share/plymouth/themes/impasto; mount -t tmpfs none /run
plymouthd --no-daemon --debug --debug-file=$T/log --mode=$MODO --tty=\$(tty) --kernel-command-line="quiet splash" & P=\$!
for k in 1 2 3 4 5 6 7 8 9 10; do sleep .1; plymouth --ping && break; done
plymouth show-splash; ${PRIMA:+eval "$PRIMA";} sleep $SEC; cat /proc/\$P/stat | cut -d' ' -f14,15 > $T/cpu; plymouth quit; sleep .3; kill \$P 2>/dev/null
F
cat > "$T/fuori.sh" <<F
X=\$((100+RANDOM%800)); WAYLAND_DISPLAY=\$GAMESCOPE_WAYLAND_DISPLAY Xwayland :\$X -geometry ${W}x${A} -noreset -nocursor >$T/xw 2>&1 & XP=\$!
for k in 1 2 3 4 5 6 7 8 9 10; do sleep .2; [ -e /tmp/.X11-unix/X\$X ] && break; done; export DISPLAY=:\$X
ffmpeg -v error -y -f x11grab -framerate 25 -video_size ${W}x${A} -i "\$DISPLAY" -t $((SEC+1)) -c:v libx264 -preset ultrafast -crf 12 -pix_fmt yuv420p "$OUT" 2>$T/ff &
script -qec "unshare -rmn bash $T/dentro.sh" $T/ply >/dev/null 2>&1 </dev/null; wait %2; kill \$XP
F
env -u WAYLAND_DISPLAY -u DISPLAY XDG_RUNTIME_DIR="$T/run" timeout $((SEC+12)) gamescope --backend headless --expose-wayland -W $W -H $A -- bash "$T/fuori.sh" >"$T/gs" 2>&1
echo "$N: centesimi di CPU $(cat "$T/cpu" 2>/dev/null)"; cat "$T/ff" "$T/ply" | grep -iE 'error|parse' | grep -v 'key file' | head -5; [ -n "${TIENI:-}" ] && echo "$T" || rm -rf "$T"
