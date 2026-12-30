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
    fastfetch --logo $argv[1] --logo-width $col
end
