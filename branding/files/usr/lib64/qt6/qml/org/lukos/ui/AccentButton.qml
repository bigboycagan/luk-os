import QtQuick

// The one main action of a page.
FocusScope {
    id: root

    property alias text: label.text

    signal clicked

    activeFocusOnTab: true
    implicitWidth: label.implicitWidth + 32
    implicitHeight: Math.round(32 * Tokens.scale)
    scale: area.pressed ? Tokens.pressScale : 1

    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.onPressAction: clicked()
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    Keys.onSpacePressed: clicked()

    Rectangle {
        anchors.fill: parent
        radius: Tokens.radius
        color: area.pressed ? Qt.darker(Tokens.accent, 1.12) : area.containsMouse ? Qt.lighter(Tokens.accent, 1.06) : Tokens.accent
        border.width: root.activeFocus ? 2 : 0
        border.color: Tokens.text
    }

    Label {
        id: label

        anchors.centerIn: parent
        color: Tokens.textOnAccent
        font.weight: Font.DemiBold
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
