import QtQuick

// Un testo che, quando contiene una sola icona, diventa a due toni: contorno pieno e interno velato
// (caratteri fatti da icone/crea.py). Le icone chiare e neutre prendono il lilla della tavolozza;
// quelle che hanno gia' un colore lo tengono. `tinta` e' il `color` di prima.
Text {
    id: root

    property color tinta: "black"
    readonly property bool icona: /^(?:[\ue000-\uf8ff]|[\udb80-\udbff][\udc00-\udfff])$/.test(root.text)

    color: root.icona ? Theme.tintaIcona(root.tinta) : root.tinta

    Text {
        anchors.fill: parent
        visible: root.icona
        text: visible ? root.text : ""
        textFormat: Text.PlainText
        horizontalAlignment: root.horizontalAlignment
        verticalAlignment: root.verticalAlignment
        font.family: "JetBrainsMono Fondo"
        font.pixelSize: root.font.pixelSize
        color: Qt.alpha(root.color, root.color.a * 0.4)
    }
}
