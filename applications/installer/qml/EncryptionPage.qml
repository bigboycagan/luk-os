import QtQuick
import QtQuick.Layouts
import org.lukos.ui

Page {
    id: root

    required property var choices
    readonly property bool complete: !choices.encrypt || (choices.passphrase.length >= 8 && choices.passphrase === choices.passphraseAgain)

    title: i18n("Encryption")

    Card {
        Segments {
            Layout.fillWidth: true
            name: i18n("Encryption")
            options: [
                { value: true, text: i18n("Encrypt LUK OS") },
                { value: false, text: i18n("Do not encrypt") }
            ]
            value: root.choices.encrypt
            onChosen: value => root.choices.encrypt = value
        }

        Note {
            text: root.choices.encrypt ? i18n("Nobody can read your files without this password, even with the disk in another computer. It is asked at every start. If you forget it, your files cannot be recovered.") : i18n("Anyone who gets hold of the computer can read your files on LUK OS.")
        }
    }

    Card {
        visible: root.choices.encrypt

        Field {
            hint: i18n("At least 8 characters. A few words are easier to remember and harder to guess.")
            label: i18n("Encryption password")
            secret: true
            text: root.choices.passphrase
            onEdited: text => root.choices.passphrase = text
        }

        Field {
            label: i18n("Encryption password again")
            problem: root.choices.passphraseAgain.length > 0 && root.choices.passphrase !== root.choices.passphraseAgain ? i18n("The passwords are not the same.") : ""
            secret: true
            text: root.choices.passphraseAgain
            onEdited: text => root.choices.passphraseAgain = text
        }
    }
}
