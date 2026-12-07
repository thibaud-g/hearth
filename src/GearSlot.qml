import QtQuick

// One equipment slot of the character sheet: the item's icon in a
// quality-colored border, and its name beside it, toward the character.
Item {
    id: slot
    property var item: null          // an entry of backend.character.equipment, or null
    property string slotName: ""     // shown when the slot is empty
    property bool nameOnLeft: false
    property bool showName: true
    readonly property bool empty: !item
    readonly property alias icon: iconBox

    implicitWidth: showName ? 230 : 48
    implicitHeight: 48

    Rectangle {
        id: iconBox
        width: 48
        height: 48
        x: slot.nameOnLeft ? slot.width - width : 0
        radius: 3
        color: "#000000"
        border.color: slot.empty ? wow.goldDark : slot.item.color
        border.width: slot.empty ? 1 : 2

        Image {
            anchors.fill: parent
            anchors.margins: 3
            source: slot.empty ? "" : (slot.item.icon || "")
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
        // A faint gloss across the top, like a beveled icon button.
        Rectangle {
            anchors.fill: parent
            anchors.margins: 3
            gradient: Gradient {
                GradientStop { position: 0; color: "#30ffffff" }
                GradientStop { position: 0.4; color: "#00ffffff" }
            }
        }
        // Hover glow.
        Rectangle {
            anchors.fill: parent
            radius: 3
            color: "transparent"
            border.color: wow.gold
            border.width: 2
            visible: hover.hovered && !slot.empty
        }
        HoverHandler {
            id: hover
            onHoveredChanged: {
                if (hovered && !slot.empty)
                    win.showTooltip(slot.item, iconBox)
                else
                    win.hideTooltip(slot.item)
            }
        }
    }

    Column {
        visible: slot.showName
        anchors.verticalCenter: parent.verticalCenter
        x: slot.nameOnLeft ? 0 : iconBox.width + 10
        width: slot.width - iconBox.width - 10
        spacing: 1

        Text {
            width: parent.width
            horizontalAlignment: slot.nameOnLeft ? Text.AlignRight : Text.AlignLeft
            text: slot.empty ? slot.slotName : slot.item.name
            color: slot.empty ? wow.textDim : slot.item.color
            opacity: slot.empty ? 0.6 : 1
            elide: Text.ElideRight
            font.family: wow.serif
            font.pixelSize: 13
            style: Text.Outline
            styleColor: "#000000"
        }
        Text {
            width: parent.width
            visible: !slot.empty
            horizontalAlignment: slot.nameOnLeft ? Text.AlignRight : Text.AlignLeft
            text: slot.empty ? "" : slot.slotName
            color: wow.textDim
            elide: Text.ElideRight
            font.family: wow.serif
            font.pixelSize: 11
        }
    }
}
