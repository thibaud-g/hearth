import QtQuick

// An item tooltip in the game's style: dark blue glass, grey border, the
// name in its quality color, then Blizzard's lines in their own colors.
Rectangle {
    id: tip
    property var item: null
    visible: item !== null
    width: Math.min(330, Math.max(240, column.implicitWidth + 24))
    height: column.implicitHeight + 20
    radius: 4
    color: wow.tooltipBackground
    border.color: wow.tooltipBorder
    border.width: 1

    function coins(copper) {
        const g = Math.floor(copper / 10000), s = Math.floor(copper / 100) % 100, c = copper % 100
        const parts = []
        if (g) parts.push("<font color='#ffd700'>" + g + "g</font>")
        if (s) parts.push("<font color='#c7c7cf'>" + s + "s</font>")
        if (c || !parts.length) parts.push("<font color='#c87533'>" + c + "c</font>")
        return parts.join(" ")
    }

    Column {
        id: column
        x: 12
        y: 10
        width: tip.width - 24
        spacing: 2

        Text {
            width: parent.width
            text: tip.item ? tip.item.name : ""
            color: tip.item ? tip.item.color : "white"
            font.family: wow.serif
            font.pixelSize: 15
            font.bold: true
            wrapMode: Text.Wrap
        }

        Repeater {
            model: tip.item ? tip.item.tooltip : []
            delegate: Item {
                required property var modelData
                width: column.width
                height: Math.max(leftText.implicitHeight, rightText.implicitHeight)
                Text {
                    id: leftText
                    width: parent.width - (rightText.text ? rightText.implicitWidth + 12 : 0)
                    text: modelData.left
                    color: modelData.color
                    wrapMode: Text.Wrap
                    font.family: wow.serif
                    font.pixelSize: 12
                }
                Text {
                    id: rightText
                    anchors.right: parent.right
                    text: modelData.right || ""
                    color: modelData.color
                    font.family: wow.serif
                    font.pixelSize: 12
                }
            }
        }

        Text {
            visible: tip.item && tip.item.sellPrice > 0
            textFormat: Text.StyledText
            text: tip.item ? qsTr("Sell Price: %1").arg(tip.coins(tip.item.sellPrice)) : ""
            color: "#ffffff"
            font.family: wow.serif
            font.pixelSize: 12
        }
    }
}
