import QtQuick
import org.kde.kirigami as Kirigami

FocusScope {
    id: root

    property alias text: input.text
    property alias placeholder: hint.text

    signal accepted

    implicitHeight: Math.round(44 * Tokens.scale)

    Rectangle {
        anchors.fill: parent
        radius: Tokens.radius
        color: Tokens.hover
        border.width: 1
        border.color: input.activeFocus ? Tokens.accent : Tokens.border
    }

    Kirigami.Icon {
        id: glass

        anchors.left: parent.left
        anchors.leftMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        width: 16
        height: 16
        color: Tokens.textSecondary
        isMask: true
        source: "search-symbolic"
    }

    TextInput {
        id: input

        anchors.left: glass.right
        anchors.leftMargin: 10
        anchors.right: parent.right
        anchors.rightMargin: 14
        height: parent.height
        clip: true
        color: Tokens.text
        focus: true
        font.family: "@type.family@"
        font.pixelSize: Tokens.bodySize + 1
        selectByMouse: true
        selectedTextColor: Tokens.textOnAccent
        selectionColor: Tokens.accent
        verticalAlignment: TextInput.AlignVCenter

        Accessible.name: hint.text
        Accessible.searchEdit: true

        onAccepted: root.accepted()
    }

    Label {
        id: hint

        anchors.fill: input
        color: Tokens.textSecondary
        font.pixelSize: input.font.pixelSize
        visible: input.text.length === 0 && input.preeditText.length === 0
    }
}
