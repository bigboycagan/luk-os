pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.lukos.ui

Page {
    id: root

    required property Store store
    required property string application
    readonly property var details: store.details(application)
    readonly property var present: store.installed.find(entry => entry.id === application)
    // From Flathub, for the version that would be installed.
    property var permissions: null
    property string sizeText
    property string offerProblem
    property bool confirming: false

    function size(bytes: real): string {
        return Qt.locale().formattedDataSize(bytes, 0, Locale.DataSizeTraditionalFormat);
    }

    function explain(permission: var): string {
        switch (permission.kind) {
        case "escape":
            return i18n("Can start programs outside its sandbox, so none of the limits hold it");
        case "all-files":
            return permission.detail === "read" ? i18n("Can read all your files") : i18n("Can read and change all your files");
        case "home-files":
            return permission.detail === "read" ? i18n("Can read everything in your home folder") : i18n("Can read and change everything in your home folder");
        case "bus":
            return i18n("Can talk to every other application and service");
        case "all-devices":
            return i18n("Can use all devices, such as cameras and USB sticks");
        case "x11":
            return i18n("Can see what you type in other older applications");
        case "folders":
            return i18n("Can use these folders: %1", permission.detail);
        case "network":
            return i18n("Uses the network");
        case "sound":
            return i18n("Plays sound and can use the microphone");
        case "controllers":
            return i18n("Uses game controllers");
        }
        return permission.kind;
    }

    backText: i18n("Back")
    title: details.name ?? application
    Component.onCompleted: store.requestOffer(application)

    Connections {
        target: root.store

        function onOffered(id, permissions, download, size) {
            if (id === root.application) {
                root.permissions = permissions;
                root.sizeText = i18n("%1 download, %2 on the disk", root.size(download), root.size(size));
            }
        }

        function onOfferFailed(id, reason) {
            if (id === root.application) {
                root.offerProblem = reason;
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 20

        AppIcon {
            size: 80
            source: root.details.icon ?? ""
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Label {
                Layout.fillWidth: true
                elide: Text.ElideNone
                text: root.details.summary ?? i18n("Flathub does not list this application.")
                wrapMode: Text.WordWrap
            }

            Label {
                Layout.fillWidth: true
                color: Tokens.textSecondary
                font.pixelSize: Tokens.captionSize
                text: root.details.verified ? i18n("%1, checked by Flathub", root.details.developer) : i18n("%1, not checked by Flathub: somebody else may have packaged it", root.details.developer || i18n("Unknown developer"))
                visible: root.details.id !== undefined
            }
        }

        AppActions {
            application: root.application
            installed: root.present !== undefined
            store: root.store
            updatable: root.present?.update ?? false
            visible: root.details.id !== undefined || installed
            onRemoveRequested: root.confirming = true
        }
    }

    Card {
        visible: root.confirming && root.present !== undefined

        Note {
            text: i18n("Remove %1? The files that it saved in your home folder stay.", root.title)
        }

        RowLayout {
            Layout.leftMargin: -10

            QuietButton {
                text: i18n("Remove")
                onClicked: {
                    root.confirming = false;
                    root.store.remove(root.application);
                }
            }

            QuietButton {
                text: i18n("Keep")
                onClicked: root.confirming = false
            }
        }
    }

    ListView {
        Layout.fillWidth: true
        implicitHeight: Math.round(260 * Tokens.scale)
        clip: true
        model: root.details.pictures ?? []
        orientation: ListView.Horizontal
        spacing: 12
        visible: count > 0

        delegate: Rectangle {
            required property string modelData

            width: picture.status === Image.Ready ? picture.width : height * 1.6
            height: ListView.view.height
            radius: Tokens.radius
            color: Tokens.surface

            Image {
                id: picture

                height: parent.height
                asynchronous: true
                fillMode: Image.PreserveAspectFit
                mipmap: true
                source: parent.modelData
            }
        }
    }

    Card {
        heading: i18n("What it may do")

        Note {
            text: root.offerProblem.length > 0 ? root.offerProblem : i18n("Asking Flathub…")
            visible: root.permissions === null
        }

        Note {
            text: i18n("Nothing outside its own space.")
            visible: root.permissions !== null && root.permissions.length === 0
        }

        Repeater {
            model: root.permissions ?? []

            delegate: Note {
                required property var modelData

                color: modelData.broad ? Tokens.warning : Tokens.text
                text: root.explain(modelData)
            }
        }
    }

    Card {
        heading: i18n("Description")

        Note {
            color: Tokens.text
            text: root.details.description ?? ""
            textFormat: Text.StyledText
            visible: text.length > 0
        }

        InfoRow {
            name: i18n("Size")
            value: root.sizeText
        }

        InfoRow {
            name: i18n("Installed version")
            value: root.present?.version ?? ""
        }

        InfoRow {
            name: i18n("License")
            value: root.details.openSource ? i18n("Open source, %1", root.details.license) : i18n("Not open source")
        }

        QuietButton {
            Layout.leftMargin: -10
            icon: "globe-symbolic"
            text: i18n("Website")
            visible: (root.details.homepage ?? "").startsWith("https://")
            onClicked: Qt.openUrlExternally(root.details.homepage)
        }
    }
}
