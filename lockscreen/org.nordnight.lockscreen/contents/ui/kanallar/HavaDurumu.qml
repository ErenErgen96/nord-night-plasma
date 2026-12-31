import QtQuick

// Hava durumu: takım elbiseli ayı, her yerde kar. Arada bir hapşırır, haritadaki kar taneleri dökülür.
Kanal {
    id: k
    isik: "#a9c6ea"; guc: 0.72 + 0.05 * Math.sin(t * 1.7)
    readonly property real dn: (t + 11) % 46                                   // bir tur
    readonly property real hap: dn > 24 && dn < 26.2 ? sm((dn - 24) / 1.9) : 0          // geriye yaslanır
    readonly property real cik: dn >= 26.2 && dn < 27.4 ? 1 - (dn - 26.2) / 1.2 : 0       // ve hapşırır
    readonly property real dus: dn >= 26.25 && dn < 41 ? dn - 26.25 : -1                 // taneler dökülür
    property bool soyledi: false
    function adim(dt) { if (dn > 26.3 && dn < 28) { if (!soyledi) { soyledi = true; komik(); } } else soyledi = false; }
    x: cik * 7 * Math.sin(t * 60); y: cik * 5 * Math.sin(t * 47)
    Rectangle { anchors.fill: parent; anchors.margins: -10; gradient: Gradient { GradientStop { position: 0; color: "#3f6ea8" } GradientStop { position: 1; color: "#8fb6da" } } }
    // harita
    Rectangle {
        x: 14; y: 40; width: 178; height: 156; radius: 8; color: "#dfeaf3"; border.color: "#ffffff"; border.width: 3; clip: true
        Canvas { anchors.fill: parent; onPaint: { var c = getContext("2d"); c.reset();
            function dag(r, a) { c.fillStyle = r; c.beginPath(); c.moveTo(0, 160); for (var i = 0; i < a.length; i += 2) c.lineTo(a[i], a[i + 1]); c.lineTo(186, 160); c.closePath(); c.fill(); }
            dag("#b9cfe2", [0, 74, 34, 36, 58, 62, 92, 26, 128, 66, 154, 42, 186, 72]); dag("#f7fbff", [82, 38, 92, 26, 103, 39, 96, 44, 90, 38, 84, 44]);
            dag("#8fb39b", [0, 104, 40, 90, 86, 100, 130, 86, 186, 98]); c.fillStyle = "#7fb0d8"; c.beginPath(); c.ellipse(96, 108, 62, 22); c.fill(); } }
        Repeater { model: [[30, 44, "-12"], [78, 68, "-12"], [130, 42, "-12"], [46, 104, "-12"], [128, 116, "-13"]]
            Item { id: yr; required property var modelData; required property int index
                readonly property real g: k.dus >= 0 ? Math.max(0, k.dus - 0.12 * index) : 0
                x: modelData[0]; y: modelData[1]
                Item {
                    y: Math.min(150, 240 * yr.g * yr.g) - (k.dn > 41 ? 0 : 0); rotation: 260 * Math.min(1, yr.g) + 6 * Math.sin(k.t * 1.3 + yr.index); opacity: k.dus >= 0 ? 1 : Math.min(1, (k.dn > 41 ? k.dn - 41 : 5) / 0.8)
                    Repeater { model: 3; Rectangle { required property int index; width: 24; height: 4; radius: 2; x: -12; y: -2; rotation: index * 60; color: "#3f7fc4" } }
                    Rectangle { width: 8; height: 8; radius: 4; x: -4; y: -4; color: "#3f7fc4" }
                }
                Text { x: 13; y: -9; text: yr.modelData[2] + "°"; color: "#23405f"; font.pixelSize: 15; font.bold: true }
            } }
    }
    // sunucu
    Item {
        x: 256 + 2 * Math.sin(k.t * 0.9); y: 250
        Rectangle { x: -56; y: -106; width: 112; height: 130; radius: 34; color: "#26324a" }
        Rectangle { x: -15; y: -112; width: 30; height: 44; radius: 6; color: "#f2f2ee" }
        Rectangle { x: -6; y: -98; width: 12; height: 50; radius: 4; color: "#b8433c" }
        Item {   // haritayı gösteren pati
            x: -42; y: -74; rotation: k.hap > 0.05 || k.cik > 0 ? 20 : 8 + 12 * Math.sin(k.t * 1.4) * k.sm((Math.sin(k.t * 0.37) + 0.3) * 2)
            Rectangle { x: -44; y: -11; width: 60; height: 24; radius: 12; color: "#26324a" }
            Rectangle { x: -58; y: -12; width: 27; height: 26; radius: 13; color: "#7d5638" }
        }
        Image {
            readonly property real kon: k.hap > 0 || k.cik > 0 ? 0 : Math.max(0, Math.sin(k.t * 9)) * (Math.sin(k.t * 1.1) > -0.4 ? 1 : 0)
            source: k.cik > 0 || k.hap > 0.6 || (k.t % 4.7) > 4.55 ? "../resim/p/b_ayiK.png" : "../resim/p/b_ayi.png"; smooth: true; mipmap: true
            width: 106; height: width * sourceSize.height / Math.max(1, sourceSize.width); x: -width / 2; y: -196 - 3 * kon - 14 * k.hap + 22 * k.cik
            transformOrigin: Item.Bottom; rotation: 2.5 * Math.sin(k.t * 1.9) - 11 * k.hap + 10 * k.cik
        }
    }
    Text { visible: k.cik > 0; x: 26; y: 84; text: "ACHOOO!"; color: "#b8433c"; font.pixelSize: 32; font.bold: true; rotation: -9; style: Text.Outline; styleColor: "#ffffff" }
    Rectangle { x: 14; y: 10; width: baslik.width + 22; height: 24; radius: 4; color: "#b8433c"; Text { id: baslik; x: 11; y: 3; text: "THE WEATHER"; color: "#ffffff"; font.pixelSize: 15; font.bold: true } }
    Rectangle { x: -10; y: 208; width: 340; height: 42; color: "#1d2a40"
        Text { id: yazi; y: 5; color: "#ffe7a6"; font.pixelSize: 17; font.bold: true; x: 330 - (k.t * 46) % (width + 340)
            text: "TOMORROW: SNOW   •   THE DAY AFTER: MORE OF THAT   •   FRIDAY: LIGHT SNOW ON HEAVY SNOW   •   SATURDAY: YOU GUESSED IT   •   SUNDAY: IT'S A SURPRISE (IT'S SNOW)" } }
}
