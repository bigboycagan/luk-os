import QtQuick
import org.kde.kirigami as Kirigami
import org.lukos.ui

FocusScope {
    id: root

    property alias icon: icon.source
    property alias selected: area.selected
    property alias text: label.text

    signal chosen

    activeFocusOnTab: true
    implicitHeight: Math.round(36 * Tokens.scale)

    Accessible.role: Accessible.PageTab
    Accessible.name: text
    Accessible.selected: selected
    Accessible.onPressAction: chosen()
    Keys.onReturnPressed: chosen()
    Keys.onSpacePressed: chosen()
    Keys.onDownPressed: nextItemInFocusChain(true).forceActiveFocus(Qt.TabFocusReason)
    Keys.onUpPressed: nextItemInFocusChain(false).forceActiveFocus(Qt.BacktabFocusReason)

    PressArea {
        id: area

        anchors.fill: parent
        keyboardFocus: root.activeFocus && (root.focusReason === Qt.TabFocusReason || root.focusReason === Qt.BacktabFocusReason)
        onClicked: root.chosen()
    }

    Kirigami.Icon {
        id: icon

        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        width: 18
        height: 18
        color: root.selected ? Tokens.accent : Tokens.textSecondary
        isMask: true
    }

    Label {
        id: label

        anchors.left: icon.right
        anchors.right: parent.right
        anchors.margins: 10
        anchors.verticalCenter: parent.verticalCenter
        color: root.selected ? Tokens.text : Tokens.textSecondary
        font.weight: root.selected ? Font.DemiBold : Font.Medium
    }
}
