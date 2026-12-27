import QtQuick

// Yağmur ya da kar: birkaç düzine ince parça. Yalnızca "calis" doğruyken ve saatle ilerler.
Item {
    id: yg
    property string tur: ""          // "yagmur" | "kar" | ""
    property bool calis: false
    property real t: 0               // dışarıdaki kare saatinin zamanı (sn)
    property color renk: "#d8dee9"
    readonly property int adet: tur === "" ? 0 : (tur === "kar" ? 70 : 60)
    clip: true

    Repeater {
        model: yg.adet
        Rectangle {
            required property int index
            readonly property real rx: ((index * 7919) % 997) / 997
            readonly property real hz: yg.tur === "kar" ? 0.05 + ((index * 131) % 50) / 1000 : 0.55 + ((index * 37) % 40) / 100
            readonly property real p: ((rx * 3.7 + yg.t * hz) % 1)
            width: yg.tur === "kar" ? Math.max(2, yg.height * (0.0010 + (index % 3) * 0.0005)) : Math.max(1, yg.height * 0.0005)
            height: yg.tur === "kar" ? width : yg.height * 0.05
            radius: yg.tur === "kar" ? width / 2 : 0
            rotation: yg.tur === "kar" ? 0 : 12
            x: rx * yg.width + (yg.tur === "kar" ? Math.sin(yg.t * 0.7 + index) * yg.height * 0.004 : -p * yg.height * 0.2)
            y: p * (yg.height + height) - height
            color: yg.renk
            opacity: (yg.tur === "kar" ? 0.55 : 0.22) * Math.sin(Math.PI * p)
        }
    }
}
