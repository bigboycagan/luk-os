import QtQuick

Label {
    color: Tokens.textSecondary
    font.letterSpacing: Tokens.captionSize * @type.caption.tracking@
    font.pixelSize: Tokens.captionSize
    font.weight: Font.DemiBold

    Accessible.role: Accessible.Heading
    Accessible.name: text
}
