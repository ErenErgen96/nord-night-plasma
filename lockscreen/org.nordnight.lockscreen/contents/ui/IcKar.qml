import QtQuick

// Kapıdan içeri dolan kar (kışın), yaprak (sonbaharda) ya da yağmur; yerde kısa süre kalıp eriyen kar.
Item {
    id: k
    property var oda; property var s; property real guc: 0; property real yerde: 0
    readonly property bool kar: s.mev.kar > 0.4
    readonly property bool yaprak: !kar && s.mev.sari > 0.3
    anchors.fill: parent; z: 38
    Repeater {
        model: k.guc > 0.01 ? 90 : 0
        Rectangle {
            required property int index
            readonly property real r1: (index * 7919 % 997) / 997; readonly property real r2: (index * 4801 % 991) / 991
            readonly property real p: (k.oda.t * (0.55 + 0.5 * r1) + r2 * 5) % 1
            readonly property real d: 8.4 - p * (1.4 + 1.3 * r2)
            readonly property real b: k.oda.mpx(d) * (k.yaprak ? 0.030 : k.kar ? 0.012 + 0.012 * r1 : 0.005)
            width: b; height: k.yaprak ? b * 0.6 : k.kar ? b : b * 5; radius: b / 2; rotation: k.yaprak ? k.oda.t * 200 * (r1 - 0.5) + index * 40 : 0
            x: k.oda.ex(1.55 + (r1 - 0.5) * 0.5 - p * (1.2 + 2.2 * r2) + 0.10 * Math.sin(p * 9 + index), d); y: k.oda.ey(Math.max(0.01, 1.75 * r1 + 0.15 - p * p * 1.2 + 0.10 * Math.sin(p * 7 + index * 2)), d)
            color: k.yaprak ? (index % 3 ? "#a8602c" : "#8a3a26") : Qt.rgba(0.93 - 0.32 * k.oda.gece, 0.92 - 0.30 * k.oda.gece, 0.96 - 0.26 * k.oda.gece, 1)
            opacity: k.guc * 0.9 * Math.min(1, p * 8) * (1 - p * p)
        }
    }
    // yerde biriken kısım oda.frag'da çizilir (eşyaların altında ve gölgesinde kalsın diye)
    Binding { target: k.oda; property: "karYer"; value: k.yaprak ? 0 : k.yerde }
    Binding { target: k.oda; property: "karMi"; value: k.kar ? 1 : 0 }
}
