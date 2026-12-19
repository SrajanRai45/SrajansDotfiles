// A tab that grows out of the screen frame, joined to it with concave curves.
// corner: false = hangs from the top edge (island)
// corner: true  = sits in the top-left corner (mirrored: top-right)
import QtQuick
import QtQuick.Shapes
import "theme"

Shape {
    id: root

    property bool corner: false
    property bool mirrored: false
    property real body: 100          // width without the curves
    property real bodyHeight: 38
    property real frame: 6           // frame thickness
    property real rounding: 16       // outward curve
    property real flare: 14          // inward curve

    width: corner ? body + flare : body + 2 * flare
    height: corner ? bodyHeight + flare : bodyHeight
    preferredRendererType: Shape.CurveRenderer
    transform: Scale {
        origin.x: root.width / 2
        xScale: root.mirrored ? -1 : 1
    }

    ShapePath {
        strokeWidth: -1
        fillColor: Theme.bgDark

        PathSvg {
            path: {
                const t = root.frame, r = root.rounding, f = root.flare;
                const w = root.body, h = root.bodyHeight;
                if (root.corner)
                    return `M 0 0 H ${w + f} V ${t} A ${f} ${f} 0 0 0 ${w} ${t + f} V ${h - r} A ${r} ${r} 0 0 1 ${w - r} ${h} H ${t + f} A ${f} ${f} 0 0 0 ${t} ${h + f} H 0 Z`;
                return `M 0 0 H ${w + 2 * f} V ${t} A ${f} ${f} 0 0 0 ${w + f} ${t + f} V ${h - r} A ${r} ${r} 0 0 1 ${w + f - r} ${h} H ${f + r} A ${r} ${r} 0 0 1 ${f} ${h - r} V ${t + f} A ${f} ${f} 0 0 0 0 ${t} Z`;
            }
        }
    }
}
