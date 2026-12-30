function fa-aggiungi --description "Aggiunge una tua GIF o immagine alle scene: fa-aggiungi file nome"
    if test (count $argv) -ne 2; or not test -f "$argv[1]"; or not string match -qr '^[a-z0-9-]+$' -- $argv[2]
        echo "Uso: fa-aggiungi ~/percorso/file.gif nome   (nome: minuscole, numeri e trattini)" >&2
        return 1
    end
    set -l dest ~/Immagini/scene-terminale/$argv[2].gif
    if test -e $dest
        echo "Esiste gia' una scena '$argv[2]': scegli un altro nome" >&2
        return 1
    end
    # le GIF gia' larghe restano come sono: fa allarga il riquadro
    set -l m (magick identify -format '%w %h\n' $argv[1] | head -1 | string split ' ')
    if string match -qi '*.gif' -- $argv[1]; and test $m[1] -ge 270 -a $m[1] -gt $m[2]
        magick $argv[1] -coalesce -dispose none $dest
        and echo "Aggiunta. Provala con: fa $argv[2]"
        return
    end
    # i disegni piccoli in pixel art si ingrandiscono senza sfumature
    set -l filtro Lanczos
    test (magick identify -format '%w\n' $argv[1] | head -1) -lt 270; and set filtro point
    magick $argv[1] -coalesce -filter $filtro -resize 270x300 -background none -gravity center -extent 270x300 $dest
    and echo "Aggiunta. Provala con: fa $argv[2]"
end
