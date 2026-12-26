import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import org.lukos.ui

// A scrolling column with the page's name on top.
Flickable {
    id: root

    property alias title: title.text
    default property alias content: column.data

    contentHeight: column.implicitHeight + 64
    clip: true

    Controls.ScrollBar.vertical: Controls.ScrollBar {}

    ColumnLayout {
        id: column

        x: 32
        y: 28
        width: root.width - 64
        spacing: 16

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
