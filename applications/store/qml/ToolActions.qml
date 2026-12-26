import QtQuick
import org.lukos.ui

// The buttons for one language or editor, or what is being done to it.
Row {
    id: root

    required property Developer developer
    required property string tool
    property string openText: i18n("Open")
    // One button on a page stands out.
    property bool prominent: false
    readonly property bool installed: developer.installed.includes(tool)
    readonly property var step: developer.work[tool]
    readonly property var steps: ({
            waiting: i18n("Waiting…"),
            editor: i18n("Installing VS Code…"),
            language: i18n("Installing the language…"),
            extension: i18n("Adding support to VS Code…"),
            remove: i18n("Removing…")
        })

    function act(): void {
        if (installed) {
            developer.open(tool);
        } else {
            developer.install(tool);
        }
    }

    spacing: 8

    Label {
        anchors.verticalCenter: parent.verticalCenter
        color: Tokens.textSecondary
        text: root.steps[root.step] ?? ""
        visible: root.step !== undefined
    }

    QuietButton {
        text: i18n("Remove")
        visible: root.installed && root.step === undefined
        onClicked: root.developer.remove(root.tool)
    }

    AccentButton {
        text: root.installed ? root.openText : i18n("Install")
        visible: root.prominent && root.step === undefined
        onClicked: root.act()
    }

    QuietButton {
        text: root.installed ? root.openText : i18n("Install")
        visible: !root.prominent && root.step === undefined
        onClicked: root.act()
    }
}
