import QtQuick

// The login screen. Everything sits on one left-aligned column, away from the
// lit edge of the wallpaper.
Rectangle {
    id: root

    readonly property int margin: Math.round(width * 0.09)
    readonly property bool chooseByTyping: users.count === 0
    readonly property string userName: chooseByTyping ? nameField.text : users.currentName
    property int session: sessionModel.lastIndex
    property bool busy: false

    function login() {
        if (busy || userName.length === 0) {
            return;
        }
        message.text = "";
        busy = true;
        sddm.login(userName, password.text, session);
    }

    width: 1920
    height: 1200
    color: "@color.background@"

    LayoutMirroring.enabled: Qt.application.layoutDirection === Qt.RightToLeft
    LayoutMirroring.childrenInherit: true

    Component.onCompleted: (chooseByTyping ? nameField : password).forceActiveFocus()

    Connections {
        target: sddm

        function onLoginFailed() {
            root.busy = false;
            message.text = qsTr("That password did not work. Try again.");
            password.text = "";
            password.forceActiveFocus();
        }

        function onLoginSucceeded() {
            fade.to = 0;
            fade.start();
        }
    }

    Image {
        anchors.fill: parent
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        source: config.background
        sourceSize: Qt.size(root.width, root.height)
    }

    Item {
        id: content

        anchors.fill: parent
        opacity: 0

        Component.onCompleted: fade.start()

        OpacityAnimator {
            id: fade

            target: content
            to: 1
            duration: @motion.reducedMotionFadeMs@
        }

        Column {
            anchors.left: parent.left
            anchors.leftMargin: root.margin
            anchors.verticalCenter: parent.verticalCenter
            spacing: 24

            Column {
                spacing: 4

                Text {
                    id: clock

                    color: "@color.text@"
                    font.family: "@type.family@"
                    font.features: ({ "tnum": 1 })
                    font.letterSpacing: font.pixelSize * -0.03
                    font.pixelSize: 88
                    font.weight: Font.DemiBold
                }

                Text {
                    id: date

                    color: "@color.textSecondary@"
                    font.family: "@type.family@"
                    font.letterSpacing: font.pixelSize * -0.012
                    font.pixelSize: 20
                    font.weight: Font.Medium
                }

                Timer {
                    interval: 1000
                    repeat: true
                    running: true
                    triggeredOnStart: true
                    onTriggered: {
                        const now = new Date();
                        clock.text = now.toLocaleTimeString(Qt.locale(), Locale.ShortFormat);
                        date.text = now.toLocaleDateString(Qt.locale(), Locale.LongFormat);
                    }
                }
            }

            Item {
                width: 1
                height: 40
            }

            // One row for each person; the arrow keys and a click change it.
            ListView {
                id: users

                readonly property string currentName: currentItem ? currentItem.login : ""

                width: 320
                height: Math.min(contentHeight, 5 * 44)
                activeFocusOnTab: count > 1
                clip: true
                currentIndex: userModel.lastIndex
                interactive: contentHeight > height
                keyNavigationEnabled: true
                model: userModel
                visible: count > 0

                onCurrentIndexChanged: {
                    password.text = "";
                    message.text = "";
                }

                delegate: Item {
                    id: user

                    required property int index
                    required property string name
                    required property string realName
                    readonly property string login: name
                    readonly property bool selected: ListView.isCurrentItem

                    width: ListView.view.width
                    height: 44

                    Accessible.role: Accessible.RadioButton
                    Accessible.name: label.text
                    Accessible.checked: selected

                    Rectangle {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: 3
                        height: 20
                        radius: 1.5
                        color: users.activeFocus ? "@color.accent@" : "@color.text@"
                        visible: user.selected && users.count > 1
                    }

                    Text {
                        id: label

                        anchors.left: parent.left
                        anchors.leftMargin: users.count > 1 ? 14 : 0
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        color: user.selected ? "@color.text@" : "@color.textSecondary@"
                        elide: Text.ElideRight
                        font.family: "@type.family@"
                        font.letterSpacing: font.pixelSize * -0.012
                        font.pixelSize: 22
                        font.weight: Font.DemiBold
                        text: user.realName.length > 0 ? user.realName : user.name
                    }

                    MouseArea {
                        anchors.fill: parent
                        onPressed: users.currentIndex = user.index
                        onClicked: password.forceActiveFocus()
                    }
                }
            }

            InputField {
                id: nameField

                placeholder: qsTr("User name")
                visible: root.chooseByTyping
                onAccepted: password.forceActiveFocus()
            }

            Column {
                spacing: 12

                InputField {
                    id: password

                    echoMode: TextInput.Password
                    enabled: !root.busy
                    opacity: root.busy ? 0.5 : 1
                    placeholder: qsTr("Password")
                    onAccepted: root.login()
                }

                // Keeps its height, so that a message does not move the page.
                Text {
                    id: message

                    readonly property bool capsLock: keyboard.capsLock

                    height: 20
                    color: text.length > 0 ? "@color.error@" : "@color.warning@"
                    font.family: "@type.family@"
                    font.pixelSize: 14
                    font.weight: Font.Medium

                    Accessible.role: Accessible.AlertMessage
                    Accessible.name: text

                    Text {
                        color: "@color.warning@"
                        font: message.font
                        text: qsTr("Caps Lock is on")
                        visible: message.capsLock && message.text.length === 0
                    }
                }
            }
        }

        Row {
            anchors.left: parent.left
            anchors.leftMargin: root.margin - 12
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 40
            spacing: 8

            TextButton {
                text: qsTr("Shut down")
                visible: sddm.canPowerOff
                onClicked: sddm.powerOff()
            }

            TextButton {
                text: qsTr("Restart")
                visible: sddm.canReboot
                onClicked: sddm.reboot()
            }

            TextButton {
                text: qsTr("Sleep")
                visible: sddm.canSuspend
                onClicked: sddm.suspend()
            }
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 40
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 40
            spacing: 8

            TextButton {
                description: qsTr("Keyboard layout: %1").arg(text)
                text: visible ? keyboard.layouts[keyboard.currentLayout].longName : ""
                visible: keyboard.layouts.length > 1
                onClicked: keyboard.currentLayout = (keyboard.currentLayout + 1) % keyboard.layouts.length
            }

            // Shown only when there is a choice.
            TextButton {
                description: qsTr("Session: %1").arg(text)
                text: sessions.count > 0 && sessions.currentItem ? sessions.currentItem.name : ""
                visible: sessions.count > 1
                onClicked: root.session = (root.session + 1) % sessions.count
            }
        }

        // Gives access to the session names by index.
        ListView {
            id: sessions

            currentIndex: root.session
            height: 1
            model: sessionModel
            visible: false
            width: 1

            delegate: Item {
                required property string name
            }
        }
    }
}
