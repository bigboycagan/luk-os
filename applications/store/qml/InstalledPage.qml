pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.lukos.ui

Page {
    id: root

    required property Store store
    readonly property var updates: store.installed.filter(application => application.update)

    signal chosen(string id)

    RowLayout {
        Layout.fillWidth: true
        visible: root.updates.length > 0

        Note {
            text: i18np("%1 update", "%1 updates", root.updates.length)
        }

        QuietButton {
            text: i18n("Update all")
            onClicked: root.updates.forEach(application => root.store.update(application.id))
        }
    }

    Note {
        text: i18n("Nothing from the Store is installed yet.")
        visible: root.store.installed.length === 0
    }

    Repeater {
        model: root.store.installed

        delegate: Item {
            id: entry

            required property var modelData

            Layout.fillWidth: true
            implicitHeight: card.implicitHeight

            AppCard {
                id: card

                width: parent.width
                application: entry.modelData
                onChosen: root.chosen(entry.modelData.id)
            }

            AppActions {
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                application: entry.modelData.id
                installed: true
                removable: false
                store: root.store
                updatable: entry.modelData.update
            }
        }
    }
}
