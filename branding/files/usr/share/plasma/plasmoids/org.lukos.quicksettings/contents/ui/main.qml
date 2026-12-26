pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.networkmanagement as PlasmaNM
import org.kde.plasma.plasmoid
import org.kde.plasma.private.battery
import org.kde.plasma.private.volume as Volume
import org.lukos.ui

PlasmoidItem {
    id: root

    readonly property var sink: Volume.PreferredDevice.sink
    readonly property bool muted: !sink || sink.muted
    readonly property real volume: sink ? sink.volume / Volume.PulseAudio.NormalVolume : 0
    readonly property string volumeIcon: muted || volume === 0
        ? "audio-volume-muted-symbolic"
        : volume < 0.34 ? "audio-volume-low-symbolic"
        : volume < 0.67 ? "audio-volume-medium-symbolic"
        : "audio-volume-high-symbolic"

    readonly property alias battery: battery
    readonly property string batteryIcon: {
        const level = String(Math.round(battery.percent / 10) * 10).padStart(3, "0");
        return `battery-${level}${battery.pluggedIn ? "-charging" : ""}-symbolic`;
    }
    readonly property alias networkIcon: networkIcon

    function setVolume(value) {
        if (sink) {
            sink.muted = false;
            sink.volume = Math.round(value * Volume.PulseAudio.NormalVolume);
        }
    }

    Plasmoid.icon: "configure"
    preferredRepresentation: compactRepresentation
    switchWidth: 300
    switchHeight: 300
    toolTipMainText: i18n("Quick settings")
    toolTipSubText: ""

    BatteryControlModel {
        id: battery
    }

    PlasmaNM.NetworkStatus {
        id: networkStatus
    }

    PlasmaNM.ConnectionIcon {
        id: networkIcon

        connectivity: networkStatus.connectivity
    }

    compactRepresentation: Item {
        Layout.minimumWidth: icons.implicitWidth + 20
        Layout.maximumWidth: Layout.minimumWidth

        Accessible.role: Accessible.Button
        Accessible.name: i18n("Quick settings")

        PressArea {
            property bool wasOpen: false

            anchors.fill: parent
            selected: root.expanded
            onPressed: wasOpen = root.expanded
            onClicked: root.expanded = !wasOpen
            onWheel: event => root.setVolume(Math.max(0, Math.min(1, root.volume + 0.05 * Math.sign(event.angleDelta.y))))
        }

        Row {
            id: icons

            anchors.centerIn: parent
            spacing: 12

            component StatusIcon: Kirigami.Icon {
                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 16
                animated: false
                color: Tokens.text
                isMask: true
            }

            StatusIcon {
                source: networkIcon.connectionIcon
            }

            StatusIcon {
                source: root.volumeIcon
            }

            StatusIcon {
                source: root.batteryIcon
                visible: battery.hasBatteries
            }
        }
    }

    fullRepresentation: QuickSettings {
        controls: root
    }

    Component.onCompleted: Plasmoid.activationTogglesExpanded = true
}
