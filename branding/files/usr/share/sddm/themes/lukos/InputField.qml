import QtQuick

FocusScope {
    id: root

    property alias text: input.text
    property alias echoMode: input.echoMode
    property alias placeholder: hint.text

    signal accepted

    implicitWidth: 320
    implicitHeight: 44

    Rectangle {
        anchors.fill: parent
        radius: @radius.control@
        color: "@color.surface@"
        border.width: input.activeFocus ? 2 : 1
        border.color: input.activeFocus ? "@color.accent@" : "@color.border@"
    }

    TextInput {
        id: input

        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        verticalAlignment: TextInput.AlignVCenter
        activeFocusOnTab: true
        clip: true
        color: "@color.text@"
        focus: true
        font.family: "@type.family@"
        font.pixelSize: 15
        passwordCharacter: "•"
        selectByMouse: true
        selectionColor: "@color.accent@"
        selectedTextColor: "@color.onAccent@"

        Accessible.name: hint.text

        onAccepted: root.accepted()
    }

    Text {
        id: hint

        anchors.fill: input
        verticalAlignment: Text.AlignVCenter
        color: "@color.textSecondary@"
        font: input.font
        visible: input.text.length === 0
    }
}
