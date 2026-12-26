import QtQuick
import org.lukos.ui

Page {
    id: root

    required property var choices
    readonly property var disk: Installer.disks.find(disk => disk.path === choices.disk) ?? ({})
    readonly property bool complete: disk.usable === true

    title: i18n("Ready to install")

    Card {
        InfoRow {
            name: i18n("Disk")
            value: root.disk.model ?? ""
        }

        InfoRow {
            name: i18n("Space for LUK OS")
            value: Installer.formatSize(root.disk.free ?? 0)
        }

        InfoRow {
            name: i18n("Encryption")
            value: root.choices.encrypt ? i18n("On") : i18n("Off")
        }

        InfoRow {
            name: i18n("User")
            value: i18n("%1 (%2)", root.choices.name.trim(), root.choices.user)
        }

        InfoRow {
            name: i18n("Name of the computer")
            value: root.choices.hostname
        }
    }

    Card {
        heading: i18n("What happens to Windows")
        visible: root.disk.windows === true

        Note {
            text: i18n("Nothing on its partitions changes. The computer asks at every start: Windows or LUK OS. If you choose nothing, Windows starts after 10 seconds.")
        }
    }

    Note {
        text: i18n("The system is downloaded now, about 5 GB. Connect to the internet and plug in the charger. The free space is written to as soon as you choose Install.")
    }
}
