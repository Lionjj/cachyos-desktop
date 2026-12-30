function vetro --description "Colore del vetro: vetro viola|ambra|notte|chiaro, oppure vetro '#21123a' [densita 0.3-0.9] [colore riflessi]"
    set -l c; set -l d 0.62; set -l l '#a98bfa'
    switch "$argv[1]"
        case viola; set c '#21123a'
        case ambra; set c '#3a1d0c'; set l '#f08a3c'
        case notte; set c '#120c20'; set d 0.74
        case chiaro; set c '#4a2f78'; set d 0.5
        case '#*'; set c $argv[1]
        case '*'
            echo "Uso: vetro viola | ambra | notte | chiaro   oppure   vetro '#21123a' 0.62 '#a98bfa'" >&2; return 1
    end
    set -q argv[2]; and set d $argv[2]
    set -q argv[3]; and set l $argv[3]
    if not string match -qr '^#[0-9a-fA-F]{6}$' -- $c; or not string match -qr '^#[0-9a-fA-F]{6}$' -- $l; or not string match -qr '^0?\.[0-9]+$' -- $d
        echo "Colori come '#21123a', densita' come 0.62" >&2; return 1
    end
    printf '{"colore": "%s", "densita": %s, "luce": "%s"}\n' $c (math $d) $l > ~/.config/pet-valstrax/vetro.json
    ~/.config/pet-valstrax/applica.sh
end
