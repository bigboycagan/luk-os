import QtQuick

// Same background, logo and position as the boot screen, so that starting up
// reads as one continuous picture.
Rectangle {
    id: root

    property int stage

    color: "@color.background@"

    onStageChanged: {
        if (stage === 6) {
            fadeOut.start();
        }
    }

    Image {
        id: logo

        anchors.centerIn: parent
        width: 112
        height: 112
        source: "file:///usr/share/icons/hicolor/scalable/apps/luk-os-logo.svg"
        sourceSize: Qt.size(width, height)
    }

    OpacityAnimator {
        id: fadeOut

        target: logo
        from: 1
        to: 0
        duration: @motion.reducedMotionFadeMs@
    }
}
