import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// Walks a new user through creating a Battle.net API client, and tells
// returning users where to find the keys again.
Popup {
    id: guide
    modal: true
    focus: true
    anchors.centerIn: Overlay.overlay
    width: Math.min(560, parent.width - 40)
    height: Math.min(implicitHeight, parent.height - 40)
    padding: 26
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    readonly property string clientsUrl: "https://develop.battle.net/access/clients"

    Overlay.modal: Rectangle { color: "#a0000000" }
    background: WowFrame { title: qsTr("Battle.net API keys") }

    contentItem: Flickable {
        implicitHeight: column.implicitHeight
        contentHeight: column.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar {}

        ColumnLayout {
            id: column
            width: parent.width
            spacing: 14

            Text {
                Layout.fillWidth: true
                Layout.topMargin: 6
                wrapMode: Text.Wrap
                color: wow.text
                font.pixelSize: 14
                text: qsTr("Hearth reads your character from Blizzard's official API. Blizzard asks every app for a free pair of keys, a client ID and a client secret. Creating them takes about two minutes.")
            }

            Repeater {
                model: [
                    { title: qsTr("Sign in"),
                      body: qsTr("Open develop.battle.net and log in with your Battle.net account, the same one you play with.") },
                    { title: qsTr("Create a client"),
                      body: qsTr("Click <b>API Access</b> at the top of the page, then <b>Create Client</b>.") },
                    { title: qsTr("Fill in the form"),
                      body: qsTr("<b>Client name</b>: anything, for example <i>Hearth</i>.<br><b>Redirect URLs</b>: Hearth doesn't use them; if the form requires one, enter <i>http://localhost</i>.<br><b>Service URL</b>: leave empty.<br><b>Intended use</b>: for example <i>Personal desktop app to view my WoW character</i>.<br>Then click <b>Save</b>.") },
                    { title: qsTr("Copy the keys into Hearth"),
                      body: qsTr("Your client's page shows its <b>Client ID</b> and <b>Client Secret</b>. Paste each one into the matching field in Hearth, then click Start.") }
                ]
                delegate: RowLayout {
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    spacing: 14

                    // A gold numbered seal for each step.
                    Rectangle {
                        Layout.alignment: Qt.AlignTop
                        implicitWidth: 30
                        implicitHeight: 30
                        radius: 15
                        border.color: wow.goldTrim
                        border.width: 1
                        gradient: Gradient {
                            GradientStop { position: 0; color: "#3a2a17" }
                            GradientStop { position: 1; color: "#1a120a" }
                        }
                        Text {
                            anchors.centerIn: parent
                            text: index + 1
                            color: wow.gold
                            font.family: wow.display
                            font.pixelSize: 15
                            font.bold: true
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3
                        Text {
                            text: modelData.title
                            color: wow.gold
                            font.pixelSize: 15
                            font.bold: true
                        }
                        Text {
                            Layout.fillWidth: true
                            wrapMode: Text.Wrap
                            textFormat: Text.StyledText
                            color: wow.text
                            font.pixelSize: 13
                            lineHeight: 1.15
                            text: modelData.body
                        }
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: wow.goldDark }

            Text {
                text: qsTr("Already have keys?")
                color: wow.gold
                font.pixelSize: 15
                font.bold: true
            }
            Text {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                textFormat: Text.StyledText
                color: wow.text
                font.pixelSize: 13
                lineHeight: 1.15
                text: qsTr("Go to develop.battle.net, open <b>API Access</b> and click your client to see its ID and secret again. If the secret is no longer shown, generate a new one there and paste it into Hearth; the old one stops working.")
            }

            Text {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                color: wow.textDim
                font.pixelSize: 12
                font.italic: true
                text: qsTr("The keys are free and only let Hearth read public game data. They stay on this computer, in a file only you can read. Keep the secret to yourself, like a password.")
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 4
                spacing: 10
                Item { Layout.fillWidth: true }
                WowButton {
                    text: qsTr("Open develop.battle.net")
                    onClicked: Qt.openUrlExternally(guide.clientsUrl)
                }
                WowButton {
                    text: qsTr("Got it")
                    onClicked: guide.close()
                }
            }
        }
    }
}
