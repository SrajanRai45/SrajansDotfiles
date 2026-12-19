// Desktop date widget: sits on the wallpaper, bottom-right.
// Below every window, ignores the mouse completely (clicks go through to whatever is under it).
import Quickshell
import Quickshell.Wayland
import QtQuick
import "theme"

Scope {
    id: root

    property int marginRight: 40
    property int marginBottom: 36

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    component Line: Text {
        font.family: "JetBrainsMono Nerd Font"
        color: Theme.fg
        style: Text.Outline                // dark edge so it reads on light and dark wallpapers
        styleColor: Theme.bgDark
        renderType: Text.NativeRendering
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData
            screen: modelData

            anchors {
                bottom: true
                right: true
            }
            margins {
                bottom: root.marginBottom
                right: root.marginRight
            }
            implicitWidth: content.implicitWidth
            implicitHeight: content.implicitHeight
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore   // never reserves space
            mask: Region {}                       // never takes input
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.namespace: "qs-date-widget"

            Row {
                id: content
                spacing: 14

                Line {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Qt.formatDateTime(clock.date, "d")
                    font.pixelSize: 60
                    font.bold: true
                }

                // thin accent bar, outlined so it never melts into the background
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 4
                    height: 46
                    radius: 2
                    color: Theme.magenta
                    border.width: 1
                    border.color: Theme.bgDark
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Line {
                        text: Qt.formatDateTime(clock.date, "dddd").toUpperCase()
                        font.pixelSize: 14
                        font.bold: true
                        font.letterSpacing: 3
                    }
                    Line {
                        text: Qt.formatDateTime(clock.date, "MMMM yyyy")
                        font.pixelSize: 16
                    }
                }
            }
        }
    }
}
