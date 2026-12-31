import QtQuick

// Gramofon: müzik çalarken plak döner (etiketteki ve oluklardaki parıltı gezer), borudan minik notalar çıkar.
Item {
    id: p
    property var oda; property bool donuyor: false
    readonly property real d: 8.34; readonly property real m: oda.mpx(d)
    property real aci: 0
    anchors.fill: parent; z: 100 - d * 10
    Connections { target: p.oda; function onTChanged() { if (p.donuyor) p.aci = (p.oda.t * 198) % 360; } }
    Item {
        x: p.oda.ex(-1.70, p.d); y: p.oda.ey(0.957, p.d); visible: p.donuyor
        transform: Scale { yScale: 0.071 }
        Item { rotation: p.aci
            Repeater { model: 2; Rectangle { required property int index; rotation: index * 180 + 20; width: p.m * 0.150; height: p.m * 0.055; y: -height / 2; transformOrigin: Item.Left; radius: height / 2
                gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0.25; color: "#00ffffff" } GradientStop { position: 0.6; color: Qt.rgba(1, 0.75, 0.5, 0.42) } GradientStop { position: 1; color: "#00ffffff" } } } }
            Rectangle { width: p.m * 0.028; height: p.m * 0.028; radius: width / 2; x: p.m * 0.020; y: -height / 2; color: "#e8cf9a"; opacity: 0.8 }
        }
    }
    Repeater {
        model: p.donuyor ? 4 : 0
        Text {
            required property int index
            readonly property real k: ((p.oda.t * 0.16) + index * 0.25) % 1
            text: index % 2 ? "\u266A" : "\u266B"
            font.pixelSize: Math.max(6, p.m * 0.085); color: Qt.rgba(0.95, 0.80, 0.55, 1)
            x: p.oda.ex(-1.52 + 0.26 * k + 0.05 * Math.sin(k * 9 + index), p.d); y: p.oda.ey(1.36 + 0.42 * k, p.d)
            opacity: 0.55 * Math.sin(Math.PI * k) * (0.35 + 0.65 * p.oda.ates)
        }
    }
}
