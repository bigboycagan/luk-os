pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.lukos.ui

Page {
    id: root

    required property Store store
    // Chosen by hand; what Flathub no longer has is left out.
    readonly property var groups: [
        { name: i18n("Play"), ids: ["com.heroicgameslauncher.hgl", "com.vysp3r.ProtonPlus", "com.discordapp.Discord", "org.prismlauncher.PrismLauncher", "com.obsproject.Studio", "org.libretro.RetroArch"] },
        { name: i18n("Write software"), ids: ["com.visualstudio.code", "io.podman_desktop.PodmanDesktop", "io.dbeaver.DBeaverCommunity", "rest.insomnia.Insomnia", "me.iepure.devtoolbox", "com.google.AndroidStudio"] },
        { name: i18n("Run networks and servers"), ids: ["org.wireshark.Wireshark", "org.remmina.Remmina", "org.filezillaproject.Filezilla", "org.zaproxy.ZAP", "org.gnome.Connections", "org.keepassxc.KeePassXC"] },
        { name: i18n("Every day"), ids: ["org.mozilla.firefox", "org.libreoffice.LibreOffice", "org.videolan.VLC", "com.spotify.Client", "org.telegram.desktop", "org.mozilla.Thunderbird"] }
    ]

    signal chosen(string id)

    Repeater {
        model: root.groups

        delegate: ColumnLayout {
            id: group

            required property var modelData

            Layout.fillWidth: true
            Layout.bottomMargin: 12
            spacing: 10

            Heading {
                Layout.fillWidth: true
                text: group.modelData.name
            }

            AppGrid {
                applications: root.store.pick(group.modelData.ids)
                onChosen: id => root.chosen(id)
            }
        }
    }
}
