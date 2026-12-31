import QtQuick

// Şömine kanalı: şöminenin üstündeki televizyonda, bir şömine. Arada bir marşmelov uzatılır ve sonu iyi bitmez.
Kanal {
    id: k
    isik: "#ff9a4a"; guc: 0.62 + 0.10 * Math.sin(t * 7.3 + 2 * Math.sin(t * 2.1)) * 0.6
    readonly property real dn: (t + 10) % 52
    readonly property real gel: sm((dn - 18) / 1.5) * (1 - sm((dn - 33) / 0.8))
    readonly property real pis: Math.max(0, Math.min(1, (dn - 20) / 8))       // kızarır
    readonly property bool yan: dn > 28.4 && dn < 34
    property bool soyledi: false
    function adim(dt) { if (yan) { if (!soyledi && dn > 29) { soyledi = true; komik(); } } else soyledi = false; }
    Rectangle { anchors.fill: parent; color: "#2a211e" }
    Repeater { model: 24; Rectangle { required property int index; readonly property int s_: Math.floor(index / 6); width: 58; height: 38; radius: 7; x: (index % 6) * 62 - 22 - (s_ % 2) * 28; y: s_ * 42 - 2; color: ["#6d6660", "#5f5953", "#756e67"][(index * 7) % 3] } }
    Rectangle { x: 34; y: 52; width: 252; height: 190; radius: 14; color: "#120c0a" }
    Repeater { model: 3; Rectangle { required property int index; x: 72 + index * 20; y: 196 - (index % 2) * 13; width: 138; height: 20; radius: 10; color: index === 1 ? "#4a2d1c" : "#3a2417"; rotation: (index - 1) * 5 } }
    ShaderEffect { x: 58; y: 66; width: 204; height: 142; property real t: k.t; fragmentShader: Qt.resolvedUrl("../shaders/kanal_ates.frag.qsb") }
    Item {   // marşmelov
        x: 330 - 150 * k.gel; y: 132 + 2 * Math.sin(k.t * 3); visible: k.gel > 0.01
        Rectangle { x: 14; y: 10; width: 190; height: 5; radius: 2; color: "#9a7650"; rotation: 7; transformOrigin: Item.Left }
        Rectangle { width: 30; height: 24; radius: 8; color: k.yan ? "#1c1410" : Qt.rgba(0.97 - 0.35 * k.pis, 0.95 - 0.52 * k.pis, 0.90 - 0.68 * k.pis, 1); border.color: "#40200a"; border.width: k.pis > 0.6 ? 1 : 0 }
        ShaderEffect { visible: k.yan; x: -14; y: -52; width: 58; height: 74; property real t: k.t * 1.4 + 3; fragmentShader: Qt.resolvedUrl("../shaders/kanal_ates.frag.qsb") }
    }
    Text { visible: k.yan; anchors.horizontalCenter: parent.horizontalCenter; y: 62; text: "...well done."; color: "#fff2d0"; font.pixelSize: 24; font.bold: true; style: Text.Outline; styleColor: "#20120a" }
    Rectangle { x: 12; y: 12; width: ad_.width + 18; height: 24; radius: 4; color: "#c0181410"; Text { id: ad_; x: 9; y: 3; text: "FIREPLACE TV"; color: "#ffd9a0"; font.pixelSize: 15; font.bold: true } }
    Row { x: 232; y: 16; spacing: 5; Rectangle { width: 10; height: 10; radius: 5; y: 4; color: "#e04030"; opacity: 0.4 + 0.6 * Math.abs(Math.sin(k.t * 1.6)) } Text { text: "LIVE"; color: "#ffffff"; font.pixelSize: 15; font.bold: true } }
    Rectangle { x: 0; y: 214; width: 320; height: 26; color: "#b0100b08"; Text { anchors.centerIn: parent; text: k.dn < 26 ? "SEASON 7, EPISODE 412: THE LOG" : "UP NEXT: ANOTHER LOG"; color: "#ffe2b8"; font.pixelSize: 14; font.bold: true } }
}
