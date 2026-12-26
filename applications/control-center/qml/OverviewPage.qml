import QtQuick
import QtQuick.Layouts
import org.lukos.ui

Page {
    id: root

    function size(bytes: real): string {
        return Qt.locale().formattedDataSize(bytes, 1, Locale.DataSizeTraditionalFormat);
    }

    function degrees(value: int): string {
        return value > 0 ? i18n("%1 °C", value) : "";
    }

    Sensors {
        id: sensors

        active: root.Window.window?.active ?? false
    }

    GridLayout {
        Layout.fillWidth: true
        columnSpacing: 16
        columns: 2
        rowSpacing: 16
        uniformCellWidths: true

        Card {
            Meter {
                name: i18n("Processor")
                level: sensors.cpuUsage
                value: i18n("%1 %", Math.round(sensors.cpuUsage * 100))
                detail: root.degrees(sensors.cpuTemperature)
            }
        }

        Card {
            Meter {
                name: i18n("Memory")
                level: sensors.memoryTotal > 0 ? sensors.memoryUsed / sensors.memoryTotal : 0
                value: root.size(sensors.memoryUsed)
                detail: i18n("of %1", root.size(sensors.memoryTotal))
            }
        }

        Card {
            visible: sensors.gpuState !== Sensors.Missing

            Meter {
                readonly property bool awake: sensors.gpuState === Sensors.Awake

                name: i18n("NVIDIA GPU")
                level: awake ? sensors.gpuUsage : 0
                value: awake ? i18n("%1 %", Math.round(sensors.gpuUsage * 100)) : sensors.gpuState === Sensors.Asleep ? i18n("Asleep") : i18n("No readings")
                detail: awake ? i18n("%1, %2 of %3 memory", root.degrees(sensors.gpuTemperature), root.size(sensors.gpuMemoryUsed), root.size(sensors.gpuMemoryTotal)) : sensors.gpuState === Sensors.Asleep ? i18n("Uses almost no power until it is needed") : i18n("The driver does not answer")
            }
        }

        Card {
            Meter {
                name: i18n("Storage")
                level: sensors.storageTotal > 0 ? sensors.storageUsed / sensors.storageTotal : 0
                value: root.size(sensors.storageUsed)
                detail: i18n("of %1", root.size(sensors.storageTotal))
            }
        }
    }

    Card {
        heading: i18n("This computer")

        InfoRow {
            name: i18n("Model")
            value: sensors.computer
        }

        InfoRow {
            name: i18n("Processor")
            value: sensors.processor
        }

        InfoRow {
            name: i18n("Graphics")
            value: sensors.graphics.join("\n")
        }

        InfoRow {
            name: i18n("System")
            value: sensors.system
        }

        InfoRow {
            name: i18n("Linux kernel")
            value: sensors.kernel
        }
    }
}
