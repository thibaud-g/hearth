import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// Asks which character to follow, and the Battle.net API keys to fetch it
// with. On first start it can't be dismissed; afterwards it is the
// "Change character" window.
Popup {
    id: dialog
    objectName: "setupDialog"
    modal: true
    focus: true
    anchors.centerIn: Overlay.overlay
    width: Math.min(480, parent.width - 40)
    padding: 24
    closePolicy: firstRun ? Popup.NoAutoClose : Popup.CloseOnEscape
    Material.roundedScale: theme.radius

    property bool firstRun: false
    readonly property var regionNames: ({ "eu": qsTr("Europe"), "us": qsTr("Americas"), "kr": qsTr("Korea"), "tw": qsTr("Taiwan") })
    readonly property var rulesetNames: ({ "Normal": qsTr("Normal"), "PvP": qsTr("PvP"), "Roleplay": qsTr("Roleplay"), "Roleplay PvP": qsTr("Roleplay PvP") })

    // Start from the saved settings each time the window opens.
    onAboutToShow: {
        nameField.text = backend.name
        surnameField.text = backend.surname
        regionBox.currentIndex = Math.max(0, backend.regions.indexOf(backend.region))
        rulesetBox.currentIndex = Math.max(0, backend.rulesets.indexOf(backend.ruleset))
        idField.text = backend.clientId
        secretField.text = ""
        keysSection.expanded = !backend.hasSecret || backend.clientId === ""
        nameField.forceActiveFocus()
    }
    onClosed: backend.cancelCheck()

    Connections {
        target: backend
        function onSettingsApplied() { dialog.close() }
    }

    function save() {
        if (backend.checking) return
        backend.applySettings(nameField.text, surnameField.text,
                              backend.regions[regionBox.currentIndex], backend.rulesets[rulesetBox.currentIndex],
                              idField.text, secretField.text)
    }

    Overlay.modal: Rectangle { color: "#d0000000" }

    background: Rectangle {
        color: "#1c1c20"
        radius: theme.radius
        border.color: "#2a2a30"
    }

    contentItem: ColumnLayout {
        spacing: 12

        Label {
            text: dialog.firstRun ? qsTr("Welcome to Hearth") : qsTr("Change character")
            font.pixelSize: 20
            font.bold: true
        }
        Label {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            opacity: 0.7
            visible: dialog.firstRun
            text: qsTr("Which WoW: Forever character should Hearth follow?")
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            TextField {
                id: nameField
                objectName: "nameField"
                Layout.fillWidth: true
                placeholderText: qsTr("Name")
                onAccepted: dialog.save()
            }
            TextField {
                id: surnameField
                objectName: "surnameField"
                Layout.fillWidth: true
                placeholderText: qsTr("Surname")
                onAccepted: dialog.save()
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Label { text: qsTr("Ruleset"); opacity: 0.6; font.pixelSize: 12 }
                ComboBox {
                    id: rulesetBox
                    objectName: "rulesetBox"
                    Layout.fillWidth: true
                    model: backend.rulesets.map(r => dialog.rulesetNames[r] || r)
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Label { text: qsTr("Region"); opacity: 0.6; font.pixelSize: 12 }
                ComboBox {
                    id: regionBox
                    Layout.fillWidth: true
                    model: backend.regions.map(r => dialog.regionNames[r] || r)
                }
            }
        }

        // The API keys: open when missing, folded away once they work.
        ColumnLayout {
            id: keysSection
            property bool expanded: true
            Layout.fillWidth: true
            Layout.topMargin: 6
            spacing: 8

            Button {
                flat: true
                padding: 0
                leftPadding: 0
                visible: backend.hasSecret
                text: (keysSection.expanded ? "▾ " : "▸ ") + qsTr("Battle.net API keys")
                onClicked: keysSection.expanded = !keysSection.expanded
            }
            Label {
                visible: !backend.hasSecret
                text: qsTr("Battle.net API keys")
                font.bold: true
            }
            Label {
                Layout.fillWidth: true
                visible: keysSection.expanded
                wrapMode: Text.Wrap
                opacity: 0.7
                textFormat: Text.StyledText
                linkColor: theme.accent
                text: qsTr("Create a free client at <a href=\"https://develop.battle.net/access/clients\">develop.battle.net</a> and paste its ID and secret here. They stay on this computer.")
                onLinkActivated: link => Qt.openUrlExternally(link)
                HoverHandler { cursorShape: parent.hoveredLink ? Qt.PointingHandCursor : Qt.ArrowCursor }
            }
            TextField {
                id: idField
                Layout.fillWidth: true
                visible: keysSection.expanded
                placeholderText: qsTr("Client ID")
                onAccepted: dialog.save()
            }
            TextField {
                id: secretField
                Layout.fillWidth: true
                visible: keysSection.expanded
                echoMode: TextInput.Password
                placeholderText: backend.hasSecret ? qsTr("Client secret (leave empty to keep the saved one)") : qsTr("Client secret")
                onAccepted: dialog.save()
            }
        }

        Label {
            Layout.fillWidth: true
            visible: backend.setupError !== ""
            wrapMode: Text.Wrap
            color: "#ffb4ab"
            text: backend.setupError
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 8
            spacing: 8
            BusyIndicator {
                running: backend.checking
                visible: running
                implicitWidth: 32
                implicitHeight: 32
            }
            Label {
                visible: backend.checking
                opacity: 0.7
                text: qsTr("Looking up the character…")
            }
            Item { Layout.fillWidth: true }
            Button {
                visible: !dialog.firstRun
                flat: true
                text: qsTr("Cancel")
                onClicked: dialog.close()
            }
            Button {
                objectName: "saveButton"
                highlighted: true
                Material.foreground: theme.accentForeground
                // A flat fill of our own; Material's raised button draws a shadow that
                // does not render everywhere.
                background: Rectangle {
                    implicitWidth: 88
                    implicitHeight: 40
                    radius: Math.min(4, theme.radius)
                    color: theme.accent
                    opacity: parent.enabled ? (parent.down ? 0.8 : 1) : 0.3
                }
                enabled: !backend.checking && nameField.text.trim() !== "" && surnameField.text.trim() !== ""
                text: dialog.firstRun ? qsTr("Start") : qsTr("Save")
                onClicked: dialog.save()
            }
        }
    }
}
