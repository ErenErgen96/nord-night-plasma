import QtQuick

// Buzda balık tutma finali. Saatlerdir hiçbir şey olmuyor; sonra bir şey oluyor.
Kanal {
    id: k
    isik: "#cfe0f2"; guc: 0.80
    readonly property real q_: t % 44
    readonly property real dn: q_ < 18 ? q_ * 1.75 : 31.5 + (q_ - 18)        // bekleyiş hızlı geçer, olay gerçek hızında
    readonly property real zip: dn > 34 && dn < 36.2 ? (dn - 34) / 2.2 : -1       // balık havada
    readonly property bool sapkasiz: dn > 35.0
    readonly property real sars: dn > 31.5 && dn < 34 ? 1 : 0
    property bool soyledi: false
    function adim(dt) { if (dn > 35.2 && dn < 37) { if (!soyledi) { soyledi = true; komik(); } } else soyledi = false; }
    readonly property var soz: [[0, "Welcome to the final."], [6, "The rod has not moved."], [12, "Breaking: still not moving."], [18, "The crowd holds its breath."], [25, "What a match so far."], [31.5, "HANG ON..."], [35.0, "FISH 1, MAN 0!"], [42, "No word from the hat."], [50, "We go to extra time."]]
    function cumle() { var r = 0; for (var i = 0; i < soz.length; i++) if (dn >= soz[i][0]) r = i; return soz[r]; }
    Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: "#8fbce4" } GradientStop { position: 0.55; color: "#dcebf6" } GradientStop { position: 0.56; color: "#f3f8fc" } GradientStop { position: 1; color: "#d3e2ee" } } }
    Canvas { anchors.fill: parent; onPaint: { var c = getContext("2d"); c.reset(); c.fillStyle = "#a9c4da"; c.beginPath(); c.moveTo(0, 134); c.lineTo(50, 82); c.lineTo(88, 118); c.lineTo(140, 66); c.lineTo(196, 122); c.lineTo(240, 88); c.lineTo(320, 134); c.fill(); c.fillStyle = "#fbfdff"; c.beginPath(); c.moveTo(126, 80); c.lineTo(140, 66); c.lineTo(155, 81); c.lineTo(146, 90); c.lineTo(139, 82); c.lineTo(132, 90); c.fill();
        c.fillStyle = "#4d7560"; for (var i = 0; i < 9; i++) { var x = 8 + i * 38 + (i * 13) % 9, h = 24 + (i * 7) % 12; if (x > 120 && x < 210) continue; c.beginPath(); c.moveTo(x, 138 - h); c.lineTo(x + 9, 138); c.lineTo(x - 9, 138); c.fill(); } } }
    // delik
    Rectangle { x: 186; y: 178; width: 70; height: 20; radius: 10; color: "#2b5677"; border.color: "#b5cede"; border.width: 3 }
    // balıkçı: kovanın üstünde
    Item {
        x: 92 + k.sars * Math.sin(k.t * 40); y: 0
        Rectangle { x: -16; y: 158; width: 36; height: 32; radius: 4; color: "#8a5a3a" }
        Rectangle { x: -4; y: 146; width: 44; height: 18; radius: 9; color: "#39465c" } Rectangle { x: 26; y: 150; width: 17; height: 40; radius: 8; color: "#39465c" } Rectangle { x: 26; y: 180; width: 28; height: 13; radius: 6; color: "#2a2320" }
        Rectangle { x: -20; y: 96; width: 46; height: 66; radius: 20; color: "#c98a2f" }
        Rectangle { x: -13; y: 64 - (k.sapkasiz ? 2 : 0); width: 36; height: 40; radius: 17; color: "#e3b596" }
        Rectangle { x: 7; y: 80; width: 20; height: 14; radius: 7; color: "#5a4030" }
        Rectangle { x: 10; y: 74; width: 4; height: k.dn > 31.5 && k.dn < 40 ? 7 : (k.t % 3.4) > 3.2 ? 1 : 4; radius: 2; color: "#20140e" }
        Item { visible: !k.sapkasiz; Rectangle { x: -17; y: 54; width: 43; height: 20; radius: 9; color: "#3f7a6a" } Rectangle { x: -19; y: 66; width: 47; height: 10; radius: 5; color: "#e9e2d2" } }
        Rectangle { visible: k.sapkasiz; x: -2; y: 56; width: 5; height: 14; radius: 2; color: "#5a4030"; rotation: 12 }
        Rectangle { x: 4; y: 116; width: 42; height: 14; radius: 7; color: "#b57a27"; rotation: -8 }
        Rectangle { x: 34; y: 108; width: 106; height: 4; radius: 2; color: "#6b4a2e"; transformOrigin: Item.Left; rotation: -22 + (k.sars ? 10 + 5 * Math.sin(k.t * 23) : 0.6 * Math.sin(k.t * 0.8)) }
    }
    Rectangle { visible: !k.sapkasiz; x: 223 + k.sars * 2 * Math.sin(k.t * 31); y: 70 + k.sars * 18; width: 1.5; height: 116 - k.sars * 18; color: "#5b6b78" }
    Rectangle { visible: !k.sapkasiz; x: 219; y: 180 + (k.sars ? 5 * Math.abs(Math.sin(k.t * 14)) : 1.2 * Math.sin(k.t * 1.7)); width: 10; height: 10; radius: 5; color: "#d04a3c" }
    // balık: delikten fırlar, şapkayı kapar, geri dalar
    Item {
        visible: k.zip >= 0 || k.dn > 36.2 && k.dn < 40
        readonly property real q: Math.max(0, k.zip)
        x: k.zip >= 0 ? (q < 0.45 ? 220 - 116 * k.sm(q / 0.45) : 104 + 116 * k.sm((q - 0.45) / 0.55)) : 220; y: k.zip >= 0 ? (q < 0.45 ? 186 - 128 * Math.sin(q / 0.45 * Math.PI / 2) : 58 + 128 * (1 - Math.cos((q - 0.45) / 0.55 * Math.PI / 2))) : 400
        rotation: k.zip < 0 ? 0 : q < 0.45 ? 40 - 30 * q : 200 + 40 * q
        Rectangle { x: -25; y: -12; width: 48; height: 24; radius: 12; color: "#e2754a" } Rectangle { x: 15; y: -11; width: 22; height: 22; radius: 4; rotation: 45; color: "#c95f38" } Rectangle { x: -18; y: -6; width: 7; height: 7; radius: 3.5; color: "#ffffff"; Rectangle { x: 1; y: 2; width: 4; height: 4; radius: 2; color: "#101010" } }
        Item { visible: k.sapkasiz && k.zip >= 0; x: -46; y: -14; Rectangle { width: 30; height: 16; radius: 7; color: "#3f7a6a" } Rectangle { x: -2; y: 11; width: 34; height: 8; radius: 4; color: "#e9e2d2" } }
    }
    Repeater { model: 7; Rectangle { required property int index; readonly property real q: k.dn > 34 ? (k.dn - 34) % 2.2 : -1; visible: k.dn > 34 && k.dn < 36.9 && q < 0.75; width: 7; height: 9; radius: 4; color: "#7fb3d6"; x: 218 + (index - 3) * 34 * q; y: 180 - 100 * q * (1.3 - 0.12 * Math.abs(index - 3)) + 190 * q * q } }
    Rectangle { x: 12; y: 12; width: 128; height: 40; radius: 5; color: "#d81d2a40"; Text { x: 8; y: 3; text: "ICE FISHING FINAL"; color: "#ffffff"; font.pixelSize: 11; font.bold: true } Text { x: 8; y: 18; text: "MAN 0   FISH " + (k.dn > 35.2 ? "1" : "0"); color: "#ffe08a"; font.pixelSize: 14; font.bold: true } }
    Text { x: 252; y: 14; text: "HOUR 9"; color: "#20415f"; font.pixelSize: 14; font.bold: true }
    Rectangle { x: 0; y: 208; width: 320; height: 32; color: "#1d2a40"; Text { anchors.centerIn: parent; text: k.cumle()[1]; color: "#ffffff"; font.pixelSize: 17; font.bold: true } }
}
