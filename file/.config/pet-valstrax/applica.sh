#!/usr/bin/env python3
"""Personalizzazioni sopra Impasto: animaletto Valstrax, colori Wilds, vetro colorato.
Parte sempre dai file originali in ~/impasto, quindi si puo' rilanciare.   annulla: applica.sh annulla"""
import glob, json, os, re, shutil, subprocess, sys
Q = os.path.dirname(os.path.realpath(__file__)); H = os.path.expanduser("~")
C, O = os.environ.get("SHELL_DEST", H+"/.config/quickshell")+"/", H+"/impasto/home/.config/quickshell/"
V = {"colore": "#21123a", "densita": 0.62, "luce": "#a98bfa"}
try: V.update(json.load(open(Q+"/vetro.json")))
except FileNotFoundError: pass
rgb = lambda h: ", ".join(f"{int(h[i:i+2], 16)/255:.3f}" for i in (1, 3, 5))
CORPO = """            kind: root.kind; coat: root.coat; size: root.size
            mood: root.mood; egg: root.egg; blink: root.blink"""
CREATURA = "    Component {\n        id: creature\n\n        PetCreature {\n"+CORPO+"\n        }\n    }\n"
PIXEL = '        { id: "pixel",    label: "Pixel",    note: "A sprite, sixteen cells across." }'
# Vetro e riflessi seguono la tavolozza; un colore scelto con `vetro` resta fisso
FISSO = (V["colore"], V["luce"]) != ("#21123a", "#a98bfa")
luce = lambda a: f"Qt.rgba({rgb(V['luce'])}, {a})" if FISSO else f"Qt.alpha(Theme.accent, {a})"
VETRO = rgb(V["colore"]) if FISSO else ""
BIANCO, LUCE = "Qt.rgba(1, 1, 1, Theme.litRim)", luce("Theme.litRim")
WILDS = '''        {
            id: "wilds",
            name: "Wilds",
            badge: "Viola e arancione",
            swatches: ["#a98bfa", "#f08a3c", "#241c33", "#f7c873"],
            colors: {
                background: "#1a1424", surface: "#241c33", surfaceHover: "#352a49",
                border: "#4a3c63", text: "#f6ecf4", textMuted: "#b8a8c8",
                accent: "#a98bfa", accentHover: "#f08a3c", accentText: "#1c1024",
                red: "#f2788f", green: "#a3d39c", yellow: "#f7c873", blue: "#a98bfa"
            }
        },
'''
LISTA = "    readonly property var list: [\n"
GRANDE = "((root.QsWindow.window?.screen?.width ?? 0) > (root.QsWindow.window?.screen?.height ?? 1))"
GRANDE_BARRA = "(root.width > root.height)"
ICONE, NUMERI = V.get("icone", 0.52), V.get("numeri", 16)
# Etichetta col nome dell'app sotto le icone del vassoio, come quella che Impasto ha per le sue
ETICHETTA = """                    id: mouse

                    readonly property string nome: {
                        const n = entry.modelData.title || entry.modelData.tooltipTitle || entry.modelData.id || ""
                        return n === "frame-rust" ? "Frame" : n
                    }

                    onContainsMouseChanged: {
                        if (mouse.containsMouse && mouse.nome !== "") {
                            attesa.restart()
                        } else {
                            attesa.stop()
                            ModuleService.hidePeek(entry)
                        }
                    }
                    onPressed: {
                        attesa.stop()
                        ModuleService.hidePeek(entry)
                    }
                    Component.onDestruction: ModuleService.hidePeek(entry)

                    Timer {
                        id: attesa

                        interval: 280
                        onTriggered: ModuleService.showPeek(entry, mouse.nome)
                    }

                    anchors.fill: parent
"""
NOME = """            Rectangle {
                id: nome

                visible: mouse.containsMouse && !button.isArmed
                x: Math.min((button.width - width) / 2, root.width - button.x - width)
                y: button.height + 6
                z: 3
                width: scritta.implicitWidth + 20
                height: scritta.implicitHeight + 10
                radius: height / 2
                color: Theme.surfaceHover
                border.color: Theme.accent
                border.width: 1

                Text {
                    id: scritta

                    anchors.centerIn: parent
                    text: Tr.t(button.modelData.label)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeMedium
                    font.weight: Font.DemiBold
                    color: Theme.text
                }
            }

"""
# Notch sopra i giochi a schermo intero: sta nel livello piu' alto ma fuori dallo schermo, e scende col mouse sul bordo.
# Una superficie coperta non viene piu' ridisegnata e non puo' cambiare livello: per questo si toglie e si rimette.
BORDO = """    property bool rimonta: false
    visible: !root.rimonta
    onCoveredChanged: {
        if (!root.covered) {
            if (!root.autohide) root.edgePeek = false
            if (root.live) DockService.notchChiamato = false
            return
        }
        root.rimonta = true
        rimontaggio.restart()
    }
    Timer { id: rimontaggio; interval: 60; onTriggered: root.rimonta = false }
"""
CAMBI = {  # file: [(testo originale, testo nuovo, quante volte)]
 "services/PetService.qml": [(PIXEL, PIXEL+',\n        { id: "valstrax", label: "Valstrax", note: "Il tuo Valstrax in pixel art." }', 1)],
 "components/PetFace.qml": [("        creature: creature\n", "        creature: creature,\n        valstrax: valstrax\n", 1),
   (CREATURA, CREATURA+"\n    Component {\n        id: valstrax\n\n        PetValstrax {\n"+CORPO+"; lively: root.lively\n        }\n    }\n", 1)],
 # In modalita' gioco uno schermo con un gioco Steam conta come coperto, anche se la finestra non e' a schermo intero.
 # Non forzare lo schermo intero da Hyprland: Wilds si blocca all'avvio.
 "Commands.qml": [('            SettingsService.set("barHidden", !SettingsService.barHidden)\n        }\n',
   '            SettingsService.set("barHidden", !SettingsService.barHidden)\n        }\n\n        function chiama(): void {\n            DockService.notchChiamato = !DockService.notchChiamato && DockService.coveredScreens.trim() !== ""\n        }\n\n        function scendi(): void {\n            DockService.notchChiamato = DockService.coveredScreens.trim() !== ""\n        }\n', 1)],
 "services/DockService.qml": [("    function coveredOn(name: string): bool {\n", "    property bool notchChiamato: false\n\n    function coveredOn(name: string): bool {\n", 1),
  ("            client => (client.fullscreen ?? 0) >= 2\n",
   "            client => ((client.fullscreen ?? 0) >= 2\n                    || SettingsService.gameMode && /^steam_app_\\d+$/.test(client.class ?? \"\"))\n", 1)],
 "services/BluetoothService.qml": [("            device.pair()\n", "            root.adapter.pairable = true\n            root.daCollegare = device\n            device.pair()\n", 1),
   ("    // Unpairs the device:", """    // BlueZ associa ma non collega l'audio: lo si chiede appena l'associazione e' riuscita
    property var daCollegare: null
    readonly property Connections collegatore: Connections {
        target: root.daCollegare
        function onPairedChanged(): void {
            const device = root.daCollegare
            if (!device || !device.paired)
                return
            root.daCollegare = null
            device.connect()
        }
    }

    // Unpairs the device:""", 1)],
 "theme/Palettes.qml": [(LISTA, LISTA+WILDS, 1)],
 "theme/Theme.qml": [("liquidGround: Qt.rgba(0.06, 0.07, 0.09, 0.66)", ("liquidGround: Qt.rgba("+VETRO if FISSO else "liquidGround: Qt.hsva(Math.max(0, root.accent.hsvHue), Math.min(0.69, root.accent.hsvSaturation * 1.55), 0.227")+f", SettingsService.gameMode ? 0.94 : {V['densita']})", 1),
   ('SettingsService.gameMode ? "classic" : SettingsService.surfaceStyle', "SettingsService.surfaceStyle", 1),
   ('SettingsService.gameMode ? "classic"\n        : SettingsService.desktopGround', "SettingsService.desktopGround", 1),
   ('SettingsService.gameMode ? "classic"\n        : SettingsService.dockGround', "SettingsService.dockGround", 1),
   ("window.glassy === true && !SettingsService.gameMode\n", "window.glassy === true\n", 1),
   # Icone sottili Phosphor, come Crest: carattere creato da icone/crea.py; se manca si torna da soli a quelle di prima
   ("root.fontOf(SettingsService.fontMono)", 'root.fontOf("JetBrainsMono Phosphor, " + SettingsService.fontMono)', 1)],
 "components/GlassSheen.qml": [(BIANCO, LUCE, 1),
   ("Qt.rgba(1, 1, 1, Theme.edgeOf(root.style) * strength)", f'(root.style === "liquid" ? {luce("Theme.edgeOf(root.style) * strength")} : Qt.rgba(1, 1, 1, Theme.edgeOf(root.style) * strength))', 1)],
 "scripts/theme_manager.py": [('    """The tinted near-black this palette\'s terminal sits on."""\n',
   '    """The tinted near-black this palette\'s terminal sits on."""\n    if colors.get("accent", "").lower() == "#a98bfa":  # Wilds: fondo viola\n        return "#1d1430"\n', 1)],
 "bar/Bar.qml": [(BIANCO, LUCE, 2),
   ("root.covered && (root.readout || root.readoutLeaving)", "root.covered", 1),
   ("SettingsService.barHidden || root.covered\n", "SettingsService.barHidden\n        || (root.covered && !root.edgePeek && !root.panelOpen && !DockService.notchChiamato)\n", 1),
   # SUPER+N: il notch prende anche il mouse, che i giochi tengono per se'; un clic fuori lo richiude
   ("holdsKeyboard: root.live && island.expanded\n", "holdsKeyboard: root.live && (island.expanded || root.covered && DockService.notchChiamato)\n", 1),
   ("        onCleared: root.dismiss()\n", "        onCleared: {\n            DockService.notchChiamato = false\n            root.dismiss()\n        }\n", 1),
   ("            enabled: root.autohide\n", "            enabled: root.autohide || root.covered\n", 1),
   ("    Timer { id: edgeReveal;", BORDO+"    Timer { id: edgeReveal;", 1),
   ("id: edgeReveal;  interval: 60;", "id: edgeReveal;  interval: root.covered ? 150 : 60;", 1),
   ("edgeArmed: root.autohide && !SettingsService.barHidden", "edgeArmed: (root.autohide || root.covered) && !SettingsService.barHidden", 1),
   # uscito il mouse dalla barra, il notch risale anche se chiamato
   ("onTriggered: root.edgePeek = false }\n", "onTriggered: { root.edgePeek = false; if (root.covered && !root.panelOpen) DockService.notchChiamato = false } }\n", 1),
   ("away: root.zen && !root.called", "away: root.zen && (!root.called || root.covered && !root.readout)", 1),
   ("readonly property real fullHeight: 30", f"readonly property real fullHeight: {GRANDE_BARRA} ? 36 : 30", 1),
   ("            text: peek.label\n            font.family: Theme.fontFamily\n            font.pixelSize: Theme.fontSizeSmall", f"            text: peek.label\n            font.family: Theme.fontFamily\n            font.pixelSize: {GRANDE_BARRA} ? 16 : Theme.fontSizeSmall", 1)],
 # Centro di controllo: nome sotto i pulsanti in alto (anche mentre si riordinano), pulsanti piu' grandi
 "bar/island/ControlsPanel.qml": [
   ("        visible: ControlsService.topShown\n", "        visible: ControlsService.topShown\n        z: 10\n", 1),
   ("            enabled: !root.editing\n\n            // The time stays", "\n            // The time stays", 1),
   ("                entries: ControlsService.topButtons\n", "                entries: ControlsService.topButtons\n                still: root.editing\n", 1)],
 "bar/island/controls/TopButtons.qml": [
   ('    property string armed: ""\n', '    property string armed: ""\n    property bool still: false\n', 1),
   ("label.implicitWidth + 34 : 32", f"label.implicitWidth + 40 : ({GRANDE} ? 38 : 32)", 1),
   ("font.pixelSize: 14", f"font.pixelSize: {GRANDE} ? 19 : 14", 1),
   ("                hoverEnabled: true\n", "                hoverEnabled: true\n                acceptedButtons: root.still ? Qt.NoButton : Qt.LeftButton\n", 1),
   ("            MouseArea {\n                id: mouse\n", NOME+"            MouseArea {\n                id: mouse\n", 1)],
 # Notch: icone e numeri piu' grandi solo sullo schermo orizzontale, numeri leggibili ovunque
 "bar/modules/ChipFace.qml": [("import QtQuick\n\n", "import QtQuick\n\nimport Quickshell\n", 1),
   ("size: Math.round(Theme.capsuleHeight * 0.44)", f"size: Math.round(Theme.capsuleHeight * ({GRANDE} ? {ICONE} : 0.44))", 1)],
 "bar/widgets/BarChip.qml": [("font.pixelSize: Math.round(Theme.capsuleHeight * 0.44)", f"font.pixelSize: Math.round(Theme.capsuleHeight * ({GRANDE} ? {ICONE} : 0.44))", 1),
   ('        if (root.button)\n            return ""\n', '        if (root.button)\n            return Tr.t(root.door.name ?? "")\n', 1)],
 "bar/widgets/TrayWidget.qml": [("mark: Math.round(Theme.capsuleHeight * 0.44)", f"mark: Math.round(Theme.capsuleHeight * ({GRANDE} ? {ICONE} : 0.44))", 1),
   ("                    id: mouse\n\n                    anchors.fill: parent\n", ETICHETTA, 1)],
 "bar/widgets/WorkspacesWidget.qml": [
   ("Theme.barInkDim : Theme.indicatorDim", "Theme.barInkDim : Qt.alpha(Theme.icone, 0.78)", 1),
   ("pillHeight: Math.min(20, Theme.capsuleHeight - 10)", f"pillHeight: {GRANDE} ? 26 : Math.min(20, Theme.capsuleHeight - 10)", 1),
   ("font.pixelSize: Theme.fontSizeSmall", f"font.pixelSize: {GRANDE} ? {NUMERI} : Theme.fontSizeSmall", 2),
   ("visible: root.written && root.overWallpaper", "visible: root.written", 1),
   ("height: Theme.capsuleHeight - 8", "height: root.pillHeight", 1),
   ("color: Theme.surfaceHoverIn(QsWindow.window)", f"color: slot.hovered ? Theme.surfaceHoverIn(QsWindow.window) : {luce(0.42)}", 1),
   ("opacity: slot.hovered && !slot.focused ? 1 : 0", "opacity: (slot.hovered || slot.occupied) && !slot.focused ? 1 : 0", 1)],
}
# Discord nel notch (dati da ~/.local/bin/discord-notch) e avviso quando un dispositivo Bluetooth si collega
PRIVACY = '        if (SettingsService.beside("privacy") && PrivacyService.active)\n            list.push("privacy")\n'
VIOLA = 'Theme.accent'
CAMBI.update({
 "services/ModuleService.qml": [
   ('        { id: "timer",         name: "Timer",', '        { id: "discord",       name: "Discord",       bar: true,  desk: false, width: Theme.cardWidth, height: Theme.cardHeight(2, 0) },\n        { id: "timer",         name: "Timer",', 1),
   ('        case "devices":\n            return "󰂯"\n', '        case "devices":\n            return "󰂯"\n        case "discord":\n            return "󰙯"\n', 1),
   ('        case "updates":\n            return `${UpdatesService.count}`\n', '        case "updates":\n            return `${UpdatesService.count}`\n        case "discord":\n            return DiscordService.breve\n', 1),
   (PRIVACY, '        if (DiscordService.inChiamata)\n            list.push("discord")\n'+PRIVACY.replace("PrivacyService.active", "PrivacyService.active && !root.soloDiscord"), 2),
   ('    readonly property var runners: ["timer", "media"]\n', """    readonly property var runners: ["timer", "media"]

    // In chiamata il microfono lo usa Discord, che ha gia' il suo segno: niente doppione
    readonly property bool soloDiscord: DiscordService.inChiamata && !PrivacyService.cameraOn && !PrivacyService.screen
        && /^(discord|webrtc)/i.test(PrivacyService.who)
""", 1),
   ('        // A program\'s name is longer than', '        if (root.activities[0] === "discord")\n            return 96\n        // A program\'s name is longer than', 1),
   ('glanceRank: ["media", "timer",', 'glanceRank: ["media", "discord", "timer",', 1),
   ('        if (id === "devices")\n            return {', '        if (id === "discord")\n            return { width: item.width, height: Theme.cardHeight(DiscordService.righe, Theme.cardRowGap + 28) }\n        if (id === "devices")\n            return {', 1),
   ('        case "devices":\n            // The pieces', '        case "discord":\n            return DiscordService.inChiamata\n        case "devices":\n            // The pieces', 1)],
 "bar/modules/Module.qml": [
   ("        devices: devicesModule,\n", "        devices: devicesModule,\n        discord: discordModule,\n", 1),
   ("    Component { id: devicesModule; ", "    Component { id: discordModule;    DiscordModule {} }\n    Component { id: devicesModule; ", 1)],
 "bar/island/IslandRest.qml": [
   ("recorder: recorderMark, ", "recorder: recorderMark, discord: discordMark, ", 1),
   ("recorder: recorderFigure, ", "recorder: recorderFigure, discord: discordFigure, ", 1),
   ("        // ── PRIVACY ─", """        // ── DISCORD: rosso se sei in muto; accanto chi parla, o quanti siete ──
        Component {
            id: discordMark

            Text {
                text: DiscordService.sordo ? "󰟎" : DiscordService.muto ? "󰍭" : "󰙯"
                font.family: Theme.fontMono
                font.pixelSize: 20
                color: DiscordService.sordo || DiscordService.muto ? Theme.indicatorBad : """+VIOLA+"""
            }
        }

        Component {
            id: discordFigure

            Text {
                width: Math.min(implicitWidth, ModuleService.activitySide - (segment.part === "both" ? 38 : 20))
                text: DiscordService.breve
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeRegular
                font.weight: Font.DemiBold
                color: DiscordService.parlano.length > 0 ? Theme.indicatorGood : Theme.textMuted
            }
        }

        // ── PRIVACY ─""", 1)],
 "bar/island/IslandSummary.qml": [
   ('        case "timer":\n            return TimerService.label', '        case "discord":\n            return DiscordService.canale\n        case "timer":\n            return TimerService.label', 1),
   ('        case "timer":\n            return TimerService.display', '        case "discord":\n            return DiscordService.nomi\n        case "timer":\n            return TimerService.display', 1),
   ('        Glyph {\n            visible: root.face === "machine"', '        Glyph {\n            visible: root.face === "discord"\n            text: "󰙯"\n            color: '+VIOLA+'\n            font.pixelSize: Math.round(slot.width * 0.78)\n        }\n\n        Glyph {\n            visible: root.face === "machine"', 1),
   ('visible: ["media", "timer",', 'visible: ["media", "discord", "timer",', 1),
   ('            Control {\n                visible: root.face === "timer"\n                glyph: "󰑐"', "".join(f"""            Control {{
                visible: root.face === "discord"
                glyph: {g}
                size: 19
                onPressed: DiscordService.comando("{c}")
            }}

""" for g, c in (('DiscordService.muto ? "󰍭" : "󰍬"', "muto"), ('DiscordService.sordo ? "󰟎" : "󰋋"', "sordo"), ('"󰏵"', "esci")))+'            Control {\n                visible: root.face === "timer"\n                glyph: "󰑐"', 1),
   ('                        Text {\n                            anchors.centerIn: parent\n                            visible: chip.modelData === "machine"', '                        Text {\n                            anchors.centerIn: parent\n                            visible: chip.modelData === "discord"\n                            text: DiscordService.muto ? "󰍭" : "󰙯"\n                            font.family: Theme.fontMono\n                            font.pixelSize: Theme.fontSizeLarge\n                            color: DiscordService.muto ? Theme.indicatorBad : '+VIOLA+'\n                        }\n\n                        Text {\n                            anchors.centerIn: parent\n                            visible: chip.modelData === "machine"', 1)],
 "services/OsdService.qml": [
   ("        function onSinkChanged(): void {\n            if (!AudioService.sink)", "        function onSinkChanged(): void {\n            if (!AudioService.sink || root.bluetoothAppena.running)", 1),
   ("        function onSourceChanged(): void {\n            if (!AudioService.source)", "        function onSourceChanged(): void {\n            if (!AudioService.source || root.bluetoothAppena.running)", 1),
   ("            root.armed = true\n", "            root.bluetoothPrima = root.bluetoothOra()\n            root.armed = true\n", 1),
   ("    readonly property Connections idle: Connections {", """    // Un dispositivo Bluetooth collegato o scollegato, col suo nome. Per qualche secondo
    // l'annuncio dell'uscita audio tace: direbbe la stessa cosa una seconda volta.
    property var bluetoothPrima: ({})
    readonly property Timer bluetoothAppena: Timer { interval: 5000 }

    function bluetoothOra(): var {
        const ora = {}
        for (const d of BluetoothService.connectedDevices)
            ora[d.address] = { nome: d.name, icona: BluetoothService.deviceIcon(d) }
        return ora
    }

    readonly property Timer bluetoothTimer: Timer {
        interval: 700
        onTriggered: {
            const prima = root.bluetoothPrima, ora = root.bluetoothOra()
            root.bluetoothPrima = ora
            const nuovi = Object.keys(ora).filter(a => !prima[a]), persi = Object.keys(prima).filter(a => !ora[a])
            if (nuovi.length > 0)
                root.announce(ora[nuovi[0]].icona, `${ora[nuovi[0]].nome} · collegato`)
            else if (persi.length > 0 && BluetoothService.enabled)
                root.announce(prima[persi[0]].icona, `${prima[persi[0]].nome} · scollegato`)
        }
    }

    readonly property Connections bluetoothDispositivi: Connections {
        target: BluetoothService
        enabled: root.armed
        function onConnectedDevicesChanged(): void {
            const ora = Object.keys(root.bluetoothOra()).sort().join()
            if (ora === Object.keys(root.bluetoothPrima).sort().join())
                return
            root.bluetoothAppena.restart()
            root.deviceTimer.stop()
            root.bluetoothTimer.restart()
        }
    }

    readonly property Connections idle: Connections {""", 1)],
})
# Colori 60/30/10: fondi viola scuro, comandi lilla (accent), arancione (accentHover) solo dove si deve guardare:
# area di lavoro attiva, oggi nel calendario, app attiva nel dock, pulsanti sotto il mouse
CAMBI["bar/widgets/WorkspacesWidget.qml"] += [
   ("        color: Theme.accent\n\n        Behavior on x {", "        color: Theme.accentHover\n\n        Behavior on x {", 1),
   ("color: slot.focused || slot.hovered || slot.occupied\n                        ? Theme.accent : root.dim", "color: slot.focused ? Theme.accentHover\n                        : slot.hovered || slot.occupied ? Theme.accent : root.dim", 1),
   ("color: slot.focused || slot.hovered ? Theme.accent\n", "color: slot.focused ? Theme.accentHover : slot.hovered ? Theme.accent\n", 1)]
