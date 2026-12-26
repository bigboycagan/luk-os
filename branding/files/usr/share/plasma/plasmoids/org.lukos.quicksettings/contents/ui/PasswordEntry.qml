import QtQuick
import QtQuick.Layouts
import org.lukos.ui

FocusScope {
    id: root

    signal submitted(string password)

    function submit() {
        // Wi-Fi passwords have at least eight characters.
        if (input.text.length >= 8) {
            submitted(input.text);
            input.text = "";
        }
    }

    implicitHeight: Math.round(40 * Tokens.scale)

    RowLayout {
        anchors.fill: parent
        spacing: 8

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Tokens.radius
            color: Tokens.hover
            border.width: 1
            border.color: input.activeFocus ? Tokens.accent : Tokens.border

            TextInput {
                id: input

                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                clip: true
                color: Tokens.text
                echoMode: TextInput.Password
                focus: true
                font.pixelSize: Tokens.bodySize
                selectByMouse: true
                selectedTextColor: Tokens.textOnAccent
                selectionColor: Tokens.accent
                verticalAlignment: TextInput.AlignVCenter

                Accessible.name: hint.text
                Accessible.passwordEdit: true

                onAccepted: root.submit()

                Label {
                    id: hint

                    anchors.fill: parent
                    color: Tokens.textSecondary
                    text: i18n("Password")
                    visible: input.text.length === 0
                }
            }
        }

        QuietButton {
            enabled: input.text.length >= 8
            opacity: enabled ? 1 : 0.5
            text: i18n("Connect")
            onClicked: root.submit()
        }
    }
}
