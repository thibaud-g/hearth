import QtQuick

// A gold-trimmed panel with an optional title plate on its top edge.
Item {
    id: frame
    property string title: ""
    property int padding: 18
    default property alias content: inner.data

    // Dark outer edge, then the gold trim, then the panel itself.
    Rectangle {
        anchors.fill: parent
        radius: 4
        color: wow.edge
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: 3
        color: "transparent"
        border.color: wow.goldTrim
        border.width: 1
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: 4
        radius: 2
        border.color: wow.goldDark
        border.width: 1
        gradient: Gradient {
            GradientStop { position: 0; color: wow.panelTop }
            GradientStop { position: 1; color: wow.panelBottom }
        }
    }

    // Studs on each corner of the trim.
    Repeater {
        model: [[0, 0], [1, 0], [0, 1], [1, 1]]
        delegate: Rectangle {
            required property var modelData
            width: 9
            height: 9
            rotation: 45
            x: modelData[0] ? frame.width - width - 1 : 1
            y: modelData[1] ? frame.height - height - 1 : 1
            border.color: wow.goldDark
            border.width: 1
            gradient: Gradient {
                GradientStop { position: 0; color: "#ffe58a" }
                GradientStop { position: 1; color: wow.goldTrim }
            }
        }
    }

    // The title plate sits across the top trim.
    Rectangle {
        visible: frame.title !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        y: -height / 2 + 2
        height: 26
        width: titleText.implicitWidth + 44
        radius: 3
        border.color: wow.goldTrim
        border.width: 1
        gradient: Gradient {
            GradientStop { position: 0; color: "#3a2a17" }
            GradientStop { position: 1; color: "#1a120a" }
        }
        Text {
            id: titleText
            anchors.centerIn: parent
            text: frame.title
            color: wow.gold
            font.family: wow.display
            font.pixelSize: 13
            font.bold: true
            font.letterSpacing: 2
            font.capitalization: Font.AllUppercase
            style: Text.Outline
            styleColor: "#000000"
        }
    }

    Item {
        id: inner
        anchors.fill: parent
        anchors.margins: frame.padding
        anchors.topMargin: frame.title !== "" ? frame.padding + 10 : frame.padding
    }
}
