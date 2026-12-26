import QtQuick
import org.lukos.ui

FocusScope {
    id: root

    property var application

    signal chosen

    activeFocusOnTab: true
    implicitHeight: Math.round(76 * Tokens.scale)
    scale: area.pressed ? Tokens.pressScale : 1

    Accessible.role: Accessible.Button
    Accessible.name: application.name
    Accessible.description: application.summary
    Accessible.onPressAction: chosen()
    Keys.onReturnPressed: chosen()
    Keys.onSpacePressed: chosen()

    Rectangle {
        anchors.fill: parent
        radius: Tokens.cardRadius
        color: Tokens.surface
    }

    PressArea {
        id: area

        anchors.fill: parent
        keyboardFocus: root.activeFocus
        radius: Tokens.cardRadius
        onClicked: root.chosen()
    }

    AppIcon {
        id: icon

        anchors.left: parent.left
        anchors.leftMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        size: 48
        source: root.application.icon
    }

    Column {
        anchors.left: icon.right
        anchors.leftMargin: 14
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Label {
            width: parent.width
            font.weight: Font.DemiBold
            text: root.application.name
        }

        Label {
            width: parent.width
            color: Tokens.textSecondary
            font.pixelSize: Tokens.captionSize
            maximumLineCount: 2
            text: root.application.summary
            wrapMode: Text.WordWrap
        }
    }
}
