import QtQuick
import QtQuick.Layouts
import org.lukos.ui

// A named line of text, with an explanation or a problem below it.
ColumnLayout {
    id: root

    property alias label: label.text
    property alias text: input.text
    property alias hint: hint.text
    property string problem
    property bool secret: false
    property bool shown: false

    signal edited(string text)

    Layout.fillWidth: true
    spacing: 6

    Label {
        id: label

        font.weight: Font.Medium
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: Math.round(40 * Tokens.scale)
        radius: Tokens.radius
        color: Tokens.hover
        border.width: input.activeFocus ? 2 : 1
        border.color: input.activeFocus ? Tokens.accent : Tokens.border

        TextInput {
            id: input

            anchors.left: parent.left
            anchors.leftMargin: 12
            anchors.right: reveal.visible ? reveal.left : parent.right
            anchors.rightMargin: 12
            height: parent.height
            activeFocusOnTab: true
            clip: true
            color: Tokens.text
            echoMode: root.secret && !root.shown ? TextInput.Password : TextInput.Normal
            font.family: label.font.family
            font.pixelSize: Tokens.bodySize + 1
            selectByMouse: true
            selectedTextColor: Tokens.textOnAccent
            selectionColor: Tokens.accent
            verticalAlignment: TextInput.AlignVCenter

            Accessible.name: label.text
            Accessible.passwordEdit: root.secret

            onTextEdited: root.edited(text)
        }

        QuietButton {
            id: reveal

            anchors.right: parent.right
            anchors.rightMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            text: root.shown ? i18n("Hide") : i18n("Show")
            visible: root.secret
            onClicked: root.shown = !root.shown
        }
    }

    Label {
        id: hint

        Layout.fillWidth: true
        color: Tokens.textSecondary
        elide: Text.ElideNone
        font.pixelSize: Tokens.captionSize
        visible: text.length > 0 && root.problem.length === 0
        wrapMode: Text.Wrap
    }

    Label {
        Layout.fillWidth: true
        color: Tokens.error
        elide: Text.ElideNone
        font.pixelSize: Tokens.captionSize
        text: root.problem
        visible: text.length > 0
        wrapMode: Text.Wrap
        Accessible.role: Accessible.AlertMessage
        Accessible.name: text
    }
}
