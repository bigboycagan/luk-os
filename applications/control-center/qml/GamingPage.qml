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
        id: options

        property bool gameMode: true
        property bool nvidia: false
        property bool frameRate: false
        // The variables are the ones in the NVIDIA driver's own documentation.
        readonly property string line: [
            nvidia ? "__NV_PRIME_RENDER_OFFLOAD=1 __VK_LAYER_NV_optimus=NVIDIA_only __GLX_VENDOR_LIBRARY_NAME=nvidia" : "",
            gameMode ? "gamemoderun" : "",
            frameRate ? "mangohud" : "",
            "%command%"
        ].filter(part => part.length > 0).join(" ")

        heading: i18n("Options for one game in Steam")

        ToggleTile {
            Layout.fillWidth: true
            icon: "speedometer-symbolic"
            on: options.gameMode
            status: i18n("Uses the Performance profile while the game runs")
            title: i18n("Game mode")
            onToggled: options.gameMode = !options.gameMode
        }

        ToggleTile {
            Layout.fillWidth: true
            icon: "video-display"
            on: options.nvidia
            status: i18n("For a game that chose the slower graphics processor")
            title: i18n("Use the NVIDIA graphics")
            visible: gaming.hasNvidia
            onToggled: options.nvidia = !options.nvidia
        }

        ToggleTile {
            Layout.fillWidth: true
            icon: "view-statistics-symbolic"
            on: options.frameRate
            status: i18n("Only in this game")
            title: i18n("Frame rate and temperatures")
            onToggled: options.frameRate = !options.frameRate
        }

        Label {
            Layout.fillWidth: true
            Layout.topMargin: 4
            font.family: "JetBrains Mono"
            text: options.line
            wrapMode: Text.Wrap
        }

        Note {
            text: i18n("In Steam, open the game's Properties and paste this under Launch Options. Clear the field to undo it.")
        }

        QuietButton {
            id: copyButton

            property bool copied: false

            Layout.leftMargin: -10
            icon: copied ? "dialog-ok-symbolic" : "edit-copy-symbolic"
            text: copied ? i18n("Copied") : i18n("Copy")
            onClicked: {
                gaming.copy(options.line);
                copied = true;
            }

            Connections {
                target: options

                function onLineChanged() {
                    copyButton.copied = false;
                }
            }
        }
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

        Note {
            text: i18n("These sites collect what other players found:")
        }

        RowLayout {
            Layout.leftMargin: -10

            QuietButton {
                icon: "internet-web-browser-symbolic"
                text: "ProtonDB"
                onClicked: Qt.openUrlExternally("https://www.protondb.com")
            }

            QuietButton {
                icon: "internet-web-browser-symbolic"
                text: "Are We Anti-Cheat Yet?"
                onClicked: Qt.openUrlExternally("https://areweanticheatyet.com")
            }
        }
    }
}
