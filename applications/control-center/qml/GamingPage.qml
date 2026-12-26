pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.lukos.ui

Page {
    id: root

    Gaming {
        id: gaming
    }

    Card {
        heading: i18n("Game launchers")

        Repeater {
            model: [
                { name: "Steam", files: ["steam", "com.valvesoftware.Steam"] },
                { name: "Lutris", files: ["net.lutris.Lutris"] },
                { name: "Heroic", files: ["com.heroicgameslauncher.hgl", "heroic"] }
            ]

            delegate: RowLayout {
                id: launcher

                required property var modelData
                readonly property string file: gaming.installed(modelData.files)

                Layout.fillWidth: true
                Layout.minimumHeight: Math.round(32 * Tokens.scale)

                Label {
                    Layout.fillWidth: true
                    text: launcher.modelData.name
                }

                QuietButton {
                    text: i18n("Get it from the Store")
                    visible: launcher.file.length === 0
                    onClicked: gaming.showInStore(launcher.modelData.files[0])
                }

                QuietButton {
                    text: i18n("Open")
                    visible: launcher.file.length > 0
                    Accessible.name: i18n("Open %1", launcher.modelData.name)
                    onClicked: gaming.open(launcher.file)
                }
            }
        }
    }

    ToggleTile {
        Layout.fillWidth: true
        icon: "speedometer-symbolic"
        on: gaming.overlay
        status: gaming.overlay === gaming.overlayNow ? (gaming.overlay ? i18n("On") : i18n("Off")) : i18n("Changes the next time you sign in")
        title: i18n("Show frame rate and temperatures in games")
        onToggled: gaming.overlay = !gaming.overlay
    }

    Card {
        heading: i18n("Proton versions")

        Note {
            text: gaming.protonVersions.length > 0 ? gaming.protonVersions.join("\n") : i18n("Steam downloads Proton with the first Windows game that you install.")
        }
    }

    Card {
        heading: i18n("Games that do not run")

        Note {
            text: i18n("Some multiplayer games use anti-cheat software that does not allow Linux. Valorant is one of them, because Riot Vanguard needs Windows. Start Windows for those games.")
        }
    }
}
