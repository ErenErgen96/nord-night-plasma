import QtQuick
import org.kde.plasma.plasma5support as P5Support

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
    readonly property color ahsap: karis(Qt.rgba(0.45, 0.38, 0.33, 1), Qt.rgba(0.22, 0.19, 0.18, 1), g2)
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

    // zemindeki yumuşak gölge ve fenerin karda bıraktığı ışık
    Canvas {
        id: zemin
        width: tb.ub * 0.30; height: tb.ub * 0.06
        x: tb.tx + tb.tw / 2 - width / 2 + tb.ub * 0.01; y: tb.height - height * 0.62
        opacity: 0.55
        onWidthChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            ctx.save();
            ctx.scale(1, height / width);
            var r = width / 2;
            var g = ctx.createRadialGradient(r, r, 0, r, r, r);
            g.addColorStop(0.0, Qt.rgba(0.05, 0.06, 0.08, 0.55));
            g.addColorStop(1.0, Qt.rgba(0.05, 0.06, 0.08, 0.0));
            ctx.fillStyle = g;
            ctx.fillRect(0, 0, width, width);
            ctx.restore();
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
                var ctx = getContext("2d");
                ctx.reset();
                var A = a, K = k;
                function rgb(c, m, al) { return Qt.rgba(Math.min(1, c.r * m), Math.min(1, c.g * m), Math.min(1, c.b * m), al === undefined ? 1 : al); }
                // direkler
                var dw = tb.ub * 0.013;
                var d1 = tb.tx + tb.ub * 0.028, d2 = tb.tx + tb.tw - tb.ub * 0.028 - dw;
                ctx.fillStyle = rgb(A, 0.80);
                ctx.fillRect(d1, tb.ty - tb.ub * 0.032, dw, height - tb.ty + tb.ub * 0.02);
                ctx.fillRect(d2, tb.ty + tb.ub * 0.01, dw, height - tb.ty);
                ctx.fillStyle = rgb(A, 0.62);
                ctx.fillRect(d1 + dw * 0.65, tb.ty - tb.ub * 0.032, dw * 0.35, height);
                ctx.fillRect(d2 + dw * 0.65, tb.ty, dw * 0.35, height);
                // fener kolu (sol direğin tepesinden sola uzanan demir)
                ctx.strokeStyle = "#1f2229";
                ctx.lineWidth = Math.max(2, tb.ub * 0.0028);
                ctx.beginPath();
                ctx.moveTo(d1 + dw / 2, tb.ty - tb.ub * 0.026);
                ctx.lineTo(tb.tx - tb.ub * 0.020, tb.ty - tb.ub * 0.026);
                ctx.moveTo(d1 + dw / 2, tb.ty - tb.ub * 0.010);
                ctx.lineTo(tb.tx - tb.ub * 0.002, tb.ty - tb.ub * 0.026);
                ctx.stroke();
                // tahtalar (üç yatay tahta, çivili)
                var n = 3, ph = tb.th / n;
                for (var i = 0; i < n; i++) {
                    var y = tb.ty + i * ph;
                    var m = 0.92 + 0.10 * ((i * 7) % 3) / 2;
                    ctx.fillStyle = rgb(A, m);
                    ctx.fillRect(tb.tx, y, tb.tw, ph - Math.max(1, tb.ub * 0.0012));
                    // damarlar
                    ctx.strokeStyle = rgb(A, m * 0.78, 0.6);
                    ctx.lineWidth = Math.max(1, tb.ub * 0.0007);
                    for (var q = 0; q < 3; q++) {
                        ctx.beginPath();
                        var yy = y + ph * (0.25 + 0.25 * q) + Math.sin(i * 3 + q) * ph * 0.05;
                        ctx.moveTo(tb.tx + tb.ub * 0.004, yy);
                        ctx.bezierCurveTo(tb.tx + tb.tw * 0.35, yy - ph * 0.08, tb.tx + tb.tw * 0.6, yy + ph * 0.10, tb.tx + tb.tw - tb.ub * 0.004, yy - ph * 0.03);
                        ctx.stroke();
                    }
                    // çiviler
                    ctx.fillStyle = "#2b2f36";
                    ctx.beginPath(); ctx.arc(d1 + dw / 2, y + ph / 2, tb.ub * 0.0016, 0, Math.PI * 2); ctx.fill();
                    ctx.beginPath(); ctx.arc(d2 + dw / 2, y + ph / 2, tb.ub * 0.0016, 0, Math.PI * 2); ctx.fill();
                }
                // kenar çizgisi
                ctx.strokeStyle = rgb(A, 0.45, 0.9);
                ctx.lineWidth = Math.max(1, tb.ub * 0.0014);
                ctx.strokeRect(tb.tx, tb.ty, tb.tw, tb.th);
                // üst kenardaki kar (v8: karsız mevsimde yok)
                if (kk > 0.45) {
                ctx.fillStyle = rgb(K, 1.0);
                ctx.beginPath();
                ctx.moveTo(tb.tx - tb.ub * 0.003, tb.ty + tb.ub * 0.002);
                for (var s = 0; s <= 20; s++) {
                    var xx = tb.tx - tb.ub * 0.003 + (tb.tw + tb.ub * 0.006) * s / 20;
                    var hh = tb.ub * (0.0045 + 0.0030 * Math.sin(s * 1.3) * Math.sin(s * 0.45) + 0.002 * Math.sin(s * 2.7));
                    ctx.lineTo(xx, tb.ty - hh);
                }
                ctx.lineTo(tb.tx + tb.tw + tb.ub * 0.003, tb.ty + tb.ub * 0.002);
                ctx.closePath();
                ctx.fill();
                // kolun ve direk tepesinin üstünde biraz kar
                ctx.fillRect(d1 - tb.ub * 0.001, tb.ty - tb.ub * 0.036, dw + tb.ub * 0.002, tb.ub * 0.005);
                }
                // direklerin dibindeki kar yığını (karsızken çimen tümseği)
                var yb = height - tb.ub * 0.012;
                ctx.fillStyle = rgb(dp, 0.96);
                ctx.beginPath();
                ctx.ellipse(d1 - tb.ub * 0.020, yb - tb.ub * 0.010, dw + tb.ub * 0.040, tb.ub * 0.022);
                ctx.fill();
                ctx.beginPath();
                ctx.ellipse(d2 - tb.ub * 0.018, yb - tb.ub * 0.008, dw + tb.ub * 0.036, tb.ub * 0.020);
                ctx.fill();
            }
        }

        // ---- tebeşir yazısı ----
        Item {
            id: yazilar
            x: tb.tx + tb.ub * 0.010; y: tb.ty + tb.ub * 0.006
            rotation: tb.yaslan * 0.9 * Math.sin(tb.t * 9.0)
            width: tb.tw - tb.ub * 0.020; height: tb.th - tb.ub * 0.010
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
                    anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
                    text: parent.etiket
                    font.family: "Noto Sans"; font.weight: Font.DemiBold
                    font.pixelSize: yazilar.fp; font.letterSpacing: yazilar.fp * 0.08
                    color: tb.tebesir; opacity: 0.72
                }
                Text {
                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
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

        // ---- fenerin üstündeki küçük tahta: VPN ve çıkış şehri ----
        Item {
            id: levha
            x: tb.tx + tb.tw * 0.34; y: tb.ty - tb.ub * 0.040
            width: tb.tw * 0.62; height: tb.ub * 0.026
            rotation: 3 + tb.yaslan * 2.2 * Math.sin(tb.t * 2.0)   // v7.2: ayı dayanınca iplerinde sallanır
            transformOrigin: Item.Top
            Rectangle {
                anchors.fill: parent
                color: Qt.darker(tb.ahsap, 1.08)
                border.width: Math.max(1, tb.ub * 0.0012); border.color: Qt.darker(tb.ahsap, 1.9)
                radius: tb.ub * 0.002
            }
            Rectangle {   // tahtayı direğe bağlayan iki ip
                x: parent.width * 0.15; y: parent.height; width: Math.max(1, tb.ub * 0.0012); height: tb.ub * 0.016
                color: "#1f2229"
            }
            Rectangle {
                x: parent.width * 0.85; y: parent.height; width: Math.max(1, tb.ub * 0.0012); height: tb.ub * 0.020
                color: "#1f2229"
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
            Rectangle {   // kapak
                x: -width / 2; y: fener.b * 0.55; width: fener.b * 1.15; height: fener.b * 0.32
                radius: height * 0.4; color: "#262a31"
            }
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
