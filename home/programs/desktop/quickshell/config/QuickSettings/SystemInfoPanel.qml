// SystemInfoPanel.qml
// Card that appears below the NixOS menu button: per-device idle timeouts
// (lock, screen off, sleep) and session actions (lock / log out / suspend / restart / power off).
// Design mirrors QuickSettingsPanel: same background, radius, shadow, and
// slide-in animation.
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "."

PopupWindow {
    id: win

    property bool shown: false

    // MenuButton observes this to decide whether to keep the panel alive.
    property bool panelHovered: false

    signal entered()
    signal exited()

    color: "transparent"
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom | Edges.Left
    anchor.margins.top: 4
    anchor.adjustment: PopupAdjustment.Slide

    readonly property int shadowMargin: 16  // right/bottom shadow space
    readonly property int cardWidth: 264

    visible: shown
    implicitWidth: cardWidth + shadowMargin
    implicitHeight: card.implicitHeight + shadowMargin

    // ---- idle timeouts (per device, stored by the idle-timeout script) ----
    readonly property string idleTimeoutCmd: "~/.local/share/config/bin/idle-timeout"
    // minutes per kind; -1 until read, 0 = never. Reassigned whole so
    // bindings update.
    property var timeouts: ({ lock: -1, screen: -1, suspend: -1 })

    function setTimeout(kind, minutes) {
        const t = Object.assign({}, win.timeouts)
        t[kind] = minutes
        win.timeouts = t
        Quickshell.execDetached(["sh", "-c", win.idleTimeoutCmd + " set " + kind + " " + minutes])
    }

    function runAction(cmd) {
        win.shown = false
        Quickshell.execDetached(["sh", "-c", cmd])
    }

    // Re-read on open in case another tool changed them.
    onShownChanged: if (shown) timeoutsProc.running = true

    Component.onCompleted: timeoutsProc.running = true

    Process {
        id: timeoutsProc
        command: ["sh", "-c", win.idleTimeoutCmd + " get"]
        stdout: StdioCollector {
            onStreamFinished: {
                // "lock=5 screen=5 suspend=0"
                const t = Object.assign({}, win.timeouts)
                for (const pair of text.trim().split(/\s+/)) {
                    const [k, v] = pair.split("=")
                    const n = parseInt(v)
                    if (k in t && !isNaN(n)) t[k] = n
                }
                win.timeouts = t
            }
        }
    }

    // ---- card ----
    Item {
        id: card
        x: 0
        y: win.shown ? 0 : -12
        opacity: win.shown ? 1.0 : 0.0
        implicitWidth: win.cardWidth
        implicitHeight: content.implicitHeight + Theme.pad * 2

        Behavior on y       { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 180 } }

        // soft drop shadow
        MultiEffect {
            source: cardBg
            anchors.fill: cardBg
            z: -1
            autoPaddingEnabled: true
            shadowEnabled: true
            shadowColor: "#000000"
            shadowOpacity: 0.35
            shadowBlur: 0.45
            shadowVerticalOffset: 3
            shadowHorizontalOffset: 0
        }

        Rectangle {
            id: cardBg
            anchors.fill: parent
            radius: Theme.radius
            color: Theme.background
            layer.enabled: true
        }

        Item {
            anchors.fill: parent
            focus: win.shown
            Keys.onEscapePressed: win.exited()
        }

        HoverHandler {
            onHoveredChanged: {
                win.panelHovered = hovered
                if (hovered) win.entered(); else win.exited()
            }
        }

        ColumnLayout {
            id: content
            x: Theme.pad
            y: Theme.pad
            width: win.cardWidth - Theme.pad * 2
            spacing: Theme.rowGap

            // ---- idle timeouts: one labelled segmented picker per kind ----
            Repeater {
                model: [
                    { kind: "lock",    icon: "󰌾", label: "Lock when idle",
                      options: [0, 5, 10, 15, 30] },
                    { kind: "screen",  icon: "󰶐", label: "Screen off when idle",
                      options: [0, 5, 10, 15, 30] },
                    { kind: "suspend", icon: "󰒲", label: "Sleep when idle",
                      options: [0, 10, 15, 30, 60] }
                ]
                delegate: ColumnLayout {
                    id: picker
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Text {
                            text: picker.modelData.icon
                            font.family: "Symbols Nerd Font"
                            font.pixelSize: 14
                            color: Theme.accent
                            Layout.preferredWidth: 18
                            horizontalAlignment: Text.AlignHCenter
                        }
                        Text {
                            text: picker.modelData.label
                            color: Theme.subtext
                            font.pixelSize: 12
                            Layout.fillWidth: true
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        Repeater {
                            model: picker.modelData.options
                            delegate: Rectangle {
                                id: chip
                                required property int modelData
                                readonly property bool selected:
                                    win.timeouts[picker.modelData.kind] === modelData
                                Layout.fillWidth: true
                                Layout.preferredHeight: 28
                                radius: 14
                                color: selected ? Theme.accent
                                     : (chipTap.pressed || chipHover.hovered) ? Theme.surfaceAlt : Theme.surface
                                Behavior on color { ColorAnimation { duration: 120 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: chip.modelData === 0 ? "Never"
                                        : chip.modelData === 60 ? "1h"
                                        : chip.modelData + "m"
                                    font.pixelSize: 11
                                    font.bold: chip.selected
                                    color: chip.selected ? Theme.accentText : Theme.text
                                }

                                HoverHandler { id: chipHover }
                                TapHandler {
                                    id: chipTap
                                    onTapped: win.setTimeout(picker.modelData.kind, chip.modelData)
                                }
                            }
                        }
                    }
                }
            }

            // ---- session actions ----
            Rectangle { Layout.fillWidth: true; height: 1; color: Theme.divider }

            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                Repeater {
                    model: [
                        { icon: "󰌾", label: "Lock",      cmd: "~/.local/share/config/bin/lock-screen" },
                        { icon: "󰍃", label: "Log Out",   cmd: "hyprctl dispatch 'hl.dsp.exit()'" },
                        { icon: "󰒲", label: "Suspend",   cmd: "~/.local/share/config/bin/suspend" },
                        { icon: "󰑓", label: "Restart",   cmd: "systemctl reboot" },
                        { icon: "󰐥", label: "Power Off", cmd: "systemctl poweroff" }
                    ]
                    delegate: Item {
                        id: action
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: actionCircle.height + actionLabel.implicitHeight + 6

                        Rectangle {
                            id: actionCircle
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 40; height: 40
                            radius: 20
                            color: (actionTap.pressed || actionHover.hovered)
                                ? Theme.surfaceAlt : Theme.surface
                            Behavior on color { ColorAnimation { duration: 120 } }

                            Text {
                                anchors.centerIn: parent
                                text: action.modelData.icon
                                font.family: "Symbols Nerd Font"
                                font.pixelSize: 17
                                color: Theme.text
                            }

                            HoverHandler { id: actionHover }
                            TapHandler {
                                id: actionTap
                                onTapped: win.runAction(action.modelData.cmd)
                            }
                        }

                        Text {
                            id: actionLabel
                            anchors.top: actionCircle.bottom
                            anchors.topMargin: 6
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: action.modelData.label
                            color: Theme.subtext
                            font.pixelSize: 10
                        }
                    }
                }
            }
        }
    }
}
