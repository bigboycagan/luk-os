pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.lukos.ui

Page {
    id: root

    required property var choices
    readonly property bool complete: !Installer.looking && Installer.disks.some(disk => disk.path === choices.disk && disk.usable)

    title: i18n("Where to install")

    Note {
        text: i18n("LUK OS uses only free space. It does not delete, move or shrink anything that is on the disk.")
    }

    Repeater {
        model: Installer.disks

        delegate: Card {
            id: card

            required property var modelData
            readonly property bool current: modelData.path === root.choices.disk && modelData.usable

            function choose(): void {
                if (modelData.usable) {
                    root.choices.disk = modelData.path;
                }
            }

            activeFocusOnTab: modelData.usable
            border.width: current || activeFocus ? 2 : 0
            border.color: Tokens.accent
            heading: modelData.model

            Accessible.role: Accessible.RadioButton
            Accessible.name: modelData.model
            Accessible.checked: current
            Accessible.onPressAction: choose()
            Keys.onSpacePressed: choose()
            Keys.onReturnPressed: choose()

            Note {
                text: {
                    const size = i18n("%1 in total, %2 free", Installer.formatSize(card.modelData.size), Installer.formatSize(card.modelData.free ?? 0));
                    return card.modelData.windows ? i18n("%1. Windows is on this disk and stays.", size) : size;
                }
            }

            Label {
                Layout.fillWidth: true
                color: Tokens.warning
                elide: Text.ElideNone
                text: i18n("LUK OS cannot be installed here. It needs 64 GB of free space in one piece, a GPT partition table, and no other LUK OS on the disk.")
                visible: !card.modelData.usable
                wrapMode: Text.Wrap
            }

            TapHandler {
                onTapped: card.choose()
            }
        }
    }

    Note {
        text: Installer.looking ? i18n("Looking at the disks…") : i18n("No disk was found.")
        visible: Installer.looking || Installer.disks.length === 0
    }

    Card {
        heading: i18n("No free space?")
        visible: !Installer.looking && !Installer.disks.some(disk => disk.usable)

        Note {
            text: i18n("Start Windows, open Disk Management, choose a drive with enough room and then Shrink Volume. Leave the new space unallocated. Save the BitLocker recovery key first. Then start this stick again.")
        }
    }

    Card {
        heading: i18n("LUK OS is already here")
        visible: !Installer.looking && Installer.disks.some(disk => disk.installed)

        Note {
            text: i18n("If the computer refuses to start it because of Secure Boot, its key has not been confirmed yet.")
        }

        QuietButton {
            text: i18n("Prepare Secure Boot again")
            onClicked: Installer.prepareSecureBoot()
        }
    }

    QuietButton {
        text: i18n("Look again")
        visible: !Installer.looking
        onClicked: Installer.findDisks()
    }
}