for f, a in (("bar/island/controls/CalendarCard.qml", 'color: cell.isToday ? Theme.accent : "transparent"'),
             ("bar/modules/CalendarModule.qml", 'color: cell.today ? Theme.accent : "transparent"'),
             ("dock/DockItem.qml", "root.active ? Theme.accent : Theme.textMuted")):
    CAMBI.setdefault(f, []).append((a, a.replace("Theme.accent", "Theme.accentHover"), 1))
# Schermi verticali: colonne sempre pari (cosi' i widget si centrano) e margini laterali uguali alle fughe
CAMBI["services/DesktopService.qml"] = [("        const shortest = Math.min(width, height)\n", """        if (height > width) {
            const pari = Math.max(2, 2 * Math.floor((width - gutter) / Theme.desktopStride / 2))
            const passo = Math.min((width - gutter) / pari, Theme.desktopCellLargest + gutter)
            const righe = Math.max(1, Math.floor((height - gutter) / passo))
            return {
                stride: passo, columns: pari, rows: righe,
                originX: (width + gutter - pari * passo) / 2,
                originY: height - righe * passo          // appoggiata in basso
            }
        }
        const shortest = Math.min(width, height)
""", 1)]
# Finestra con tutte le app, dal pulsante del dock; Super e Super+Spazio aprono ancora la ricerca nel notch
CAMBI["shell.qml"] = [
   ('            onLauncherRequested: root.island?.toggle("launcher")\n', """            onLauncherRequested: {
                root.island?.close()
                DockService.applicazioniSu = modelData.name
            }
""", 1),
   ("    Osk {}\n", """    Variants {
        model: Quickshell.screens

        Applicazioni {
            required property var modelData

            screen: modelData
        }
    }

    Osk {}
""", 1),
   ("        function onExpandedChanged(): void {\n            root.settleIsland()\n", "        function onExpandedChanged(): void {\n            if (root.island?.expanded)\n                DockService.applicazioniSu = \"\"\n            root.settleIsland()\n", 1)]
