import QtQuick
import org.kde.kirigami as Kirigami

FocusScope {
    id: root

    property alias text: label.text
    property alias icon: icon.source

    signal clicked

    activeFocusOnTab: true
    implicitWidth: row.implicitWidth + 20
    implicitHeight: Math.round(32 * Tokens.scale)
    scale: area.pressed ? Tokens.pressScale : 1

    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.onPressAction: clicked()

    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    Keys.onSpacePressed: clicked()

    PressArea {
        id: area

        anchors.fill: parent
        keyboardFocus: root.activeFocus
        onClicked: root.clicked()
    }

    Row {
        id: row

        anchors.centerIn: parent
        spacing: 8

        Kirigami.Icon {
            id: icon

            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16
            color: Tokens.text
            isMask: true
            visible: valid
        }

        Label {
            id: label

            anchors.verticalCenter: parent.verticalCenter
            font.weight: Font.Medium
        }
    }
}
