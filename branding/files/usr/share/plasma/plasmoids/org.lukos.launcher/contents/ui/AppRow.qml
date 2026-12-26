import QtQuick
import org.kde.kirigami as Kirigami
import org.lukos.ui

// An application or search result as a row in a list.
Item {
    id: root

    required property int index
    required property var model
    readonly property ListView view: ListView.view

    signal openMenu

    width: ListView.view ? ListView.view.width : implicitWidth
    height: Math.round(48 * Tokens.scale)

    Accessible.role: Accessible.ListItem
    Accessible.name: name.text
    Accessible.description: description.text

    PressArea {
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        anchors.fill: parent
        selected: root.ListView.isCurrentItem && root.view.highlighted
        onPositionChanged: root.view.currentIndex = root.index
        onClicked: event => {
            root.view.currentIndex = root.index;
            if (event.button === Qt.RightButton) {
                root.view.openMenu(root);
            } else {
                root.view.start(root.index);
            }
        }
    }

    Kirigami.Icon {
        id: icon

        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        width: 32
        height: 32
        animated: false
        source: root.model.decoration
    }

    Column {
        anchors.left: icon.right
        anchors.leftMargin: 12
        anchors.right: parent.right
        anchors.rightMargin: 20
        anchors.verticalCenter: parent.verticalCenter

        Label {
            id: name

            width: parent.width
            font.weight: Font.Medium
            text: root.model.display ?? ""
        }

        Label {
            id: description

            width: parent.width
            color: Tokens.textSecondary
            font.pixelSize: Tokens.captionSize
            text: root.model.description ?? ""
            visible: text.length > 0 && text !== name.text
        }
    }
}
