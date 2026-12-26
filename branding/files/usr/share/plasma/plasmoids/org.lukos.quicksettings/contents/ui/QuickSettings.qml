pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.bluezqt as BluezQt
import org.kde.kcmutils as KCMUtils
import org.kde.notificationmanager as Notifications
import org.kde.plasma.networkmanagement as PlasmaNM
import org.kde.plasma.plasmoid
import org.kde.plasma.private.batterymonitor
import org.kde.plasma.private.brightnesscontrolplugin
import org.kde.plasma.workspace.dbus as DBus
import org.lukos.ui

FocusScope {
    id: root

    required property PlasmoidItem controls
    property bool showingNetworks: false

    function openSettings(module) {
        controls.expanded = false;
        KCMUtils.KCMLauncher.openSystemSettings(module);
    }

    function remaining(milliseconds) {
        const minutes = Math.round(milliseconds / 60000);
        const hours = Math.floor(minutes / 60);
        return hours > 0 ? i18n("%1 h %2 min", hours, minutes % 60) : i18n("%1 min", minutes);
    }

    focus: true
    Layout.minimumWidth: Math.round(380 * Tokens.scale)
    Layout.maximumWidth: Layout.minimumWidth
    Layout.minimumHeight: showingNetworks ? Math.round(420 * Tokens.scale) : page.implicitHeight + 32
    Layout.maximumHeight: Layout.minimumHeight

    Keys.onEscapePressed: {
        if (showingNetworks) {
            showingNetworks = false;
        } else {
            controls.expanded = false;
        }
    }

    Connections {
        target: root.controls

        function onExpandedChanged() {
            root.showingNetworks = false;
        }
    }

    PlasmaNM.Handler {
        id: network
    }

    PlasmaNM.EnabledConnections {
        id: enabledConnections
    }

    PlasmaNM.AvailableDevices {
        id: networkDevices
    }

    PlasmaNM.WirelessStatus {
        id: wireless
    }

    Notifications.Settings {
        id: notifications

        readonly property bool quiet: {
            const until = notificationsInhibitedUntil;
            return !isNaN(until.getTime()) && until > new Date();
        }

        function setQuiet(quiet) {
            if (quiet) {
                const until = new Date();
                until.setFullYear(until.getFullYear() + 1);
                notificationsInhibitedUntil = until;
            } else {
                notificationsInhibitedUntil = undefined;
            }
            save();
        }
    }

    InhibitionControl {
        id: sleep

        isSilent: true
    }

    PowerProfilesControl {
        id: performance

        isSilent: true
    }

    ScreenBrightnessControl {
        id: brightness

        isSilent: true
    }

    DBus.Properties {
        id: graphics

        // Known only while the service runs on a computer with two GPUs.
        readonly property var mode: properties.Mode

        busType: DBus.BusType.System
        service: "org.opengamingcollective.cardwire"
        path: "/org/opengamingcollective/cardwire"
        iface: "org.opengamingcollective.cardwire.Mode"
    }

    Networks {
        anchors.fill: parent
        anchors.margins: 16
        handler: network
        visible: root.showingNetworks
        onClosed: root.showingNetworks = false
        onSettingsRequested: root.openSettings("kcm_networkmanagement")
    }

    ColumnLayout {
        id: page

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 16
        spacing: 12
        visible: !root.showingNetworks

        GridLayout {
            Layout.fillWidth: true
            columnSpacing: 8
            columns: 2
            rowSpacing: 8
            uniformCellWidths: true

            ToggleTile {
                Layout.fillWidth: true
                enabled: networkDevices.wirelessDeviceAvailable && enabledConnections.wirelessHwEnabled
                focus: true
                hasDetails: on
                icon: on ? "network-wireless-symbolic" : "network-wireless-disconnected-symbolic"
                on: enabledConnections.wirelessEnabled && enabled
                status: !networkDevices.wirelessDeviceAvailable ? i18n("Not available") : !on ? i18n("Off") : wireless.wifiSSID || i18n("Not connected")
                title: i18n("Wi-Fi")
                onDetailsRequested: root.showingNetworks = true
                onToggled: network.enableWireless(!enabledConnections.wirelessEnabled)
            }

            ToggleTile {
                readonly property var adapter: BluezQt.Manager.usableAdapter ?? BluezQt.Manager.adapters[0] ?? null
                readonly property var connected: BluezQt.Manager.connectedDevices

                Layout.fillWidth: true
                enabled: adapter !== null
                hasDetails: on
                icon: on ? "network-bluetooth-symbolic" : "network-bluetooth-inactive-symbolic"
                on: adapter?.powered ?? false
                status: adapter === null ? i18n("Not available") : !on ? i18n("Off") : connected.length === 1 ? connected[0].name : connected.length > 1 ? i18n("%1 devices", connected.length) : i18n("On")
                title: i18n("Bluetooth")
                onDetailsRequested: root.openSettings("kcm_bluetooth")
                onToggled: {
                    const turnOn = !on;
                    BluezQt.Manager.bluetoothBlocked = !turnOn;
                    adapter.powered = turnOn;
                }
            }

            ToggleTile {
                Layout.fillWidth: true
                icon: "notifications-disabled-symbolic"
                on: notifications.quiet
                status: on ? i18n("On") : i18n("Off")
                title: i18n("Do not disturb")
                onToggled: notifications.setQuiet(!on)
            }

            ToggleTile {
                Layout.fillWidth: true
                icon: "system-suspend-inhibited-symbolic"
                on: sleep.isManuallyInhibited
                status: on ? i18n("Will not sleep") : i18n("Off")
                title: i18n("Keep awake")
                onToggled: {
                    if (on) {
                        sleep.uninhibit();
                    } else {
                        sleep.inhibit(i18n("Turned on in quick settings"));
                    }
                }
            }
        }

        Slider {
            Layout.fillWidth: true
            enabled: root.controls.sink !== null
            icon: root.controls.volumeIcon
            name: i18n("Sound")
            opacity: enabled ? 1 : 0.5
            value: root.controls.muted ? 0 : root.controls.volume
            onIconClicked: root.controls.sink.muted = !root.controls.sink.muted
            onMoved: value => root.controls.setVolume(value)
        }

        Repeater {
            model: brightness.isBrightnessAvailable ? brightness.displays : null

            delegate: Slider {
                required property string displayName
                required property string label
                required property int maxBrightness
                required property var model

                Layout.fillWidth: true
                icon: "brightness-high-symbolic"
                maximum: maxBrightness
                // A screen at zero can be fully dark.
                minimum: Math.ceil(maxBrightness / 100)
                name: i18n("Brightness, %1", label)
                value: model.brightness
                onMoved: value => brightness.setBrightness(displayName, Math.round(value))
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6
            visible: performance.profiles.length > 1

            Heading {
                text: i18n("Performance")
            }

            Segments {
                Layout.fillWidth: true
                name: i18n("Performance")
                options: [
                    { value: "power-saver", text: i18n("Battery saver") },
                    { value: "balanced", text: i18n("Balanced") },
                    { value: "performance", text: i18n("Performance") },
                ].filter(option => performance.profiles.includes(option.value))
                value: performance.activeProfile
                onChosen: value => performance.setProfile(value)
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6
            visible: graphics.mode !== undefined

            Heading {
                text: i18n("NVIDIA GPU")
            }

            Segments {
                Layout.fillWidth: true
                name: i18n("NVIDIA GPU")
                options: [
                    { value: 0, text: i18n("Off") },
                    { value: 3, text: i18n("Automatic") },
                    { value: 1, text: i18n("On") },
                ]
                value: Number(graphics.mode ?? -1)
                onChosen: value => graphics.properties.Mode = new DBus.uint32(value)
            }

            Label {
                Layout.fillWidth: true
                color: Tokens.textSecondary
                font.pixelSize: Tokens.captionSize
                text: i18n("Monitors connected to the NVIDIA GPU stay dark while it is off.")
                visible: Number(graphics.mode ?? -1) === 0
                wrapMode: Text.WordWrap
            }
        }

        RowLayout {
            Layout.fillWidth: true

            Label {
                readonly property var battery: root.controls.battery

                Layout.fillWidth: true
                color: Tokens.textSecondary
                text: {
                    if (!battery.hasBatteries) {
                        return i18n("On mains power");
                    }
                    if (battery.smoothedRemainingMsec > 60000) {
                        const time = root.remaining(battery.smoothedRemainingMsec);
                        return battery.pluggedIn ? i18n("%1 %, full in %2", battery.percent, time) : i18n("%1 %, %2 left", battery.percent, time);
                    }
                    return i18n("%1 %", battery.percent);
                }
            }

            QuietButton {
                icon: "configure-symbolic"
                text: i18n("Settings")
                onClicked: root.openSettings("")
            }
        }
    }
}
