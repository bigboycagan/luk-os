import QtQuick
import QtTest
import org.lukos.installer
import org.lukos.test

// Goes through the whole installer with a mouse and a keyboard.
Item {
    width: 760
    height: 660

    QtObject {
        id: answers

        property string language: "en_US.UTF-8"
        property string keyboard: "us"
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

    Wizard {
        id: wizard

        anchors.fill: parent
        choices: answers
    }

    TestCase {
        name: "Wizard"
        when: windowShown

        function find(item: Item, text: string): Item {
            if (item.visible && item.text === text) {
                return item;
            }
            for (const child of item.children) {
                const found = find(child, text);
                if (found) {
                    return found;
                }
            }
            return null;
        }

        function click(text: string): void {
            let item;
            tryVerify(() => item = find(wizard, text), 5000, `“${text}” is shown`);
            mouseClick(item);
        }

        function next(enabled: bool): void {
            const button = findChild(wizard, "next");
            compare(button.enabled, enabled);
            mouseClick(button);
        }

        // The line below the label.
        function write(label: string, text: string): void {
            const item = find(wizard, label);
            verify(item, label);
            mouseClick(item, 20, item.height + 26);
            for (const letter of text) {
                keyClick(letter);
            }
        }

        function test_install(): void {
            Installer.findDisks();
            verify(find(wizard, "Language and region"));
            next(true);

            click("Full disk");
            next(false);
            click("Test disk");
            next(true);

            next(false);
            write("Your name", "Cagan Y");
            write("Password", "password1");
            write("Password again", "password2");
            next(false);
            verify(find(wizard, "The passwords are not the same."));
            keyClick(Qt.Key_Backspace);
            keyClick("1");
            next(true);

            next(false);
            write("Encryption password", "a few words");
            write("Encryption password again", "a few words");
            next(true);

            verify(find(wizard, "What happens to Windows"));
            compare(Setup.received, "");
            next(true);

            tryVerify(() => find(wizard, "12345678"), 5000, "the code is shown");
            const received = JSON.parse(Setup.received);
            compare(received.disk, "/dev/test");
            compare(received.user, "cagan");
            compare(received.name, "Cagan Y");
            compare(received.password, "password1");
            compare(received.passphrase, "a few words");
            compare(Object.keys(received).length, 9);
        }
    }
}
