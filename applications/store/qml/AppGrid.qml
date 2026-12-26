pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

GridLayout {
    id: root

    property alias applications: repeater.model

    signal chosen(string id)

    Layout.fillWidth: true
    columnSpacing: 12
    columns: Math.max(1, Math.floor(width / 300))
    rowSpacing: 12
    uniformCellWidths: true

    Repeater {
        id: repeater

        delegate: AppCard {
            required property var modelData

            Layout.fillWidth: true
            application: modelData
            onChosen: root.chosen(modelData.id)
        }
    }
}
