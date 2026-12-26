pragma ComponentBehavior: Bound

import QtQuick
import org.lukos.ui

// One question at a time, with the way back always in the same place.
FocusScope {
    id: root

    required property var choices
    property int current: 0
    readonly property var steps: [region, disk, account, encryption, summary]
    readonly property bool asking: !Installer.running && Installer.step !== "done"

    signal languageChosen(string language)

    function start(): void {
        Installer.install({
            disk: choices.disk,
            user: choices.user,
            name: choices.name.trim(),
            password: choices.password,
            hostname: choices.hostname,
            language: choices.language,
            keyboard: choices.keyboard,
            timezone: choices.timezone,
            passphrase: choices.encrypt ? choices.passphrase : ""
        });
    }

    Loader {
        id: page

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: footer.top
        anchors.bottomMargin: 16
        focus: true
        sourceComponent: Installer.running || Installer.error.length > 0 ? progress : Installer.step === "done" ? finished : root.steps[root.current]
    }

    Item {
        id: footer

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 24
        height: Math.round(40 * Tokens.scale)

        QuietButton {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: i18n("Back")
            visible: root.asking && root.current > 0 && Installer.error.length === 0
            onClicked: root.current--
        }

        QuietButton {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: i18n("Back to the choices")
            visible: root.asking && Installer.error.length > 0
            onClicked: {
                Installer.clearError();
                Installer.findDisks();
            }
        }

        AccentButton {
            objectName: "next"
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            enabled: page.item?.complete ?? false
            opacity: enabled ? 1 : 0.4
            text: root.current === root.steps.length - 1 ? i18n("Install") : i18n("Continue")
            visible: root.asking && Installer.error.length === 0
            onClicked: root.current === root.steps.length - 1 ? root.start() : root.current++
        }

        AccentButton {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: i18n("Restart")
            visible: Installer.step === "done"
            onClicked: Installer.restart()
        }
    }

    Component {
        id: region

        RegionPage {
            choices: root.choices
            onLanguageChosen: language => root.languageChosen(language)
        }
    }

    Component {
        id: disk

        DiskPage {
            choices: root.choices
        }
    }

    Component {
        id: account

        AccountPage {
            choices: root.choices
        }
    }

    Component {
        id: encryption

        EncryptionPage {
            choices: root.choices
        }
    }

    Component {
        id: summary

        SummaryPage {
            choices: root.choices
        }
    }

    Component {
        id: progress

        ProgressPage {}
    }

    Component {
        id: finished

        FinishedPage {}
    }
}
