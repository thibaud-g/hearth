import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

ApplicationWindow {
    id: win
    width: 1000
    height: 700
    minimumWidth: 720
    minimumHeight: 520
    visible: true
    title: "Hearth"
    color: "#0e0e10"

    Material.theme: Material.Dark
    Material.accent: theme.accent
    Material.roundedScale: theme.radius

    property bool helpVisible: false
    readonly property var c: backend.character
    readonly property bool hasCharacter: c.name !== undefined && c.name !== ""
    readonly property int smallRadius: Math.min(4, theme.radius)

    Shortcut { sequence: "?"; context: Qt.ApplicationShortcut; onActivated: win.helpVisible = !win.helpVisible }
    Shortcut { sequence: "Esc"; context: Qt.ApplicationShortcut; enabled: win.helpVisible; onActivated: win.helpVisible = false }
    Shortcut { sequence: "Q"; context: Qt.ApplicationShortcut; onActivated: Qt.quit() }
    Shortcut { sequences: ["Space", "R"]; context: Qt.ApplicationShortcut; onActivated: backend.refresh() }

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

    Item {
        anchors.fill: parent
        LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft
        LayoutMirroring.childrenInherit: true

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 16

            // Status line: when the data is from, and anything that went wrong.
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Label {
                    text: "Hearth"
                    font.pixelSize: 20
                    font.bold: true
                    color: theme.accent
                }
                Item { Layout.fillWidth: true }
                Label {
                    opacity: 0.6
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
                    text: qsTr("Refresh")
                    enabled: !backend.loading
                    flat: true
                    onClicked: backend.refresh()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                visible: backend.error !== ""
                color: "#3a1d1d"
                radius: win.smallRadius
                implicitHeight: errorText.implicitHeight + 20
                Label {
                    id: errorText
                    anchors.fill: parent
                    anchors.margins: 10
                    wrapMode: Text.Wrap
                    text: backend.error
                    color: "#ffb4ab"
                }
            }

            Label {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: !win.hasCharacter && backend.error === ""
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                opacity: 0.6
                text: qsTr("Loading your character…")
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: win.hasCharacter
                spacing: 16

                // Character card: who, how far along, and the professions.
                Rectangle {
                    Layout.preferredWidth: 340
                    Layout.fillHeight: true
                    color: "#16161a"
                    radius: theme.radius
                    clip: true

                    Image {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        height: parent.height * 0.75
                        fillMode: Image.PreserveAspectFit
                        source: c.portrait || ""
                        opacity: 0.16
                        asynchronous: true
                    }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 20
                        spacing: 14

                        RowLayout {
                            spacing: 14
                            Rectangle {
                                implicitWidth: 72
                                implicitHeight: 72
                                radius: win.smallRadius
                                color: "#222"
                                border.color: theme.accent
                                border.width: 2
                                Image {
                                    anchors.fill: parent
                                    anchors.margins: 2
                                    source: c.avatar || ""
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                }
                            }
                            ColumnLayout {
                                spacing: 2
                                Label {
                                    text: (c.name || "") + " " + (c.surname || "")
                                    font.pixelSize: 22
                                    font.bold: true
                                }
                                Label {
                                    text: qsTr("%1 %2").arg(c.race || "").arg(c.className || "")
                                    color: c.classColor || Material.foreground
                                }
                                Label {
                                    text: c.faction || ""
                                    opacity: 0.6
                                }
                            }
                        }

                        // Level and progress to the next one.
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            RowLayout {
                                Layout.fillWidth: true
                                Label {
                                    text: qsTr("Level %1").arg(c.level || 0)
                                    font.pixelSize: 18
                                    font.bold: true
                                }
                                Item { Layout.fillWidth: true }
                                Label {
                                    visible: c.experienceToLevel > 0
                                    opacity: 0.7
                                    text: {
                                        translator.language
                                        return qsTr("%1%").arg(Math.floor(100 * c.experience / c.experienceToLevel))
                                    }
                                }
                            }
                            ProgressBar {
                                Layout.fillWidth: true
                                visible: c.experienceToLevel > 0
                                from: 0
                                to: c.experienceToLevel || 1
                                value: c.experience || 0
                            }
                            Label {
                                opacity: 0.6
                                text: {
                                    translator.language
                                    if (!(c.experienceToLevel > 0)) return qsTr("Max level")
                                    return qsTr("%1 / %2 XP · %3 to level %4")
                                        .arg(win.formatNumber(c.experience))
                                        .arg(win.formatNumber(c.experienceToLevel))
                                        .arg(win.formatNumber(c.experienceToLevel - c.experience))
                                        .arg(c.level + 1)
                                }
                            }
                        }

                        Label {
                            Layout.topMargin: 8
                            text: qsTr("Professions")
                            font.bold: true
                            font.pixelSize: 15
                        }

                        Repeater {
                            model: c.professions || []
                            delegate: ColumnLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 4
                                RowLayout {
                                    Layout.fillWidth: true
                                    Label { text: modelData.name }
                                    Item { Layout.fillWidth: true }
                                    Label {
                                        text: qsTr("%1 / %2").arg(modelData.skill).arg(modelData.max)
                                        color: modelData.skill >= modelData.max ? theme.accent : Material.foreground
                                        opacity: modelData.skill >= modelData.max ? 1 : 0.7
                                    }
                                }
                                ProgressBar {
                                    Layout.fillWidth: true
                                    from: 0
                                    to: modelData.max || 1
                                    value: modelData.skill
                                }
                            }
                        }

                        Label {
                            visible: (c.professions || []).length === 0
                            opacity: 0.6
                            text: qsTr("No professions learned")
                        }

                        Item { Layout.fillHeight: true }
                    }
                }

                // Gear, one row per slot, names in their quality color.
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: "#16161a"
                    radius: theme.radius
                    clip: true

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 20
                        spacing: 10

                        Label {
                            text: qsTr("Equipment")
                            font.bold: true
                            font.pixelSize: 15
                        }

                        GridView {
                            id: gear
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            model: c.equipment || []
                            cellWidth: width >= 560 ? width / 2 : width
                            cellHeight: 56
                            boundsBehavior: Flickable.StopAtBounds
                            ScrollBar.vertical: ScrollBar {}

                            delegate: Item {
                                required property var modelData
                                width: gear.cellWidth
                                height: gear.cellHeight

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.rightMargin: 10
                                    spacing: 10

                                    Rectangle {
                                        implicitWidth: 40
                                        implicitHeight: 40
                                        radius: win.smallRadius
                                        color: "#222"
                                        border.color: modelData.color
                                        border.width: 1
                                        Image {
                                            anchors.fill: parent
                                            anchors.margins: 1
                                            source: modelData.icon || ""
                                            fillMode: Image.PreserveAspectCrop
                                            asynchronous: true
                                        }
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 1
                                        Label {
                                            Layout.fillWidth: true
                                            text: modelData.name
                                            color: modelData.color
                                            elide: Text.ElideRight
                                        }
                                        Label {
                                            Layout.fillWidth: true
                                            opacity: 0.55
                                            font.pixelSize: 12
                                            elide: Text.ElideRight
                                            text: {
                                                const parts = [modelData.slot]
                                                if (modelData.kind) parts.push(modelData.kind)
                                                if (modelData.armor > 0) parts.push(qsTr("%1 armor").arg(modelData.armor))
                                                return parts.join(" · ")
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // Every shortcut, on "?".
        Rectangle {
            anchors.fill: parent
            visible: win.helpVisible
            color: "#cc000000"
            MouseArea { anchors.fill: parent; onClicked: win.helpVisible = false }

            Rectangle {
                anchors.centerIn: parent
                width: 320
                height: helpColumn.implicitHeight + 40
                color: "#1c1c20"
                radius: theme.radius
                ColumnLayout {
                    id: helpColumn
                    anchors.fill: parent
                    anchors.margins: 20
                    spacing: 10
                    Label { text: qsTr("Keyboard shortcuts"); font.bold: true; font.pixelSize: 16 }
                    Repeater {
                        model: [
                            ["Space / R", qsTr("Refresh from Battle.net")],
                            ["?", qsTr("Show or hide this help")],
                            ["Q", qsTr("Quit")],
                        ]
                        delegate: RowLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            Label { text: modelData[0]; color: theme.accent; Layout.preferredWidth: 90 }
                            Label { text: modelData[1]; Layout.fillWidth: true }
                        }
                    }
                }
            }
        }
    }
}
