import QtQuick
import "Ahsap.js" as T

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
    readonly property color ahsap: karis(Qt.rgba(0.47, 0.375, 0.315, 1), Qt.rgba(0.225, 0.185, 0.170, 1), g2)
    readonly property color kar: karis(Qt.rgba(0.925, 0.937, 0.957, 1), Qt.rgba(0.50, 0.55, 0.64, 1), g2)
    // v8: mevsim: kar azalınca üstündeki kar erir, dibindeki kar yığını çimen tümseğine döner
    property real karK: 1
    property color zemin: "#5a6050"
    property bool ing: false              // v8: İngilizce yazılar
    readonly property real karY: Math.round(karK * 10) / 10
    readonly property color dip: karis(zemin, kar, karY)
    readonly property color tebesir: karis(Qt.rgba(0.97, 0.97, 0.95, 1), Qt.rgba(0.88, 0.90, 0.92, 1), g2)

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
            // dipteki kar ve gölge kenarlarda kesilmesin diye çitten biraz geniş
            x: -ct.ub * 0.030; width: ct.width + ct.ub * 0.060; height: ct.height + ct.ub * 0.020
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
                // v8.3: yuvarlatılmış kazıklar, damarlı kollar; dipte zemine karışan kar ya da ot.
                // Kazıkların yeri ve boyu eskisiyle aynı (sincap ve kuşlar üstlerine basar).
                var ctx = getContext("2d");
                ctx.reset();
                ctx.translate(ct.ub * 0.030, 0);
                var U = ct.ub, W = ct.width, tabanY = ct.height - U * 0.010, i, n = 7;
                // gölge
                ctx.save(); ctx.translate(W / 2, tabanY + U * 0.003); ctx.scale(1, 0.085);
                var g = ctx.createRadialGradient(0, 0, 0, 0, 0, W * 0.5);
                g.addColorStop(0, Qt.rgba(0.05, 0.06, 0.08, 0.40 - 0.20 * kk)); g.addColorStop(0.7, Qt.rgba(0.05, 0.06, 0.08, 0.24 - 0.12 * kk)); g.addColorStop(1, Qt.rgba(0.05, 0.06, 0.08, 0));
                ctx.fillStyle = g; ctx.fillRect(-W / 2, -W / 2, W, W); ctx.restore();
                T.tahta(ctx, U * 0.005, tabanY - U * 0.0490, W - U * 0.010, U * 0.0078, a, 31, U);
                T.tahta(ctx, U * 0.005, tabanY - U * 0.0235, W - U * 0.010, U * 0.0078, a, 34, U);
                for (i = 0; i < n; i++) {
                    var x = U * 0.006 + i * (W - U * 0.020) / (n - 1), hh = U * (0.060 + 0.006 * ((i * 5) % 3) / 2);
                    var w = U * 0.0094, xs = x - U * 0.0007, m = 0.94 + 0.12 * ((i * 3) % 4) / 3, ust = tabanY - hh;
                    var eg = U * 0.0012 * Math.sin(i * 2.3);
                    var kg = ctx.createLinearGradient(xs, 0, xs + w, 0);
                    kg.addColorStop(0, T.rgb(a, m * 0.62)); kg.addColorStop(0.22, T.rgb(a, m * 0.94)); kg.addColorStop(0.70, T.rgb(a, m * 1.14)); kg.addColorStop(1, T.rgb(a, m * 0.66));
                    ctx.fillStyle = kg; ctx.beginPath();
                    ctx.moveTo(xs + eg, tabanY + U * 0.002); ctx.lineTo(xs, ust + U * 0.0008);
                    ctx.quadraticCurveTo(xs + w * 0.18, ust - U * 0.0030, xs + w * 0.48, ust - U * 0.0056); ctx.quadraticCurveTo(xs + w * 0.80, ust - U * 0.0034, xs + w, ust + U * 0.0004);
                    ctx.lineTo(xs + w + eg, tabanY + U * 0.002); ctx.closePath(); ctx.fill();
                    var r = T.ras(i + 60);
                    ctx.lineWidth = Math.max(0.7, U * 0.0005);
                    for (var q = 0; q < 5; q++) {
                        var gx = xs + w * (0.14 + 0.72 * r()), gy = ust + hh * 0.75 * r();
                        ctx.strokeStyle = T.rgb(a, 0.46, 0.5); ctx.beginPath(); ctx.moveTo(gx, gy); ctx.lineTo(gx + U * 0.0004 * (r() - 0.5), Math.min(tabanY, gy + U * (0.006 + 0.014 * r()))); ctx.stroke();
                    }
                    T.civi(ctx, xs + w * 0.5, tabanY - U * 0.0452, U); T.civi(ctx, xs + w * 0.5, tabanY - U * 0.0196, U);
                    if (kk > 0.45) {
                        T.karOrt(ctx, xs - U * 0.0008, xs + w + U * 0.0008, ust - U * 0.0012, U * 0.0066, k, i + 12, U);
                        if (i < n - 1) T.karOrt(ctx, xs + w + U * 0.0006, xs + (W - U * 0.020) / (n - 1) - U * 0.0006, tabanY - U * 0.0484, U * 0.0036, k, i + 22, U);
                    }
                }
                T.savrulma(ctx, -U * 0.026, W + U * 0.026, tabanY + U * 0.0015, U * (0.0034 + 0.0080 * kk), dp, 5, U);
                if (kk < 0.6) for (i = 0; i < 9; i++)
                    T.ot(ctx, U * 0.012 + i * (W - U * 0.024) / 8 + U * 0.004 * Math.sin(i * 2.7), tabanY + U * 0.0045, U * 0.013, U * (0.010 + 0.007 * ((i * 4) % 5) / 4) * (1 - kk), dp, i + 30, U);
            }
        }

        // ortadaki tahta: şarkının adı ve sanatçı
        Item {
            id: levha
            width: ct.width * 0.70; height: ct.ub * 0.034
            x: (ct.width - width) / 2; y: ct.height - ct.ub * 0.010 - ct.ub * 0.053
            rotation: -1.2
            Canvas {
                x: -ct.ub * 0.006; y: -ct.ub * 0.010
                width: parent.width + ct.ub * 0.012; height: parent.height + ct.ub * 0.014
                property color a: ct.ahsap
                property color k: ct.kar
                property real kk: ct.karY
                onAChanged: requestPaint()
                onKChanged: requestPaint()
                onKkChanged: requestPaint()
                onWidthChanged: requestPaint()
                onPaint: {
                    var ctx = getContext("2d"), U = ct.ub, x = U * 0.006, y = U * 0.010, w = levha.width, h = levha.height;
                    ctx.reset();
                    ctx.fillStyle = Qt.rgba(0.04, 0.04, 0.06, 0.30); ctx.fillRect(x + U * 0.0015, y + h * 0.5, w, h * 0.5 + U * 0.0022);      // çitin üstüne düşen gölge
                    T.tahta(ctx, x, y, w, h * 0.52, a, 41, U); T.tahta(ctx, x, y + h * 0.52, w, h * 0.48, a, 47, U);
                    T.civi(ctx, x + w * 0.028, y + h * 0.25, U); T.civi(ctx, x + w * 0.028, y + h * 0.76, U); T.civi(ctx, x + w * 0.972, y + h * 0.25, U); T.civi(ctx, x + w * 0.972, y + h * 0.76, U);
                    if (kk > 0.45) T.karOrt(ctx, x - U * 0.002, x + w + U * 0.002, y + U * 0.0006, U * 0.0066, k, 9, U);
                }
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
