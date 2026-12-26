import QtQuick
import QtQuick.Layouts
import org.lukos.ui

RowLayout {
    property alias name: name.text
    property alias value: value.text
    property alias valueColor: value.color

    Layout.fillWidth: true
    spacing: 16
    visible: value.text.length > 0

    Label {
        id: name

        Layout.alignment: Qt.AlignTop
        Layout.preferredWidth: Math.round(150 * Tokens.scale)
        color: Tokens.textSecondary
        wrapMode: Text.WordWrap
    }

    Label {
        id: value

        Layout.fillWidth: true
        elide: Text.ElideNone
        wrapMode: Text.Wrap
    }
}
