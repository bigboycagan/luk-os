pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import org.lukos.ui

// Long lists only create the cards that are in view.
GridView {
    id: root

    property var applications: []
    property string emptyText
    property string title
    readonly property int columns: Math.max(1, Math.floor((width - 52) / 300))

    signal chosen(string id)

    leftMargin: 32
    rightMargin: 20
    bottomMargin: 20
    cellWidth: Math.floor((width - leftMargin - rightMargin) / columns)
    cellHeight: Math.round(76 * Tokens.scale) + 12
    clip: true
    model: applications

    Controls.ScrollBar.vertical: Controls.ScrollBar {}

    header: Item {
        width: root.width - 64
        height: heading.implicitHeight + 28 + 20

        Label {
            id: heading

            y: 28
            width: parent.width
            font.letterSpacing: -0.012 * Tokens.titleSize
            font.pixelSize: Tokens.titleSize
            font.weight: Font.DemiBold
            text: root.title
            Accessible.role: Accessible.Heading
            Accessible.name: text
        }
    }

    delegate: Item {
        id: cell

        required property var modelData

        width: root.cellWidth
        height: root.cellHeight

        AppCard {
            width: parent.width - 12
            height: parent.height - 12
            application: cell.modelData
            onChosen: root.chosen(cell.modelData.id)
        }
    }

    Note {
        anchors.centerIn: parent
        text: root.emptyText
        visible: root.count === 0
    }
}
