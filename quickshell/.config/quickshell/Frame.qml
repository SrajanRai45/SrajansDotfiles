// The border around each screen, plus the space it reserves so windows stay inside it.
import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Shapes
import "theme"

Scope {
    id: root

    property int thickness: 6
    property int rounding: 16
    property int barHeight: 38

    // invisible 1px window that reserves space on one edge
    component Zone: PanelWindow {
        implicitWidth: 1
        implicitHeight: 1
        color: "transparent"
        mask: Region {}
        WlrLayershell.namespace: "qs-frame-zone"
    }

    Variants {
        model: Quickshell.screens

        Scope {
            id: perScreen
            required property var modelData

            Zone { screen: perScreen.modelData; anchors.top: true; exclusiveZone: root.barHeight }
            Zone { screen: perScreen.modelData; anchors.bottom: true; exclusiveZone: root.thickness }
            Zone { screen: perScreen.modelData; anchors.left: true; exclusiveZone: root.thickness }
            Zone { screen: perScreen.modelData; anchors.right: true; exclusiveZone: root.thickness }

            PanelWindow {
                screen: perScreen.modelData
                anchors {
                    top: true
                    bottom: true
                    left: true
                    right: true
                }
                color: "transparent"
                exclusionMode: ExclusionMode.Ignore
                mask: Region {}              // fully click-through
                WlrLayershell.namespace: "qs-frame"

                Shape {
                    id: ring
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer

                    ShapePath {
                        strokeWidth: -1
                        fillColor: Theme.bgDark
                        fillRule: ShapePath.OddEvenFill

                        // outer rectangle minus a rounded inner one
                        PathSvg {
                            path: {
                                const w = ring.width, h = ring.height, t = root.thickness, r = root.rounding;
                                return `M 0 0 H ${w} V ${h} H 0 Z M ${t + r} ${t} H ${w - t - r} A ${r} ${r} 0 0 1 ${w - t} ${t + r} V ${h - t - r} A ${r} ${r} 0 0 1 ${w - t - r} ${h - t} H ${t + r} A ${r} ${r} 0 0 1 ${t} ${h - t - r} V ${t + r} A ${r} ${r} 0 0 1 ${t + r} ${t} Z`;
                            }
                        }
                    }
                }
            }
        }
    }
}
