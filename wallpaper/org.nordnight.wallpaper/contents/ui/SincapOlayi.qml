import QtQuick
import org.kde.plasma.plasma5support as P5Support

// Nord Gece v6: sincap. Ara sıra (müzik çalarken biraz daha sık) sağdaki büyük çamın dalından gelir:
// kar silkelenir, karda zıplayıp minik izler bırakır, saat çitinin kazıklarında sekip saate bakar,
// dock'un üstüne atlar, adacıktan adacığa zıplar, yolda rastgele bir şeyler yapar (fındık kemirir,
// uyuklar, temizlenir, iki adacığın arasından kafasını uzatır, arkadaki karı eşip fındık bulur,
// kayar, müzikte kuyruğunu sallayıp başını sallar, kar yağarken tanelere pati atar, kediyi görünce
// donup kaçar), sonra sol öndeki tabelaya tırmanır, fenere dokunup sallar ve tabelanın arkasında
// kaybolur. Bazen yolu tersinden yapar: tabelanın arkasından çıkıp çama tırmanarak gider.
//
// Dock'un yeri: Synthwave Dock v17 adacıklarının yerini ~/.cache/synthwave-dock/konum.json'a yazar.
// Dosya yoksa, eskiyse (20 dakikadan uzun süre yenilenmediyse) ya da başka bir ekranınsa sincap
// dock'a çıkmaz, karda yürür. Dock sincabın altında kayarsa (şarkı adacığı gelip gidince) sincap
// ya kayarak ya da ürküp zıplayarak yeni kenara geçer; durduğu adacık kaybolursa kara atlar.
// Duvar kağıdı panelin arkasında çizildiği için sincap yalnızca adacıkların üst kenarında ve
// aralarında durur, hiçbir zaman bir adacığın içinde değil.
// Her şey sahnenin kare saatiyle ilerler (ilerle(dt)); duvar kağıdı dururken sincap da durur.
Item {
    id: so

    property real gece: 1
    property real parlak: 1
    property real t: 0
    property real nabiz: 0
    property bool muzik: false
    property bool karYagiyor: false
    property bool kediDisarida: false
    property bool test: false
    property Item tabela: null
    property Item cit: null
    property bool tabelaVar: true
    property bool citVar: true
    property bool bosta: false                      // v7: 10 dakikadır dokunulmadı: dock'ta kıvrılıp uyur
    // v8: mevsim. Sonbaharda yere fındık gömer; baharda eşeler, bulamaz, şaşkın şaşkın bakınır.
    property string mev: "kis"
    property real karK: 1
    property real agacKar: 1
    property color zeminRenk: "#5a6050"
    property bool testGom: false                    // deneme: bu gezide kesin gömsün / arasın
    property real soru: 0                           // şaşkınlık balonu (0..1)

    readonly property real ww: width
    readonly property real hh: height
    readonly property real b: hh * 0.019          // gövde boyu
    readonly property bool hareketli: (olay && !bostaUyuyor) || izModel.count > 0 || parcaModel.count > 0
    property bool arkada: false                     // tabelanın arkasındayken (main.qml z'yi buna göre ayarlar)

    // ---------- zamanlama ----------
    property bool olay: false
    property real sonraki: 150 + Math.random() * 240
    property real zaman: 0
    function ilerle(dt) {
        zaman += dt;
        parcaIlerle(dt);
        izIlerle(dt);
        if (!olay) {
            if (test) { if (sonraki > 3) sonraki = 3; }
            sonraki -= dt * (muzik ? 1.6 : 1.0);
            if (sonraki <= 0) basla();
            return;
        }
        adimIlerle(dt);
        pozIlerle(dt);
    }
    function bitir() {
        olay = false; gorunur = 0; arkada = false; findik = false;
        sonraki = test ? 3 : 360 + so.rastgele() * 600;
    }
    // v7.2: ayının sırtına atlar: buradaki sincap kaybolur, ayı kendi kopyasını çizer
    function binisAl() {
        if (!olay || gorunur < 0.5) return null;
        var p = { x: sx, y: sy - zipY, yon: yon };
        olay = false; gorunur = 0; arkada = false; findik = false; cigniyor = false;
        return p;
    }
    // v7: ayı büyük çama sırtını sürterken sincap dalda belirip kızar: kuyruğunu çırpar, sıçrar, sonra kaçar
    function azarla(sure) {
        if (olay) return;
        var cam = buyukCam();
        olay = true; ai = 0; st = 0; sicVar = false; hizCarpan = 1; arkada = false; findik = false; cigniyor = false;
        aci = 0; gorunur = 0; pUyku = 0; pOn = 0; kabarikHedef = 1;
        poz("dort");
        adimlar = [{ k: "konum", p: dal(cam, 0.12), yon: -1, poz: "dort" }, { k: "belir", sure: 0.4 },
                   { k: "kos", p: dal(cam, 0.45) },
                   { k: "dur", sure: sure, poz: "izle", azar: true, sabitYon: -1 },
                   { k: "kos", p: dal(cam, 0.10) }, { k: "kaybol", sure: 0.5 },
                   { k: "f", f: function () { so.olay = false; so.gorunur = 0; } }];
    }

    // ---------- dock'un yeri ----------
    property var parcalar: []                // [{ad,x,y,w,h,r}] bu öğenin koordinatlarında, soldan sağa
    property bool dockVar: false
    property int okuN: 0
    readonly property string okuKomut: "f=\"$HOME/.cache/synthwave-dock/konum.json\"; [ -f \"$f\" ] && { echo $(( $(date +%s) - $(stat -c %Y \"$f\") )); cat \"$f\"; }"
    P5Support.DataSource {
        id: okuyucu
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            disconnectSource(source);
            so.dockCoz(String(data["stdout"] || ""));
        }
    }
    function dockOku() { okuyucu.connectSource(okuKomut + " #S" + (okuN = okuN % 20 + 1)); }
    function dockCoz(out) {
        var i = out.indexOf("\n");
        if (i < 0) { dockVar = false; parcalar = []; return; }
        var yas = parseInt(out.slice(0, i));
        var js;
        try { js = JSON.parse(out.slice(i + 1)); } catch (e) { dockVar = false; parcalar = []; return; }
        if (!(yas >= 0 && yas < 1200) || !js.parcalar || js.parcalar.length === 0) { dockVar = false; parcalar = []; return; }
        var o = so.mapToGlobal(0, 0);
        if (js.ekran && js.ekran.w > 0 && (Math.abs(js.ekran.x - o.x) > 3 || Math.abs(js.ekran.y - o.y) > 3 || Math.abs(js.ekran.w - so.width) > 6)) {
            dockVar = false; parcalar = []; return;           // dock başka bir ekranda
        }
        var l = [];
        for (var k = 0; k < js.parcalar.length; k++) {
            var p = js.parcalar[k];
            var q = { ad: String(p.ad), x: p.x - o.x, y: p.y - o.y, w: p.w, h: p.h, r: p.r || p.h * 0.3 };
            if (q.y > so.hh * 0.6 && q.y < so.hh && q.x > -5 && q.x + q.w < so.ww + 5) l.push(q);
        }
        l.sort(function (a, c) { return a.x - c.x; });
        parcalar = l;
        dockVar = l.length > 0;
    }
    Timer {   // olay sürerken ve sincap dock'un yakınındayken dock'un yerini izle
        interval: 1200; repeat: true
        running: so.olay && so.dockIzle
        onTriggered: so.dockOku()
    }
    property bool dockIzle: false
    function pil(ad) {
        for (var i = 0; i < parcalar.length; i++) if (parcalar[i].ad === ad) return parcalar[i];
        return null;
    }
    // adacığın üst kenarında bir nokta (köşelerin yuvarlağına basmasın)
    function pilNokta(ad, f) {
        var p = pil(ad);
        if (!p) return null;
        var m = Math.min(p.r * 0.55 + b * 0.25, p.w * 0.3);
        return { x: p.x + m + f * (p.w - 2 * m), y: p.y + 0.5 };
    }
    function boslukNokta(solAd, sagAd, derin) {
        var a = pil(solAd), c = pil(sagAd);
        if (!a || !c) return null;
        return { x: (a.x + a.w + c.x) / 2, y: Math.min(a.y, c.y) + b * derin };
    }

    // ---------- sahnedeki yerler ----------
    function yer(x) { return hh * (0.951 + 0.003 * Math.sin(x / Math.max(1, ww) * 11.0)); }
    function sabit(x, y) { return function () { return { x: x, y: y }; }; }
    function kar(x) { return function () { return { x: x, y: so.yer(x) }; }; }
    function tb(ad, f) { return function () { return so.tabela ? so.tabela.nokta(ad, f, so) : null; }; }
    function ct(ad, f) { return function () { return so.cit ? so.cit.nokta(ad, f, so) : null; }; }
    function pn(ad, f) { return function () { return so.pilNokta(ad, f); }; }

    // Ön plan çamları (land.frag'deki hesabın aynısı): sağdaki en büyük çam ve dalları
    function perm(x) { return ((x * 34.0 + 1.0) * x) % 289.0; }
    function md(a, m) { return a - m * Math.floor(a / m); }
    function h1(n) { n = md(Math.floor(n), 289.0); return md(perm(md(perm(n) + 31.0, 289.0)), 289.0) / 289.0; }
    function vnoise(x) { var i = Math.floor(x), f = x - i; f = f * f * (3 - 2 * f); return h1(i) + (h1(i + 1) - h1(i)) * f; }
    function pm(x) { return md((x * 34.0 + 1.0) * x, 289.0); }
    function h2(px, py) { px = md(Math.floor(px), 289.0); py = md(Math.floor(py), 289.0); return pm(md(pm(md(pm(px) + py, 289.0)) + 13.0, 289.0)) / 289.0; }
    function buyukCam() {
        var asp = ww / Math.max(1, hh), w = 0.075, seed = 41.0, en = null;
        for (var c = Math.floor(0.80 * asp / w) - 2; c < Math.floor(asp / w) + 3; c++) {
            if (h2(c, seed * 4 + 1) < 0.12) continue;
            var cx = (c + 0.5 + (h2(c, seed * 4 + 2) - 0.5) * 0.7) * w;
            if (cx < 0.885 * asp || cx > 0.985 * asp) continue;
            var h = (0.36 + 0.22 * h2(c, seed * 4 + 3)) * (0.72 + 0.56 * vnoise(c * 0.21 + seed * 0.37));
            var kat = 5 + Math.floor(h2(c, seed * 4 + 5) * 3);
            if (!en || h > en.h) en = { cx: cx * hh, h: h * hh, kat: kat };
        }
        if (!en) en = { cx: ww * 0.92, h: hh * 0.5, kat: 6 };
        // sincabın oturacağı kat: dalın ucu ekranın 0,80-0,88'i arasında
        var secilen = 2;
        for (var k = 1; k < en.kat; k++) {
            var y = hh * 1.06 - en.h * k / en.kat;
            if (y > hh * 0.80 && y < hh * 0.885) { secilen = k; break; }
        }
        en.k = secilen;
        en.dalY = hh * 1.06 - en.h * secilen / en.kat;
        en.dalW = en.h * 0.21 * (1 - secilen / en.kat) * 1.04;          // dalın gövdeden ucuna
        return en;
    }
    function dal(cam, f) { return sabit(cam.cx - cam.dalW * f, cam.dalY - 1); }

    // ---------- duruş (yumuşakça değişir) ----------
    property real gorunur: 0
    property real sx: 0
    property real sy: 0
    property int yon: -1
    property real aci: 0
    property real zipY: 0                    // müzikte hafif sekme
    property real pDik: 1; property real pPati: 0; property real pBas: 0; property real pKuyruk: 1
    property real pUyku: 0; property real pAcik: 0; property real pKabarik: 0; property real pOn: 0
    property var hedefPoz: ({})
    property bool cigniyor: false
    property bool findik: false
    readonly property var pozlar: ({
        otur:   { dik: 1, pati: 0, bas: 0, kuyruk: 1, uyku: 0, on: 0 },
        bak:    { dik: 1, pati: 0, bas: -6, kuyruk: 1, uyku: 0, on: 0 },
        dort:   { dik: 0, pati: 0, bas: 0, kuyruk: 0.8, uyku: 0, on: 0 },
        kos:    { dik: 0, pati: 0, bas: 0, kuyruk: 0.2, uyku: 0, on: 0 },
        kemir:  { dik: 1, pati: 1, bas: 0, kuyruk: 1, uyku: 0, on: 1 },
        yanKemir: { dik: 1, pati: 1, bas: 4, kuyruk: 1, uyku: 0, on: 0 },
        uyku:   { dik: 0, pati: 0, bas: 0, kuyruk: 1, uyku: 1, on: 0 },
        timar:  { dik: 1, pati: 1, bas: 28, kuyruk: 1, uyku: 0, on: 0 },
        kokla:  { dik: 0, pati: 0, bas: 38, kuyruk: 0.6, uyku: 0, on: 0 },
        kaz:    { dik: 0, pati: 0, bas: 45, kuyruk: 0.9, uyku: 0, on: 0 },
        saat:   { dik: 1, pati: 0, bas: 40, kuyruk: 1, uyku: 0, on: 0 },
        yukari: { dik: 1, pati: 0.6, bas: -35, kuyruk: 1, uyku: 0, on: 0 },
        izle:   { dik: 1, pati: 0.2, bas: -12, kuyruk: 1, uyku: 0, on: 0 },
        uzan:   { dik: 0, pati: 0.3, bas: 42, kuyruk: 0.9, uyku: 0, on: 0 },
        dans:   { dik: 1, pati: 0.3, bas: 0, kuyruk: 1, uyku: 0, on: 1 }
    })
    function poz(ad) { hedefPoz = pozlar[ad] || pozlar.otur; }
    property real kabarikHedef: 0
    function pozIlerle(dt) {
        var k = 1 - Math.exp(-dt * 9), kk = 1 - Math.exp(-dt * 5);
        var hp = hedefPoz;
        if (hp.dik === undefined) return;
        pDik += (hp.dik - pDik) * k;
        pPati += (hp.pati - pPati) * k;
        pBas += (hp.bas - pBas) * k;
        pKuyruk += (hp.kuyruk - pKuyruk) * k;
        pUyku += (hp.uyku - pUyku) * kk;
        pOn += (hp.on - pOn) * Math.min(1, dt * 7);
        pKabarik += (kabarikHedef - pKabarik) * kk;
        kabarikHedef = Math.max(0, kabarikHedef - dt * 0.8);
        var bob = (adimAd === "dans" ? 0.10 : 0.04) * b * Math.min(1, nabiz) * (muzik ? 1 : 0) * (1 - pUyku);
        zipY = bob + azarZip;
    }

    // ---------- güzergâh ----------
    property var adimlar: []
    property int ai: 0
    property real st: 0
    property string adimAd: ""
    property real hizCarpan: 1
    property bool kediGordu: false
    // zıplama / koşu durumu
    property var bas0: ({ x: 0, y: 0 })
    property real sicSure: 0
    property real sicYuk: 0
    property real sicT: 0
    property bool sicVar: false

    // önizleme için tohumlu rastgelelik (tohum 0 ise Math.random)
    property int tohum: 0
    property int _r: 0
    function rastgele() {
        if (tohum === 0) return Math.random();
        _r = (_r + 0x6D2B79F5) | 0;
        var t2 = Math.imul(_r ^ (_r >>> 15), 1 | _r);
        t2 = (t2 + Math.imul(t2 ^ (t2 >>> 7), 61 | t2)) ^ t2;
        return ((t2 ^ (t2 >>> 14)) >>> 0) / 4294967296;
    }
    onTohumChanged: _r = tohum
    function rnd(a, c) { return a + so.rastgele() * (c - a); }
    function sans(p) { return so.rastgele() < p; }

    property bool uyudu: false
    property real azarZip: 0
    readonly property bool bostaUyuyor: olay && adimlar[ai] !== undefined && adimlar[ai].bostaUyu === true && st > 2
    function basla() {
        uyudu = false;
        dockOku();          // yanıt birkaç yüz ms içinde gelir; dock adımları ona göre karar verir
        olay = true; ai = 0; st = 0; sicVar = false; hizCarpan = 1; kediGordu = false;
        arkada = false; findik = false; cigniyor = false; aci = 0; gorunur = 0;
        pUyku = 0; pOn = 0; pKabarik = 0; kabarikHedef = 0;
        poz("dort");
        // dosya okunsun diye ilk adım kısa bir bekleme; plan ondan sonra kurulur
        adimlar = [{ k: "bekle", sure: 1.5 }, { k: "f", f: function () { so.planKur(); } }];   // v7.1: yavaş açılışta da dock bilinsin
    }

    // plan: tersten (tabeladan çama) ya da düz (çamdan tabelaya)
    function planKur() {
        var ters = sans(0.33);
        var cam = buyukCam();
        var a = [];
        var tabelaOk = tabelaVar && tabela !== null;
        var citOk = citVar && cit !== null;
        if (!ters) {
            a = a.concat(camGiris(cam));
            a = a.concat(citGec(citOk, -1));
            a = a.concat(dockGec(-1, citOk));
            a = a.concat(tabelaCikis(tabelaOk));
        } else {
            a = a.concat(tabelaGiris(tabelaOk));
            a = a.concat(dockGec(1, false));
            a = a.concat(citGec(citOk, 1));
            a = a.concat(camCikis(cam));
        }
        a.push({ k: "f", f: function () { so.bitir(); } });
        adimlar = adimlar.slice(0, ai + 1).concat(a);
        if (tohum !== 0) console.log("Sincap plani:", ters ? "ters" : "duz", "dock:", dockVar,
                                     a.map(function (x) { return x.k === "dur" ? x.poz : x.k; }).join(" "));
    }

    // --- çam ---
    function camGiris(cam) {
        var ucu = dal(cam, 0.58)();
        var a = [
            { k: "konum", p: dal(cam, 0.18), yon: -1, poz: "dort" },
            { k: "belir", sure: 0.7 },
            { k: "kos", p: dal(cam, 0.58) },
            { k: "dur", sure: rnd(0.8, 1.6), poz: "bak" },
            { k: "f", f: function () { so.karSilkele(ucu.x, ucu.y, 12); } },
            { k: "dur", sure: 0.5, poz: "bak", bakinin: true }
        ];
        if (sans(0.4)) a.push({ k: "dur", sure: rnd(1.0, 2.0), poz: "timar", cigne: true });
        var ix = ucu.x - hh * 0.035;
        a.push({ k: "atla", p: kar(ix), yuk: 0.025, kar: true });
        if (sans(0.5)) a.push({ k: "dur", sure: 0.7, poz: "dort", silkele: true });
        if (so.mev === "son" && (so.testGom || sans(0.7))) a = a.concat(gom(ix));
        else if (so.mev === "ilk" && (so.testGom || sans(0.7))) a = a.concat(ara(ix));
        else if (sans(0.3)) a.push({ k: "dur", sure: rnd(1.5, 2.5), poz: "kokla" });
        return a;
    }
    // v8: sonbahar: fındığı yere gömer, üstünü örter, patileriyle bastırır
    function gom(x) {
        return [{ k: "f", f: function () { so.findik = true; } },
                { k: "dur", sure: 0.9, poz: "yanKemir" },
                { k: "dur", sure: rnd(1.6, 2.4), poz: "kaz", kaz: true },
                { k: "f", f: function () { so.findik = false; } },
                { k: "dur", sure: 0.6, poz: "kokla" },
                { k: "dur", sure: 1.2, poz: "kaz", kaz: true },
                { k: "dur", sure: 0.7, poz: "otur", silkele: true },
                { k: "dur", sure: rnd(1.0, 1.8), poz: "bak", bakinin: true }];
    }
    // v8: bahar: gömdüğü fındığı arar: eşeler, bulamaz, başını kaşır, başka yeri dener, şaşkın bakar
    function ara(x) {
        var x2 = x - hh * rnd(0.020, 0.035), x3 = x - hh * rnd(0.045, 0.060);
        var a = [{ k: "dur", sure: rnd(1.6, 2.2), poz: "kaz", kaz: true },
                 { k: "dur", sure: 1.6, poz: "bak", soru: true, bakinin: true },
                 { k: "kos", p: kar(x2), kar: true },
                 { k: "dur", sure: rnd(1.4, 2.0), poz: "kaz", kaz: true },
                 { k: "dur", sure: 2.2, poz: "timar", soru: true }];
        if (sans(0.6)) a.push({ k: "kos", p: kar(x3), kar: true }, { k: "dur", sure: 1.5, poz: "kaz", kaz: true },
                              { k: "dur", sure: 2.0, poz: "yukari", soru: true });
        a.push({ k: "dur", sure: 1.0, poz: "otur", silkele: true });
        return a;
    }
    function camCikis(cam) {
        var dip = cam.cx - hh * 0.006;
        return [
            { k: "kos", p: kar(dip - hh * 0.03), kar: true },
            { k: "dur", sure: 0.6, poz: "bak" },
            { k: "atla", p: kar(dip), yuk: 0.006, kar: true },
            { k: "tirman", p: dal(cam, 0.25) },
            { k: "kos", p: dal(cam, 0.55) },
            { k: "dur", sure: rnd(1.0, 2.0), poz: "bak" },
            { k: "f", f: function () { var u = dal(cam, 0.55)(); so.karSilkele(u.x, u.y, 8); } },
            { k: "kos", p: dal(cam, 0.15) },
            { k: "kaybol", sure: 0.8 }
        ];
    }

    // --- saat çiti --- (yon -1: sağdan sola, 1: soldan sağa)
    function citGec(citOk, yonu) {
        var a = [];
        if (!citOk) return a;
        var sag = ct("dip", 1)(), sol = ct("dip", 0)();
        if (!sag || !sol) return a;
        if (sans(0.75)) {
            var sira = yonu < 0 ? [6, 5, 4, 3, 2, 1, 0] : [0, 1, 2, 3, 4, 5, 6];
            var giris = yonu < 0 ? sag.x + hh * 0.012 : sol.x - hh * 0.012;
            a.push({ k: "kos", p: kar(giris), kar: true });
            a.push({ k: "atla", p: ct("kazik", sira[0]), yuk: 0.018 });
            var levhada = false;
            for (var i = 1; i < sira.length; i++) {
                if (!levhada && (sira[i] === 3) && sans(0.8)) {
                    // tahtanın üstüne çıkıp saate bakar
                    a.push({ k: "atla", p: ct("levha", 0.5), yuk: 0.008 });
                    a.push({ k: "dur", sure: rnd(2.0, 3.5), poz: "saat" });
                    if (sans(0.35)) a.push({ k: "dur", sure: rnd(1.2, 2.0), poz: "timar", cigne: true });
                    if (sans(0.25) && so.muzik) a.push({ k: "dur", sure: rnd(3, 5), poz: "dans" });
                    levhada = true;
                    continue;
                }
                if (i === sira.length - 1 || sans(0.55)) a.push({ k: "atla", p: ct("kazik", sira[i]), yuk: 0.012 });
            }
            if (yonu > 0) a.push({ k: "atla", p: kar(sag.x + hh * 0.015), yuk: 0.015, kar: true });
            else a.push({ k: "kararDock", yonu: yonu });          // dock'a doğrudan mı, kara mı
        } else {
            a.push({ k: "kos", p: kar(yonu < 0 ? sol.x - hh * 0.02 : sag.x + hh * 0.02), kar: true });
            if (sans(0.5)) a.push({ k: "dur", sure: rnd(1.5, 3), poz: "kokla" });
        }
        return a;
    }

    // --- dock ---
    // Plan kurulurken adacıkların adları bilinir; adımlar ad ile tutulduğu için dock kayarsa yeni yere gider.
    function dockGec(yonu, citten) {
        var a = [];
        if (!so.dockVar || parcalar.length === 0) {
            return [{ k: "kos", p: kar(yonu < 0 ? ww * 0.30 : ww * 0.62), kar: true }];
        }
        var sira = parcalar.map(function (p) { return p.ad; });
        if (yonu < 0) sira.reverse();
        var ilk = sira[0], son = sira[sira.length - 1];
        var fBas = yonu < 0 ? 0.94 : 0.06, fSon = yonu < 0 ? 0.06 : 0.94;
        a.push({ k: "f", f: function () { so.dockIzle = true; } });
        if (!citten) {
            var p0 = pilNokta(ilk, fBas);
            if (p0) a.push({ k: "kos", p: kar(p0.x - yonu * hh * 0.030), kar: true });
        }
        a.push({ k: "atla", p: pn(ilk, fBas), yuk: 0.020, dock: true, iz: pn(ilk, fBas) });
        // rastgele duraklar: 1-3 adacıkta bir şey yapar
        var etkinlikler = [];
        var n = Math.min(sira.length, 1 + Math.floor(so.rastgele() * 3));
        var secili = {};
        for (var j = 0; j < n; j++) secili[Math.floor(so.rastgele() * sira.length)] = true;
        for (var i = 0; i < sira.length; i++) {
            var ad = sira[i];
            if (secili[i]) {
                var f = rnd(0.25, 0.75);
                a.push({ k: "kos", p: pn(ad, f), dock: true });
                a = a.concat(dockEtkinlik(ad, f, i < sira.length - 1 ? sira[i + 1] : "", yonu));
            }
            a.push({ k: "kos", p: pn(ad, fSon), dock: true });
            if (i < sira.length - 1) {
                var sonraki2 = sira[i + 1];
                a.push({ k: "atla", p: pn(sonraki2, fBas), yuk: 0.010, dock: true });
            }
        }
        var pSon = pilNokta(son, fSon);
        var inX = pSon ? pSon.x + yonu * hh * 0.035 : (yonu < 0 ? ww * 0.30 : ww * 0.70);
        a.push({ k: "atla", p: function () { var q = so.pilNokta(son, fSon); var x = q ? q.x + yonu * so.hh * 0.035 : inX; return { x: x, y: so.yer(x) }; },
                 yuk: 0.018, kar: true });
        a.push({ k: "f", f: function () { so.dockIzle = false; } });
        return a;
    }
    function dockEtkinlik(ad, f, sonrakiAd, yonu) {
        if (so.bosta && !so.uyudu) {
            // v7: bir süredir kimse yok: adacığın üstünde kıvrılıp uyur, sen dönünce uyanır gerinir
            so.uyudu = true;
            var izU = pn(ad, f);
            return [{ k: "dur", sure: 0.8, poz: "otur", dock: true, iz: izU }, { k: "dur", sure: 20, poz: "uyku", dock: true, iz: izU, bostaUyu: true },
                    { k: "dur", sure: 1.0, poz: "otur", silkele: true, dock: true, iz: izU }, { k: "dur", sure: 1.2, poz: "timar", dock: true, iz: izU }];
        }
        var l = [["kemir", 3], ["uyku", 1], ["timar", 1.5], ["otur", 1.5], ["kaz", 1.5], ["kay", 1],
                 ["saklan", sonrakiAd !== "" ? 1.5 : 0], ["dans", muzik ? 2.5 : 0], ["kovala", karYagiyor ? 2.5 : 0],
                 ["kedi", kediDisarida && !kediGordu ? 6 : 0]];
        var top = 0, i;
        for (i = 0; i < l.length; i++) top += l[i][1];
        var r = so.rastgele() * top, sec = "otur";
        for (i = 0; i < l.length; i++) { r -= l[i][1]; if (r <= 0) { sec = l[i][0]; break; } }
        var iz = pn(ad, f);
        var D = function (o) { o.dock = true; if (!o.iz && o.k === "dur") o.iz = iz; return o; };
        if (sec === "kemir") return [
            D({ k: "f", f: function () { so.findik = true; } }),
            D({ k: "dur", sure: rnd(5, 10), poz: "kemir", cigne: true, kabuk: true }),
            D({ k: "f", f: function () { so.findik = false; } }) ];
        if (sec === "uyku") return [D({ k: "dur", sure: 0.8, poz: "otur" }), D({ k: "dur", sure: rnd(7, 13), poz: "uyku" }),
                                    D({ k: "dur", sure: 0.8, poz: "otur", silkele: true })];
        if (sec === "timar") return [D({ k: "dur", sure: rnd(2.5, 4), poz: "timar", cigne: true })];
        if (sec === "otur") return [D({ k: "dur", sure: rnd(2, 4), poz: sans(0.5) ? "otur" : "bak", bakinin: true })];
        if (sec === "dans") return [D({ k: "dur", sure: rnd(4, 7), poz: "dans" })];
        if (sec === "kovala") return [D({ k: "dur", sure: rnd(3, 5), poz: "yukari", tane: true })];
        if (sec === "kedi") return [
            D({ k: "f", f: function () { so.kediGordu = true; so.yon = -1; } }),
            D({ k: "dur", sure: rnd(2.2, 3.2), poz: "izle", sabitYon: -1, kabarik: 0.6 }),
            D({ k: "f", f: function () { so.kabarikHedef = 1; so.hizCarpan = 1.7; } }) ];
        if (sec === "kay") {
            var f2 = Math.max(0.05, Math.min(0.95, f + yonu * 0.22));
            return [D({ k: "kay", p: pn(ad, f2) }), D({ k: "dur", sure: 0.6, poz: "dort", silkele: true, iz: pn(ad, f2) })];
        }
        if (sec === "kaz") {
            // dock'un arkasındaki kara atlar, eşeler, bulduğu fındıkla geri döner ve kemirir
            var kx = function () { var q = so.pilNokta(ad, f); return q ? { x: q.x, y: q.y - so.hh * 0.024 } : null; };
            return [
                D({ k: "atla", p: kx, yuk: 0.012 }),
                D({ k: "dur", sure: rnd(2, 3.5), poz: "kaz", kaz: true, iz: kx }),
                D({ k: "f", f: function () { so.findik = true; } }),
                D({ k: "dur", sure: 0.6, poz: "yanKemir", iz: kx }),
                D({ k: "atla", p: iz, yuk: 0.008 }),
                D({ k: "dur", sure: rnd(3, 6), poz: "kemir", cigne: true, kabuk: true }),
                D({ k: "f", f: function () { so.findik = false; } }) ];
        }
        if (sec === "saklan") {
            var gap = function () { return so.boslukNokta(yonu < 0 ? sonrakiAd : ad, yonu < 0 ? ad : sonrakiAd, 0.62); };
            return [
                D({ k: "kos", p: pn(ad, yonu < 0 ? 0.0 : 1.0) }),
                D({ k: "atla", p: gap, yuk: 0.006 }),
                D({ k: "dur", sure: rnd(1.8, 3.2), poz: "bak", iz: gap, bakinin: true }),
                D({ k: "dur", sure: 0.5, poz: "otur", iz: gap }) ];
        }
        return [];
    }

    // --- tabela ---
    function tabelaCikis(tabelaOk) {
        if (!tabelaOk) return [{ k: "kos", p: kar(-hh * 0.04), kar: true }];
        var a = [
            { k: "kos", p: function () { var q = so.tabela.nokta("dip", 0, so); return { x: q.x, y: so.yer(q.x) }; }, kar: true },
            { k: "dur", sure: 0.5, poz: "bak" },
            { k: "tirman", p: tb("sagDirek", 0.0) },
            { k: "atla", p: tb("tahta", 0.92), yuk: 0.006 },
            { k: "kos", p: tb("tahta", 0.55) }
        ];
        if (sans(0.45)) {
            a.push({ k: "atla", p: tb("levha", 0.55), yuk: 0.012 });
            a.push({ k: "dur", sure: rnd(1.5, 3.0), poz: sans(0.5) ? "otur" : "bak", bakinin: true });
            a.push({ k: "atla", p: tb("tahta", 0.25), yuk: 0.008 });
        } else a.push({ k: "kos", p: tb("tahta", 0.25) });
        a.push({ k: "atla", p: tb("solDirek", 0), yuk: 0.012 });
        a.push({ k: "kos", p: tb("kol", 0.70) });
        a.push({ k: "dur", sure: 0.6, poz: "uzan" });
        a.push({ k: "f", f: function () { so.tabela.fenereDokun(sans(0.5) ? 1 : 0.7); so.kabarikHedef = 0.5; } });
        a.push({ k: "dur", sure: rnd(1.2, 2.0), poz: "uzan" });
        if (sans(0.5)) a.push({ k: "dur", sure: 1.0, poz: "bak" });
        a.push({ k: "kos", p: tb("kol", 0.0) });
        a.push({ k: "f", f: function () { so.arkada = true; } });
        a.push({ k: "atla", p: tb("arka", 0.35), yuk: 0.010 });
        a.push({ k: "kaybol", sure: 0.5 });
        return a;
    }
    function tabelaGiris(tabelaOk) {
        if (!tabelaOk) {
            var x0 = ww * 0.06;
            return [{ k: "konum", p: kar(x0), yon: 1, poz: "dort" }, { k: "belir", sure: 0.8 }];
        }
        var alt = function () { var q = so.tabela.nokta("tahta", 0.45, so); return { x: q.x, y: q.y + so.b * 0.65 }; };
        var a = [
            { k: "f", f: function () { so.arkada = true; } },
            { k: "konum", p: alt, yon: 1, poz: "bak" },
            { k: "belir", sure: 0.5 },
            { k: "dur", sure: rnd(1.0, 2.0), poz: "bak", bakinin: true },
            { k: "tirman", p: tb("tahta", 0.45) },
            { k: "f", f: function () { so.arkada = false; } }
        ];
        if (sans(0.6)) {
            a.push({ k: "kos", p: tb("tahta", 0.22) });
            a.push({ k: "atla", p: tb("solDirek", 0), yuk: 0.012 });
            a.push({ k: "kos", p: tb("kol", 0.70) });
            a.push({ k: "dur", sure: 0.6, poz: "uzan" });
            a.push({ k: "f", f: function () { so.tabela.fenereDokun(0.8); } });
            a.push({ k: "dur", sure: 1.2, poz: "uzan" });
            a.push({ k: "kos", p: tb("kol", 0.0) });
            a.push({ k: "atla", p: tb("tahta", 0.30), yuk: 0.010 });
        }
        a.push({ k: "kos", p: tb("tahta", 0.94) });
        a.push({ k: "dur", sure: 0.5, poz: "bak" });
        a.push({ k: "tirman", p: tb("sagDirek", 1.0) });
        a.push({ k: "atla", p: function () { var q = so.tabela.nokta("dip", 0, so); return { x: q.x + so.hh * 0.02, y: so.yer(q.x + so.hh * 0.02) }; }, yuk: 0.006, kar: true });
        return a;
    }

    // ---------- adımları yürüt ----------
    function adimIlerle(dt) {
        var s = adimlar[ai];
        if (!s) { bitir(); return; }
        dt = dt * hizCarpan;
        st += dt;
        adimAd = s.k === "dur" ? s.poz : s.k;
        if (s.k === "bekle") { if (st >= s.sure) sonrakiAdim(); return; }
        if (s.k === "f") { s.f(); if (adimlar[ai] === s) sonrakiAdim(); return; }
        if (s.k === "konum") {
            var q = s.p();
            if (!q) { sonrakiAdim(); return; }
            sx = q.x; sy = q.y; if (s.yon) yon = s.yon; if (s.poz) { poz(s.poz); pozAni(); }
            sonrakiAdim(); return;
        }
        if (s.k === "belir") { gorunur = Math.min(1, st / s.sure); if (st >= s.sure) sonrakiAdim(); return; }
        if (s.k === "kaybol") { gorunur = Math.max(0, 1 - st / s.sure); if (st >= s.sure) sonrakiAdim(); return; }
        if (s.k === "kararDock") {
            // çitin sol ucundan dock'un sağ ucu yakınsa doğrudan atlar, değilse kara iner
            var sol = cit ? cit.nokta("dip", 0, so) : null;
            var hedef = null;
            if (so.dockVar && parcalar.length) {
                var sag = parcalar[parcalar.length - 1];
                if (sol && sol.x - (sag.x + sag.w) < ww * 0.10 && sol.x - (sag.x + sag.w) > -ww * 0.05) hedef = sag.ad;
            }
            if (hedef) {
                // dockGec'in ilk "kos" ve "atla"sı yerine bu atlayış: sonraki atla adımını bul, öncesindeki kos'u at
                var j = ai + 1;
                while (j < adimlar.length && !(adimlar[j].k === "atla" && adimlar[j].dock)) j++;
                if (j < adimlar.length) {
                    adimlar[j].yuk = 0.030;
                    adimlar = adimlar.slice(0, ai + 1).concat(adimlar.slice(ai + 1, j).filter(function (x) { return x.k === "f"; }), adimlar.slice(j));
                }
            } else {
                var gx = sol ? sol.x - hh * 0.015 : sx - hh * 0.03;
                var ek = [{ k: "atla", p: kar(gx), yuk: 0.012, kar: true }];
                if (so.dockVar && parcalar.length) {
                    var sagP = parcalar[parcalar.length - 1];
                    var hx = Math.min(gx - hh * 0.01, sagP.x + sagP.w + hh * 0.03);
                    ek.push({ k: "kos", p: kar(hx), kar: true });
                }
                adimlar.splice.apply(adimlar, [ai + 1, 0].concat(ek));
            }
            sonrakiAdim(); return;
        }
        if (s.k === "dur") { durIlerle(s, dt); return; }
        if (s.k === "atla" || s.k === "kos" || s.k === "kay" || s.k === "tirman") { hareketIlerle(s, dt); return; }
        sonrakiAdim();
    }
    function sonrakiAdim() {
        ai++; st = 0; sicVar = false; azarZip = 0;
        var s = adimlar[ai];
        if (s && s.k === "dur") { poz(s.poz); pozAni(); if (s.kabarik) kabarikHedef = s.kabarik; }
    }
    function pozAni() {
        cigniyor = false;
        var s = adimlar[ai];
        if (s && s.cigne) cigniyor = true;
    }

    // dock altından kaydıysa: yakınsa kayarak izler, uzaksa ürküp zıplar; adacık yoksa kara atlar
    function dockTakip(s) {
        if (!s.iz || !s.dock) return true;
        var q = s.iz();
        if (!q) { dockKayboldu(); return false; }
        var d = Math.sqrt((q.x - sx) * (q.x - sx) + (q.y - sy) * (q.y - sy));
        if (d < 1.0) return true;
        if (d < b * 0.45) { sx += (q.x - sx) * 0.5; sy += (q.y - sy) * 0.5; return true; }
        adimlar.splice(ai, 0, { k: "atla", p: s.iz, yuk: 0.014, dock: true, irkil: true });
        st = 0; sicVar = false; kabarikHedef = 1;
        return false;
    }
    function dockKayboldu() {
        // adacık gitti: kara atlayıp dock'u atlar, kalan yolun dock'tan sonrasından devam eder
        var j = ai;
        while (j < adimlar.length && (adimlar[j].dock || (adimlar[j].k === "f" && j + 1 < adimlar.length && adimlar[j + 1].dock))) j++;
        var gx = sx;
        cigniyor = false; findik = false; kabarikHedef = 1;
        adimlar = adimlar.slice(0, ai).concat([{ k: "atla", p: kar(gx + yon * hh * 0.01), yuk: 0.016, kar: true },
                                               { k: "dur", sure: 0.8, poz: "bak" }], adimlar.slice(j));
        st = 0; sicVar = false;
    }

    property real sonrakiKabuk: 0
    property real sonrakiTane: 0
    property real sonrakiKaz: 0
    property real bakinmaT: 0
    function durIlerle(s, dt) {
        if (!dockTakip(s)) return;
        if (s.sabitYon) yon = s.sabitYon;
        if (s.bakinin) {       // arada bir başını çevirir
            bakinmaT -= dt;
            if (bakinmaT <= 0) { yon = -yon; bakinmaT = rnd(0.7, 1.6); }
        }
        if (s.silkele) aci = 8 * Math.sin(st * 40) * Math.max(0, 1 - st / 0.6);
        else if (s.azar) {   // v7: kızgın: ön ayakları üstünde zıplar, kuyruğunu çırpar
            aci = 6 * Math.sin(st * 26);
            kabarikHedef = 1;
            pKuyruk = 0.6 + 0.4 * Math.abs(Math.sin(st * 9));
            azarZip = so.b * 0.18 * Math.max(0, Math.sin(st * 7));
        }
        else aci = 0;
        if (s.kabuk) {
            sonrakiKabuk -= dt;
            if (sonrakiKabuk <= 0) {
                sonrakiKabuk = rnd(0.35, 0.9);
                parca(sx + rnd(-0.08, 0.08) * b, sy - b * 0.66, rnd(-0.15, 0.15) * hh, rnd(-0.06, -0.02) * hh, 1, sy + b * 0.7);
            }
        }
        if (s.kaz) {
            sonrakiKaz -= dt;
            if (sonrakiKaz <= 0) {
                sonrakiKaz = 0.08;
                parca(sx + yon * b * 0.35, sy - b * 0.05, -yon * rnd(0.04, 0.12) * hh, rnd(-0.12, -0.05) * hh, 0, sy + b * 0.2);
            }
        }
        if (s.tane) {
            sonrakiTane -= dt;
            if (sonrakiTane <= 0) {
                sonrakiTane = rnd(0.9, 1.5);
                parca(sx + rnd(-0.6, 0.6) * b, sy - b * 2.6, 0, hh * 0.018, 2, sy - b * 0.95);
            }
            pPati = 0.5 + 0.5 * Math.max(0, Math.sin(st * 7));
        }
        if (s.soru) soru = Math.min(1, soru + dt * 3); else soru = Math.max(0, soru - dt * 2);
        if (s.bostaUyu && so.bosta && st < 3600) return;   // sen dönene kadar uyur (en çok bir saat)
        if (st >= s.sure) sonrakiAdim();
    }

    function hareketIlerle(s, dt) {
        if (s.dock && s.iz === undefined) { /* hedefin kendisi izlenir */ }
        var q = s.p();
        if (!q) { if (s.dock) dockKayboldu(); else sonrakiAdim(); return; }
        if (s.k === "tirman") {
            var dy = q.y - sy, dx0 = q.x - sx;
            var mesafe = Math.sqrt(dx0 * dx0 + dy * dy);
            var v = hh * 0.10 * dt;
            yon = 1;
            aci = dy < 0 ? -90 : 90;
            poz("dort");
            if (mesafe <= v) { sx = q.x; sy = q.y; aci = 0; sonrakiAdim(); return; }
            sx += dx0 / mesafe * v; sy += dy / mesafe * v;
            pAcik = 0.5 + 0.5 * Math.sin(st * 22);
            return;
        }
        if (s.k === "kay") {
            // buzlu adacıkta kayar: bacaklar açılır, yavaşlayarak durur
            var sure = 0.7;
            if (!sicVar) { bas0 = { x: sx, y: sy }; sicVar = true; }
            var k = Math.min(1, st / sure), e = 1 - (1 - k) * (1 - k);
            yon = q.x > bas0.x ? 1 : -1;
            sx = bas0.x + (q.x - bas0.x) * e; sy = q.y;
            aci = -yon * 10 * Math.sin(Math.PI * k);
            pAcik = 0.8 * Math.sin(Math.PI * k);
            poz("dort");
            if (k >= 1) { aci = 0; pAcik = 0; sonrakiAdim(); }
            return;
        }
        if (s.k === "atla") {
            if (!sicVar) {
                bas0 = { x: sx, y: sy };
                var d = Math.sqrt((q.x - sx) * (q.x - sx) + (q.y - sy) * (q.y - sy));
                sicSure = Math.max(0.22, Math.min(0.9, 0.22 + d / (hh * 0.55)));
                sicYuk = hh * (s.yuk !== undefined ? s.yuk : 0.012) + Math.max(0, bas0.y - q.y) * 0.25;
                sicVar = true;
                aci = 0;
                poz("kos");
                if (s.irkil) kabarikHedef = 1;
            }
            var k2 = Math.min(1, st / sicSure);
            if (Math.abs(q.x - bas0.x) > 1) yon = q.x > bas0.x ? 1 : -1;
            sx = bas0.x + (q.x - bas0.x) * k2;
            sy = bas0.y + (q.y - bas0.y) * k2 - sicYuk * 4 * k2 * (1 - k2);
            pAcik = Math.sin(Math.PI * k2);
            if (k2 >= 1) {
                sx = q.x; sy = q.y; pAcik = 0;
                if (s.kar) { izBirak(sx, sy); karPuf(sx, sy, 3); }
                poz("dort");
                sonrakiAdim();
            }
            return;
        }
        // kos: art arda kısa sıçramalar
        var L = hh * 0.024, T = 0.20;
        if (!sicVar) {
            bas0 = { x: sx, y: sy };
            sicVar = true; sicT = 0;
            poz("kos");
            aci = 0;
        }
        sicT += dt;
        var dxk = q.x - bas0.x, dyk = q.y - bas0.y;
        var dk = Math.sqrt(dxk * dxk + dyk * dyk);
        if (dk < 0.8) { sx = q.x; sy = q.y; poz("dort"); sonrakiAdim(); return; }
        var adimL = Math.min(L, dk);
        var Tk = T * Math.max(0.5, adimL / L);
        var kk = Math.min(1, sicT / Tk);
        if (Math.abs(dxk) > 0.5) yon = dxk > 0 ? 1 : -1;
        sx = bas0.x + dxk / dk * adimL * kk;
        sy = bas0.y + dyk / dk * adimL * kk - hh * 0.008 * 4 * kk * (1 - kk);
        pAcik = Math.sin(Math.PI * kk);
        if (kk >= 1) {
            if (s.kar) izBirak(sx, sy);
            bas0 = { x: sx, y: sy };
            sicT = 0;
            var q2 = s.p();
            if (q2 && Math.abs(q2.x - sx) < 0.8 && Math.abs(q2.y - sy) < 0.8) { poz("dort"); pAcik = 0; sonrakiAdim(); }
        }
    }

    // ---------- ayak izleri ----------
    ListModel { id: izModel }
    property int izTaraf: 1
    function izBirak(x, y) {
        if (so.karK < 0.3) return;                      // v8: karsızken iz kalmaz
        if (izModel.count >= 36) izModel.remove(0);
        izModel.append({ px: x, py: y + hh * 0.001, yas: 0 });
    }
    function izIlerle(dt) {
        for (var i = izModel.count - 1; i >= 0; i--) {
            var y = izModel.get(i).yas + dt;
            if (y > 28) izModel.remove(i);
            else izModel.setProperty(i, "yas", y);
        }
    }
    Repeater {
        model: izModel
        Item {
            required property real px
            required property real py
            required property real yas
            x: px; y: py
            Rectangle {
                x: -so.b * 0.16; y: -height / 2
                width: so.b * 0.09; height: so.b * 0.05; radius: height / 2
                color: so.karis(Qt.rgba(0.55, 0.60, 0.68, 1), Qt.rgba(0.25, 0.28, 0.34, 1), so.gece)
                opacity: 0.55 * Math.max(0, 1 - parent.yas / 28)
            }
            Rectangle {
                x: so.b * 0.07; y: -height / 2
                width: so.b * 0.09; height: so.b * 0.05; radius: height / 2
                color: so.karis(Qt.rgba(0.55, 0.60, 0.68, 1), Qt.rgba(0.25, 0.28, 0.34, 1), so.gece)
                opacity: 0.55 * Math.max(0, 1 - parent.yas / 28)
            }
        }
    }

    // ---------- parçalar: dalın karı, fındık kabuğu, eşelenen kar, düşen kar tanesi ----------
    ListModel { id: parcaModel }
    function parca(x, y, vx, vy, tur, zemin) {
        if (parcaModel.count >= 40) parcaModel.remove(0);
        parcaModel.append({ px: x, py: y, vx: vx, vy: vy, tur: tur, zemin: zemin, yas: 0, durdu: false,
                            boy: tur === 1 ? rnd(0.05, 0.08) : (tur === 2 ? 0.07 : rnd(0.04, 0.09)) });
    }
    function karSilkele(x, y, n) {
        for (var i = 0; i < n; i++)
            parca(x + rnd(-0.6, 0.6) * b * 1.5, y - rnd(0, 0.3) * b, rnd(-0.02, 0.02) * hh, rnd(-0.02, 0.01) * hh, 0, so.yer(x) + rnd(-0.004, 0.004) * hh);
    }
    function karPuf(x, y, n) {
        for (var i = 0; i < n; i++)
            parca(x + rnd(-0.3, 0.3) * b, y - b * 0.05, rnd(-0.05, 0.05) * hh, rnd(-0.08, -0.03) * hh, 0, y + rnd(0, 0.002) * hh);
    }
    function parcaIlerle(dt) {
        for (var i = parcaModel.count - 1; i >= 0; i--) {
            var p = parcaModel.get(i);
            var yas = p.yas + dt;
            if (yas > (p.tur === 2 ? 4 : 2.6)) { parcaModel.remove(i); continue; }
            if (!p.durdu) {
                var g = p.tur === 2 ? 0 : hh * 0.55;
                var vy = p.vy + g * dt;
                var nx = p.px + p.vx * dt + (p.tur === 2 ? Math.sin(yas * 3 + i) * hh * 0.004 * dt * 10 : 0);
                var ny = p.py + vy * dt;
                var durdu = ny >= p.zemin;
                if (durdu) ny = p.zemin;
                parcaModel.set(i, { px: nx, py: ny, vy: vy, yas: yas, durdu: durdu });
            } else parcaModel.setProperty(i, "yas", yas);
        }
    }
    Repeater {
        model: parcaModel
        Rectangle {
            required property real px
            required property real py
            required property int tur
            required property real yas
            required property real boy
            x: px; y: py
            width: so.b * boy; height: tur === 1 ? width * 0.6 : width
            radius: width / 2
            // v8: karsızken dallardan çam iğnesi, eşelenen yerden toprak saçılır
            color: tur === 1 ? so.carp(Qt.rgba(0.52, 0.36, 0.22, 1), so.kararma)
                             : so.karK >= 0.4 ? so.carp(Qt.rgba(0.93, 0.94, 0.96, 1), so.kararma * 1.08)
                             : (tur === 2 ? so.carp(Qt.rgba(0.80, 0.82, 0.86, 1), so.kararma) : so.carp(Qt.rgba(0.32, 0.27, 0.21, 1), so.kararma * 1.1))
            opacity: Math.max(0, Math.min(1, ((tur === 2 ? 4 : 2.6) - yas) / 0.8))
            transform: Translate { x: -width / 2; y: -height / 2 }
        }
    }

    // ---------- renkler ----------
    function karis(c1, c2, k) { return Qt.rgba(c1.r + (c2.r - c1.r) * k, c1.g + (c2.g - c1.g) * k, c1.b + (c2.b - c1.b) * k, 1); }
    function carp(cc, k) { return Qt.rgba(Math.min(1, cc.r * k), Math.min(1, cc.g * k), Math.min(1, cc.b * k), 1); }
    readonly property real kararma: parlak * (1.0 - 0.50 * gece)
    readonly property real g2: Math.round(gece * 10) / 10

    // ---------- v8: şaşkınlık balonu ----------
    Text {
        visible: so.olay && so.soru > 0.02 && so.gorunur > 0.5
        opacity: so.soru
        x: so.sx - width / 2 + so.yon * so.b * 0.2; y: so.sy - so.zipY - so.b * 2.0 - height - so.b * 0.2 * Math.sin(so.zaman * 3)
        text: "?"
        font.family: "Noto Sans"; font.weight: Font.Bold
        font.pixelSize: Math.round(so.b * 1.1)
        color: so.carp(Qt.rgba(0.93, 0.94, 0.96, 1), so.parlak * (1 - 0.3 * so.gece))
        style: Text.Outline; styleColor: Qt.rgba(0.18, 0.20, 0.25, 0.8)
    }

    // ---------- sincabın kendisi ----------
    Sincap {
        visible: so.olay && so.gorunur > 0.01
        opacity: so.gorunur
        x: so.sx; y: so.sy - so.zipY
        rotation: so.aci
        b: so.b
        yon: so.yon
        t: so.zaman
        dik: so.pDik; pati: so.pPati; basAci: so.pBas; kuyrukDik: so.pKuyruk
        uyku: so.pUyku; acik: so.pAcik; kabarik: so.pKabarik; on: so.pOn
        cigniyor: so.cigniyor
        findik: so.findik
        nabiz: so.muzik ? so.nabiz : 0
        gozIsik: so.gece * 0.5
        kurk: so.carp(so.karis(Qt.rgba(0.66, 0.36, 0.19, 1), Qt.rgba(0.36, 0.22, 0.17, 1), so.g2), so.parlak)
        karin: so.carp(so.karis(Qt.rgba(0.95, 0.88, 0.76, 1), Qt.rgba(0.52, 0.50, 0.50, 1), so.g2), so.parlak)
        koyu: so.carp(so.karis(Qt.rgba(0.28, 0.16, 0.11, 1), Qt.rgba(0.12, 0.09, 0.08, 1), so.g2), so.parlak)
    }
}