CAMBI["services/DockService.qml"].append(("    function coveredOn(name: string): bool {\n", "    property string applicazioniSu: \"\"     // schermo con la finestra delle app aperta\n\n    function coveredOn(name: string): bool {\n", 1))
CAMBI["Commands.qml"].append(('            SettingsService.set("barHidden", !SettingsService.barHidden)\n        }\n', """            SettingsService.set("barHidden", !SettingsService.barHidden)
        }

        function applicazioni(): void {
            DockService.applicazioniSu = DockService.applicazioniSu === "" ? HyprlandService.focusedMonitor : ""
        }
""", 1))
# Italiano come lingua della shell (Impostazioni > Sistema); i testi stanno in italiano/it.json
IT = json.dumps(json.load(open(Q+"/italiano/it.json")), ensure_ascii=False, indent=12).rstrip("}\n")+"\n        }"
CAMBI["theme/Tr.qml"] = [('{ id: "es", label: "Español" }\n', '{ id: "es", label: "Español" },\n        { id: "it", label: "Italiano" }\n', 1),
                         ("        es: {\n", "        it: "+IT+",\n        es: {\n", 1)]
# Lampo sulla tastiera a ogni notifica mostrata
CAMBI.setdefault("services/NotificationService.qml", []).append(("        root.current = notification\n        root.arrived(notification)\n", """        root.current = notification
        root.arrived(notification)
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/luci", "lampo", isCritical ? "urgente" : "notifica"])
""", 1))
# Prestazioni del gioco in una riga sotto l'anteprima del notch
CAMBI["services/ModuleService.qml"].append(("        + (root.glanceStrip.length > 0 ? root.glanceStripHeight : 0)\n", """        + (root.glanceStrip.length > 0 ? root.glanceStripHeight : 0)
        + (GiocoService.attivo ? root.glanceStripHeight : 0)
""", 1))
CAMBI["bar/island/IslandSummary.qml"].append(("    // ── PIECES ─", """    // ── PRESTAZIONI DEL GIOCO ──
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        y: ModuleService.glanceFaceHeight - root.margin + 14
            + (ModuleService.glanceStrip.length > 0 ? ModuleService.glanceStripHeight : 0)
        height: 24
        spacing: 24
        visible: GiocoService.attivo

        Repeater {
            model: GiocoService.voci

            Row {
                required property var modelData

                anchors.verticalCenter: parent.verticalCenter
                spacing: 7

                Text {
                    text: parent.modelData[0]
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeRegular
                    font.weight: Font.DemiBold
                    color: Theme.accent
                }

                Text {
                    text: parent.modelData[1]
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeRegular
                    font.weight: Font.Bold
                    color: parent.modelData[2] ? Theme.accentHover : Theme.text
                }
            }
        }
    }

    // ── PIECES ─""", 1))
