import QtQuick
import org.kde.kirigami as Kirigami

// An application's picture from Flathub's list, or a plain one without it.
Kirigami.Icon {
    property int size: 48

    implicitWidth: size
    implicitHeight: size
    fallback: "application-x-executable"
    placeholder: "application-x-executable"
}
