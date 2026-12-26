import QtQuick

// A quiet button: text only, with a surface that appears on hover, press and
// keyboard focus.
FocusScope {
    id: root

    property alias text: label.text
    property string description: text

    signal clicked

    activeFocusOnTab: true
    implicitWidth: label.implicitWidth + 24
    implicitHeight: 36

    Accessible.role: Accessible.Button
    Accessible.name: description
    Accessible.onPressAction: clicked()

    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    Keys.onSpacePressed: clicked()

    Rectangle {
        anchors.fill: parent
        radius: @radius.control@
        color: "@color.surfaceRaised@"
        opacity: mouse.pressed ? 1 : mouse.containsMouse || root.activeFocus ? 0.7 : 0
        border.width: root.activeFocus ? 2 : 0
        border.color: "@color.accent@"

        // Appears at once and leaves softly.
        Behavior on opacity {
            enabled: !mouse.pressed

            NumberAnimation {
                duration: 120
            }
        }
    }

    Text {
        id: label

        anchors.centerIn: parent
        color: "@color.text@"
        font.family: "@type.family@"
        font.pixelSize: @type.body.size@
        font.weight: Font.Medium
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        onPressed: root.forceActiveFocus(Qt.MouseFocusReason)
        onClicked: root.clicked()
    }
}
