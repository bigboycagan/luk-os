import QtQuick
import QtQuick.Controls as Controls
import org.lukos.ui

ListView {
    id: root

    // The highlight also shows while typing, when the search field has focus.
    property bool highlighted: activeFocus

    signal started
    signal openMenu(Item item)

    function start(index) {
        if (index >= 0 && index < count && model.trigger(index, "", null)) {
            started();
        }
    }

    boundsBehavior: Flickable.StopAtBounds
    clip: true
    currentIndex: 0
    highlightMoveDuration: 0
    keyNavigationEnabled: true
    reuseItems: true

    Controls.ScrollBar.vertical: Controls.ScrollBar {
        policy: root.contentHeight > root.height ? Controls.ScrollBar.AsNeeded : Controls.ScrollBar.AlwaysOff
    }

    Accessible.role: Accessible.List

    delegate: AppRow {}

    Keys.onReturnPressed: start(currentIndex)
    Keys.onEnterPressed: start(currentIndex)
}
