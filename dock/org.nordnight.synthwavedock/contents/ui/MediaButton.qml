import QtQuick
import QtQuick.Shapes

// Neon çizimli medya düğmesi: "prev", "next", "play", "pause"
Item {
    id: btn

    property string kind: "play"
    property bool big: false
    signal clicked()

    SynthColors { id: pal }

    readonly property real s: Math.min(width, height)

    Rectangle {
        anchors.centerIn: parent
        width: btn.s; height: btn.s
        radius: width / 2
        visible: btn.big
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: pal.pink }
            GradientStop { position: 1.0; color: pal.violet }
        }
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.35)
        scale: mouse.pressed ? 0.9 : (mouse.containsMouse ? 1.08 : 1)
        Behavior on scale { NumberAnimation { duration: 110 } }
    }

    Item {
        id: glyph
        anchors.centerIn: parent
        width: btn.s * (btn.big ? 0.42 : 0.62)
        height: width
        scale: !btn.big && mouse.containsMouse ? 1.18 : 1
        Behavior on scale { NumberAnimation { duration: 110 } }

        readonly property color c: btn.big ? "white" : (mouse.containsMouse ? pal.cyan : pal.hotPink)
        readonly property real w: width

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            visible: btn.kind === "play"
            ShapePath {
                strokeWidth: -1; strokeColor: "transparent"
                fillColor: glyph.c
                startX: glyph.w * 0.18; startY: 0
                PathLine { x: glyph.w; y: glyph.w * 0.5 }
                PathLine { x: glyph.w * 0.18; y: glyph.w }
                PathLine { x: glyph.w * 0.18; y: 0 }
            }
        }
        Row {
            anchors.centerIn: parent
            spacing: glyph.w * 0.22
            visible: btn.kind === "pause"
            Rectangle { width: glyph.w * 0.28; height: glyph.w; radius: 1; color: glyph.c }
            Rectangle { width: glyph.w * 0.28; height: glyph.w; radius: 1; color: glyph.c }
        }
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            visible: btn.kind === "next" || btn.kind === "prev"
            transform: Scale {
                origin.x: glyph.w / 2
                xScale: btn.kind === "prev" ? -1 : 1
            }
            ShapePath {
                strokeWidth: -1; strokeColor: "transparent"
                fillColor: glyph.c
                startX: 0; startY: glyph.w * 0.1
                PathLine { x: glyph.w * 0.45; y: glyph.w * 0.5 }
                PathLine { x: 0; y: glyph.w * 0.9 }
                PathLine { x: 0; y: glyph.w * 0.1 }
                PathMove { x: glyph.w * 0.4; y: glyph.w * 0.1 }
                PathLine { x: glyph.w * 0.85; y: glyph.w * 0.5 }
                PathLine { x: glyph.w * 0.4; y: glyph.w * 0.9 }
                PathLine { x: glyph.w * 0.4; y: glyph.w * 0.1 }
            }
            ShapePath {
                strokeWidth: -1; strokeColor: "transparent"
                fillColor: glyph.c
                PathRectangle { x: glyph.w * 0.84; y: glyph.w * 0.1; width: glyph.w * 0.14; height: glyph.w * 0.8 }
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }
}
