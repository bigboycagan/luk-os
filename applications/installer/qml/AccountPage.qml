import QtQuick
import org.lukos.ui

Page {
    id: root

    required property var choices
    readonly property bool userValid: /^[a-z][a-z0-9_-]{0,30}$/.test(choices.user)
    readonly property bool hostValid: /^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$/.test(choices.hostname)
    readonly property bool nameValid: choices.name.trim().length > 0 && !/[:,]/.test(choices.name)
    readonly property bool complete: nameValid && userValid && hostValid && choices.password.length >= 8 && choices.password === choices.passwordAgain

    title: i18n("Your account")

    Card {
        Field {
            label: i18n("Your name")
            problem: root.choices.name.length > 0 && !root.nameValid ? i18n("A name cannot contain a colon or a comma.") : ""
            text: root.choices.name
            onEdited: text => {
                // Follows the name until the person writes their own.
                if (root.choices.user === Installer.userNameFor(root.choices.name)) {
                    root.choices.user = Installer.userNameFor(text);
                }
                root.choices.name = text;
            }
        }

        Field {
            hint: i18n("Used for your folder and in the terminal.")
            label: i18n("User name")
            problem: root.choices.user.length > 0 && !root.userValid ? i18n("Use small letters a to z, digits, - and _, starting with a letter.") : ""
            text: root.choices.user
            onEdited: text => root.choices.user = text
        }
    }

    Card {
        Field {
            hint: i18n("At least 8 characters. It is also asked when you change the system.")
            label: i18n("Password")
            secret: true
            text: root.choices.password
            onEdited: text => root.choices.password = text
        }

        Field {
            label: i18n("Password again")
            problem: root.choices.passwordAgain.length > 0 && root.choices.password !== root.choices.passwordAgain ? i18n("The passwords are not the same.") : ""
            secret: true
            text: root.choices.passwordAgain
            onEdited: text => root.choices.passwordAgain = text
        }
    }

    Card {
        Field {
            hint: i18n("How other devices on the network see it.")
            label: i18n("Name of the computer")
            problem: root.hostValid ? "" : i18n("Use small letters a to z, digits and -.")
            text: root.choices.hostname
            onEdited: text => root.choices.hostname = text
        }
    }
}
