import QtQuick
import org.kde.plasma.plasma5support as P5Support
import "Ahsap.js" as T

// Nord Gece v3: ön plandaki karda, sol altta, hafif eğri bir ahşap tabela. Üstüne tebeşirle işlemci,
// ekran kartı, bellek ve ağ yazılı; köşesindeki demir kola asılı fener VPN'i gösterir:
// VPN açıksa sıcak yanar, kontrol edilirken kısık titrer, doğrulama başarısızsa kızıl yanıp söner,
// kapalıysa söner. Fenerin üstündeki küçük tahtada çıkış şehri (biliniyorsa) yazar.
// Veriler isteğe bağlı ~/.local/bin/hud-stats betiğinden gelir (extras/hud-stats; 2 sn'de bir,
// "hud-stats vpn" dakikada bir). Duvar kağıdı dururken hiç okumaz.
// The data comes from the optional ~/.local/bin/hud-stats script (see extras/).
Item {
    id: tb

    property bool calis: true            // duvar kağıdı çalışıyor mu (durunca okuma yok)
    property real eh: 1000               // ekran yüksekliği (piksel)
    property real gece: 1
    property real parlak: 1
    property real t: 0                   // sahnenin saati (fener titremesi)

    // tabelanın ölçüsü (yükseklik birimi); öğenin kendisi tabelayı ve direkleri kaplar
    readonly property real ub: eh
    width: tb.ub * 0.285; height: tb.ub * 0.215

    // ---------- veriler ----------
    readonly property string statsCmd: "\"$HOME/.local/bin/hud-stats\""
    readonly property string mullvadCmd: "\"$HOME/.local/bin/hud-stats\" vpn"
    property bool veriVar: false
    property real cpuPct: 0
    property var cpuTemp: null
    property var gpu: null
    property real memUsed: 0
    property real memTotal: 1
    property real rxRate: 0
    property real txRate: 0
    property var prevCpu: null
    property var prevNet: null
    property double prevNetTime: 0
    property string vpnState: "bilinmiyor"
    property var mullvadOk: null
    property string exitCity: ""

    // ok: korumalı, check: kontrol ediliyor, leak: bağlı ama doğrulama geçmedi, off: kapalı
    readonly property string vpnLevel: {
        if (vpnState === "bagli" && mullvadOk === true) return "ok";
        if (vpnState === "bagli" && mullvadOk === null) return "check";
        if (vpnState === "bagli" && mullvadOk === false) return "leak";
        return "off";
    }

    function fmtBytes(b) {
        if (b >= 1073741824) return (b / 1073741824).toFixed(1) + " GB";
        if (b >= 1048576) return (b / 1048576).toFixed(1) + " MB";
        if (b >= 1024) return (b / 1024).toFixed(0) + " KB";
        return Math.round(b) + " B";
    }
    function gb(b) { return (b / 1073741824).toFixed(1); }

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            disconnectSource(source);
            var out = String(data["stdout"] || "").trim();
            var js;
            try { js = JSON.parse(out); } catch (e) { return; }
            if (source === tb.mullvadCmd) {
                if (js.hata) { tb.mullvadOk = null; return; }
                // "ok": VPN doğrulandı (true) / doğrulanamadı (false); eski betikler "mullvad" alanı verir
                tb.mullvadOk = js.ok !== undefined ? js.ok : (js.mullvad !== undefined ? js.mullvad : null);
                tb.exitCity = js.sehir || "";
                return;
            }
            if (!js.cpu) return;
            tb.veriVar = true;
            if (tb.prevCpu) {
                var dt = js.cpu.toplam - tb.prevCpu.toplam;
                var di = js.cpu.bos - tb.prevCpu.bos;
                if (dt > 0) tb.cpuPct = Math.max(0, Math.min(100, 100 * (1 - di / dt)));
            }
            tb.prevCpu = js.cpu;
            tb.cpuTemp = js.cpu_sicaklik !== undefined ? js.cpu_sicaklik : null;
            tb.gpu = js.gpu || null;
            if (js.bellek) { tb.memUsed = js.bellek.kullanilan; tb.memTotal = Math.max(1, js.bellek.toplam); }
            var now = Date.now();
            if (js.ag) {
                if (tb.prevNet && tb.prevNet.arayuz === js.ag.arayuz) {
                    var sec = Math.max(0.1, (now - tb.prevNetTime) / 1000);
                    tb.rxRate = Math.max(0, (js.ag.rx - tb.prevNet.rx) / sec);
                    tb.txRate = Math.max(0, (js.ag.tx - tb.prevNet.tx) / sec);
                }
                tb.prevNet = js.ag;
                tb.prevNetTime = now;
            }
            var st = js.vpn ? js.vpn.durum : "yok";
            if (st !== tb.vpnState) {
                tb.vpnState = st;
                tb.mullvadOk = null;
                if (st === "bagli") mullvadGecikme.restart();
            }
        }
    }
    Timer {
        interval: 2000; running: tb.calis; repeat: true; triggeredOnStart: true
        onTriggered: exec.connectSource(tb.statsCmd)
    }
    Timer {
        interval: 60000; running: tb.calis; repeat: true; triggeredOnStart: true
        onTriggered: exec.connectSource(tb.mullvadCmd)
    }
    Timer { id: mullvadGecikme; interval: 3000; onTriggered: exec.connectSource(tb.mullvadCmd) }

    // ---------- renkler ----------
    function karis(c1, c2, k) { return Qt.rgba(c1.r + (c2.r - c1.r) * k, c1.g + (c2.g - c1.g) * k, c1.b + (c2.b - c1.b) * k, 1); }
    readonly property real g2: Math.round(gece * 10) / 10        // renkler adım adım değişsin, tuval az yeniden çizilsin
    readonly property color ahsap: karis(Qt.rgba(0.47, 0.375, 0.315, 1), Qt.rgba(0.225, 0.185, 0.170, 1), g2)
    readonly property color kar: karis(Qt.rgba(0.925, 0.937, 0.957, 1), Qt.rgba(0.50, 0.55, 0.64, 1), g2)
    // v8: mevsim: kar azalınca üstündeki kar erir, dibindeki kar yığını çimen tümseğine döner
    property real karK: 1
    property color zeminRenk: "#5a6050"
    property bool ing: false              // v8: İngilizce yazılar
    readonly property real karY: Math.round(karK * 10) / 10
    readonly property color dip: karis(zeminRenk, kar, karY)
    readonly property color tebesir: karis(Qt.rgba(0.97, 0.97, 0.95, 1), Qt.rgba(0.88, 0.90, 0.92, 1), g2)

    // ---------- fener ----------
    readonly property real alev: {
        if (vpnLevel === "ok") return 0.88 + 0.07 * Math.sin(t * 7.1) + 0.05 * Math.sin(t * 12.7 + 1.0);
        if (vpnLevel === "check") return 0.35 + 0.15 * Math.sin(t * 2.0);
        if (vpnLevel === "leak") return 0.45 + 0.45 * Math.max(0, Math.sin(t * 3.4));
        return 0;
    }
    readonly property color alevRenk: vpnLevel === "leak" ? "#d0525e" : "#ebcb8b"

    // ---------- v6: sincap için ----------
    // Fenere dokunulunca (sincap) bir süre sallanır. Noktalar verilen öğenin koordinatlarında döner;
    // tabela hafif eğri durduğu için hesap tabelanın kendi gövdesinden yapılır.
    // v7: ayı arkasında doğrulup patilerini tahtaya dayayınca tabela eğilir, sayılar titrer
    property real yaslan: 0
    property alias ayiYeri: ayiYuvasi       // v7.2
    property real dokunT: -100
    property real dokunGuc: 0
    function fenereDokun(guc) { dokunT = t; dokunGuc = guc; }
    function nokta(ad, f, hedef) {
        var U = tb.ub, p;
        var dw = U * 0.013, d1 = tb.tx + U * 0.028, d2 = tb.tx + tb.tw - U * 0.028 - dw;
        if (ad === "tahta") p = govde.mapToItem(hedef, tb.tx + tb.tw * f, tb.ty - U * 0.0055);          // tahtanın karlı üstü
        else if (ad === "solDirek") p = govde.mapToItem(hedef, d1 + dw / 2, tb.ty - U * 0.0325);        // sol direğin tepesi
        else if (ad === "sagDirek") p = govde.mapToItem(hedef, d2 + dw / 2, tb.ty + (tb.height - tb.ty) * f); // sağ direk (f: 0 tahta, 1 dip)
        else if (ad === "kol") p = govde.mapToItem(hedef, d1 + dw / 2 - (d1 + dw / 2 - (tb.tx - U * 0.018)) * f, tb.ty - U * 0.0275);
        else if (ad === "fener") p = govde.mapToItem(hedef, fener.x, fener.y + fener.b * 1.5);
        else if (ad === "levha") p = levha.mapToItem(hedef, levha.width * f, -U * 0.0008);
        else if (ad === "arka") p = govde.mapToItem(hedef, tb.tx + tb.tw * f, tb.ty + tb.th * 0.55);    // tahtanın arkası
        else if (ad === "dip") p = govde.mapToItem(hedef, d2 + dw / 2 + U * 0.012, tb.height - U * 0.014);
        else p = govde.mapToItem(hedef, 0, 0);
        return { x: p.x, y: p.y };
    }

    // Tabelanın geometrisi (öğe içinde, piksel)
    readonly property real tx: tb.ub * 0.050        // tahtanın sol kenarı
    readonly property real ty: tb.ub * 0.060        // tahtanın üst kenarı
    readonly property real tw: tb.ub * 0.215
    readonly property real th: tb.ub * 0.110

    // zemindeki yumuşak gölge: tahtanın altında geniş ve soluk, her direğin dibinde küçük ve koyu
    Canvas {
        id: zemin
        width: tb.ub * 0.32; height: tb.ub * 0.05
        x: tb.tx + tb.tw / 2 - width / 2; y: tb.height - tb.ub * 0.012 - height / 2
        onWidthChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            function leke(cx, gen, k, al) {
                ctx.save(); ctx.translate(cx, height / 2); ctx.scale(1, k);
                var g = ctx.createRadialGradient(0, 0, 0, 0, 0, gen);
                g.addColorStop(0, Qt.rgba(0.05, 0.06, 0.08, al)); g.addColorStop(0.5, Qt.rgba(0.05, 0.06, 0.08, al * 0.45)); g.addColorStop(1, Qt.rgba(0.05, 0.06, 0.08, 0));
                ctx.fillStyle = g; ctx.fillRect(-gen, -gen, gen * 2, gen * 2); ctx.restore();
            }
            var u = tb.ub, o = width / 2 - tb.tw / 2;
            leke(width / 2, u * 0.150, 0.13, 0.26);
            leke(o + u * 0.030, u * 0.036, 0.26, 0.40);
            leke(o + tb.tw - u * 0.040, u * 0.036, 0.26, 0.40);
        }
    }
    Canvas {
        id: fenerIsigi
        width: tb.ub * 0.20; height: width
        x: fener.x - width / 2; y: fener.y + tb.ub * 0.012 - height / 2
        opacity: tb.alev * (0.30 + 0.45 * tb.gece) * Math.min(1, tb.parlak)
        visible: opacity > 0.01
        property color renk: tb.alevRenk
        onRenkChanged: requestPaint()
        onWidthChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var r = width / 2;
            var c = renk;
            var g = ctx.createRadialGradient(r, r, 0, r, r, r);
            g.addColorStop(0.00, Qt.rgba(c.r, c.g, c.b, 0.55));
            g.addColorStop(0.12, Qt.rgba(c.r, c.g, c.b, 0.25));
            g.addColorStop(0.45, Qt.rgba(c.r, c.g, c.b, 0.06));
            g.addColorStop(1.00, Qt.rgba(c.r, c.g, c.b, 0.0));
            ctx.fillStyle = g;
            ctx.fillRect(0, 0, width, height);
        }
    }

    // ---- tabelanın kendisi (direkler, tahta, kar), hafif eğri ----
    Item {
        id: govde
        anchors.fill: parent
        // v7.2: ayı arkadan dayanınca tabela yalnızca hafifçe sallanır (v7'de 4 dereceye kadar dönüp
        // direkleriyle birlikte kardan kalkıyordu)
        rotation: -2.5 + tb.yaslan * (0.45 + 0.25 * Math.sin(tb.t * 1.4))
        x: tb.yaslan * tb.ub * 0.0012 * Math.sin(tb.t * 2.3)
        transformOrigin: Item.Bottom

        Canvas {
            id: tahta
            anchors.fill: parent
            property color a: tb.ahsap
            property color k: tb.kar
            property real kk: tb.karY
            property color dp: tb.dip
            onAChanged: requestPaint()
            onKChanged: requestPaint()
            onKkChanged: requestPaint()
            onDpChanged: requestPaint()
            onWidthChanged: requestPaint()
            onPaint: {
                // v8.3: yuvarlak direkler, arkada eğik destekler, satır başına bir tahta; dipte zemine karışan
                // kar (karsızken toprak, taş ve ot). Direklerin ve tahtanın yeri eskisiyle aynı.
                var ctx = getContext("2d");
                ctx.reset();
                var A = a, K = k, U = tb.ub, i;
                var dw = U * 0.013, m1 = tb.tx + U * 0.028 + dw / 2, m2 = tb.tx + tb.tw - U * 0.028 - dw / 2;
                var yb = height - U * 0.012, X = tb.tx, Y = tb.ty, W = tb.tw, H = tb.th;
                // arkadan yere inen destekler
                T.destek(ctx, m1 - U * 0.002, Y + H * 0.86, m1 - U * 0.027, yb - U * 0.001, U * 0.0076, A);
                T.destek(ctx, m2 + U * 0.002, Y + H * 0.86, m2 + U * 0.027, yb - U * 0.001, U * 0.0076, A);
                T.direk(ctx, m1, Y - U * 0.032, yb - U * 0.0005, dw * 1.12, A, 1, U);
                T.direk(ctx, m2, Y - U * 0.006, yb - U * 0.0005, dw * 1.12, A, 2, U);
                // iki direği bağlayan alt kiriş
                T.tahta(ctx, m1 - U * 0.012, Y + H + U * 0.0085, m2 - m1 + U * 0.024, U * 0.0075, A, 11, U);
                T.civi(ctx, m1, Y + H + U * 0.012, U); T.civi(ctx, m2, Y + H + U * 0.012, U);
                // fener kolu: sol direğin tepesinden sola uzanan dövme demir, altında kıvrık payanda
                ctx.strokeStyle = "#1f2229"; ctx.lineCap = "round";
                ctx.lineWidth = Math.max(2, U * 0.0028);
                ctx.beginPath(); ctx.moveTo(m1, Y - U * 0.026); ctx.lineTo(X - U * 0.0195, Y - U * 0.026); ctx.quadraticCurveTo(X - U * 0.0235, Y - U * 0.0262, X - U * 0.0230, Y - U * 0.0295); ctx.stroke();
                ctx.lineWidth = Math.max(1.5, U * 0.0020);
                ctx.beginPath(); ctx.moveTo(m1, Y - U * 0.006); ctx.bezierCurveTo(X + U * 0.018, Y - U * 0.007, X + U * 0.004, Y - U * 0.014, X - U * 0.001, Y - U * 0.026); ctx.stroke();
                ctx.lineWidth = Math.max(1, U * 0.0015);
                ctx.beginPath(); ctx.arc(X + U * 0.0165, Y - U * 0.0175, U * 0.0036, 0.4, Math.PI * 1.75); ctx.stroke();
                // tahtanın arkasındaki koyuluk ve beş tahta (her satıra bir)
                ctx.fillStyle = T.rgb(A, 0.24); ctx.fillRect(X + U * 0.002, Y + U * 0.002, W - U * 0.004, H - U * 0.004);
                var n = 5, ph = H / n;
                for (i = 0; i < n; i++) {
                    T.tahta(ctx, X, Y + i * ph, W, ph - U * 0.0010, A, i * 3 + 5, U);
                    // çiviler tahtanın iki ucunda (yazının altında kalıp rakamlara karışmasın)
                    T.civi(ctx, X + U * 0.0045, Y + (i + 0.30) * ph, U); T.civi(ctx, X + U * 0.0060, Y + (i + 0.72) * ph, U);
                    T.civi(ctx, X + W - U * 0.0058, Y + (i + 0.30) * ph, U); T.civi(ctx, X + W - U * 0.0044, Y + (i + 0.72) * ph, U);
                }
                if (kk > 0.45) {
                    T.karOrt(ctx, m1 - dw * 0.66, m1 + dw * 0.66, Y - U * 0.0305, U * 0.0062, K, 4, U);
                    T.karOrt(ctx, X - U * 0.018, X + U * 0.012, Y - U * 0.0268, U * 0.0028, K, 5, U);
                    T.karOrt(ctx, m1 + U * 0.010, m2 - U * 0.010, Y + H + U * 0.0092, U * 0.0034, K, 6, U);
                    for (i = 0; i < 9; i++) T.sarkit(ctx, X + W * [0.04, 0.07, 0.12, 0.31, 0.35, 0.58, 0.63, 0.90, 0.955][i], Y + H - U * 0.0014, U * [0.006, 0.0095, 0.004, 0.005, 0.0075, 0.004, 0.006, 0.0085, 0.005][i], U);
                }
                // dip
                var G = T.rgb(K, 0.52);
                T.tas(ctx, m2 - U * 0.019, yb + U * 0.0035, U * 0.0072, G, K, kk, U);
                T.tas(ctx, m1 + U * 0.017, yb + U * 0.0040, U * 0.0058, G, K, kk, U);
                T.yigin(ctx, m1 - U * 0.008, yb + U * 0.001, U * 0.042, U * (0.0055 + 0.0060 * kk), dp, true);
                T.yigin(ctx, m2 + U * 0.009, yb + U * 0.001, U * 0.040, U * (0.0050 + 0.0060 * kk), dp, false);
                T.tas(ctx, m1 - U * 0.021, yb + U * 0.0062, U * 0.0064, G, K, kk, U);
                T.tas(ctx, m2 + U * 0.015, yb + U * 0.0068, U * 0.0050, G, K, kk, U);
                if (kk < 0.6) {
                    var ob = U * 0.019 * (1 - kk);
                    T.ot(ctx, m1 + U * 0.0035, yb + U * 0.0050, U * 0.016, ob, dp, 1, U); T.ot(ctx, m1 - U * 0.012, yb + U * 0.0065, U * 0.013, ob * 0.75, dp, 2, U);
                    T.ot(ctx, m2 - U * 0.0060, yb + U * 0.0055, U * 0.015, ob * 0.85, dp, 3, U); T.ot(ctx, m2 + U * 0.0065, yb + U * 0.0060, U * 0.016, ob, dp, 4, U);
                    T.ot(ctx, m2 + U * 0.026, yb + U * 0.0050, U * 0.012, ob * 0.65, dp, 5, U);
                } else {   // karın içinden çıkan birkaç kuru sap
                    T.ot(ctx, m1 + U * 0.012, yb + U * 0.0010, U * 0.010, U * 0.011, T.rgb(A, 1.3), 6, U);
                }
            }
        }

        // ---- tebeşir yazısı ----
        Item {
            id: yazilar
            x: tb.tx + tb.ub * 0.010; y: tb.ty
            rotation: tb.yaslan * 0.9 * Math.sin(tb.t * 9.0)
            width: tb.tw - tb.ub * 0.020; height: tb.th - tb.ub * 0.001
            layer.enabled: true
            layer.effect: ShaderEffect {
                property size boyut: Qt.size(yazilar.width, yazilar.height)
                fragmentShader: Qt.resolvedUrl("shaders/tebesir.frag.qsb")
            }
            readonly property real satir: height / 5
            readonly property real fp: Math.round(tb.ub * 0.0148)
            component Satir: Item {
                property string etiket: ""
                property string deger: ""
                property int sira: 0
                width: yazilar.width; height: yazilar.satir
                y: sira * yazilar.satir
                Text {
                    id: etk
                    anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
                    text: parent.etiket
                    font.family: "Noto Sans"; font.weight: Font.DemiBold
                    font.pixelSize: yazilar.fp; font.letterSpacing: yazilar.fp * 0.08
                    color: tb.tebesir; opacity: 0.72
                }
                Text {   // v8.3: uzun ağ hızları etiketin üstüne binmesin: sığmazsa biraz küçülür
                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - etk.implicitWidth - yazilar.fp * 0.5
                    horizontalAlignment: Text.AlignRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(4, Math.round(yazilar.fp * 0.6))
                    text: parent.deger
                    font.family: "Noto Sans"; font.weight: Font.DemiBold
                    font.pixelSize: yazilar.fp; font.letterSpacing: yazilar.fp * 0.03
                    color: tb.tebesir
                }
            }
            Satir {
                sira: 0; etiket: "CPU"
                deger: tb.veriVar ? Math.round(tb.cpuPct) + "%" + (tb.cpuTemp !== null ? "   " + Math.round(tb.cpuTemp) + "°" : "") : "–"
            }
            Satir {
                sira: 1; etiket: "GPU"
                deger: tb.gpu ? Math.round(tb.gpu.kullanim) + "%   " + Math.round(tb.gpu.sicaklik) + "°" : "–"
            }
            Satir {
                sira: 2; etiket: "VRAM"
                deger: tb.gpu ? (tb.gpu.vram_kul / 1024).toFixed(1) + " / " + (tb.gpu.vram_top / 1024).toFixed(0) + " GB" : "–"
            }
            Satir {
                sira: 3; etiket: "RAM"
                deger: tb.veriVar ? tb.gb(tb.memUsed) + " / " + tb.gb(tb.memTotal) + " GB" : "–"
            }
            Satir {
                sira: 4; etiket: tb.ing ? "NET" : "AĞ"
                deger: tb.veriVar ? "↓ " + tb.fmtBytes(tb.rxRate) + "/s   ↑ " + tb.fmtBytes(tb.txRate) + "/s" : "–"
            }
        }

        // v7.2: arkadan dayanan ayının tahtanın üstünden görünen kısmı (tahtanın önünde, VPN levhasının
        // arkasında); öğe ekranın koordinatlarında (AyiOlayi buraya çizer)
        Item {
            id: ayiYuvasi
            x: -tb.x - govde.x; y: -tb.y
            width: tb.parent ? tb.parent.width : 0; height: tb.parent ? tb.parent.height : 0
        }

        // v8.3: küçük levhanın iki çıtası ve tahtanın üstündeki kar: arkadan dayanan ayının önünde kalır
        Canvas {
            x: tb.tx - tb.ub * 0.010; y: tb.ty - tb.ub * 0.026
            width: tb.tw + tb.ub * 0.020; height: tb.ub * 0.034
            property color a: tb.ahsap
            property color k: tb.kar
            property real kk: tb.karY
            onAChanged: requestPaint()
            onKChanged: requestPaint()
            onKkChanged: requestPaint()
            onWidthChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d"), U = tb.ub, X = U * 0.010, Y = U * 0.026, W = tb.tw;
                ctx.reset();
                T.destek(ctx, X + W * 0.45, Y - U * 0.022, X + W * 0.447, Y + U * 0.0005, U * 0.0062, a);
                T.destek(ctx, X + W * 0.85, Y - U * 0.020, X + W * 0.853, Y + U * 0.0005, U * 0.0062, a);
                if (kk > 0.45) T.karOrt(ctx, X - U * 0.004, X + W + U * 0.004, Y + U * 0.0006, U * 0.0088, k, 3, U);
            }
        }

        // ---- fenerin üstündeki küçük tahta: VPN ve çıkış şehri ----
        Item {
            id: levha
            x: tb.tx + tb.tw * 0.34; y: tb.ty - tb.ub * 0.040
            width: tb.tw * 0.62; height: tb.ub * 0.026
            rotation: 3 + tb.yaslan * 2.2 * Math.sin(tb.t * 2.0)   // v7.2: ayı dayanınca çıtalarının üstünde sallanır
            transformOrigin: Item.Bottom
            Canvas {   // v8.3: kalın bir tahta, üstünde kar (altındaki iki çıta tahtanın tuvalinde)
                x: -tb.ub * 0.006; y: -tb.ub * 0.010
                width: parent.width + tb.ub * 0.012; height: parent.height + tb.ub * 0.014
                property color a: tb.ahsap
                property color k: tb.kar
                property real kk: tb.karY
                onAChanged: requestPaint()
                onKChanged: requestPaint()
                onKkChanged: requestPaint()
                onWidthChanged: requestPaint()
                onPaint: {
                    var ctx = getContext("2d"), U = tb.ub;
                    ctx.reset();
                    T.tahta(ctx, U * 0.006, U * 0.010, levha.width, levha.height, a, 21, U);
                    T.civi(ctx, U * 0.006 + levha.width * 0.045, U * 0.010 + levha.height * 0.28, U); T.civi(ctx, U * 0.006 + levha.width * 0.045, U * 0.010 + levha.height * 0.72, U);
                    T.civi(ctx, U * 0.006 + levha.width * 0.955, U * 0.010 + levha.height * 0.28, U); T.civi(ctx, U * 0.006 + levha.width * 0.955, U * 0.010 + levha.height * 0.72, U);
                    if (kk > 0.45) T.karOrt(ctx, U * 0.004, U * 0.008 + levha.width, U * 0.0106, U * 0.0062, k, 8, U);
                }
            }
            Text {
                anchors.centerIn: parent
                width: parent.width - tb.ub * 0.008
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: "VPN · " + (tb.vpnLevel === "ok" ? (tb.exitCity !== "" ? tb.exitCity.toLocaleUpperCase(Qt.locale(tb.ing ? "en_US" : "tr_TR")) : (tb.ing ? "PROTECTED" : "KORUMALI"))
                                : tb.vpnLevel === "check" ? (tb.ing ? "CHECKING" : "KONTROL") : tb.vpnLevel === "leak" ? (tb.ing ? "LEAK?" : "SIZINTI?") : (tb.ing ? "OFF" : "KAPALI"))
                font.family: "Noto Sans"; font.weight: Font.DemiBold
                font.pixelSize: Math.round(tb.ub * 0.0118); font.letterSpacing: tb.ub * 0.0012
                color: tb.tebesir
                opacity: 0.9
                layer.enabled: true
                layer.effect: ShaderEffect {
                    property size boyut: Qt.size(levha.width, levha.height)
                    fragmentShader: Qt.resolvedUrl("shaders/tebesir.frag.qsb")
                }
            }
        }

        // ---- asılı fener ----
        Item {
            id: fener
            x: tb.tx - tb.ub * 0.016; y: tb.ty - tb.ub * 0.024
            // v6: sincap dokununca bir süre sallanır
            readonly property real salGecen: Math.max(0, tb.t - tb.dokunT)
            rotation: 3 * Math.sin(tb.t * 0.7) + tb.dokunGuc * 22 * Math.exp(-salGecen / 1.8) * Math.sin(salGecen * 6.5)
            transformOrigin: Item.Top
            readonly property real b: tb.ub * 0.010
            Rectangle { x: -width / 2; y: 0; width: Math.max(1, tb.ub * 0.0011); height: fener.b * 0.6; color: "#1f2229" }
            Sekil { u: fener.b; renk: "#262a31"; d: "M-.16 .42L.16 .42L.30 .58L.66 .82C.72 .90 .70 .98 .62 .98L-.62 .98C-.70 .98 -.72 .90 -.66 .82L-.30 .58Z" }      // kapak
            Sekil { u: fener.b; renk: "#262a31"; cizgi: 0.09; d: "M-.5 .95C-1.02 1.25 -1.02 1.9 -.54 2.24M.5 .95C1.02 1.25 1.02 1.9 .54 2.24" }                       // yanlardaki tel
            Rectangle {   // cam ve alev
                x: -width / 2; y: fener.b * 0.85; width: fener.b * 0.95; height: fener.b * 1.35
                radius: fener.b * 0.18
                color: tb.alev > 0.02 ? Qt.rgba(tb.alevRenk.r, tb.alevRenk.g * (0.85 + 0.15 * tb.alev), tb.alevRenk.b * (0.7 + 0.3 * tb.alev), 0.45 + 0.55 * tb.alev)
                                     : Qt.rgba(0.20, 0.23, 0.28, 1)
                border.width: Math.max(1, tb.ub * 0.0012); border.color: "#262a31"
                Rectangle {   // fitil ışığı
                    anchors.centerIn: parent
                    width: parent.width * 0.32; height: parent.height * 0.45; radius: width / 2
                    color: "#fff3dc"; opacity: tb.vpnLevel === "ok" ? tb.alev : (tb.vpnLevel === "leak" ? tb.alev * 0.6 : 0)
                }
            }
            Rectangle {   // taban
                x: -width / 2; y: fener.b * 2.18; width: fener.b * 1.15; height: fener.b * 0.28
                radius: height * 0.4; color: "#262a31"
            }
        }
    }
}
