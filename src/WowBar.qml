import QtQuick

// A framed status bar with segment ticks and centered text, like the game's
// experience and skill bars.
Item {
    id: bar
    property real value: 0
    property real to: 1
    property color fill: wow.experience
    property color fillTop: wow.experienceTop
    property int ticks: 0
    property string text: ""
    property int fontSize: 12
    implicitHeight: 20

    Rectangle {
        anchors.fill: parent
        color: "#000000"
        border.color: wow.goldDark
        border.width: 1
        radius: 2
    }

    Item {
        anchors.fill: parent
        anchors.margins: 2
        clip: true

        Rectangle {
            height: parent.height
            width: parent.width * Math.max(0, Math.min(1, bar.to > 0 ? bar.value / bar.to : 0))
            gradient: Gradient {
                GradientStop { position: 0; color: bar.fillTop }
                GradientStop { position: 0.45; color: bar.fill }
                GradientStop { position: 1; color: Qt.darker(bar.fill, 1.6) }
            }
            Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
        }

        Repeater {
            model: Math.max(0, bar.ticks - 1)
            delegate: Rectangle {
                required property int index
                x: Math.round(parent.width * (index + 1) / bar.ticks)
                width: 1
                height: parent.height
                color: "#80000000"
            }
        }
    }

    Text {
        anchors.centerIn: parent
        text: bar.text
        color: "#ffffff"
        font.family: wow.serif
        font.pixelSize: bar.fontSize
        style: Text.Outline
        styleColor: "#000000"
    }
}
