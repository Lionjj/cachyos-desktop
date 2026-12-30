function fa-pixel --description "Trasforma una tua GIF o un tuo video in pixel art per il terminale: fa-pixel file nome [inizio] [durata]"
    if test (count $argv) -lt 2; or not test -f "$argv[1]"; or not string match -qr '^[a-z0-9-]+$' -- $argv[2]
        echo "Uso: fa-pixel ~/percorso/file nome [secondo iniziale] [durata, predefinita 4]" >&2
        return 1
    end
    set -l dest ~/Immagini/scene-terminale/$argv[2].gif
    if test -e $dest
        echo "Esiste gia' una scena '$argv[2]': scegli un altro nome" >&2
        return 1
    end
    set -l inizio 0
    set -l durata 4
    set -q argv[3]; and set inizio $argv[3]
    set -q argv[4]; and set durata $argv[4]
    # riempie 90x100 pixel tagliando i bordi, 32 colori, poi ingrandisce senza sfumare
    ffmpeg -v error -ss $inizio -t $durata -i $argv[1] -filter_complex "fps=10,scale=90:100:force_original_aspect_ratio=increase:flags=area,crop=90:100,eq=contrast=1.1:saturation=1.25,split[a][b];[a]palettegen=max_colors=32:reserve_transparent=0[p];[b][p]paletteuse=dither=none,scale=270:300:flags=neighbor" -loop 0 $dest
    and echo "Fatto. Provala con: fa $argv[2]"
    or begin
        rm -f $dest
        return 1
    end
end
