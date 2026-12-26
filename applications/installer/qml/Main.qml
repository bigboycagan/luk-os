import QtQuick
import QtQuick.Controls as Controls
import org.lukos.ui

Controls.ApplicationWindow {
    id: root

    title: "LUK OS"
    visible: true
    width: Math.round(760 * Tokens.scale)
    height: Math.round(660 * Tokens.scale)
    minimumWidth: Math.round(640 * Tokens.scale)
    minimumHeight: Math.round(520 * Tokens.scale)
    color: Tokens.background

    // A half-written system would be left behind.
    onClosing: close => close.accepted = !Installer.running

    // What has been chosen so far. It outlives the pages, which are made again
    // when the language changes.
    QtObject {
        id: answers

        property string language: Qt.locale().name.startsWith("tr") ? "tr_TR.UTF-8" : "en_US.UTF-8"
        property string keyboard: Qt.locale().name.startsWith("tr") ? "tr" : "us"
        property string timezone: "Europe/Istanbul"
        property string disk
        property string name
        property string user
        property string password
        property string passwordAgain
        property string hostname: "luk-os"
        property bool encrypt: true
        property string passphrase
        property string passphraseAgain
    }

    Loader {
        id: wizard

        anchors.fill: parent
        focus: true
        sourceComponent: Wizard {
            choices: answers
            onLanguageChosen: language => {
                answers.language = language;
                Installer.useLanguage(language);
                wizard.active = false;
                wizard.active = true;
            }
        }
    }

    Component.onCompleted: {
        Installer.useKeyboard(answers.keyboard);
        Installer.findDisks();
    }
}
