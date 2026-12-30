-- Samsung principale a destra, BenQ in verticale a sinistra
-- Scala: ingrandisce testo e interfaccia (1 = dimensione originale).
-- Se cambia la scala del BenQ, la posizione x del Samsung e' 1080 / scala.
hl.monitor({ output = "DP-3",     mode = "2560x1440@239.96", position = "720x0", scale = 1.25 })
hl.monitor({ output = "HDMI-A-5", mode = "preferred",     position = "0x0",    scale = 1.5, transform = 1 })

-- I programmi XWayland (Steam, molti giochi) restano a risoluzione piena, senza sfocature
hl.config({ xwayland = { force_zero_scaling = true } })
