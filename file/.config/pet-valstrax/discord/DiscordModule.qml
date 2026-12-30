import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets

import "../../theme"
import "../../services"
import "../../components"

// La chiamata di Discord: canale, chi c'e', chi parla, e i tre comandi.
// Aggiunto da ~/.config/pet-valstrax.
Item {
    id: root

    implicitWidth: card.implicitWidth
    implicitHeight: card.implicitHeight

    ModuleCard {
        id: card

        anchors.fill: parent
        title: DiscordService.canale
        subtitle: DiscordService.server !== "" ? DiscordService.server : "Discord"
        figure: `${DiscordService.persone.length}`
        figureColor: Theme.textMuted

        mark: Text {
            anchors.centerIn: parent
            text: "󰙯"
            font.family: Theme.fontMono
            font.pixelSize: 30
            color: Theme.accent
        }

        Repeater {
            model: DiscordService.persone.slice(0, 6)

            RowLayout {
                id: riga

                required property var modelData
                required property int index
                readonly property int altri: riga.index === 5 ? DiscordService.persone.length - 6 : 0

                Layout.fillWidth: true
                Layout.preferredHeight: Theme.cardRow
                spacing: 10

                Rectangle {
                    Layout.preferredWidth: 22
                    Layout.preferredHeight: 22
                    radius: 11
                    color: "#4a3c63"
                    border.width: 2
                    border.color: riga.modelData.parla ? Theme.indicatorGood : "#4a3c63"

                    Text {
                        anchors.centerIn: parent
                        text: riga.modelData.nome.charAt(0).toUpperCase()
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: Font.DemiBold
                        color: Theme.text
                    }

                    // Sopra l'iniziale, dentro l'anello di chi parla
                    ClippingRectangle {
                        anchors.fill: parent
                        anchors.margins: 2
                        radius: width / 2
                        color: "transparent"
                        visible: foto.status === Image.Ready

                        Image {
                            id: foto

                            anchors.fill: parent
                            source: riga.modelData.foto
                            asynchronous: true
                            sourceSize.width: 44
                            sourceSize.height: 44
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: riga.modelData.nome + (riga.modelData.io ? " (tu)" : "")
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeRegular
                    font.weight: riga.modelData.parla ? Font.DemiBold : Font.Normal
                    color: riga.modelData.parla ? Theme.text : Theme.textMuted
                }

                Text {
                    visible: riga.altri > 0
                    text: `+${riga.altri}`
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.textMuted
                }

                Text {
                    visible: riga.modelData.muto || riga.modelData.sordo
                    text: riga.modelData.sordo ? "󰟎" : "󰍭"
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSizeMedium
                    color: Theme.indicatorBad
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 28
            spacing: 9

            PillButton {
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                icon: DiscordService.muto ? "󰍭" : "󰍬"
                text: DiscordService.muto ? "Riattiva" : "Muto"
                active: DiscordService.muto
                onClicked: DiscordService.comando("muto")
            }

            PillButton {
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                icon: DiscordService.sordo ? "󰟎" : "󰋋"
                text: DiscordService.sordo ? "Riattiva" : "Audio"
                active: DiscordService.sordo
                onClicked: DiscordService.comando("sordo")
            }

            PillButton {
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                icon: "󰏵"
                text: "Esci"
                onClicked: DiscordService.comando("esci")
            }
        }
    }
}