# Modalita' (Super+M) e LED nel centro di controllo
CAMBI.setdefault("services/ControlsService.qml", []).extend([
   ('            key: "game"; icon: "󰺵"; label: Tr.t("Game mode")\n', """            key: "modo"; icon: ModoService.attuale.icona; label: `Modalità ${ModoService.attuale.nome}`
            detail: ModoService.attuale.dettaglio
            active: ModoService.modo !== "normale"
            action: () => ModoService.prossimo()
        },
        Toggle {
            key: "luci"; icon: LuciService.stato === "spenti" ? "󰌶" : "󰌵"; label: "LED"
            detail: LuciService.nome
            active: LuciService.stato !== "spenti"
            action: () => LuciService.prossimo()
        },
        Toggle {
            key: "game"; icon: "󰺵"; label: Tr.t("Game mode")
""", 1),
   ('        ["wifi", "bluetooth", "power", "focus", "microphone", "airplane"]\n', '        ["wifi", "bluetooth", "modo", "luci", "focus", "microphone", "power", "airplane"]\n', 1)])
CAMBI["Commands.qml"].append(('    IpcHandler {\n        target: "widgets"\n', """    IpcHandler {
        target: "modo"

        function prossimo(): void { ModoService.prossimo() }
        function scegli(id: string): bool { return ModoService.scegli(id) }
        function attuale(): string { return ModoService.modo }
    }

    IpcHandler {
        target: "widgets"
""", 1))
# Tema di icone: Impasto chiede WhiteSur; "impasto" ha le cartelle nei colori della tavolozza e per il resto usa Papirus
CAMBI["shell.qml"].append(("//@ pragma IconTheme WhiteSur-dark\n", "//@ pragma IconTheme impasto\n", 1))
# Rete via cavo: Impasto cerca un tipo che in Quickshell si chiama Wired
CAMBI.setdefault("services/NetworkService.qml", []).append(("DeviceType.Ethernet", "DeviceType.Wired", 1))
# Colori presi dallo sfondo (tavolozza Adattiva) con la regola 60/30/10; bordi, LED e Firefox seguono ogni tavolozza
CAMBI["scripts/theme_manager.py"] += [
   ("def build_palette(image_path):\n", open(Q+"/colori/colori.py").read()+"\n\ndef build_palette(image_path):\n", 1),
   ('    accent = pick_accent(sample_colors(image_path))\n    red, green, blue = accent["r"], accent["g"], accent["b"]\n',
    '    return palette_60_30_10(sample_colors(image_path))\n    accent = pick_accent([])\n    red, green, blue = accent["r"], accent["g"], accent["b"]\n', 1),
   ("        if target_enabled(target):\n            write(colors)\n", "        if target_enabled(target):\n            write(colors)\n    write_firefox_css(colors)\n    push_desktop_colors(colors)\n", 1)]
