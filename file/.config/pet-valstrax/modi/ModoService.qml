pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Modalita' con un tasto (Super+M o il riquadro nel centro di controllo).
// Aggiunto da ~/.config/pet-valstrax.
Singleton {
    id: root

    readonly property var elenco: [
        { id: "normale", nome: "Normale", icona: "󰍹", dettaglio: "Tutto come sempre",
          silenzio: false, sveglio: false, gioco: false, luci: "segue", fermi: false },
        { id: "gioco",   nome: "Gioco",   icona: "󰊗", dettaglio: "Silenzio, niente effetti",
          silenzio: true,  sveglio: true,  gioco: true,  luci: "segue", fermi: true },
        { id: "film",    nome: "Film",    icona: "󰿎", dettaglio: "Silenzio, schermo acceso",
          silenzio: true,  sveglio: true,  gioco: false, luci: "segue", fermi: true },
        { id: "lavoro",  nome: "Lavoro",  icona: "󰃖", dettaglio: "Sfondi fermi, luci fisse",
          silenzio: false, sveglio: false, gioco: false, luci: "fissi", fermi: true }
    ]
    readonly property string modo: memoria.modo
    readonly property var attuale: root.elenco.find(m => m.id === root.modo) ?? root.elenco[0]

    function scegli(id: string): bool {
        const m = root.elenco.find(m => m.id === id)
        if (!m)
            return false
        const prima = root.attuale
        memoria.modo = id
        if (SettingsService.doNotDisturb !== m.silenzio)
            NotificationService.toggleDoNotDisturb()
        IdleService.keepAwake = m.sveglio
        // La modalita' gioco puo' averla accesa un gioco aperto: si spegne solo se l'ho accesa io
        if (m.gioco !== prima.gioco)
            SettingsService.set("gameMode", m.gioco)
        // I LED spenti a mano restano spenti
        if (LuciService.stato !== "spenti")
            LuciService.scegli(m.luci)
        Quickshell.execDetached(["sh", "-c", (m.fermi ? "touch" : "rm -f")
            + ' "$HOME/.local/state/sfondi-fermi"; systemctl --user kill -s USR1 risparmio-desktop'])
        annuncio.restart()
        return true
    }

    function prossimo(): void {
        root.scegli(root.elenco[(root.elenco.indexOf(root.attuale) + 1) % root.elenco.length].id)
    }

    // Dopo gli avvisi di cio' che e' cambiato, cosi' resta questo
    Timer {
        id: annuncio

        interval: 60
        onTriggered: OsdService.announce(root.attuale.icona, `Modalità ${root.attuale.nome}`)
    }

    FileView {
        path: `${SettingsService.stateDirectory}/modo.json`
        printErrors: false
        onAdapterUpdated: writeAdapter()
        // "Tieni acceso" non sopravvive al riavvio della barra
        onLoaded: if (root.attuale.sveglio) IdleService.keepAwake = true

        JsonAdapter {
            id: memoria

            property string modo: "normale"
        }
    }
}
