import QtQuick

// Küçük gaz lambası: (0,0) sapın asıldığı nokta. Gece adam dışarı çıkınca elinde taşır,
// iş yaparken yere bırakır. Çevresine titrek, sıcak bir ışık verir.
Item {
    id: f
    width: 0; height: 0
    property real eh: 1000
    property real t: 0
    property real parlak: 1
    property real sallan: 0          // yürürken sallanma (derece)
    readonly property real isik: 0.85 + 0.08 * Math.sin(t * 7.3) + 0.05 * Math.sin(t * 13.1 + 1.0)
    rotation: sallan

    Canvas {
        id: hale
        width: f.eh * 0.065; height: width
        x: -width / 2; y: f.eh * 0.0040 - height / 2
        opacity: 0.85 * f.isik * Math.min(1, f.parlak)
        onWidthChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var r = width / 2;
            var g = ctx.createRadialGradient(r, r, 0, r, r, r);
            g.addColorStop(0.00, Qt.rgba(1.0, 0.85, 0.58, 0.60));
            g.addColorStop(0.15, Qt.rgba(0.95, 0.78, 0.50, 0.28));
            g.addColorStop(0.50, Qt.rgba(0.92, 0.76, 0.50, 0.07));
            g.addColorStop(1.00, Qt.rgba(0.92, 0.76, 0.50, 0.0));
            ctx.fillStyle = g;
            ctx.fillRect(0, 0, width, height);
        }
    }
    Rectangle { x: -width / 2; y: 0; width: f.eh * 0.0012; height: f.eh * 0.0010; radius: width / 2; color: "transparent"; border.width: Math.max(1, f.eh * 0.0002); border.color: "#2a2e36" }
    Rectangle { x: -width / 2; y: f.eh * 0.0009; width: f.eh * 0.0020; height: f.eh * 0.0006; color: "#2a2e36" }
    Rectangle {
        x: -width / 2; y: f.eh * 0.0015
        width: f.eh * 0.0016; height: f.eh * 0.0024; radius: f.eh * 0.0003
        color: Qt.rgba(1.0, 0.86 * f.isik + 0.1, 0.55 * f.isik, 1)
        border.width: Math.max(1, f.eh * 0.0002); border.color: "#2a2e36"
    }
    Rectangle { x: -width / 2; y: f.eh * 0.0039; width: f.eh * 0.0020; height: f.eh * 0.0005; color: "#2a2e36" }
}
