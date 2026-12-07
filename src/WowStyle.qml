import QtQuick

// The palette and type of a fantasy MMO interface: gold trim on dark wood
// and leather, serif headings, the game's purple experience bar and blue
// skill bars. One instance lives in Main.qml as `wow`.
QtObject {
    readonly property color gold: "#ffd100"
    readonly property color goldTrim: "#c9a24a"
    readonly property color goldDark: "#6b5228"
    readonly property color edge: "#050403"
    readonly property color panelTop: "#1d1610"
    readonly property color panelBottom: "#0d0a07"
    readonly property color backgroundTop: "#17120d"
    readonly property color backgroundBottom: "#060507"
    readonly property color text: "#e9dfc6"
    readonly property color textDim: "#9d8f72"
    readonly property color experience: "#8f3fd6"
    readonly property color experienceTop: "#b36cf0"
    readonly property color skill: "#2c58c8"
    readonly property color skillTop: "#5a85ea"
    readonly property color tooltipBackground: "#fa060a1c"
    readonly property color tooltipBorder: "#b8b8c0"
    readonly property color buttonTop: "#8e1b14"
    readonly property color buttonBottom: "#4a0a07"
    readonly property color danger: "#ff6a5a"

    readonly property string serif: "Noto Serif"
    readonly property string display: "Noto Serif Display"
}
