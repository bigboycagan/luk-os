import QtQuick
import QtQuick.Layouts
import org.lukos.ui

Rectangle {
    id: root

    property alias heading: heading.text
    default property alias content: column.data

    Layout.fillWidth: true
    implicitHeight: column.implicitHeight + 32
    radius: Tokens.cardRadius
    color: Tokens.surface

    ColumnLayout {
        id: column

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 16
        spacing: 12

        Heading {
            id: heading

            Layout.fillWidth: true
            visible: text.length > 0
        }
    }
}
