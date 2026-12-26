pragma ComponentBehavior: Bound

import QtQuick

// One choice out of a few that are all visible.
Rectangle {
    id: root

    // Objects with a value and a text.
    property var options: []
    property var value
    property string name

    signal chosen(var value)

    implicitHeight: Math.round(36 * Tokens.scale)
    radius: Tokens.radius
    color: Tokens.hover

    Accessible.role: Accessible.Grouping
    Accessible.name: name

    Row {
        id: row

        anchors.fill: parent
        anchors.margins: 3

        Repeater {
            id: repeater

            model: root.options

            delegate: Item {
                id: option

                required property int index
                required property var modelData
                readonly property bool current: modelData.value === root.value

                function choose() {
                    if (!current) {
                        root.chosen(modelData.value);
                    }
                }

                width: row.width / repeater.count
                height: row.height
                activeFocusOnTab: true

                Accessible.role: Accessible.RadioButton
                Accessible.name: modelData.text
                Accessible.checked: current
                Accessible.onPressAction: choose()

                Keys.onSpacePressed: choose()
                Keys.onReturnPressed: choose()
                Keys.onLeftPressed: nextItemInFocusChain(false).forceActiveFocus(Qt.BacktabFocusReason)
                Keys.onRightPressed: nextItemInFocusChain(true).forceActiveFocus(Qt.TabFocusReason)

                Rectangle {
                    anchors.fill: parent
                    radius: Tokens.radius - 3
                    color: option.current ? Tokens.accent : area.pressed ? Tokens.selected : area.containsMouse ? Tokens.hover : "transparent"
                    border.width: option.activeFocus ? 2 : 0
                    border.color: option.current ? Tokens.text : Tokens.accent
                }

                Label {
                    anchors.fill: parent
                    anchors.leftMargin: 6
                    anchors.rightMargin: 6
                    color: option.current ? Tokens.textOnAccent : Tokens.text
                    font.pixelSize: Tokens.captionSize
                    font.weight: Font.DemiBold
                    horizontalAlignment: Text.AlignHCenter
                    text: option.modelData.text
                }

                MouseArea {
                    id: area

                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: option.choose()
                }
            }
        }
    }
}
