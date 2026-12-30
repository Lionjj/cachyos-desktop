// Animaletto Valstrax: fotogrammi ricavati dal disegno dell'utente.
// Copia di ~/.config/pet-valstrax; dopo un aggiornamento di Impasto
// rilanciare ~/.config/pet-valstrax/applica.sh
import QtQuick
import QtQuick.Window

import "../../theme"

Item {
    id: root

    property var kind: null
    property color coat: Theme.petDot
    property real size: 40
    property string mood: "content"
    property bool egg: false
    property real blink: 1
    property bool lively: false

    readonly property int cellsX: 53
    readonly property int cellsY: 52
    readonly property real dpr: Math.max(1, Screen.devicePixelRatio)
    // Multiplo intero di pixel fisici quando c'e' spazio, cosi' resta nitido.
    readonly property real wanted: root.size * 1.2 * root.dpr / 47
    readonly property bool crisp: root.wanted >= 0.9
    readonly property real cell: (root.crisp ? Math.max(1, Math.round(root.wanted)) : root.wanted) / root.dpr

    // [fotogramma, millisecondi]
    readonly property var respiro: [[0, 700], [1, 600], [0, 700], [1, 600]]
    readonly property var gioco: [[4, 140], [5, 110], [6, 110], [7, 110], [5, 110], [6, 110], [7, 110], [4, 140]]
    readonly property var scenes: ({
        asleep: [[10, 1400], [11, 1400]],
        peckish: root.respiro.concat([[2, 160], [0, 300], [2, 160]]),
        lonely: root.respiro.concat([[2, 400], [3, 220], [0, 220], [3, 220]]),
        content: root.respiro.concat([[2, 130], [3, 180], [0, 180], [3, 180]], root.respiro, root.gioco),
        beaming: root.respiro.concat([[2, 130], [3, 150], [0, 150], [3, 150]], root.gioco,
                                     [[8, 120], [9, 160], [8, 120], [0, 200]])
    })
    readonly property var scene: root.scenes[root.mood] ?? root.scenes.content
    property int step: 0
    readonly property int frame: root.moving
        ? (root.scene[root.step % root.scene.length] ?? [0, 500])[0]
        : (root.mood === "asleep" ? 10 : 0)
    readonly property bool moving: root.lively && Theme.lively && root.visible && !root.egg

    onSceneChanged: root.step = 0

    Timer {
        running: root.moving
        repeat: true
        interval: (root.scene[root.step % root.scene.length] ?? [0, 500])[1]
        onTriggered: root.step = (root.step + 1) % root.scene.length
    }

    PetEgg {
        anchors.fill: parent
        visible: root.egg
        size: root.size
        coat: root.coat
    }

    Item {
        visible: !root.egg
        clip: true
        width: root.cellsX * root.cell
        height: root.cellsY * root.cell
        x: Math.round((root.width - width) / 2 * root.dpr) / root.dpr
        // I piedi stanno sul bordo basso del riquadro.
        y: Math.round((root.height * 1.04 - height) * root.dpr) / root.dpr

        Image {
            source: Qt.resolvedUrl("valstrax.png")
            x: -root.frame * root.cellsX * root.cell
            width: implicitWidth * root.cell
            height: implicitHeight * root.cell
            smooth: !root.crisp
            mipmap: !root.crisp
        }
    }
}
