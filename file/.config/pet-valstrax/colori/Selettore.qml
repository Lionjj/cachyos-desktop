import QtQuick
import QtQuick.Layouts
import Quickshell

import "../theme"

// Un colore da scegliere: pastiglia, barra delle tinte da trascinare, barra dell'intensita' e codice #rrggbb.
RowLayout {
    id: root

    property string nome: ""
    property string valore: "#ffffff"
    signal scelto(string colore)
    signal lasciato()

    readonly property color ora: root.valore
    // La tinta resta anche quando il colore diventa grigio
    property real tinta: 0
    onOraChanged: if (root.ora.hsvHue >= 0 && !barre.preso) root.tinta = root.ora.hsvHue
    Component.onCompleted: root.tinta = Math.max(0, root.ora.hsvHue)

    function manda(h: real, s: real): void {
        root.tinta = h
        root.scelto(Qt.hsva(h, s, Math.max(0.85, root.ora.hsvValue), 1).toString())
    }

    spacing: 10

    Rectangle {
        implicitWidth: 22; implicitHeight: 22; radius: 11
        color: root.ora
        border.color: Theme.hairline
        border.width: 1
    }

    Text {
        Layout.preferredWidth: 84
        text: root.nome
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.text
    }

    RowLayout {
        id: barre

        readonly property bool preso: tinte.preso || intensita.preso

        Layout.fillWidth: true
        spacing: 14

        Barra {
            id: tinte

            Layout.fillWidth: true
            Layout.preferredWidth: 260
            posto: root.tinta
            onMosso: v => root.manda(Math.min(0.999, v), Math.max(0.35, root.ora.hsvSaturation))
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.000; color: "#ff4d4d" }
                GradientStop { position: 0.167; color: "#ffff4d" }
                GradientStop { position: 0.333; color: "#4dff4d" }
                GradientStop { position: 0.500; color: "#4dffff" }
                GradientStop { position: 0.667; color: "#4d4dff" }
                GradientStop { position: 0.833; color: "#ff4dff" }
                GradientStop { position: 1.000; color: "#ff4d4d" }
            }
        }

        Barra {
            id: intensita

            Layout.fillWidth: true
            Layout.preferredWidth: 110
            posto: root.ora.hsvSaturation
            onMosso: v => root.manda(root.tinta, v)
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "#f2f2f2" }
                GradientStop { position: 1; color: Qt.hsva(root.tinta, 1, 0.95, 1) }
            }
        }
    }

    Rectangle {
        implicitWidth: 86; implicitHeight: 24; radius: 8
        color: Theme.surfaceIn(QsWindow.window)
        border.color: codice.activeFocus ? Theme.accent : Theme.borderIn(QsWindow.window)
        border.width: 1

        TextInput {
            id: codice

            anchors.centerIn: parent
            text: root.valore
            maximumLength: 7
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            color: /^#?[0-9a-f]{6}$/i.test(codice.text) ? Theme.text : Theme.red
            selectionColor: Theme.accent
            selectedTextColor: Theme.accentText
            selectByMouse: true

            function fatto(): void {
                const c = codice.text.startsWith("#") ? codice.text : `#${codice.text}`
                if (/^#[0-9a-f]{6}$/i.test(c))
                    root.scelto(c)
                codice.text = Qt.binding(() => root.valore)
                root.lasciato()
            }
            Keys.onReturnPressed: codice.fatto()
            Keys.onEnterPressed: codice.fatto()
            Keys.onEscapePressed: { codice.text = Qt.binding(() => root.valore); root.lasciato() }
        }
    }

    component Barra: Rectangle {
        id: barra

        property real posto: 0
        readonly property bool preso: dito.pressed
        signal mosso(real v)

        implicitHeight: 12
        radius: 6

        Rectangle {
            x: Math.max(0, Math.min(1, barra.posto)) * (barra.width - width)
            anchors.verticalCenter: parent.verticalCenter
            width: 18; height: 18; radius: 9
            color: root.ora
            border.color: "#ffffff"
            border.width: 2
        }

        MouseArea {
            id: dito

            anchors.fill: parent
            anchors.margins: -6
            cursorShape: Qt.PointingHandCursor
            preventStealing: true
            function porta(x: real): void { barra.mosso(Math.max(0, Math.min(1, (x - 6 - 9) / (barra.width - 18)))) }
            onPressed: e => dito.porta(e.x)
            onPositionChanged: e => { if (dito.pressed) dito.porta(e.x) }
        }
    }
}
