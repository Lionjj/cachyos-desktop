import QtQuick
import Quickshell
import Quickshell.Widgets

import "../components"
import "../services"
import "../theme"

// Tutte le app in ordine alfabetico, ricerca in alto. Frecce e Invio, oppure clic.
// Clic destro: fissa nel dock o nascondi. La ricerca guarda sempre in tutte, tranne le nascoste.
Rectangle {
    id: root

    signal chiudi()

    readonly property int colonne: Math.max(3, Math.min(7, Math.floor((root.spazio - 2 * root.bordo) / root.cella)))
    property int spazio: 1000
    readonly property int bordo: 26
    readonly property int cella: 124
    property string sezione: "tutte"
    property var scelta: null           // l'app del menu aperto col clic destro

    readonly property string cercato: campo.text.trim().toLowerCase()
    readonly property var elenco: {
        const nascoste = root.sezione === "nascoste"
        if (root.cercato !== "")
            return LauncherService.rank(root.cercato).filter(app => AppService.nascosta(app) === nascoste)
        return LauncherService.applications.filter(app => AppService.nascosta(app) === nascoste
            && (root.sezione !== "giochi" || AppService.gioco(app))).sort((a, b) =>
            a.name.localeCompare(b.name, undefined, { sensitivity: "base" }))
    }

    // Dopo ogni ricerca la scelta torna sulla prima. Si aspetta che la griglia abbia finito di
    // riordinarsi, altrimenti seguirebbe l'app scelta prima e Invio aprirebbe quella sbagliata.
    onElencoChanged: Qt.callLater(root.daCapo)

    function daCapo(): void {
        griglia.currentIndex = griglia.count > 0 ? 0 : -1
        griglia.positionViewAtBeginning()
    }

    function apri(app: var): void {
        if (!app)
            return
        root.chiudi()
        LauncherService.activate(app)
    }

    function sposta(passo: int): void {
        if (griglia.count > 0)
            griglia.currentIndex = Math.max(0, Math.min(griglia.count - 1, griglia.currentIndex + passo))
    }

    width: root.colonne * root.cella + 2 * root.bordo
    radius: 30
    color: Theme.groundOf(Theme.dockStyle)
    border.color: Theme.rimOf(Theme.dockStyle)
    border.width: 1

    GlassSheen {
        shape: root
        style: Theme.dockStyle
        visible: Theme.dockGlass
    }

    // Un clic sul vetro non deve arrivare allo sfondo, che chiude
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

    Rectangle {
        id: ricerca

        anchors { top: parent.top; topMargin: 22; horizontalCenter: parent.horizontalCenter }
        width: Math.min(380, root.width - 2 * root.bordo)
        height: 40
        radius: height / 2
        color: Theme.veilOf(Theme.dockStyle)
        border.color: Theme.veilLineOf(Theme.dockStyle)
        border.width: 1

        Text {
            id: lente

            anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
            text: "󰍉"
            font.family: Theme.fontMono
            font.pixelSize: 18
            color: Theme.textMuted
        }

        TextInput {
            id: campo

            anchors { left: lente.right; leftMargin: 10; right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
            focus: true
            clip: true
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeLarge
            color: Theme.text
            selectionColor: Theme.accent
            selectedTextColor: Theme.accentText

            Keys.onPressed: event => {
                event.accepted = true
                switch (event.key) {
                case Qt.Key_Escape:
                    if (root.scelta)
                        root.scelta = null
                    else
                        root.chiudi()
                    break
                case Qt.Key_Return:
                case Qt.Key_Enter: root.apri(root.elenco[griglia.currentIndex]); break
                case Qt.Key_Left:
                case Qt.Key_Backtab: root.sposta(-1); break
                case Qt.Key_Right:
                case Qt.Key_Tab: root.sposta(1); break
                case Qt.Key_Up: root.sposta(-root.colonne); break
                case Qt.Key_Down: root.sposta(root.colonne); break
                default: event.accepted = false
                }
            }

            Text {
                visible: campo.text === ""
                text: "Cerca tra le applicazioni"
                font: campo.font
                color: Theme.textMuted
            }
        }
    }

    Row {
        id: sezioni

        anchors { top: ricerca.bottom; topMargin: 14; horizontalCenter: parent.horizontalCenter }
        spacing: 6

        Repeater {
            model: [["tutte", "Tutte"], ["giochi", "Giochi"], ["nascoste", "Nascoste"]]

            Rectangle {
                id: linguetta

                required property var modelData
                readonly property bool attiva: root.sezione === linguetta.modelData[0]

                width: scritta.implicitWidth + 28
                height: 28
                radius: 14
                color: linguetta.attiva ? Theme.accent
                    : sopra.containsMouse ? Theme.veilHoverOf(Theme.dockStyle) : "transparent"

                Text {
                    id: scritta

                    anchors.centerIn: parent
                    text: linguetta.modelData[1]
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeRegular
                    font.weight: Font.DemiBold
                    color: linguetta.attiva ? Theme.accentText : Theme.textMuted
                }

                MouseArea {
                    id: sopra

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.sezione = linguetta.modelData[0]
                }
            }
        }
    }

    Text {
        anchors.centerIn: griglia
        visible: griglia.count === 0
        text: root.cercato !== "" ? "Nessuna app con questo nome" : "Qui non c'è nulla"
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeLarge
        color: Theme.textMuted
    }

    GridView {
        id: griglia

        anchors { top: sezioni.bottom; topMargin: 12; bottom: parent.bottom; bottomMargin: 20; horizontalCenter: parent.horizontalCenter }
        width: root.colonne * root.cella
        cellWidth: root.cella
        cellHeight: 130
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: 600
        highlightMoveDuration: Theme.durationFast
        model: ScriptModel { values: root.elenco; objectProp: "id" }

        highlight: Item {
            Rectangle {
                anchors.fill: parent
                anchors.margins: 3
                radius: 20
                color: Theme.veilHoverOf(Theme.dockStyle)
            }
        }

        delegate: Item {
            id: voce

            required property var modelData
            required property int index
            readonly property string sorgente: voce.modelData.icon ? Theme.appIcon(voce.modelData.icon) : ""

            readonly property bool ritaglia: AppService.quadrata(voce.modelData.icon ?? "")

            width: griglia.cellWidth
            height: griglia.cellHeight

            Item {
                id: figura

                anchors { top: parent.top; topMargin: 12; horizontalCenter: parent.horizontalCenter }
                width: 68
                height: 68
                scale: tocco.pressed ? 0.92 : 1

                Behavior on scale { NumberAnimation { duration: Theme.durationFast } }

                Image {
                    id: icona

                    anchors.fill: parent
                    visible: status === Image.Ready && !voce.ritaglia
                    source: voce.sorgente
                    sourceSize.width: 136
                    sourceSize.height: 136
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                }

                ClippingRectangle {
                    anchors.fill: parent
                    anchors.margins: 4
                    visible: voce.ritaglia && icona.status === Image.Ready
                    radius: 16
                    color: "transparent"

                    Image {
                        anchors.fill: parent
                        source: voce.ritaglia ? voce.sorgente : ""
                        sourceSize.width: 136
                        sourceSize.height: 136
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                }

                // Senza icona: l'iniziale
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 4
                    visible: voce.sorgente === "" || icona.status === Image.Error
                    radius: 16
                    color: Theme.accent

                    Text {
                        anchors.centerIn: parent
                        text: voce.modelData.name.charAt(0).toUpperCase()
                        font.family: Theme.fontFamily
                        font.pixelSize: 30
                        font.weight: Font.DemiBold
                        color: Theme.accentText
                    }
                }
            }

            Text {
                anchors { top: figura.bottom; topMargin: 6; left: parent.left; right: parent.right; leftMargin: 9; rightMargin: 9 }
                text: voce.modelData.name
                textFormat: Text.PlainText
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeRegular
                color: Theme.text
            }

            MouseArea {
                id: tocco

                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                // Solo se il mouse si muove davvero: scorrendo con le frecce non deve rubare la scelta
                property point ultimo: Qt.point(-1, -1)
                onPositionChanged: mouse => {
                    const p = tocco.mapToItem(root, mouse.x, mouse.y)
                    if (tocco.ultimo.x >= 0 && (p.x !== tocco.ultimo.x || p.y !== tocco.ultimo.y))
                        griglia.currentIndex = voce.index
                    tocco.ultimo = p
                }
                onExited: tocco.ultimo = Qt.point(-1, -1)
                onClicked: mouse => {
                    if (mouse.button === Qt.LeftButton) {
                        root.apri(voce.modelData)
                        return
                    }
                    const p = tocco.mapToItem(root, mouse.x, mouse.y)
                    menu.x = Math.min(p.x, root.width - menu.width - 12)
                    menu.y = Math.min(p.y, root.height - menu.height - 12)
                    root.scelta = voce.modelData
                }
            }
        }
    }

    // Quanto si e' sceso nell'elenco
    Rectangle {
        visible: griglia.visibleArea.heightRatio < 1
        x: root.width - 12
        y: griglia.y + griglia.visibleArea.yPosition * griglia.height
        width: 4
        height: griglia.visibleArea.heightRatio * griglia.height
        radius: 2
        color: Theme.veilLineOf(Theme.dockStyle)
    }

    // Un clic altrove chiude solo il menu
    MouseArea {
        anchors.fill: parent
        enabled: root.scelta !== null
        visible: enabled
        acceptedButtons: Qt.AllButtons
        onClicked: root.scelta = null
    }

    Rectangle {
        id: menu

        visible: root.scelta !== null
        width: 210
        height: voci.height + 12
        radius: 14
        color: Theme.surface
        border.color: Theme.border
        border.width: 1

        Column {
            id: voci

            x: 6
            y: 6
            width: parent.width - 12

            Repeater {
                model: !root.scelta ? [] : [
                    { icona: "󰐃", testo: DockService.isPinned(root.scelta.id) ? "Togli dal dock" : "Tieni nel dock",
                      fai: app => DockService.togglePin(app.id) },
                    { icona: AppService.nascosta(root.scelta) ? "󰈈" : "󰈉",
                      testo: AppService.nascosta(root.scelta) ? "Mostra di nuovo" : "Nascondi",
                      fai: app => AppService.cambia(app) }
                ]

                Rectangle {
                    id: riga

                    required property var modelData

                    width: voci.width
                    height: 34
                    radius: 9
                    color: sulla.containsMouse ? Theme.surfaceHover : "transparent"

                    Text {
                        id: segno

                        anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                        text: riga.modelData.icona
                        font.family: Theme.fontMono
                        font.pixelSize: 16
                        color: Theme.accent
                    }

                    Text {
                        anchors { left: segno.right; leftMargin: 10; verticalCenter: parent.verticalCenter }
                        text: riga.modelData.testo
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeRegular
                        color: Theme.text
                    }

                    MouseArea {
                        id: sulla

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const app = root.scelta, fai = riga.modelData.fai
                            root.scelta = null
                            fai(app)
                        }
                    }
                }
            }
        }
    }
}
