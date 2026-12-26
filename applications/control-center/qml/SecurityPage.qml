import QtQuick
import org.lukos.ui

Page {
    Security {
        id: security
    }

    Updates {
        id: updates
    }

    SecurityItem {
        name: i18n("Disk encryption")
        state: security.encryption
        text: security.encryption === Security.Off ? i18n("Anyone who has the disk can read your files. Encryption can only be chosen while installing.") : security.encryption === Security.Unknown ? i18n("This could not be checked.") : i18n("Your files cannot be read without the password.")
    }

    SecurityItem {
        name: i18n("Firewall")
        state: security.firewall
        text: i18n("Blocks connections from the network that you did not ask for.")
    }

    SecurityItem {
        name: i18n("Secure Boot")
        state: security.secureBoot
        text: i18n("The computer only starts systems with a known signature. Changed in the computer's firmware settings.")
    }

    SecurityItem {
        name: i18n("Application limits")
        state: security.accessControl
        text: i18n("SELinux keeps a service that was broken into away from the rest of the system.")
    }

    SecurityItem {
        name: i18n("Automatic updates")
        state: updates.automatic ? Security.On : Security.Off
        text: i18n("Fixes are downloaded every day and used after a restart.")
    }
}
