pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// La chiamata vocale di Discord in corso, letta da ~/.local/bin/discord-notch
// (collegamento locale ufficiale di Discord). Aggiunto da ~/.config/pet-valstrax.
Singleton {
    id: root

    property var dati: ({ stato: "chiuso" })

    readonly property bool inChiamata: root.dati.stato === "chiamata"
    readonly property string canale: root.dati.canale ?? ""
    readonly property string server: root.dati.server ?? ""
    readonly property bool muto: root.dati.muto ?? false
    readonly property bool sordo: root.dati.sordo ?? false
    readonly property var persone: root.dati.persone ?? []
    readonly property int righe: Math.max(1, Math.min(6, root.persone.length))

    readonly property var parlano: root.persone.filter(p => p.parla)
    // Accanto all'ora: chi parla, altrimenti quanti si e'.
    readonly property string breve: root.parlano.length > 0
        ? (root.parlano.find(p => !p.io) ?? root.parlano[0]).nome : `${root.persone.length}`
    readonly property string nomi: root.parlano.length > 0
        ? (root.parlano.length === 1 ? "Parla " : "Parlano ") + root.parlano.map(p => p.nome).join(", ")
        : root.persone.filter(p => !p.io).map(p => p.nome).join(", ") || "Ci sei solo tu"

    function comando(nome: string): void {
        if (processo.running)
            processo.write(nome + "\n")
    }

    Process {
        id: processo

        command: [Quickshell.env("HOME") + "/.local/bin/discord-notch", "segui"]
        running: true
        stdinEnabled: true
        stdout: SplitParser {
            onRead: riga => {
                try {
                    const nuovi = JSON.parse(riga)
                    // Qualcuno entra nel canale in cui sei: un lampo verde sulla tastiera
                    if (root.inChiamata && nuovi.stato === "chiamata" && nuovi.canale === root.canale
                            && (nuovi.persone ?? []).some(p => !p.io && !root.persone.some(q => q.nome === p.nome)))
                        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/luci", "lampo", "entrato"])
                    root.dati = nuovi
                } catch (e) {
                    console.warn("discord-notch:", e)
                }
            }
        }
        onExited: {
            root.dati = { stato: "chiuso" }
            riprova.start()
        }
    }

    Timer {
        id: riprova

        interval: 10000
        onTriggered: processo.running = true
    }
}
