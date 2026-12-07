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
    Material.roundedScale: Material.ExtraSmallScale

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
        showSecret.checked = false
        keysSection.expanded = !backend.hasSecret || backend.clientId === ""
        nameField.forceActiveFocus()
    }
    onClosed: backend.cancelCheck()

    ApiKeysGuide {
        id: keysGuide
        objectName: "keysGuide"
        parent: Overlay.overlay
    }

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

    background: WowFrame {}

    contentItem: ColumnLayout {
        spacing: 12

        Text {
            text: dialog.firstRun ? qsTr("Welcome to Hearth") : qsTr("Change character")
            color: wow.gold
            font.family: wow.display
            font.pixelSize: 22
            font.bold: true
            style: Text.Outline
            styleColor: "#000000"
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

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                // Folds away once the keys work; open while they are missing.
                Text {
                    text: (backend.hasSecret ? (keysSection.expanded ? "▾ " : "▸ ") : "") + qsTr("Battle.net API keys")
                    color: wow.text
                    font.pixelSize: 14
                    font.bold: true
                    MouseArea {
                        anchors.fill: parent
                        enabled: backend.hasSecret
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: keysSection.expanded = !keysSection.expanded
                    }
                }
                Item { Layout.fillWidth: true }
                Text {
                    objectName: "keysHelp"
                    text: qsTr("How do I get them?")
                    color: helpHover.hovered ? "#ffe58a" : wow.gold
                    font.pixelSize: 13
                    font.underline: true
                    HoverHandler { id: helpHover; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: keysGuide.open() }
                }
            }
            Text {
                Layout.fillWidth: true
                visible: keysSection.expanded
                wrapMode: Text.Wrap
                color: wow.textDim
                font.pixelSize: 13
                text: backend.hasSecret
                      ? qsTr("Your saved keys are used. Paste new ones here only to replace them.")
                      : qsTr("Hearth needs a free client ID and secret from Blizzard to read your character. It takes about two minutes.")
            }
            TextField {
                id: idField
                Layout.fillWidth: true
                visible: keysSection.expanded
                placeholderText: qsTr("Client ID")
                onAccepted: dialog.save()
            }
            RowLayout {
                Layout.fillWidth: true
                visible: keysSection.expanded
                spacing: 8
                TextField {
                    id: secretField
                    Layout.fillWidth: true
                    echoMode: showSecret.checked ? TextInput.Normal : TextInput.Password
                    placeholderText: backend.hasSecret ? qsTr("Client secret (leave empty to keep the saved one)") : qsTr("Client secret")
                    onAccepted: dialog.save()
                }
                // Lets the user check a pasted secret before saving it.
                Button {
                    id: showSecret
                    checkable: true
                    flat: true
                    implicitWidth: 64
                    text: checked ? qsTr("Hide") : qsTr("Show")
                    contentItem: Text {
                        text: showSecret.text
                        color: showSecret.hovered ? wow.gold : wow.text
                        font.pixelSize: 13
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            visible: backend.setupError !== ""
            wrapMode: Text.Wrap
            color: wow.danger
            textFormat: Text.StyledText
            linkColor: wow.gold
            text: backend.setupError.indexOf("client ID and secret") >= 0
                  ? backend.setupError + " " + qsTr("<a href=\"guide\">How to find your keys</a>")
                  : backend.setupError
            onLinkActivated: keysGuide.open()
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
                id: cancelButton
                visible: !dialog.firstRun
                flat: true
                text: qsTr("Cancel")
                onClicked: dialog.close()
                contentItem: Text {
                    text: cancelButton.text
                    color: cancelButton.hovered ? wow.gold : wow.text
                    font.family: wow.serif
                    font.pixelSize: 14
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
            WowButton {
                objectName: "saveButton"
                enabled: !backend.checking && nameField.text.trim() !== "" && surnameField.text.trim() !== ""
                text: dialog.firstRun ? qsTr("Start") : qsTr("Save")
                onClicked: dialog.save()
            }
        }
    }
}
