import QtQuick
import Quickshell
import Quickshell.Wayland

import "../components"
import "../services"
import "../theme"

// La finestra con tutte le app, aperta dal pulsante del dock (DockService.applicazioniSu = nome dello schermo).
// Esc o un clic fuori la chiudono. La sfocatura e' in ~/.config/hypr/custom/windowrules.lua.
PanelWindow {
    id: root
    CornerGuard {}

    readonly property bool aperta: DockService.applicazioniSu !== "" && DockService.applicazioniSu === (root.screen?.name ?? "")
    property real mostra: root.aperta ? 1 : 0

    Behavior on mostra { NumberAnimation { duration: Theme.durationMedium; easing.type: Easing.OutCubic } }

    // Cerca anche le app installate dall'ultima volta
    onApertaChanged: if (root.aperta) LauncherService.refresh()

    visible: root.aperta || root.mostra > 0
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "impasto-applicazioni"
    WlrLayershell.keyboardFocus: root.aperta ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    // Mentre svanisce i clic passano gia' a cio' che sta sotto
    mask: Region { item: root.aperta ? fondo : null }

    Rectangle {
        id: fondo

        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.28 * root.mostra)

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: DockService.applicazioniSu = ""
        }
    }

    Loader {
        anchors.centerIn: parent
        height: Math.min(750, root.height * 0.8)
        active: root.visible
        focus: true
        opacity: root.mostra
        scale: 0.95 + 0.05 * root.mostra

        sourceComponent: GrigliaApplicazioni {
            focus: true
            spazio: root.width - 60
            onChiudi: DockService.applicazioniSu = ""
        }
    }
}
