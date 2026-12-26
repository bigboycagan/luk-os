import QtQuick
import org.lukos.ui

// The buttons for one application, or its progress while something runs.
Row {
    id: root

    required property Store store
    required property string application
    property bool installed: false
    property bool updatable: false
    property bool removable: true
    // 0 to 1, -1 while waiting, undefined when nothing runs.
    readonly property var progress: store.work[application]
    readonly property bool busy: progress !== undefined

    signal removeRequested

    spacing: 8

    Label {
        anchors.verticalCenter: parent.verticalCenter
        color: Tokens.textSecondary
        font.features: { "tnum": 1 }
        text: root.progress < 0 ? i18n("Waiting…") : i18n("%1 %", Math.round((root.progress ?? 0) * 100))
        visible: root.busy
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 120
        height: 4
        radius: 2
        color: Tokens.selected
        visible: root.busy

        Rectangle {
            width: parent.width * Math.max(0, root.progress ?? 0)
            height: parent.height
            radius: parent.radius
            color: Tokens.accent
        }
    }

    QuietButton {
        text: i18n("Remove")
        visible: root.installed && root.removable && !root.busy
        onClicked: root.removeRequested()
    }

    QuietButton {
        text: i18n("Update")
        visible: root.installed && root.updatable && !root.busy
        onClicked: root.store.update(root.application)
    }

    AccentButton {
        text: root.installed ? i18n("Open") : i18n("Install")
        visible: !root.busy
        onClicked: root.installed ? root.store.open(root.application) : root.store.install(root.application)
    }
}
