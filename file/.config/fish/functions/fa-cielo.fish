function fa-cielo --description "Fa volare il soggetto di un tuo file in un cielo dal giorno alla notte: fa-cielo file nome [inizio] [durata] [tolleranza]"
    if test (count $argv) -lt 2; or not test -f "$argv[1]"; or not string match -qr '^[a-z0-9-]+$' -- $argv[2]
        echo "Uso: fa-cielo ~/percorso/file nome [secondo iniziale] [durata] [tolleranza sfondo]" >&2
        return 1
    end
    set -l dest ~/Immagini/scene-terminale/$argv[2].gif
    if test -e $dest
        echo "Esiste gia' una scena '$argv[2]': scegli un altro nome" >&2
        return 1
    end
    python3 ~/.config/scene-terminale/cielo.py $argv[1] $dest $argv[3..]
    and echo "Fatto. Provala con: fa $argv[2]"
end
