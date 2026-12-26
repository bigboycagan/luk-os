pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import org.lukos.ui

Controls.ApplicationWindow {
    id: root

    readonly property var pages: [
        { id: "overview", name: i18n("Overview"), icon: "computer-symbolic", source: "OverviewPage.qml" },
        { id: "performance", name: i18n("Performance"), icon: "speedometer-symbolic", source: "PerformancePage.qml" },
        { id: "gaming", name: i18n("Gaming"), icon: "input-gamepad-symbolic", source: "GamingPage.qml" },
        { id: "updates", name: i18n("Updates"), icon: "system-software-update-symbolic", source: "UpdatesPage.qml" },
        { id: "security", name: i18n("Security"), icon: "security-high-symbolic", source: "SecurityPage.qml" }
    ]
    property string openPage
    property int current: Math.max(0, pages.findIndex(page => page.id === openPage))

    title: i18n("Control Center")
    visible: true
    width: Math.round(940 * Tokens.scale)
    height: Math.round(680 * Tokens.scale)
    minimumWidth: Math.round(720 * Tokens.scale)
    minimumHeight: Math.round(480 * Tokens.scale)
    color: Tokens.background

    Rectangle {
        id: sidebar

        width: Math.round(208 * Tokens.scale)
        height: parent.height
        color: Tokens.surface

        Column {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 4

            Repeater {
                model: root.pages

                delegate: NavigationItem {
                    required property int index
                    required property var modelData

                    width: parent.width
                    focus: index === 0
                    icon: modelData.icon
                    selected: root.current === index
                    text: modelData.name
                    onChosen: root.current = index
                }
            }
        }
    }

    Loader {
        anchors.left: sidebar.right
        anchors.right: parent.right
        height: parent.height
        source: root.pages[root.current].source
        onLoaded: item.title = Qt.binding(() => root.pages[root.current].name)
    }
}
