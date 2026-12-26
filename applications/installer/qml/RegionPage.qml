pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import org.lukos.ui

Page {
    id: root

    required property var choices
    readonly property bool complete: Installer.timeZones.includes(choices.timezone)

    signal languageChosen(string language)

    title: i18n("Language and region")

    Card {
        heading: i18n("Language")

        Segments {
            Layout.fillWidth: true
            name: i18n("Language")
            options: [
                { value: "tr_TR.UTF-8", text: "Türkçe" },
                { value: "en_US.UTF-8", text: "English" }
            ]
            value: root.choices.language
            onChosen: value => root.languageChosen(value)
        }
    }

    Card {
        heading: i18n("Keyboard")

        Segments {
            Layout.fillWidth: true
            name: i18n("Keyboard")
            options: [
                { value: "tr", text: i18n("Turkish Q") },
                { value: "tr-f", text: i18n("Turkish F") },
                { value: "us", text: i18n("US") },
                { value: "gb", text: i18n("UK") },
                { value: "de", text: i18n("German") }
            ]
            value: root.choices.keyboard
            onChosen: value => {
                root.choices.keyboard = value;
                Installer.useKeyboard(value);
            }
        }

        Field {
            label: i18n("Try it here")
        }
    }

    Card {
        heading: i18n("Time zone")

        SearchField {
            id: zone

            Layout.fillWidth: true
            placeholder: root.choices.timezone.replace("_", " ")
        }

        ListView {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, Math.round(180 * Tokens.scale))
            clip: true
            model: zone.text.trim().length === 0 ? [] : Installer.timeZones.filter(name => name.toLowerCase().includes(zone.text.trim().toLowerCase().replace(" ", "_")))
            visible: count > 0

            delegate: NavigationItem {
                required property string modelData

                width: ListView.view.width
                selected: modelData === root.choices.timezone
                text: modelData.replace("_", " ")
                onChosen: {
                    root.choices.timezone = modelData;
                    zone.text = "";
                }
            }
        }
    }
}
