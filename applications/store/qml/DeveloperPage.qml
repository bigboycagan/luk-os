pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.lukos.ui

Page {
    id: root

    required property Store store
    required property Developer developer
    readonly property var tools: [
        { id: "vscode", name: i18n("VS Code"), note: i18n("Microsoft's editor. The languages below install it too.") },
        { id: "node", name: i18n("JavaScript and TypeScript"), note: i18n("Node.js and npm, for websites and servers") },
        { id: "go", name: i18n("Go"), note: i18n("For network programs and servers") },
        { id: "rust", name: i18n("Rust"), note: i18n("For fast and safe system programs") },
        { id: "java", name: i18n("Java"), note: i18n("OpenJDK, for large applications and Minecraft mods") },
        { id: "csharp", name: i18n("C#"), note: i18n(".NET, for applications and services") }
    ]
    readonly property var ready: [
        { name: i18n("Git"), use: i18n("Keeps every version of your code") },
        { name: i18n("Podman and Distrobox"), use: i18n("Other Linux systems in boxes, without touching this one") },
        { name: i18n("Virtual machines"), use: i18n("Whole computers in a window, with Virtual Machine Manager") },
        { name: i18n("Ansible"), use: i18n("Sets up many computers the same way") },
        { name: i18n("Wireshark and Nmap"), use: i18n("Show what happens on your network") }
    ]

    signal chosen(string id)
    signal allRequested

    Card {
        heading: i18n("Start with Python")

        Note {
            text: i18n("The language most people learn first, and a good one for looking after systems and networks. This installs VS Code with Python support and uv, which adds packages to your projects. Start writing then opens three small programs, ready to run.")
        }

        ToolActions {
            developer: root.developer
            openText: i18n("Start writing")
            prominent: true
            tool: "python"
        }
    }

    Card {
        heading: i18n("Editor and other languages")

        Repeater {
            model: root.tools

            delegate: RowLayout {
                id: row

                required property var modelData

                Layout.fillWidth: true
                spacing: 16

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Label {
                        Layout.fillWidth: true
                        text: row.modelData.name
                        font.weight: Font.Medium
                    }

                    Note {
                        text: row.modelData.note
                    }
                }

                ToolActions {
                    developer: root.developer
                    tool: row.modelData.id
                }
            }
        }

        Note {
            font.pixelSize: Tokens.captionSize
            text: i18n("These come through Homebrew, are installed only for you, and are kept up to date.")
        }
    }

    Card {
        heading: i18n("Already in LUK OS")

        Repeater {
            model: root.ready

            delegate: InfoRow {
                required property var modelData

                name: modelData.name
                value: modelData.use
            }
        }
    }

    Heading {
        Layout.fillWidth: true
        Layout.topMargin: 8
        text: i18n("Applications")
        visible: applications.applications.length > 0
    }

    AppGrid {
        id: applications

        applications: !root.store.ready ? [] : root.store.pick(["io.podman_desktop.PodmanDesktop", "io.dbeaver.DBeaverCommunity", "rest.insomnia.Insomnia", "me.iepure.devtoolbox", "com.jetbrains.PyCharm-Community", "com.google.AndroidStudio"])
        onChosen: id => root.chosen(id)
    }

    QuietButton {
        Layout.leftMargin: -10
        text: i18n("Show all")
        visible: root.store.ready
        onClicked: root.allRequested()
    }
}
