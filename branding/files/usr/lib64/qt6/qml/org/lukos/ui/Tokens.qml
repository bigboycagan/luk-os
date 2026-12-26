pragma Singleton

import QtQuick
import org.kde.kirigami as Kirigami

QtObject {
    readonly property color background: "@color.background@"
    readonly property color surface: "@color.surface@"
    readonly property color surfaceRaised: "@color.surfaceRaised@"
    readonly property color border: "@color.border@"
    readonly property color text: "@color.text@"
    readonly property color textSecondary: "@color.textSecondary@"
    readonly property color accent: "@color.accent@"
    readonly property color textOnAccent: "@color.onAccent@"
    readonly property color success: "@color.success@"
    readonly property color warning: "@color.warning@"
    readonly property color error: "@color.error@"

    // Laid over whatever is behind, so that it works on translucent surfaces.
    readonly property color hover: Qt.alpha(text, 0.07)
    readonly property color selected: Qt.alpha(text, 0.12)

    readonly property int radius: @radius.control@
    readonly property int cardRadius: @radius.card@

    // The person's text size scales everything that holds text.
    readonly property real scale: Kirigami.Theme.defaultFont.pixelSize > 0
        ? Math.max(1, Kirigami.Theme.defaultFont.pixelSize / 13)
        : 1
    readonly property int bodySize: Math.round(@type.body.size@ * scale)
    readonly property int captionSize: Math.round(@type.caption.size@ * scale)
    readonly property int titleSize: Math.round(@type.title.size@ * scale)

    // Plasma sets this to nearly zero when animations are turned off.
    readonly property bool reducedMotion: Kirigami.Units.longDuration <= 1
    readonly property real pressScale: reducedMotion ? 1 : @motion.pressScale@
}
