import QtQuick
import org.kde.kirigami as Kirigami

// A wide slider with its icon inside. The value follows the pointer directly.
Item {
    id: root

    property real value: 0
    property real minimum: 0
    property real maximum: 1
    property real step: (maximum - minimum) / 20
    property string name
    property alias icon: icon.source
    readonly property real position: maximum > minimum ? Math.max(0, Math.min(1, (value - minimum) / (maximum - minimum))) : 0

    signal moved(real value)
    signal iconClicked

    function set(value) {
        moved(Math.max(minimum, Math.min(maximum, value)));
    }

    activeFocusOnTab: true
    implicitHeight: Math.round(40 * Tokens.scale)

    Accessible.role: Accessible.Slider
    Accessible.name: name
    Accessible.onIncreaseAction: set(value + step)
    Accessible.onDecreaseAction: set(value - step)

    Keys.onRightPressed: set(value + step)
    Keys.onUpPressed: set(value + step)
    Keys.onLeftPressed: set(value - step)
    Keys.onDownPressed: set(value - step)

    Rectangle {
        id: track

        anchors.fill: parent
        radius: Tokens.radius
        color: Tokens.hover

        Rectangle {
            // Never narrower than the icon, which stays readable at zero.
            width: height + (parent.width - height) * root.position
            height: parent.height
            radius: parent.radius
            color: Tokens.selected
        }

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: "transparent"
            border.width: root.activeFocus ? 2 : 0
            border.color: Tokens.accent
        }
    }

    MouseArea {
        id: area

        property bool onIcon: false
        property real grabOffset: 0
        readonly property real travel: width - height

        function follow(x) {
            root.set(root.minimum + (x - grabOffset - height) / travel * (root.maximum - root.minimum));
        }

        anchors.fill: parent
        preventStealing: true
        onPressed: event => {
            onIcon = event.x < height;
            if (onIcon) {
                return;
            }
            const end = height + travel * root.position;
            // Near the end of the bar it is picked up where it is.
            grabOffset = Math.abs(event.x - end) < 16 ? event.x - end : 0;
            follow(event.x);
        }
        onPositionChanged: event => {
            if (!onIcon) {
                follow(event.x);
            }
        }
        onClicked: {
            if (onIcon) {
                root.iconClicked();
            }
        }
        onWheel: event => root.set(root.value + root.step * Math.sign(event.angleDelta.y))
    }

    Kirigami.Icon {
        id: icon

        x: (track.height - width) / 2
        anchors.verticalCenter: parent.verticalCenter
        width: 16
        height: 16
        animated: false
        color: Tokens.text
        isMask: true
    }

    Label {
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        color: Tokens.textSecondary
        font.features: ({ "tnum": 1 })
        font.pixelSize: Tokens.captionSize
        text: Math.round(root.value / root.maximum * 100)
    }
}
