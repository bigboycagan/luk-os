import QtQuick

// Surface and pointer handling shared by everything that can be pressed. The
// highlight answers the press itself; the action follows on release, so moving
// away cancels it.
MouseArea {
    id: root

    property bool selected: false
    property bool keyboardFocus: false
    property alias radius: surface.radius

    hoverEnabled: true

    Rectangle {
        id: surface

        anchors.fill: parent
        radius: Tokens.radius
        color: root.pressed || root.selected ? Tokens.selected : root.containsMouse ? Tokens.hover : "transparent"
        border.width: root.keyboardFocus ? 2 : 0
        border.color: Tokens.accent
    }
}