# Icone: quelle di Papirus anche per le app che ne chiedono una che manca o che stona
CAMBI["scripts/applications.py"] = [("        applications[entry] = application\n", """        applications[entry] = application
                application["icon"] = ICONE.get(entry, application["icon"])
""", 1), ("def read_entry(path):\n", """ICONE = {"qt6ct.desktop": "qt6ct", "lstopo.desktop": "hwinfo", "cachyos-pi.desktop": "system-software-install",
         "uuctl.desktop": "systemsettings", "nvidia-settings.desktop": "nvidia"}


def read_entry(path):
""", 1)]
AGGIUNTI = {"icone/Icona.qml": "theme/Icona.qml", "colori/PersonaleService.qml": "services/PersonaleService.qml", "colori/Selettore.qml": "components/Selettore.qml",
    "modi/ModoService.qml": "services/ModoService.qml", "modi/LuciService.qml": "services/LuciService.qml", "applicazioni/AppService.qml": "services/AppService.qml",
    "gioco/GiocoService.qml": "services/GiocoService.qml", "discord/DiscordService.qml": "services/DiscordService.qml", "discord/DiscordModule.qml": "bar/modules/DiscordModule.qml",
    "applicazioni/Applicazioni.qml": "dock/Applicazioni.qml", "applicazioni/GrigliaApplicazioni.qml": "dock/GrigliaApplicazioni.qml"}
