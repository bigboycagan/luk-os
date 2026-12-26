pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import org.lukos.ui

Controls.ApplicationWindow {
    id: root

    // `category` is a name from the freedesktop.org menu specification.
    readonly property var places: [
        { name: i18n("Discover"), icon: "compass-symbolic" },
        { name: i18n("Games"), icon: "input-gamepad-symbolic", category: "Game" },
        { name: i18n("Development"), icon: "applications-development-symbolic", category: "Development" },
        { name: i18n("Internet"), icon: "globe-symbolic", category: "Network" },
        { name: i18n("Work"), icon: "applications-office-symbolic", category: "Office" },
        { name: i18n("Graphics"), icon: "applications-graphics-symbolic", category: "Graphics" },
        { name: i18n("Sound and video"), icon: "applications-multimedia-symbolic", category: "AudioVideo" },
        { name: i18n("Tools"), icon: "applications-utilities-symbolic", category: "Utility" },
        { name: i18n("Installed"), icon: "checkmark-symbolic" }
    ]
    property int current: 0
    // The page for developers has a list of all applications behind a button.
    property bool allForDevelopers: false
    readonly property bool forDevelopers: places[current].category === "Development" && !allForDevelopers
    // The application whose page covers the list; empty for none.
    property string application

    function go(index: int): void {
        search.text = "";
        application = "";
        allForDevelopers = false;
        current = index;
    }

    title: i18n("Store")
    visible: true
    width: Math.round(1080 * Tokens.scale)
    height: Math.round(740 * Tokens.scale)
    minimumWidth: Math.round(760 * Tokens.scale)
    minimumHeight: Math.round(500 * Tokens.scale)
    color: Tokens.background

    Store {
        id: store
    }

    Developer {
        id: developer
    }

    Shortcut {
        sequences: [StandardKey.Find]
        onActivated: search.forceActiveFocus()
    }

    Shortcut {
        enabled: root.application.length > 0
        sequences: [StandardKey.Cancel, StandardKey.Back]
        onActivated: root.application = ""
    }

    Rectangle {
        id: sidebar

        width: Math.round(220 * Tokens.scale)
        height: parent.height
        color: Tokens.surface

        SearchField {
            id: search

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 12
            focus: true
            placeholder: i18n("Search")
            onTextChanged: {
                if (text.length > 0) {
                    root.application = "";
                }
            }
        }

        Column {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: search.bottom
            anchors.margins: 12
            spacing: 4

            Repeater {
                model: root.places

                delegate: NavigationItem {
                    required property int index
                    required property var modelData

                    width: parent.width
                    icon: modelData.icon
                    selected: root.current === index && search.text.length === 0
                    text: modelData.name
                    onChosen: root.go(index)
                }
            }
        }
    }

    Item {
        anchors.left: sidebar.right
        anchors.right: parent.right
        height: parent.height

        Rectangle {
            id: notice

            readonly property var developerProblems: ({
                    "not-ready": i18n("Homebrew is still being prepared. Try again in a minute."),
                    "other-person": i18n("Only the first user of this computer can install languages here."),
                    remove: i18n("It could not be removed. Something else may need it.")
                })
            readonly property string problem: store.problem || (developer.problem.length > 0 ? developerProblems[developer.problem] ?? i18n("The installation stopped. Check the internet connection and try again.") : "")

            width: parent.width
            height: visible ? Math.max(message.implicitHeight + 24, 48) : 0
            color: Tokens.surfaceRaised
            visible: problem.length > 0

            Accessible.role: Accessible.AlertMessage
            Accessible.name: message.text

            Label {
                id: message

                anchors.left: parent.left
                anchors.leftMargin: 32
                anchors.right: close.left
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                color: Tokens.error
                elide: Text.ElideNone
                text: notice.problem
                wrapMode: Text.Wrap
            }

            QuietButton {
                id: close

                anchors.right: parent.right
                anchors.rightMargin: 22
                anchors.verticalCenter: parent.verticalCenter
                text: i18n("Close")
                onClicked: {
                    store.dismissProblem();
                    developer.dismissProblem();
                }
            }
        }

        // Stays loaded under an application's page, so going back returns to
        // the same place in the list.
        Loader {
            id: list

            anchors.top: notice.bottom
            anchors.bottom: parent.bottom
            width: parent.width
            visible: root.application.length === 0
            sourceComponent: {
                const searching = search.text.trim().length > 0;
                if (root.forDevelopers && !searching) {
                    return forDevelopers;
                }
                return !store.ready ? waiting : searching ? results : root.places[root.current].category ? category : root.current === 0 ? discover : installed;
            }
        }

        Loader {
            anchors.fill: list
            active: root.application.length > 0 && store.ready
            sourceComponent: AppPage {
                application: root.application
                store: store
                onBack: root.application = ""
            }
        }
    }

    Component {
        id: waiting

        Item {
            Note {
                anchors.centerIn: parent
                width: parent.width - 64
                horizontalAlignment: Text.AlignHCenter
                text: store.refreshing ? i18n("Getting the list of applications…") : i18n("The list of applications is not here yet. It comes from Flathub, so this needs the internet.")
            }

            QuietButton {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.verticalCenter
                anchors.topMargin: 48
                text: i18n("Try again")
                visible: !store.refreshing
                onClicked: store.refresh()
            }
        }
    }

    Component {
        id: discover

        DiscoverPage {
            store: store
            title: i18n("Discover")
            onChosen: id => root.application = id
        }
    }

    Component {
        id: forDevelopers

        DeveloperPage {
            developer: developer
            store: store
            title: i18n("Development")
            onAllRequested: root.allForDevelopers = true
            onChosen: id => root.application = id
        }
    }

    Component {
        id: category

        ListPage {
            applications: store.category(root.places[root.current].category)
            title: root.places[root.current].name
            onChosen: id => root.application = id
        }
    }

    Component {
        id: results

        ListPage {
            applications: store.search(search.text.trim())
            emptyText: i18n("Nothing found for “%1”", search.text.trim())
            title: i18n("Results")
            onChosen: id => root.application = id
        }
    }

    Component {
        id: installed

        InstalledPage {
            store: store
            title: i18n("Installed")
            onChosen: id => root.application = id
        }
    }
}
