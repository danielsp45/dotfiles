// UserHeader.qml
// Battery (icon + percentage) on the left; optional settings gear on the right.
// Lock and the power menu live in the NixOS menu (SystemInfoPanel.qml).
// Hides itself when there is nothing to show (no battery, no settings command).
import QtQuick
import QtQuick.Layouts
import Quickshell

ColumnLayout {
    id: root

    property string userName: (Quickshell.env("USER") || "user")
    property string settingsCommand: ""

    visible: BatteryService.available || settingsCommand !== ""
    spacing: 0

    // --- header row ---
    RowLayout {
        id: headerRow
        Layout.fillWidth: true
        Layout.preferredHeight: 40
        spacing: 12

        // Battery pill (GNOME: icon + percentage, top-left). Hidden on
        // machines without a battery.
        Rectangle {
            id: batteryPill
            visible: BatteryService.available
            // GNOME-style: plain foreground; charging shows via the bolt glyph.
            readonly property color fg: BatteryService.critical ? Theme.danger : Theme.text
            Layout.preferredHeight: 32
            Layout.preferredWidth: batteryRow.implicitWidth + 24
            radius: 16
            color: Theme.surface

            Row {
                id: batteryRow
                anchors.centerIn: parent
                spacing: 6

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: BatteryService.glyph
                    font.family: "Symbols Nerd Font"
                    font.pixelSize: 15
                    color: batteryPill.fg
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: BatteryService.percent + "%"
                    font.pixelSize: 13
                    font.bold: true
                    color: batteryPill.fg
                }
            }
        }

        Item { Layout.fillWidth: true }

        // optional settings gear
        Rectangle {
            visible: root.settingsCommand !== ""
            Layout.preferredWidth: 32
            Layout.preferredHeight: 32
            radius: 16
            color: (btnTap.pressed || btnHover.hovered) ? Theme.surfaceAlt : Theme.surface
            Behavior on color { ColorAnimation { duration: 120 } }

            Text {
                anchors.centerIn: parent
                text: ""
                font.family: "Symbols Nerd Font"
                font.pixelSize: 15
                color: Theme.text
            }

            HoverHandler { id: btnHover }
            TapHandler {
                id: btnTap
                onTapped: Quickshell.execDetached(["sh", "-c", root.settingsCommand])
            }
        }
    }
}
