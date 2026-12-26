import QtQuick
import QtQuick.Layouts
import org.kde.plasma.private.batterymonitor
import org.kde.plasma.workspace.dbus as DBus
import org.lukos.ui

Page {
    id: root

    PowerProfilesControl {
        id: performance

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

    Card {
        heading: i18n("Performance mode")
        visible: performance.isPowerProfileDaemonInstalled

        Segments {
            Layout.fillWidth: true
            name: i18n("Performance mode")
            options: [
                { value: "power-saver", text: i18n("Battery saver") },
                { value: "balanced", text: i18n("Balanced") },
                { value: "performance", text: i18n("Performance") }
            ].filter(option => performance.profiles.includes(option.value))
            value: performance.activeProfile
            onChosen: value => performance.setProfile(value)
        }

        Note {
            text: performance.activeProfile === "power-saver" ? i18n("Slows the processor down to make the battery last longer.") : performance.activeProfile === "performance" ? i18n("Keeps the processor fast. The computer gets warmer and louder, and the battery empties sooner.") : i18n("Speeds up under load and saves power when idle. Good for almost everything.")
        }

        Note {
            text: i18n("Modes only choose among settings that the maker of the processor supports. Nothing is overclocked.")
        }
    }

    Card {
        heading: i18n("NVIDIA GPU")
        visible: graphics.mode !== undefined

        Segments {
            Layout.fillWidth: true
            name: i18n("NVIDIA GPU")
            options: [
                { value: 0, text: i18n("Off") },
                { value: 3, text: i18n("Automatic") },
                { value: 1, text: i18n("On") }
            ]
            value: Number(graphics.mode ?? -1)
            onChosen: value => graphics.properties.Mode = new DBus.uint32(value)
        }

        Note {
            text: Number(graphics.mode) === 0 ? i18n("Only the graphics in the processor are used. Monitors connected to the NVIDIA GPU stay dark.") : Number(graphics.mode) === 1 ? i18n("Every application can use the NVIDIA GPU. It uses more battery.") : i18n("Games use the NVIDIA GPU, and it sleeps the rest of the time.")
        }
    }
}
