import QtQuick

// SDDM only reads compiled Qt translations, so the few texts are kept here.
QtObject {
    readonly property bool turkish: Qt.locale().name.startsWith("tr")

    readonly property string wrongPassword: turkish ? "Parola doğru değil. Yeniden dene." : "That password did not work. Try again."
    readonly property string userName: turkish ? "Kullanıcı adı" : "User name"
    readonly property string password: turkish ? "Parola" : "Password"
    readonly property string capsLock: turkish ? "Caps Lock açık" : "Caps Lock is on"
    readonly property string shutDown: turkish ? "Kapat" : "Shut down"
    readonly property string restart: turkish ? "Yeniden başlat" : "Restart"
    readonly property string sleep: turkish ? "Uyku" : "Sleep"
    readonly property string keyboardLayout: turkish ? "Klavye düzeni: %1" : "Keyboard layout: %1"
    readonly property string session: turkish ? "Oturum: %1" : "Session: %1"
}
