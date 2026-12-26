import QtQuick

Label {
    color: Tokens.textSecondary
    font.letterSpacing: font.pixelSize * @type.caption.tracking@
    font.pixelSize: Tokens.captionSize
    font.weight: Font.DemiBold

    Accessible.role: Accessible.Heading
    Accessible.name: text
}
