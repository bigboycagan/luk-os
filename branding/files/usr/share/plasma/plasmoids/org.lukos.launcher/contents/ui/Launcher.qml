pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasmoid
import org.kde.plasma.private.kicker as Kicker
import org.lukos.ui

FocusScope {
    id: root

    required property PlasmoidItem launcher
    readonly property Kicker.RootModel applications: launcher.applications
    readonly property var favorites: applications.favoritesModel
    readonly property bool searching: search.text.trim().length > 0
    // The first row of the model is the favourites, which the home page shows.
    readonly property bool home: categories.currentIndex === 0

    function close() {
        launcher.expanded = false;
    }

    function reset() {
        search.text = "";
        categories.currentIndex = 0;
        search.forceActiveFocus();
    }

    focus: true
    Layout.minimumWidth: 640
    Layout.minimumHeight: 480
    Layout.preferredWidth: Math.round(720 * Tokens.scale)
    Layout.preferredHeight: Math.round(600 * Tokens.scale)

    Component.onCompleted: reset()

    Connections {
        target: root.launcher

        function onExpandedChanged() {
            if (root.launcher.expanded) {
                root.reset();
            }
        }
    }

    // Typing anywhere searches.
    Keys.onPressed: event => {
        if (!search.activeFocus && event.text.trim().length > 0 && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
            search.text += event.text;
            search.forceActiveFocus();
            event.accepted = true;
        }
    }
    Keys.onEscapePressed: {
        if (root.searching) {
            reset();
        } else {
            close();
        }
    }

    Kicker.RunnerModel {
        id: runner

        appletInterface: root.launcher
        favoritesModel: root.favorites
        mergeResults: true
        query: search.text
        onRequestUpdateQuery: query => search.text = query
    }

    Kicker.RecentUsageModel {
        id: recent

        favoritesModel: root.favorites
        shownItems: Kicker.RecentUsageModel.OnlyApps
    }

    Kicker.SystemModel {
        id: system
    }

    PlasmaExtras.Menu {
        id: menu

        property string favoriteId

        function show(item) {
            favoriteId = item.model.favoriteId ?? "";
            if (favoriteId.length > 0) {
                visualParent = item;
                openRelative();
            }
        }

        placement: PlasmaExtras.Menu.BottomPosedRightAlignedPopup

        PlasmaExtras.MenuItem {
            icon: "bookmark-new"
            text: i18n("Add to favorites")
            visible: menu.favoriteId.length > 0 && !root.favorites.isFavorite(menu.favoriteId)
            onClicked: root.favorites.addFavorite(menu.favoriteId)
        }

        PlasmaExtras.MenuItem {
            icon: "bookmark-remove"
            text: i18n("Remove from favorites")
            visible: menu.favoriteId.length > 0 && root.favorites.isFavorite(menu.favoriteId)
            onClicked: root.favorites.removeFavorite(menu.favoriteId)
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 12

        SearchField {
            id: search

            Layout.fillWidth: true
            focus: true
            placeholder: i18n("Search applications, files and settings")

            Keys.onDownPressed: {
                if (root.searching) {
                    results.incrementCurrentIndex();
                } else if (root.home) {
                    favoritesGrid.forceActiveFocus();
                } else {
                    applicationList.forceActiveFocus();
                }
            }
            Keys.onUpPressed: {
                if (root.searching) {
                    results.decrementCurrentIndex();
                }
            }
            onAccepted: {
                if (root.searching) {
                    results.start(results.currentIndex);
                }
            }
        }

        AppList {
            id: results

            Layout.fillWidth: true
            Layout.fillHeight: true
            highlighted: true
            model: runner.count > 0 ? runner.modelForRow(0) : null
            visible: root.searching
            onCountChanged: currentIndex = 0
            onOpenMenu: item => menu.show(item)
            onStarted: root.close()

            Label {
                anchors.centerIn: parent
                color: Tokens.textSecondary
                text: i18n("Nothing found for “%1”", search.text.trim())
                visible: results.count === 0 && !runner.querying
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 16
            visible: !root.searching

            ListView {
                id: categories

                Layout.preferredWidth: Math.round(168 * Tokens.scale)
                Layout.fillHeight: true
                activeFocusOnTab: true
                boundsBehavior: Flickable.StopAtBounds
                clip: true
                highlightMoveDuration: 0
                keyNavigationEnabled: true
                model: root.applications

                Accessible.role: Accessible.List
                Accessible.name: i18n("Categories")

                // Steps over the gaps between groups.
                Keys.onDownPressed: {
                    incrementCurrentIndex();
                    if (currentItem?.isSeparator) {
                        incrementCurrentIndex();
                    }
                }
                Keys.onUpPressed: {
                    if (currentIndex === 0) {
                        search.forceActiveFocus();
                        return;
                    }
                    decrementCurrentIndex();
                    if (currentItem?.isSeparator) {
                        decrementCurrentIndex();
                    }
                }
                Keys.onRightPressed: (root.home ? favoritesGrid : applicationList).forceActiveFocus()

                delegate: Item {
                    id: category

                    required property int index
                    required property string display
                    required property bool isSeparator

                    width: ListView.view.width
                    height: isSeparator ? 8 : Math.round(34 * Tokens.scale)
                    enabled: !isSeparator

                    Accessible.role: Accessible.ListItem
                    Accessible.name: title.text

                    PressArea {
                        anchors.fill: parent
                        keyboardFocus: category.ListView.isCurrentItem && categories.activeFocus
                        selected: category.ListView.isCurrentItem
                        onPressed: categories.currentIndex = category.index
                    }

                    Label {
                        id: title

                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 8
                        color: category.ListView.isCurrentItem ? Tokens.text : Tokens.textSecondary
                        font.weight: Font.Medium
                        text: category.index === 0 ? i18n("Home") : category.display
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 8
                visible: root.home

                Heading {
                    Layout.leftMargin: 10
                    text: i18n("Favorites")
                }

                GridView {
                    id: favoritesGrid

                    signal openMenu(Item item)

                    function start(index) {
                        if (model.trigger(index, "", null)) {
                            root.close();
                        }
                    }

                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(3, Math.max(1, Math.ceil(count / 5))) * cellHeight
                    activeFocusOnTab: true
                    boundsBehavior: Flickable.StopAtBounds
                    cellHeight: Math.round(96 * Tokens.scale)
                    cellWidth: Math.floor(width / 5)
                    clip: true
                    keyNavigationEnabled: true
                    model: root.favorites

                    delegate: AppTile {}

                    onOpenMenu: item => menu.show(item)
                    Keys.onReturnPressed: start(currentIndex)
                    Keys.onEnterPressed: start(currentIndex)
                    Keys.onLeftPressed: event => {
                        if (currentIndex % 5 === 0) {
                            categories.forceActiveFocus();
                        } else {
                            event.accepted = false;
                        }
                    }
                }

                Heading {
                    Layout.leftMargin: 10
                    Layout.topMargin: 8
                    text: i18n("Recent")
                    visible: recentList.count > 0
                }

                AppList {
                    id: recentList

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    activeFocusOnTab: true
                    model: recent
                    onOpenMenu: item => menu.show(item)
                    onStarted: root.close()
                }
            }

            AppList {
                id: applicationList

                Layout.fillWidth: true
                Layout.fillHeight: true
                activeFocusOnTab: true
                model: root.home ? null : root.applications.modelForRow(categories.currentIndex)
                visible: !root.home
                onOpenMenu: item => menu.show(item)
                onStarted: root.close()
                Keys.onLeftPressed: categories.forceActiveFocus()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Tokens.border
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 4

            Item {
                Layout.fillWidth: true
            }

            Repeater {
                model: system

                delegate: QuietButton {
                    required property int index
                    required property var model

                    icon: model.decoration + "-symbolic"
                    text: model.display
                    visible: ["lock-screen", "logout", "suspend", "reboot", "shutdown"].includes(model.favoriteId)
                    onClicked: {
                        root.close();
                        system.trigger(index, "", null);
                    }
                }
            }
        }
    }
}
