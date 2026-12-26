import QtQuick
import QtQuick.Layouts
import org.lukos.ui

// Explanation in running text.
Label {
    Layout.fillWidth: true
    color: Tokens.textSecondary
    elide: Text.ElideNone
    lineHeight: 1.2
    wrapMode: Text.WordWrap
}
