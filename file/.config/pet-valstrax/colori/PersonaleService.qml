pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

import "../theme"

// Tavolozza "Personale": si scelgono due colori, il resto si calcola con la regola 60/30/10.
// 60% fondi molto scuri nella tinta del principale, 30% il principale, 10% il contrasto.
Singleton {
    id: root

    property string principale: memoria.principale
    property string contrasto: memoria.contrasto
    // La pagina Tavolozza la accende quando mostra i selettori: l'isola si allunga per farceli stare
    property bool aperta: false

    readonly property var colori: root.calcola(root.principale, root.contrasto)
    readonly property var campioni: [root.colori.accent, root.colori.accentHover, root.colori.surface, root.colori.yellow]
    // Fisso, cosi' la striscia delle tavolozze non si ricrea a ogni ritocco
    readonly property var tema: ({ id: "personale", name: "Personale", badge: "I tuoi due colori, sempre 60/30/10",
        get swatches() { return root.campioni }, get colors() { return root.colori } })

    function luminanza(c: color): real {
        const l = v => v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4)
        return 0.2126 * l(c.r) + 0.7152 * l(c.g) + 0.0722 * l(c.b)
    }

    function rapporto(a: color, b: color): real {
        const x = root.luminanza(a), y = root.luminanza(b)
        return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05)
    }

    // Schiarisce quanto basta perche' si legga sui fondi (4,5 a 1)
    function leggibile(c: color, fondo: color): color {
        const h = Math.max(0, c.hsvHue), s = c.hsvSaturation, v = c.hsvValue
        let n = c
        // prima piu' luce, poi, se non basta, meno intensita': cosi' non diventa grigio
        for (let i = 1; i <= 40 && root.rapporto(n, fondo) < 4.5; i++)
            n = Qt.hsva(h, i <= 20 ? s : s * (1 - (i - 20) / 25), v + (Math.max(v, 0.96) - v) * Math.min(1, i / 20), 1)
        return n
    }

    function calcola(primo: string, secondo: string): var {
        const p = Qt.color(primo), h = Math.max(0, p.hsvHue), k = Math.min(1, p.hsvSaturation / 0.4)
        const tono = (s, v) => Qt.hsva(h, s * k, v, 1)
        const hover = tono(0.40, 0.28)
        const accento = root.leggibile(p, hover).toString()
        return {
            background: tono(0.45, 0.13).toString(), surface: tono(0.43, 0.19).toString(),
            surfaceHover: hover.toString(), border: tono(0.38, 0.38).toString(),
            text: tono(0.05, 0.96).toString(), textMuted: tono(0.16, 0.78).toString(),
            accent: accento, accentHover: root.leggibile(Qt.color(secondo), hover).toString(),
            accentText: tono(0.55, 0.12).toString(),
            red: "#f2788f", green: "#a3d39c", yellow: "#f7c873", blue: accento
        }
    }

    // Subito sullo schermo; terminale, bordi, LED e Firefox quando ci si ferma
    function scegli(primo: string, secondo: string): bool {
        if (!/^#[0-9a-f]{6}$/i.test(primo) || !/^#[0-9a-f]{6}$/i.test(secondo))
            return false
        root.principale = primo.toLowerCase()
        root.contrasto = secondo.toLowerCase()
        if (ThemeService.activeId === "personale")
            Theme.apply(root.colori, root.tema.name)
        fermo.restart()
        return true
    }

    Timer {
        id: fermo

        interval: 500
        onTriggered: {
            memoria.principale = root.principale
            memoria.contrasto = root.contrasto
            if (ThemeService.activeId === "personale")
                ThemeService.setTheme("personale")
        }
    }

    FileView {
        path: `${SettingsService.stateDirectory}/tavolozza.json`
        printErrors: false
        blockLoading: true
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: memoria

            property string principale: "#a98bfa"
            property string contrasto: "#f08a3c"
        }
    }
}
