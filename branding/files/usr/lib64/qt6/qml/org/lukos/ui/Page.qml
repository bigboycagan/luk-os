import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

// A scrolling column with the page's name on top.
Flickable {
    id: root

    property alias title: title.text
    // With a text, a button above the name answers with back().
    property string backText
    default property alias content: column.data

    signal back

    contentHeight: column.implicitHeight + 64
    clip: true

    Controls.ScrollBar.vertical: Controls.ScrollBar {}

    ColumnLayout {
        id: column

        x: 32
        y: 28
        width: root.width - 64
        spacing: 16

        QuietButton {
            Layout.leftMargin: -10
            icon: "go-previous-symbolic"
            text: root.backText
            visible: root.backText.length > 0
            onClicked: root.back()
        }

        Label {
            id: title

            Layout.fillWidth: true
            Layout.bottomMargin: 4
            font.letterSpacing: -0.012 * Tokens.titleSize
            font.pixelSize: Tokens.titleSize
            font.weight: Font.DemiBold
            Accessible.role: Accessible.Heading
            Accessible.name: text
        }
    }
}
