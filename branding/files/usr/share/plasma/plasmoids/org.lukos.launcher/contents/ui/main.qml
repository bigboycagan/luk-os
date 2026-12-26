pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.private.kicker as Kicker
import org.lukos.ui

PlasmoidItem {
    id: launcher

    readonly property list<string> firstFavorites: [
        "preferred://browser",
        "preferred://filemanager",
        "applications:steam.desktop",
        "applications:net.lutris.Lutris.desktop",
        "applications:org.kde.konsole.desktop",
        "applications:systemsettings.desktop",
    ]

    readonly property Kicker.RootModel applications: Kicker.RootModel {
        appletInterface: launcher
        appNameFormat: 0
        autoPopulate: false
        flat: true
        showAllApps: true
        showAllAppsCategorized: false
        showFavoritesPlaceholder: true
        showPowerSession: false
        showRecentApps: false
        showRecentDocs: false
        showSeparators: false
        showTopLevelItems: true
        sorted: true

        Component.onCompleted: {
            favoritesModel.initForClient("org.lukos.launcher.favorites.instance-" + Plasmoid.id);
            if (!Plasmoid.configuration.favoritesAdded) {
                if (favoritesModel.count < 1) {
                    favoritesModel.portOldFavorites(launcher.firstFavorites);
                }
                Plasmoid.configuration.favoritesAdded = true;
            }
            refresh();
        }
    }

    Plasmoid.icon: "luk-os-logo"
    preferredRepresentation: compactRepresentation
    switchWidth: 400
    switchHeight: 400
    toolTipMainText: i18n("Applications")
    toolTipSubText: ""

    compactRepresentation: Item {
        id: button

        Layout.minimumWidth: height
        scale: area.pressed ? Tokens.pressScale : 1

        Accessible.role: Accessible.Button
        Accessible.name: i18n("Applications")

        PressArea {
            id: area

            property bool wasOpen: false

            anchors.fill: parent
            selected: launcher.expanded
            onPressed: wasOpen = launcher.expanded
            onClicked: launcher.expanded = !wasOpen
        }

        Kirigami.Icon {
            anchors.centerIn: parent
            width: Math.round(Math.min(parent.width, parent.height) * 0.62)
            height: width
            source: Plasmoid.icon
        }
    }

    fullRepresentation: Launcher {
        launcher: launcher
    }

    Component.onCompleted: Plasmoid.activationTogglesExpanded = true
}
