pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kitemmodels as KItemModels
import org.kde.plasma.networkmanagement as PlasmaNM
import org.lukos.ui

// The Wi-Fi networks in range. Choosing a new one asks for its password here.
ColumnLayout {
    id: root

    required property var handler
    property string asking: ""
    property string failure: ""

    signal closed
    signal settingsRequested

    spacing: 8

    onVisibleChanged: {
        asking = "";
        failure = "";
        if (visible) {
            back.forceActiveFocus();
            handler.requestScan("");
        }
    }

    Connections {
        target: root.handler

        function onConnectionActivationFailed(connectionPath, message) {
            root.failure = message;
        }
    }

    Timer {
        interval: 10000
        repeat: true
        running: root.visible
        onTriggered: root.handler.requestScan("")
    }

    RowLayout {
        Layout.fillWidth: true

        QuietButton {
            id: back

            icon: "go-previous-symbolic"
            text: i18n("Wi-Fi")
            onClicked: root.closed()
        }

        Item {
            Layout.fillWidth: true
        }

        QuietButton {
            text: i18n("Network settings")
            onClicked: root.settingsRequested()
        }
    }

    Label {
        Layout.fillWidth: true
        color: Tokens.error
        text: root.failure
        visible: text.length > 0
        wrapMode: Text.WordWrap
    }

    ListView {
        id: list

        Layout.fillWidth: true
        Layout.fillHeight: true
        activeFocusOnTab: true
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        highlightMoveDuration: 0
        keyNavigationEnabled: true

        model: KItemModels.KSortFilterProxyModel {
            filterRoleName: "Type"
            filterRowCallback: (row, parent) => sourceModel.data(sourceModel.index(row, 0, parent), filterRole) === PlasmaNM.Enums.Wireless
            sourceModel: PlasmaNM.AppletProxyModel {
                sourceModel: PlasmaNM.NetworkModel {}
            }
        }

        Label {
            anchors.centerIn: parent
            color: Tokens.textSecondary
            text: root.handler.scanning ? i18n("Searching for networks…") : i18n("No networks found")
            visible: list.count === 0
        }

        delegate: Item {
            id: item

            required property int index
            required property var model
            readonly property bool known: (model.Uuid ?? "").length > 0
            readonly property bool active: model.ConnectionState === PlasmaNM.Enums.Activated
            readonly property bool open: model.SecurityType === PlasmaNM.Enums.NoneSecurity || model.SecurityType === PlasmaNM.Enums.OWE
            readonly property bool simplePassword: [PlasmaNM.Enums.StaticWep, PlasmaNM.Enums.WpaPsk, PlasmaNM.Enums.Wpa2Psk, PlasmaNM.Enums.SAE].includes(model.SecurityType)
            readonly property bool asking: root.asking === model.ItemUniqueName

            function choose() {
                root.failure = "";
                if (active) {
                    root.handler.deactivateConnection(model.ConnectionPath, model.DevicePath);
                } else if (known) {
                    root.handler.activateConnection(model.ConnectionPath, model.DevicePath, model.SpecificPath);
                } else if (open) {
                    root.handler.addAndActivateConnection(model.DevicePath, model.SpecificPath, "");
                } else if (simplePassword) {
                    root.asking = asking ? "" : model.ItemUniqueName;
                } else {
                    // Company networks need more than a password.
                    root.settingsRequested();
                }
            }

            width: ListView.view.width
            height: row.height + (asking ? entry.height + 8 : 0)

            Accessible.role: Accessible.ListItem
            Accessible.name: name.text
            Accessible.description: state.text

            Keys.onReturnPressed: choose()
            Keys.onSpacePressed: choose()

            Item {
                id: row

                width: parent.width
                height: Math.round(48 * Tokens.scale)

                PressArea {
                    anchors.fill: parent
                    keyboardFocus: item.ListView.isCurrentItem && item.activeFocus
                    onClicked: item.choose()
                }

                Kirigami.Icon {
                    id: strength

                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: 16
                    height: 16
                    animated: false
                    color: item.active ? Tokens.accent : Tokens.text
                    isMask: true
                    source: {
                        const signal = item.model.Signal ?? 0;
                        const level = signal > 80 ? "excellent" : signal > 55 ? "good" : signal > 30 ? "ok" : signal > 5 ? "weak" : "none";
                        return `network-wireless-signal-${level}-symbolic`;
                    }
                }

                Column {
                    anchors.left: strength.right
                    anchors.leftMargin: 12
                    anchors.right: lock.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter

                    Label {
                        id: name

                        width: parent.width
                        font.weight: Font.Medium
                        text: item.model.ItemUniqueName ?? ""
                    }

                    Label {
                        id: state

                        width: parent.width
                        color: Tokens.textSecondary
                        font.pixelSize: Tokens.captionSize
                        text: item.active ? i18n("Connected") : item.model.ConnectionState === PlasmaNM.Enums.Activating ? i18n("Connecting…") : item.known ? i18n("Saved") : item.open ? i18n("Open, anyone nearby can listen in") : ""
                        visible: text.length > 0
                    }
                }

                Kirigami.Icon {
                    id: lock

                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: 16
                    height: 16
                    color: Tokens.textSecondary
                    isMask: true
                    source: "lock-symbolic"
                    visible: !item.open
                }
            }

            PasswordEntry {
                id: entry

                anchors.top: row.bottom
                width: parent.width
                visible: item.asking
                onVisibleChanged: {
                    if (visible) {
                        forceActiveFocus();
                    }
                }
                onSubmitted: password => {
                    root.handler.addAndActivateConnection(item.model.DevicePath, item.model.SpecificPath, password);
                    root.asking = "";
                }
            }
        }
    }
}
