pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.lukos.ui

Page {
    id: root

    readonly property bool waiting: updates.versions.length > 0 && !updates.versions[0].booted
    readonly property bool downloaded: waiting && updates.versions[0].staged

    Updates {
        id: updates
    }

    Card {
        Label {
            Layout.fillWidth: true
            font.weight: Font.DemiBold
            text: updates.updating ? i18n("Updating…") : root.downloaded ? i18n("An update is ready") : root.waiting ? i18n("The previous version starts next") : i18n("System and applications")
        }

        Note {
            text: updates.updating ? i18n("You can keep working. The running system does not change until you restart.") : root.waiting ? i18n("Restart when it suits you.") : updates.lastRunFailed ? i18n("The last update did not finish. Check the internet connection and try again.") : updates.lastRun.getTime() > 0 ? i18n("Last checked %1.", updates.lastRun.toLocaleString(Qt.locale(), Locale.ShortFormat)) : updates.automatic ? i18n("Checked every day.") : i18n("Not checked since the computer started.")
        }

        Note {
            color: Tokens.error
            text: updates.problem
            visible: text.length > 0
        }

        RowLayout {
            Layout.leftMargin: -10

            QuietButton {
                icon: "system-reboot-symbolic"
                text: i18n("Restart…")
                visible: root.waiting && !updates.updating
                onClicked: updates.restart()
            }

            QuietButton {
                enabled: !updates.updating
                icon: "view-refresh-symbolic"
                opacity: enabled ? 1 : 0.5
                text: i18n("Update now")
                onClicked: updates.update()
            }
        }
    }

    Card {
        heading: i18n("Installed versions")

        Note {
            text: i18n("The installed versions could not be read.")
            visible: !updates.readable
        }

        Repeater {
            model: updates.versions

            delegate: InfoRow {
                required property var modelData
                required property int index

                name: modelData.booted ? i18n("Running now") : modelData.staged ? i18n("After a restart") : index === 0 ? i18n("Starts next") : i18n("Previous")
                value: i18n("%1, built %2", modelData.version, modelData.created.toLocaleDateString(Qt.locale(), Locale.LongFormat))
            }
        }

        QuietButton {
            Layout.leftMargin: -10
            enabled: !updates.switching && !updates.updating
            icon: "edit-undo-symbolic"
            opacity: enabled ? 1 : 0.5
            text: root.waiting ? i18n("Stay with this version") : i18n("Return to the previous version")
            visible: updates.versions.length > 1 && !root.downloaded
            onClicked: updates.switchVersion()
        }

        Note {
            text: i18n("Returning changes the system only. Your files, settings and applications stay as they are, and you can switch back. The next update brings the newest version again.")
            visible: updates.versions.length > 1
        }
    }
}
