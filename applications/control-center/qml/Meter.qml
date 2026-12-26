import QtQuick
import QtQuick.Layouts
import org.lukos.ui

// How much of something is in use, from 0 to 1.
Item {
    id: root

    property alias name: name.text
    property alias value: value.text
    property alias detail: detail.text
    property real level: 0

    Layout.fillWidth: true
    implicitHeight: column.implicitHeight

    Accessible.role: Accessible.StaticText
    Accessible.name: `${name.text}, ${value.text}, ${detail.text}`

    ColumnLayout {
        id: column

        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 6

        Heading {
            id: name

            Layout.fillWidth: true
        }

        Label {
            id: value

            Layout.fillWidth: true
            font.features: { "tnum": 1 }
            font.pixelSize: Tokens.titleSize
            font.weight: Font.DemiBold
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 4
            radius: 2
            color: Tokens.selected

            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, root.level))
                height: parent.height
                radius: parent.radius
                color: root.level > 0.9 ? Tokens.warning : Tokens.accent

                Behavior on width {
                    enabled: !Tokens.reducedMotion

                    NumberAnimation {
                        duration: 400
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }

        Label {
            id: detail

            Layout.fillWidth: true
            color: Tokens.textSecondary
            font.features: { "tnum": 1 }
            font.pixelSize: Tokens.captionSize
        }
    }
}
