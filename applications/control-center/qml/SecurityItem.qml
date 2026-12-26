import QtQuick
import QtQuick.Layouts
import org.lukos.ui

Card {
    id: root

    property alias name: name.text
    property alias text: note.text
    property int state: Security.Unknown

    RowLayout {
        Layout.fillWidth: true

        Label {
            id: name

            Layout.fillWidth: true
            font.weight: Font.DemiBold
        }

        Label {
            color: root.state === Security.On ? Tokens.success : root.state === Security.Off ? Tokens.warning : Tokens.textSecondary
            font.weight: Font.DemiBold
            text: root.state === Security.On ? i18n("On") : root.state === Security.Off ? i18n("Off") : i18n("Unknown")
        }
    }

    Note {
        id: note
    }
}
