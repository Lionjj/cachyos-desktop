-- Cuffie: collega o scollega le AirPods
hl.bind("SUPER + SHIFT + B", hl.dsp.exec_cmd("~/.local/bin/cuffie"), { description = "Audio · Connect or disconnect the AirPods" })
-- Notch sopra un gioco: lo fa scendere e lo richiude
hl.bind("SUPER + N", hl.dsp.exec_cmd("qs ipc call bar chiama"), { description = "Shell · Show the notch over a game" })
-- Modalita': normale, gioco, film, lavoro
hl.bind("SUPER + M", hl.dsp.exec_cmd("qs ipc call modo prossimo"), { description = "Shell · Next mode (normal, game, film, work)" })