# Tavolozza Personale: due colori scelti da te, il resto 60/30/10 (pagina Tavolozza, o comando `colori`)
CAMBI["theme/Palettes.qml"] += [("        return root.list.find(", '        if (paletteId === "personale")\n            return PersonaleService.tema\n        return root.list.find(', 1),
   ("import QtQuick\n", 'import QtQuick\n\nimport "../services"\n', 1)]
CAMBI.setdefault("services/ThemeService.qml", []).append(("[root.adaptiveTheme].concat(", "[root.adaptiveTheme, PersonaleService.tema].concat(", 1))
CAMBI.setdefault("bar/widgets/DynamicIsland.qml", []).append(("        palette:    root.appearanceSize,\n", "        palette:    root.tavolozzaSize,\n", 1))
CAMBI["bar/widgets/DynamicIsland.qml"] += [("        appearance: root.appearanceSize,\n", "        appearance: root.tavolozzaSize,\n", 1),
   ("    readonly property var panelSizes: ({\n", """    readonly property var tavolozzaSize: ({ width: root.appearanceSize.width,
        height: root.appearanceSize.height + (PersonaleService.aperta ? 84 : 0) })
    readonly property var panelSizes: ({
""", 1)]
CAMBI.setdefault("bar/island/AppearancePanel.qml", []).extend([
   ("        const colors = theme.adaptive ? ThemeService.dynamicColors : theme.colors\n",
    '        if (theme.id === "personale")\n            return PersonaleService.campioni\n        const colors = theme.adaptive ? ThemeService.dynamicColors : theme.colors\n', 1),
   ("        // ── FOOTER ──", """        // I due colori della tavolozza Personale, quando e' al centro
        ColumnLayout {
            id: personale

            readonly property bool aperta: root.onPalette && root.centredPalette?.id === "personale"
            onApertaChanged: PersonaleService.aperta = personale.aperta
            Component.onCompleted: PersonaleService.aperta = personale.aperta
            Component.onDestruction: PersonaleService.aperta = false

            Layout.fillWidth: true
            visible: personale.aperta
            spacing: 12

            Selettore {
                Layout.fillWidth: true
                nome: "Principale"
                valore: PersonaleService.principale
                onScelto: c => root.personalizza(c, PersonaleService.contrasto)
                onLasciato: root.forceActiveFocus()
            }

            Selettore {
                Layout.fillWidth: true
                nome: "Contrasto"
                valore: PersonaleService.contrasto
                onScelto: c => root.personalizza(PersonaleService.principale, c)
                onLasciato: root.forceActiveFocus()
            }
        }

        // ── FOOTER ──""", 1),
   ("    function apply(): void {\n", """    // Toccare un colore attiva anche la tavolozza
    function personalizza(primo: string, secondo: string): void {
        PersonaleService.scegli(primo, secondo)
        if (ThemeService.activeId !== "personale")
            ThemeService.setTheme("personale")
    }

    function apply(): void {
""", 1)])
CAMBI["Commands.qml"].append(('    IpcHandler {\n        target: "widgets"\n', """    IpcHandler {
        target: "colori"

        function attuali(): string { return `${PersonaleService.principale} ${PersonaleService.contrasto}` }
        function scegli(primo: string, secondo: string): bool {
            if (!PersonaleService.scegli(primo, secondo))
                return false
            ThemeService.setTheme("personale")
            return true
        }
    }

    IpcHandler {
        target: "widgets"
""", 1))
# Icone a due toni: ogni testo col carattere delle icone diventa Icona.qml. Arancione solo dove serve attenzione
CAMBI["theme/Theme.qml"].append(("    function appIcon(name: string)", """    // Il colore delle icone: l'accento schiarito verso il testo
    readonly property color icone: Qt.tint(root.accent, Qt.alpha(root.text, 0.42))

    // Le icone chiare e senza colore lo prendono, quelle spente piu' smorzate; le altre restano come sono
    function tintaIcona(c: color): color {
        if (c.hsvSaturation > 0.24 || c.hsvValue < 0.6)
            return c
        const k = 0.45 + 0.55 * Math.min(1, (c.hsvValue - 0.6) / 0.35), i = root.icone, f = root.surface
        return Qt.rgba(f.r + (i.r - f.r) * k, f.g + (i.g - f.g) * k, f.b + (i.b - f.b) * k, c.a)
    }

    function appIcon(name: string)""", 1))
