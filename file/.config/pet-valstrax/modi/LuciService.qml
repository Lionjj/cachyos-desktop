pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// I LED, tramite ~/.local/bin/luci: "segue" (lo schermo, a schermo intero), "fissi" o "spenti".
// Aggiunto da ~/.config/pet-valstrax.
Singleton {
    id: root

    property string stato: "segue"
    property string voluto: ""
    readonly property var comandi: ({ segue: "accendi", fissi: "fissi", spenti: "spegni" })
    readonly property string nome: ({ segue: "Seguono i giochi", fissi: "Colori fissi", spenti: "Spenti" })[root.stato]

    function scegli(quale: string): void {
        if (quale === root.stato)
            return
        root.stato = quale
        root.voluto = quale
        if (!lavoro.running)
            root.avvia()
    }

    function prossimo(): void {
        const giro = ["segue", "fissi", "spenti"]
        root.scegli(giro[(giro.indexOf(root.stato) + 1) % 3])
    }

    function avvia(): void {
        lavoro.command = [Quickshell.env("HOME") + "/.local/bin/luci", root.comandi[root.voluto]]
        root.voluto = ""
        lavoro.running = true
    }

    // Una scelta fatta mentre i LED stanno ancora cambiando si applica alla fine
    Process {
        id: lavoro

        onExited: root.voluto !== "" ? root.avvia() : lettura.running = true
    }

    Process {
        id: lettura

        command: ["sh", "-c", 'if [ -e "$XDG_RUNTIME_DIR/luci-spente" ]; then echo spenti; elif [ -e "$HOME/.local/state/luci-fissa" ]; then echo fissi; else echo segue; fi']
        running: true
        stdout: StdioCollector { onStreamFinished: if (!lavoro.running) root.stato = text.trim() }
    }
}
