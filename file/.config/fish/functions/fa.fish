function fa --description "Info di sistema con una scena animata: fa [nome], fa lista"
    # Scene di Impasto piu' tutte le GIF in ~/Immagini/scene-terminale
    set -l dir ~/.local/state/quickshell
    set -l tutte $dir/greeting-*.gif ~/Immagini/scene-terminale/*.gif
    set -l nomi (string replace -r '.*/(greeting-)?(.*)\.gif$' '$2' -- $tutte)
    set -l scena $argv[1]
    if test "$scena" = lista
        printf '%s\n' $nomi
        return
    end
    if test -z "$scena"; and test -r $dir/greeting
        set scena (cat $dir/greeting)
    end
    if test "$scena" = random; and set -q tutte[1]
        # se ci sono scene tue, il sorteggio usa solo quelle
        set -l mie ~/Immagini/scene-terminale/*.gif
        set -q mie[1]; and set tutte $mie
        __fa_mostra (random choice $tutte)
    else if set -l i (contains -i -- "$scena" $nomi)
        __fa_mostra $tutte[$i]
    else if set -q argv[1]
        echo "fa: scena sconosciuta. Scegli tra: $nomi" >&2
        return 1
    else
        fastfetch
    end
end

function __fa_mostra
    # 15 righe di altezza: le scene larghe prendono piu' colonne, se c'e' posto
    set -l col 30
    set -l m (magick identify -format '%w %h' $argv[1]'[0]' 2>/dev/null | string split ' ')
    if test (count $m) -eq 2; and test $COLUMNS -ge 100
        set col (math "round(min(44, max(30, 33.3 * $m[1] / $m[2])))")
    end
    # troppo stretto per scena e scritte affiancate: solo le scritte
    if test $COLUMNS -lt 76
        fastfetch --logo none
    else
        fastfetch --logo $argv[1] --logo-width $col
    end
    set -g __fa_scena $argv[1]
    set -g __fa_colonne $COLUMNS
end

# La scena non segue da sola la finestra. Se il terminale cambia larghezza: finche' c'e' solo il saluto lo ridisegno
# a misura; se hai gia' usato il terminale tolgo la scena, cosi' non copre il testo.
function __fa_misura --on-signal WINCH
    set -q __fa_scena; or return
    status is-interactive; or return
    # aspetta che la finestra si fermi
    set -l prima ''
    set -l ora (stty size </dev/tty 2>/dev/null)
    while test "$prima" != "$ora"
        set prima "$ora"
        sleep 0.15
        set ora (stty size </dev/tty 2>/dev/null)
    end
    set -l largo (string split ' ' -- $ora)[2]
    test -n "$largo"; and test "$largo" != "$__fa_colonne"; or return
    if set -q __fa_usato
        printf '\e_Ga=d,d=A,q=2\e\\' >/dev/tty
        set -e __fa_scena
    else
        set -l scena $__fa_scena
        printf '\e_Ga=d,d=A,q=2\e\\\e[H\e[2J\e[3J' >/dev/tty
        set -lx COLUMNS $largo
        __fa_mostra $scena >/dev/tty
        set -g __fa_colonne $largo
    end
    commandline -f repaint 2>/dev/null
end

function __fa_primo_comando --on-event fish_preexec
    # `fa` scritto a mano disegna una scena nuova, ma sotto c'e' gia' dell'altro
    set -g __fa_usato 1
end
