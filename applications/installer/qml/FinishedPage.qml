import QtQuick
import QtQuick.Layouts
import org.lukos.ui

Page {
    title: Installer.preparedOnly ? i18n("One more step") : i18n("LUK OS is installed")

    Card {
        heading: i18n("Write this code down")
        visible: Installer.secureBootCode.length > 0

        Label {
            font.features: { "tnum": 1 }
            font.letterSpacing: 4
            font.pixelSize: Tokens.titleSize
            font.weight: Font.DemiBold
            text: Installer.secureBootCode
        }

        Note {
            text: i18n("A blue screen appears once after the restart. Choose Enroll MOK, Continue, Yes, type this code and choose Reboot. That lets Secure Boot accept LUK OS, and Secure Boot stays on.")
        }

        Note {
            text: i18n("Until that is done, LUK OS does not start. If you left the blue screen without it, start this stick again and choose Prepare Secure Boot again.")
        }
    }

    Card {
        heading: i18n("How to start LUK OS")

        Note {
            text: i18n("Take the stick out when the screen goes dark. Windows starts by default. To start LUK OS, open the boot menu of the computer, often with F12, and choose LUK OS. In Windows you can also use Settings > System > Recovery > Advanced startup > Use a device.")
        }
    }
}
