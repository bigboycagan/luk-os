import QtQuick
import org.kde.kirigami as Kirigami
import org.lukos.ui

// A favourite in the grid.
Item {
    id: root

    required property int index
    required property var model
    readonly property GridView view: GridView.view

    width: GridView.view.cellWidth
    height: GridView.view.cellHeight

    Accessible.role: Accessible.Button
    Accessible.name: name.text

    PressArea {
        id: area

        acceptedButtons: Qt.LeftButton | Qt.RightButton
        anchors.fill: parent
        selected: root.GridView.isCurrentItem && root.view.activeFocus
        onClicked: event => {
            if (event.button === Qt.RightButton) {
                root.view.openMenu(root);
            } else {
                root.view.start(root.index);
            }
        }
    }

    Column {
        anchors.centerIn: parent
        scale: area.pressed ? Tokens.pressScale : 1
        spacing: 8

        Kirigami.Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 48
            height: 48
            animated: false
            source: root.model.decoration
        }

        Label {
            id: name

            width: root.width - 12
            font.pixelSize: Tokens.captionSize
            font.weight: Font.Medium
            horizontalAlignment: Text.AlignHCenter
            text: root.model.display ?? ""
        }
    }
}