CAMBI["services/ModuleService.qml"].append(('        case "markets":\n            return MarketsService.tint(MarketsService.lead)\n        }\n        return Theme.text\n', """        case "markets":
            return MarketsService.tint(MarketsService.lead)
        case "notifications":
            return NotificationService.history.length > 0 && !NotificationService.doNotDisturb ? Theme.accentHover : Theme.text
        case "updates":
            return UpdatesService.count > 0 ? Theme.accentHover : Theme.text
        }
        return Theme.text
""", 1))
for f in ("Squares", "Wides"):
    CAMBI.setdefault(f"desktop/faces/{f}.qml", []).append(("tint: UpdatesService.count === 0 ? root.ink.muted : root.ink.text", "tint: UpdatesService.count === 0 ? root.ink.muted : Theme.accentHover", 1))
def due_toni(s):
    """Text col carattere delle icone -> Icona, e il suo `color:` -> `tinta:` (solo il suo, non quello dei figli)."""
    def chiusa(a):
        d = 0
        for i in range(a, len(s)):
            d += (s[i] == "{")-(s[i] == "}")
            if d == 0: return i
    def suoi(a, b, forma):                     # posizioni di `forma` al primo livello del blocco
        d, trovati, i = 0, [], a
        while i < b:
            if s[i] == "{": d += 1
            elif s[i] == "}": d -= 1
            elif d == 1 and (m := re.compile(forma).match(s, i)) and not re.match(r"[\w.]", s[i-1]): trovati.append((i, m.end()))
            i += 1
        return trovati
    cambi, derivati = {}, set()
    for m in re.finditer(r"\bText(\s*)\{", s):
        a = m.end()-1; b = chiusa(a)
        if b is None or not suoi(a, b, r"font\.family:\s*Theme\.fontMono\b"): continue
        cambi[m.start()] = (m.start()+4, "Icona")
        for i, _ in suoi(a, b, r"color\s*:"): cambi[i] = (i+5, "tinta")
        if c := re.search(r"component (\w+):\s*$", s[:m.start()]): derivati.add(c[1])
    for nome in derivati:
        for m in re.finditer(rf"(?<!component )\b{nome}\s*\{{", s):
            a = m.end()-1
            for i, _ in suoi(a, chiusa(a), r"color\s*:"): cambi[i] = (i+5, "tinta")
    for i in sorted(cambi, reverse=True): s = s[:i]+cambi[i][1]+s[cambi[i][0]:]
    return s
