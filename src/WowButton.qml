import QtQuick
import QtQuick.Controls

// The red, gold-lettered button of the game's dialogs.
Button {
    id: button
    implicitHeight: 36
    // Material reserves room for a shadow around its buttons; this one has none.
    topInset: 0
    bottomInset: 0
    leftInset: 0
    rightInset: 0
    topPadding: 0
    bottomPadding: 0
    leftPadding: 22
    rightPadding: 22
    hoverEnabled: true

    contentItem: Text {
        text: button.text
        color: button.enabled ? wow.gold : "#7a7060"
        font.family: wow.serif
        font.pixelSize: 14
        font.bold: true
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        style: Text.Outline
        styleColor: "#000000"
    }

    background: Rectangle {
        implicitWidth: 96
        radius: 3
        border.color: button.enabled ? wow.goldTrim : "#4a4030"
        border.width: 1
        gradient: Gradient {
            GradientStop {
                position: 0
                color: !button.enabled ? "#3a3530" : button.down ? wow.buttonBottom
                     : button.hovered ? Qt.lighter(wow.buttonTop, 1.25) : wow.buttonTop
            }
            GradientStop {
                position: 1
                color: !button.enabled ? "#201d1a" : button.down ? wow.buttonTop : wow.buttonBottom
            }
        }
    }
}
