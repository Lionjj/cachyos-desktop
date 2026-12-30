pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Prestazioni del gioco aperto, scritte ogni secondo da ~/.local/bin/misura-gioco.
// Aggiunto da ~/.config/pet-valstrax.
Singleton {
    id: root

    property var dati: ({})
    property bool attivo: false

    // [nome, valore, da tenere d'occhio?]
    readonly property var voci: !root.attivo ? [] : [
        ["FPS", root.dati.fps, false],
        ["GPU", `${Math.round(root.dati.gpu)}%  ${Math.round(root.dati.gradiGpu)}°`, root.dati.gradiGpu >= 83],
        ["CPU", `${root.dati.gradiCpu}°`, root.dati.gradiCpu >= 90],
        ["VIDEO", `${root.dati.video.toFixed(1).replace(".", ",")} / ${Math.round(root.dati.videoTotale)} GB`,
         root.dati.video >= root.dati.videoTotale * 0.94]
    ].filter(v => v[1] !== null && v[1] !== undefined)

    FileView {
        id: file

        path: Quickshell.env("XDG_RUNTIME_DIR") + "/gioco.json"
        printErrors: false
        onLoaded: {
            try {
                root.dati = JSON.parse(file.text())
                root.attivo = Date.now() / 1000 - root.dati.ora < 5
            } catch (e) {
                root.attivo = false
            }
        }
        onLoadFailed: root.attivo = false
    }

    Timer {
        interval: 1000
        running: SettingsService.gameMode
        repeat: true
        onTriggered: file.reload()
        onRunningChanged: if (!running) root.attivo = false
    }
}
