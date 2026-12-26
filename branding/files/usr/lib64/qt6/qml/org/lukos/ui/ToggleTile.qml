import QtQuick
import org.kde.kirigami as Kirigami

// Turns something on or off, with an optional button for its details.
FocusScope {
    id: root

    property string title
    property string status
    property bool on: false
    property bool hasDetails: false
    property alias icon: icon.source

    signal toggled
    signal detailsRequested

    implicitHeight: Math.round(60 * Tokens.scale)
    opacity: enabled ? 1 : 0.5

    Item {
        id: main

        anchors.fill: parent
        activeFocusOnTab: true
        focus: true

        Accessible.role: Accessible.CheckBox
        Accessible.name: root.title
        Accessible.description: root.status
        Accessible.checkable: true
        Accessible.checked: root.on
        Accessible.onToggleAction: root.toggled()
        Accessible.onPressAction: root.toggled()

        Keys.onSpacePressed: root.toggled()
        Keys.onReturnPressed: root.toggled()

        Rectangle {
            anchors.fill: parent
            radius: Tokens.cardRadius
            color: Tokens.hover
        }

        PressArea {
            anchors.fill: parent
            keyboardFocus: main.activeFocus
            radius: Tokens.cardRadius
            onClicked: root.toggled()
        }
    }

    Rectangle {
        id: badge

        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 32
        height: 32
        radius: 16
        color: root.on ? Tokens.accent : Tokens.selected

        Kirigami.Icon {
            id: icon

            anchors.centerIn: parent
            width: 16
            height: 16
            animated: false
            color: root.on ? Tokens.textOnAccent : Tokens.text
            isMask: true
        }
    }

    Column {
        anchors.left: badge.right
        anchors.leftMargin: 10
        anchors.right: details.visible ? details.left : parent.right
        anchors.rightMargin: details.visible ? 0 : 10
        anchors.verticalCenter: parent.verticalCenter

        Label {
            width: parent.width
            font.weight: Font.DemiBold
            text: root.title
        }

        Label {
            width: parent.width
            color: Tokens.textSecondary
            font.pixelSize: Tokens.captionSize
            text: root.status
            visible: text.length > 0
        }
    }

    Item {
        id: details

        anchors.right: parent.right
        width: 36
        height: parent.height
        activeFocusOnTab: true
        visible: root.hasDetails

        Accessible.role: Accessible.Button
        Accessible.name: root.title
        Accessible.onPressAction: root.detailsRequested()

        Keys.onSpacePressed: root.detailsRequested()
        Keys.onReturnPressed: root.detailsRequested()

        PressArea {
            anchors.fill: parent
            keyboardFocus: details.activeFocus
            radius: Tokens.cardRadius
            onClicked: root.detailsRequested()
        }

        Kirigami.Icon {
            anchors.centerIn: parent
            width: 16
            height: 16
            color: Tokens.textSecondary
            isMask: true
            source: "go-next-symbolic"
        }
    }
}
