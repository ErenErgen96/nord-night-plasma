import QtQuick
import QtQuick.Shapes

// 24x24 ızgarada çizilmiş tek çizgili neon simge.
Shape {
    id: g
    SynthColors { id: pal }
    property string path: ""
    property color color: pal.cyan
    property real lineWidth: Math.max(1.5, width / 13)
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        strokeWidth: g.lineWidth
        strokeColor: g.color
        fillColor: "transparent"
        joinStyle: ShapePath.RoundJoin
        capStyle: ShapePath.RoundCap
        scale: Qt.size(g.width / 24, g.height / 24)
        PathSvg { path: g.path }
    }
}
