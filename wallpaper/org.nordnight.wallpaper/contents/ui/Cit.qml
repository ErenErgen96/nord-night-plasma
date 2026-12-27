import QtQuick

// Nord Gece v4: sağ ön plandaki karda küçük, alçak bir ahşap çit. Müzik çalarken ortadaki tahtaya
// çalan şarkının adı ve sanatçısı tebeşirle yazılı (tabeladaki gibi). v5: müzik yokken tahtada saat
// ve altında küçük harflerle tarih yazar.
Item {
    id: ct

    property real eh: 1000
    property real gece: 1
    property real parlak: 1
    property string baslik: ""
    property string sanatci: ""
    property bool calar: false
    property bool calis: true            // duvar kağıdı dururken saat güncellenmez

    property string saat: ""
    property string tarih: ""
    function saatTazele() {
        var d = new Date();
        saat = Qt.formatTime(d, "HH:mm");
        tarih = ct.ing ? d.toLocaleDateString(Qt.locale("en_GB"), "dddd d MMMM") : d.toLocaleDateString(Qt.locale("tr_TR"), "d MMMM dddd");
    }
    Timer {
        interval: 5000; repeat: true; triggeredOnStart: true
        running: ct.calis && !ct.sarkiGoster
        onTriggered: ct.saatTazele()
    }
    readonly property bool sarkiGoster: calar && baslik !== ""
    onIngChanged: saatTazele()

    readonly property real ub: eh
    width: ub * 0.24; height: ub * 0.085

    function karis(c1, c2, k) { return Qt.rgba(c1.r + (c2.r - c1.r) * k, c1.g + (c2.g - c1.g) * k, c1.b + (c2.b - c1.b) * k, 1); }
    readonly property real g2: Math.round(gece * 10) / 10
    readonly property color ahsap: karis(Qt.rgba(0.45, 0.38, 0.33, 1), Qt.rgba(0.22, 0.19, 0.18, 1), g2)
    readonly property color kar: karis(Qt.rgba(0.925, 0.937, 0.957, 1), Qt.rgba(0.50, 0.55, 0.64, 1), g2)
    // v8: mevsim: kar azalınca üstündeki kar erir, dibindeki kar yığını çimen tümseğine döner
    property real karK: 1
    property color zemin: "#5a6050"
    property bool ing: false              // v8: İngilizce yazılar
    readonly property real karY: Math.round(karK * 10) / 10
    readonly property color dip: karis(zemin, kar, karY)
    readonly property color tebesir: karis(Qt.rgba(0.97, 0.97, 0.95, 1), Qt.rgba(0.88, 0.90, 0.92, 1), g2)

    // zemindeki gölge
    Rectangle {
        x: width * 0.05; y: ct.height - height * 0.55
        width: ct.width * 0.95; height: ct.ub * 0.014; radius: height / 2
        color: Qt.rgba(0.05, 0.06, 0.08, 0.30)
    }

    // ---------- v6: sincap için ----------
    // f: 0..1 soldan sağa. Noktalar verilen öğenin koordinatlarında (çit hafif eğri durur).
    function kazikSay() { return 7; }
    function nokta(ad, f, hedef) {
        var U = ct.ub, p;
        var tabanY = ct.height - U * 0.010;
        if (ad === "kazik") {
            var i = Math.round(f);
            var x = U * 0.006 + i * (ct.width - U * 0.020) / 6 + U * 0.004;
            var hh = U * (0.060 + 0.006 * ((i * 5) % 3) / 2);
            p = citGovde.mapToItem(hedef, x, tabanY - hh - U * 0.0085);
        } else if (ad === "levha") p = levha.mapToItem(hedef, levha.width * f, -ct.ub * 0.0032);
        else if (ad === "kol") p = citGovde.mapToItem(hedef, U * 0.006 + (ct.width - U * 0.012) * f, tabanY - U * 0.0505);
        else p = citGovde.mapToItem(hedef, ct.width * f, tabanY);                                   // dip
        return { x: p.x, y: p.y };
    }

    Item {
        id: citGovde
        anchors.fill: parent
        rotation: 1.5
        transformOrigin: Item.Bottom

        Canvas {
            anchors.fill: parent
            property color a: ct.ahsap
            property color k: ct.kar
            property real kk: ct.karY
            property color dp: ct.dip
            onAChanged: requestPaint()
            onKChanged: requestPaint()
            onKkChanged: requestPaint()
            onDpChanged: requestPaint()
            onWidthChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                var U = ct.ub;
                function rgb(cc, m) { return Qt.rgba(Math.min(1, cc.r * m), Math.min(1, cc.g * m), Math.min(1, cc.b * m), 1); }
                var tabanY = height - U * 0.010;
                // iki yatay kol
                ctx.fillStyle = rgb(a, 0.88);
                ctx.fillRect(U * 0.004, tabanY - U * 0.048, width - U * 0.008, U * 0.006);
                ctx.fillRect(U * 0.004, tabanY - U * 0.022, width - U * 0.008, U * 0.006);
                // kazıklar (sivri uçlu), aralarında boşluk
                var n = 7;
                for (var i = 0; i < n; i++) {
                    var x = U * 0.006 + i * (width - U * 0.020) / (n - 1);
                    var hh = U * (0.060 + 0.006 * ((i * 5) % 3) / 2);
                    ctx.fillStyle = rgb(a, 0.95 + 0.08 * ((i * 3) % 2));
                    ctx.beginPath();
                    ctx.moveTo(x, tabanY);
                    ctx.lineTo(x, tabanY - hh);
                    ctx.lineTo(x + U * 0.004, tabanY - hh - U * 0.005);
                    ctx.lineTo(x + U * 0.008, tabanY - hh);
                    ctx.lineTo(x + U * 0.008, tabanY);
                    ctx.closePath();
                    ctx.fill();
                    // kazık tepesindeki kar
                    if (kk > 0.45) {
                        ctx.fillStyle = rgb(k, 1.0);
                        ctx.beginPath();
                        ctx.ellipse(x - U * 0.0012, tabanY - hh - U * 0.0065, U * 0.0104, U * 0.004);
                        ctx.fill();
                    }
                }
                // kolların üstündeki kar
                if (kk > 0.45) {
                    ctx.fillStyle = rgb(k, 1.0);
                    ctx.fillRect(U * 0.004, tabanY - U * 0.0505, width - U * 0.008, U * 0.0025);
                }
                // dipteki kar yığını (karsızken çimen)
                ctx.fillStyle = rgb(dp, 0.97);
                ctx.beginPath();
                ctx.moveTo(0, height);
                for (var s = 0; s <= 24; s++) {
                    var xx = width * s / 24;
                    ctx.lineTo(xx, tabanY - U * (0.004 + 0.003 * Math.sin(s * 1.1) + 0.002 * Math.sin(s * 2.9)));
                }
                ctx.lineTo(width, height);
                ctx.closePath();
                ctx.fill();
            }
        }

        // ortadaki tahta: şarkının adı ve sanatçı
        Item {
            id: levha
            width: ct.width * 0.70; height: ct.ub * 0.034
            x: (ct.width - width) / 2; y: ct.height - ct.ub * 0.010 - ct.ub * 0.053
            rotation: -1.2
            Rectangle {
                anchors.fill: parent
                color: Qt.darker(ct.ahsap, 1.05)
                border.width: Math.max(1, ct.ub * 0.0011); border.color: Qt.darker(ct.ahsap, 1.9)
                radius: ct.ub * 0.002
            }
            Rectangle {   // tahtanın üstündeki kar
                visible: ct.karY > 0.45
                x: -ct.ub * 0.002; y: -ct.ub * 0.003; width: parent.width + ct.ub * 0.004; height: ct.ub * 0.004; radius: height / 2
                color: ct.kar
            }
            Item {
                id: yazi
                anchors.fill: parent
                anchors.margins: ct.ub * 0.003
                opacity: 1
                Behavior on opacity { NumberAnimation { duration: 1200 } }
                layer.enabled: true
                layer.effect: ShaderEffect {
                    property size boyut: Qt.size(yazi.width, yazi.height)
                    fragmentShader: Qt.resolvedUrl("shaders/tebesir.frag.qsb")
                }
                Text {
                    width: parent.width; height: parent.height * 0.58
                    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                    text: ct.sarkiGoster ? ct.baslik : ct.saat
                    font.family: "Noto Sans"; font.weight: Font.DemiBold
                    font.pixelSize: Math.round(ct.ub * (ct.sarkiGoster ? 0.0118 : 0.0150))
                    font.letterSpacing: ct.sarkiGoster ? 0 : ct.ub * 0.0012
                    color: ct.tebesir
                }
                Text {
                    y: parent.height * 0.56
                    width: parent.width; height: parent.height * 0.44
                    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                    text: ct.sarkiGoster ? ct.sanatci : ct.tarih
                    font.family: "Noto Sans"
                    font.pixelSize: Math.round(ct.ub * 0.0090); font.letterSpacing: ct.ub * 0.0008
                    color: ct.tebesir; opacity: 0.75
                }
            }
        }
    }
}
