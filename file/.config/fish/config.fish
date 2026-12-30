source /usr/share/cachyos-fish-config/cachyos-config.fish

# overwrite greeting
# potentially disabling fastfetch
#function fish_greeting
#    # smth smth
#end

# Prompt di Impasto (~/.config/starship.toml)
if status is-interactive; and type -q starship
    starship init fish | source
end

# Saluto animato di Impasto; fuori da Kitty le immagini non si vedono
function fish_greeting
    if set -q KITTY_WINDOW_ID
        fa
    else
        fastfetch --logo small
    end
end
