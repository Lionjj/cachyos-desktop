pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// App nascoste dalla finestra Applicazioni e quali sono giochi. Aggiunto da ~/.config/pet-valstrax.
Singleton {
    id: root

    readonly property var strumenti: ["steam.desktop", "net.lutris.Lutris.desktop", "com.heroicgameslauncher.hgl.desktop",
        "io.github.Faugus.faugus-launcher.desktop", "io.github.benjamimgois.goverlay.desktop", "recomplauncher.desktop",
        "Wallpaper Engine.desktop"]
    readonly property var nascoste: memoria.nascoste

    function nascosta(app: var): bool { return root.nascoste.indexOf(app.id) >= 0 }
    function gioco(app: var): bool {
        return (app.categories ?? []).includes("Game") && root.strumenti.indexOf(app.id) < 0
    }
    // Copertine di giochi e immagini sciolte: si ritagliano come le altre icone
    function quadrata(icona: string): bool { return icona.startsWith("steam_icon_") || icona.startsWith("/") }

    function cambia(app: var): void {
        memoria.nascoste = root.nascosta(app) ? root.nascoste.filter(id => id !== app.id)
                                              : Array.from(root.nascoste).concat([app.id])
    }

    FileView {
        path: `${SettingsService.stateDirectory}/applicazioni.json`
        printErrors: false
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: memoria

            property var nascoste: ["qv4l2.desktop", "qvidcap.desktop", "vkcube.desktop", "vkcubepp.desktop",
                "lstopo.desktop", "uuctl.desktop", "vim.desktop", "micro.desktop"]
        }
    }
}
