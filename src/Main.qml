import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

ApplicationWindow {
    id: win
    width: 1140
    height: 800
    minimumWidth: 1000
    minimumHeight: 700
    visible: true
    title: "Hearth"
    color: wow.backgroundBottom
    font.family: wow.serif

    // The game's gold replaces the desktop accent: the look is the point here.
    Material.theme: Material.Dark
    Material.accent: wow.gold
    Material.roundedScale: Material.ExtraSmallScale

    WowStyle { id: wow }

    property bool helpVisible: false
    readonly property var c: backend.character
    readonly property bool hasCharacter: c.name !== undefined && c.name !== ""

    // Single-key shortcuts are off while the setup window is open, so typing
    // a name with a Q or an R in it does not quit or refresh.
    readonly property bool keysFree: !setup.visible
    Shortcut { sequence: "?"; context: Qt.ApplicationShortcut; enabled: win.keysFree; onActivated: win.helpVisible = !win.helpVisible }
    Shortcut { sequence: "Esc"; context: Qt.ApplicationShortcut; enabled: win.helpVisible; onActivated: win.helpVisible = false }
    Shortcut { sequence: "Q"; context: Qt.ApplicationShortcut; enabled: win.keysFree; onActivated: Qt.quit() }
    Shortcut { sequences: ["Space", "R"]; context: Qt.ApplicationShortcut; enabled: win.keysFree; onActivated: backend.refresh() }
    Shortcut { sequences: ["C", "Ctrl+,"]; context: Qt.ApplicationShortcut; enabled: win.keysFree && backend.configured; onActivated: win.changeCharacter() }

    function changeCharacter() {
        win.helpVisible = false
        setup.firstRun = false
        setup.open()
    }

    SetupDialog { id: setup }

    Component.onCompleted: {
        if (!backend.configured) {
            setup.firstRun = true
            setup.open()
        }
    }

    function formatNumber(n) { return Number(n).toLocaleString(Qt.locale(), 'f', 0) }

    function ago(date) {
        translator.language // re-render on a language switch
        if (!date || isNaN(date.getTime())) return ""
        const minutes = Math.floor((Date.now() - date.getTime()) / 60000)
        if (minutes < 1) return qsTr("just now")
        if (minutes < 60) return qsTr("%n min ago", "", minutes)
        if (minutes < 60 * 24) return qsTr("%n h ago", "", Math.floor(minutes / 60))
        return qsTr("%n days ago", "", Math.floor(minutes / 1440))
    }

    // Ticks so "5 min ago" stays true while the window sits open.
    property int clock: 0
    Timer { interval: 30000; running: true; repeat: true; onTriggered: win.clock++ }

    function itemIn(slotType) {
        const gear = c.equipment || []
        for (let i = 0; i < gear.length; i++)
            if (gear[i].slotType === slotType) return gear[i]
        return null
    }

    readonly property var slotNames: ({
        "HEAD": qsTr("Head"), "NECK": qsTr("Neck"), "SHOULDER": qsTr("Shoulders"), "BACK": qsTr("Back"),
        "CHEST": qsTr("Chest"), "SHIRT": qsTr("Shirt"), "TABARD": qsTr("Tabard"), "WRIST": qsTr("Wrist"),
        "HANDS": qsTr("Hands"), "WAIST": qsTr("Waist"), "LEGS": qsTr("Legs"), "FEET": qsTr("Feet"),
        "FINGER_1": qsTr("Ring"), "FINGER_2": qsTr("Ring"), "TRINKET_1": qsTr("Trinket"), "TRINKET_2": qsTr("Trinket"),
        "MAIN_HAND": qsTr("Main Hand"), "OFF_HAND": qsTr("Off Hand"), "RANGED": qsTr("Ranged")
    })

    // The tooltip follows whichever slot the pointer is over.
    // Its position is a binding on its own size, which is only known once the
    // lines are laid out: to the right of the slot, or the left if there is no
    // room, and kept inside the window.
    function showTooltip(item, anchor) {
        tooltip.anchorItem = anchor
        tooltip.item = item
    }
    function hideTooltip(item) {
        if (tooltip.item === item) {
            tooltip.item = null
            tooltip.anchorItem = null
        }
    }

    background: Rectangle {
        gradient: Gradient {
            GradientStop { position: 0; color: wow.backgroundTop }
            GradientStop { position: 1; color: wow.backgroundBottom }
        }
    }

    Item {
        id: content
        anchors.fill: parent
        LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft
        LayoutMirroring.childrenInherit: true

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 18

            // Title, sync status and the menu.
            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Text {
                    text: "Hearth"
                    color: wow.gold
                    font.family: wow.display
                    font.pixelSize: 26
                    font.bold: true
                    font.letterSpacing: 3
                    font.capitalization: Font.AllUppercase
                    style: Text.Outline
                    styleColor: "#000000"
                }
                Item { Layout.fillWidth: true }
                Text {
                    color: wow.textDim
                    font.pixelSize: 13
                    text: {
                        win.clock
                        if (backend.loading) return qsTr("Updating…")
                        const parts = []
                        if (win.hasCharacter && c.lastLogin) parts.push(qsTr("Last played %1").arg(win.ago(c.lastLogin)))
                        if (backend.updated && !isNaN(backend.updated.getTime())) parts.push(qsTr("synced %1").arg(win.ago(backend.updated)))
                        return parts.join(" · ")
                    }
                }
                BusyIndicator { running: backend.loading; visible: running; implicitWidth: 28; implicitHeight: 28 }
                Button {
                    id: menuButton
                    implicitWidth: 38
                    implicitHeight: 34
                    hoverEnabled: true
                    onClicked: mainMenu.open()
                    contentItem: Text {
                        text: "☰"
                        color: wow.gold
                        font.pixelSize: 18
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                    background: Rectangle {
                        radius: 3
                        color: menuButton.hovered ? "#2a2015" : "#140f0a"
                        border.color: wow.goldTrim
                    }

                    Menu {
                        id: mainMenu
                        objectName: "mainMenu"
                        y: menuButton.height + 4
                        x: menuButton.width - width
                        background: Rectangle {
                            implicitWidth: 230
                            color: "#f0120d08"
                            border.color: wow.goldTrim
                            radius: 3
                        }
                        delegate: MenuItem {
                            id: menuItem
                            contentItem: Text {
                                text: menuItem.text
                                color: menuItem.enabled ? (menuItem.highlighted ? wow.gold : wow.text) : wow.textDim
                                font.family: wow.serif
                                font.pixelSize: 14
                                leftPadding: 6
                                verticalAlignment: Text.AlignVCenter
                            }
                            background: Rectangle {
                                color: menuItem.highlighted ? "#2c2114" : "transparent"
                            }
                        }
                        Action { text: qsTr("Change character…"); enabled: backend.configured; onTriggered: win.changeCharacter() }
                        Action { text: qsTr("Refresh"); enabled: backend.configured && !backend.loading; onTriggered: backend.refresh() }
                        MenuSeparator {
                            contentItem: Rectangle { implicitHeight: 1; color: wow.goldDark }
                        }
                        Action { text: qsTr("Keyboard shortcuts"); onTriggered: win.helpVisible = true }
                        Action { text: qsTr("Quit"); onTriggered: Qt.quit() }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                visible: backend.error !== "" && backend.configured
                color: "#2a0d0a"
                border.color: "#7a2a1e"
                radius: 3
                implicitHeight: errorText.implicitHeight + 20
                Text {
                    id: errorText
                    anchors.fill: parent
                    anchors.margins: 10
                    wrapMode: Text.Wrap
                    text: backend.error
                    color: wow.danger
                    font.pixelSize: 13
                }
            }

            Text {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: !win.hasCharacter && backend.error === "" && backend.configured
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: wow.textDim
                font.pixelSize: 16
                text: qsTr("Loading your character…")
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: win.hasCharacter
                spacing: 18

                // The character sheet: gear around the character.
                WowFrame {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    title: qsTr("Character")
                    padding: 22

                    // The character's render stands behind the slots.
                    Image {
                        id: render
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: weapons.top
                        anchors.top: nameplate.bottom
                        anchors.bottomMargin: 6
                        width: parent.width * 0.5
                        fillMode: Image.PreserveAspectFit
                        verticalAlignment: Image.AlignBottom
                        // Blizzard's render frames the character small in a 1600x1200
                        // canvas; this keeps the character and a margin for larger races.
                        sourceClipRect: Qt.rect(450, 250, 700, 800)
                        source: c.portrait || ""
                        asynchronous: true
                        opacity: 0.9
                    }
                    Column {
                        id: nameplate
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 2
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: (c.name || "") + " " + (c.surname || "")
                            color: wow.gold
                            font.family: wow.display
                            font.pixelSize: 26
                            font.bold: true
                            style: Text.Outline
                            styleColor: "#000000"
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            textFormat: Text.StyledText
                            text: qsTr("Level %1 %2 <font color='%3'>%4</font>")
                                .arg(c.level || 0).arg(c.race || "").arg(c.classColor || "#ffffff").arg(c.className || "")
                            color: wow.text
                            font.pixelSize: 15
                            style: Text.Outline
                            styleColor: "#000000"
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: [c.ruleset, c.faction].filter(x => !!x).join(" · ")
                            color: c.faction === "Horde" ? "#e0453a" : c.faction === "Alliance" ? "#4a8ef0" : wow.textDim
                            font.pixelSize: 13
                        }
                    }

                    Column {
                        id: leftSlots
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: -20
                        spacing: 8
                        Repeater {
                            model: ["HEAD", "NECK", "SHOULDER", "BACK", "CHEST", "SHIRT", "TABARD", "WRIST"]
                            delegate: GearSlot {
                                required property string modelData
                                width: 250
                                item: win.itemIn(modelData)
                                slotName: win.slotNames[modelData]
                            }
                        }
                    }

                    Column {
                        id: rightSlots
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: -20
                        spacing: 8
                        Repeater {
                            model: ["HANDS", "WAIST", "LEGS", "FEET", "FINGER_1", "FINGER_2", "TRINKET_1", "TRINKET_2"]
                            delegate: GearSlot {
                                required property string modelData
                                width: 250
                                nameOnLeft: true
                                item: win.itemIn(modelData)
                                slotName: win.slotNames[modelData]
                            }
                        }
                    }

                    Row {
                        id: weapons
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        spacing: 14
                        Repeater {
                            model: ["MAIN_HAND", "OFF_HAND", "RANGED"]
                            delegate: Column {
                                required property string modelData
                                spacing: 4
                                readonly property var gear: win.itemIn(modelData)
                                GearSlot {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    showName: false
                                    item: parent.gear
                                    slotName: win.slotNames[modelData]
                                }
                                Text {
                                    width: 110
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight
                                    text: parent.gear ? parent.gear.name : win.slotNames[modelData]
                                    color: parent.gear ? parent.gear.color : wow.textDim
                                    opacity: parent.gear ? 1 : 0.6
                                    font.pixelSize: 11
                                    style: Text.Outline
                                    styleColor: "#000000"
                                }
                            }
                        }
                    }
                }

                // Professions, as the game's skill list.
                WowFrame {
                    Layout.preferredWidth: 290
                    Layout.fillHeight: true
                    title: qsTr("Skills")

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 10

                        Repeater {
                            model: [
                                { label: qsTr("Professions"), primary: true },
                                { label: qsTr("Secondary Skills"), primary: false }
                            ]
                            delegate: ColumnLayout {
                                required property var modelData
                                readonly property var skills: (c.professions || []).filter(p => p.primary === modelData.primary)
                                Layout.fillWidth: true
                                spacing: 8
                                visible: skills.length > 0

                                Text {
                                    Layout.topMargin: 4
                                    text: modelData.label
                                    color: wow.gold
                                    font.pixelSize: 14
                                    font.bold: true
                                }
                                Rectangle { Layout.fillWidth: true; height: 1; color: wow.goldDark }

                                Repeater {
                                    model: skills
                                    delegate: ColumnLayout {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        spacing: 3
                                        Text {
                                            text: modelData.name
                                            color: wow.text
                                            font.pixelSize: 13
                                        }
                                        WowBar {
                                            Layout.fillWidth: true
                                            implicitHeight: 18
                                            fill: modelData.skill >= modelData.max ? "#3a9a2a" : wow.skill
                                            fillTop: modelData.skill >= modelData.max ? "#6ad04a" : wow.skillTop
                                            value: modelData.skill
                                            to: modelData.max
                                            fontSize: 11
                                            text: qsTr("%1 / %2").arg(modelData.skill).arg(modelData.max)
                                        }
                                    }
                                }
                            }
                        }

                        Text {
                            visible: (c.professions || []).length === 0
                            color: wow.textDim
                            text: qsTr("No professions learned")
                        }

                        Item { Layout.fillHeight: true }

                        Text {
                            Layout.fillWidth: true
                            wrapMode: Text.Wrap
                            color: wow.textDim
                            font.pixelSize: 11
                            font.italic: true
                            text: qsTr("Hover an item to inspect it.")
                        }
                    }
                }
            }

            // The experience bar runs across the bottom, as in game.
            WowBar {
                Layout.fillWidth: true
                visible: win.hasCharacter
                implicitHeight: 22
                ticks: 20
                value: c.experience || 0
                to: c.experienceToLevel > 0 ? c.experienceToLevel : 1
                text: {
                    translator.language
                    if (!(c.experienceToLevel > 0)) return qsTr("Level %1 · Max level").arg(c.level || 0)
                    return qsTr("Level %1 · XP %2 / %3 (%4%) · %5 to level %6")
                        .arg(c.level)
                        .arg(win.formatNumber(c.experience))
                        .arg(win.formatNumber(c.experienceToLevel))
                        .arg(Math.floor(100 * c.experience / c.experienceToLevel))
                        .arg(win.formatNumber(c.experienceToLevel - c.experience))
                        .arg(c.level + 1)
                }
            }
        }

        ItemTooltip {
            id: tooltip
            property Item anchorItem: null
            item: null
            z: 10
            x: {
                if (!anchorItem) return 0
                const right = anchorItem.mapToItem(content, anchorItem.width + 12, 0).x
                return right + width <= content.width - 8 ? right
                     : Math.max(8, anchorItem.mapToItem(content, -width - 12, 0).x)
            }
            y: {
                if (!anchorItem) return 0
                const top = anchorItem.mapToItem(content, 0, 0).y
                return Math.max(8, Math.min(top, content.height - height - 8))
            }
        }

        // Every shortcut, on "?".
        Rectangle {
            anchors.fill: parent
            visible: win.helpVisible
            color: "#cc000000"
            z: 20
            MouseArea { anchors.fill: parent; onClicked: win.helpVisible = false }

            WowFrame {
                anchors.centerIn: parent
                width: 360
                height: helpColumn.implicitHeight + 64
                title: qsTr("Keyboard shortcuts")
                ColumnLayout {
                    id: helpColumn
                    anchors.left: parent.left
                    anchors.right: parent.right
                    spacing: 10
                    Repeater {
                        model: [
                            ["Space / R", qsTr("Refresh from Battle.net")],
                            ["C", qsTr("Change character")],
                            ["?", qsTr("Show or hide this help")],
                            ["Q", qsTr("Quit")],
                        ]
                        delegate: RowLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            Text { text: modelData[0]; color: wow.gold; font.bold: true; Layout.preferredWidth: 100 }
                            Text { text: modelData[1]; color: wow.text; Layout.fillWidth: true }
                        }
                    }
                }
            }
        }
    }
}