for p in glob.glob(O+"**/*.qml", recursive=True):
    if "Theme.fontMono" in open(p).read(): CAMBI.setdefault(p[len(O):], [])
annulla = sys.argv[1:] == ["annulla"]; saltati = []
# Il disegno dell'animaletto non e' nel repository: se manca si applica tutto il resto
PET = ("PetValstrax.qml", "valstrax.png") if os.path.exists(Q+"/valstrax.png") else ()
if not PET: CAMBI["services/PetService.qml"] = CAMBI["components/PetFace.qml"] = []
# Modificare i file con la barra accesa puo' farla cadere: la fermo prima (chi l'ha gia' fermata usa SHELL_FERMA=1)
SH, gestisci = H+"/.local/bin/riavvia-shell", not os.environ.get("SHELL_FERMA")
if gestisci: subprocess.run([SH, "ferma"])
def scrivi(f, s, modello):
    if not os.path.exists(f) or open(f).read() != s:
        open(f+".tmp", "w").write(s); os.replace(f+".tmp", f)
    shutil.copymode(modello, f)          # gli script devono restare eseguibili
if not annulla:
    for n in PET: shutil.copy(f"{Q}/{n}", C+"components/pets/")
    for da, a in AGGIUNTI.items(): shutil.copy(f"{Q}/{da}", C+a)
    for a in AGGIUNTI.values():
        if a != "theme/Icona.qml" and a.endswith(".qml"): t = due_toni(open(C+a).read()); open(C+a, "w").write(t)
for f, l in CAMBI.items():
    s = open(O+f).read()
    if not annulla:
        if all(s.count(a) == n for a, _, n in l):
            for a, b, _ in l: s = s.replace(a, b)
        else: saltati.append(f)          # Impasto ha cambiato quel punto: resta l'originale
    scrivi(C+f, due_toni(s) if f.endswith(".qml") and not annulla else s, O+f)
if annulla:
    for n in ("PetValstrax.qml", "valstrax.png"):
        if os.path.exists(C+"components/pets/"+n): os.remove(C+"components/pets/"+n)
    for a in AGGIUNTI.values():
        if os.path.exists(C+a): os.remove(C+a)
if gestisci and subprocess.run([SH]).returncode: sys.exit("La barra non e' ripartita: prova riavvia-shell")
print("Tolte." if annulla else "Personalizzazioni applicate.")
if saltati: sys.exit("Da rivedere, Impasto e' cambiato in: "+", ".join(saltati))
