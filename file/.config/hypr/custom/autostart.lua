-- Samsung schermo primario: lo leggono Steam e i giochi, che altrimenti scelgono il BenQ
hl.on("hyprland.start", function()
    hl.exec_cmd("sleep 3; xrandr --output DP-3 --primary")
end)
