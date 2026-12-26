import QtQuick
import QtQuick.Layouts
import org.lukos.ui

Page {
    id: root

    readonly property bool failed: Installer.error.length > 0 && !Installer.running
    readonly property var steps: ({
            check: i18n("Checking the connection…"),
            disk: i18n("Preparing the free space…"),
            download: i18n("Downloading and installing the system…"),
            settings: i18n("Creating your account…"),
            boot: i18n("Adding LUK OS to the boot menu…"),
            undo: i18n("Removing what was started…")
        })
    readonly property var problems: ({
            network: i18n("LUK OS could not be reached. Check the internet connection and try again."),
            download: i18n("The download stopped. Check the internet connection and try again."),
            signature: i18n("The downloaded system does not carry the LUK OS signature, so it was not installed."),
            undo: i18n("The installation failed, and the new LUK OS partitions could not be removed. Restart, delete them in Disk Management and try again."),
            "boot-entry": i18n("LUK OS is installed, but it could not be added to the boot menu."),
            "secure-boot": i18n("LUK OS is installed, but its key could not be prepared for Secure Boot. It will not start until that is done.")
        })

    title: failed ? i18n("Not finished") : i18n("Installing LUK OS")

    Card {
        visible: !root.failed

        Label {
            Layout.fillWidth: true
            text: root.steps[Installer.step] ?? i18n("Starting…")
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 4
            radius: 2
            color: Tokens.selected

            Rectangle {
                width: parent.width * (Installer.size > 0 ? Installer.received / Installer.size : ["settings", "boot"].includes(Installer.step) ? 1 : 0)
                height: parent.height
                radius: parent.radius
                color: Tokens.accent
            }
        }

        Note {
            font.features: { "tnum": 1 }
            text: Installer.received < Installer.size ? i18n("%1 of %2 downloaded", Installer.formatSize(Installer.received), Installer.formatSize(Installer.size)) : i18n("Downloaded. The system is being written to the disk.")
            visible: Installer.size > 0
        }

        Note {
            text: i18n("Leave the computer on and the stick in.")
        }
    }

    Card {
        visible: root.failed

        Label {
            Layout.fillWidth: true
            color: Tokens.error
            elide: Text.ElideNone
            text: root.problems[Installer.error] ?? i18n("Something went wrong during the installation.")
            wrapMode: Text.Wrap
            Accessible.role: Accessible.AlertMessage
            Accessible.name: text
        }

        Note {
            text: i18n("Everything that was on the disk before is still there.")
        }

        Note {
            font.family: "monospace"
            font.pixelSize: Tokens.captionSize
            text: Installer.details
            visible: text.length > 0
        }
    }
}
