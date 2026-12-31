import QtQuick

// Bütün kanalların temeli. Yayın 320x240'lık bu kutuya çizilir; gerisini (cam, karlanma, odaya vuran ışık) Televizyon.qml yapar.
//  t       kanal açıldığından beri geçen süre (sn)
//  isik    yayının odaya vuran rengi;  guc  parlaklığı (0..1)
//  komik() çağrılınca adam kahkaha atar
Item {
    id: k
    property var s: null
    property real t: 0
    property color isik: "#9fb8e0"
    property real guc: 0.6
    signal komik()
    width: 320; height: 240
    function sm(x) { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x); }
    function adim(dt) {}
    function ilerle(dt) { t += dt; adim(dt); }
}
