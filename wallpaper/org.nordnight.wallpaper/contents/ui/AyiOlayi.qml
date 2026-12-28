import QtQuick

// Nord Gece v7: kış uykusundan yarı uyanık, sersem bir ayı (masaüstünün göründüğü her 1-2 saatte bir).
// 1) Kulübenin yanında: soldaki ormandan esneyerek çıkar, bir çama sırtını sürter (çamdan kar
//    dökülür), burnunu yere verip kulübeye doğru koklaya koklaya gelir. Mangal yapılıyorsa adamla misafiri
//    donup kalır, adam ayıya bir sosis atar, ayı onu alıp gider. Yoksa odun yığınını devirir
//    (adam sonra yeniden yığar). Adam balık tutmuyorsa buzdaki deliğe pati atar (bazen bir balık çıkar).
//    Dışarıdaki kedi kabarıp içeri kaçar. Sağdan, büyük çamların arkasından çıkıp gider.
// 2) Çoğu zaman ön planda yeniden görünür: sağdaki büyük çama sırtını sürter (sincap çıkıp kızar),
//    sola doğru yürür, müzik çalıyorsa sersem sersem sallanır, tabelanın arkasında doğrulup patilerini
//    tahtaya dayar (tabela eğilir, sayılar titrer), aya bakıp esner ve gider. Karda büyük pençe izleri kalır.
// Hepsi sahnenin kare saatiyle ilerler; Canlilar.qml başlatır (olay "ayi") ve her karede ilerle(dt) çağırır.
Item {
    id: ay

    // ---- girişler (main.qml) ----
    property Item hayat: null
    property Item canlilar: null
    property Item sincap: null
    property Item tabela: null
    property Item onKedi: null
    property Item uzakYer: null          // kulübe derinliğinde (hayvanlarla birlikte)
    property Item uzakOnYer: null        // kulübenin önündeki buz deliğine inince (adamın önünde)
    property Item patiYer: null          // tabelanın önü (tahtaya dayanan patiler)
    property Item karYer: null           // v7.2: çamdan dökülen kar (ön plan çamlarının önünde)
    property real cabX: 0.20
    property real yM: 0.669
    property real gece: 1
    property real parlak: 1
    property bool muzik: false
    property real nabiz: 0
    property point ayNokta: Qt.point(0.5, 0.2)
    property bool tabelaVar: true
    property bool test: false
    property bool testBinis: false       // v7.2: deneme/vitrin: sincap kesin sırtına binsin
    property int tohum: 0
    // v8: mevsim. Kışın yarı uykulu ve seyrek; baharda zayıf ve aç, sık gelir, ortalığı karıştırır;
    // yazın gölde balık avlar; sonbaharda çalıdaki böğürtlenleri yiyip semirir.
    property string mev: "kis"
    property real karK: 1
    property real agacKar: 1
    readonly property real en: mev === "ilk" ? 0.86 : (mev === "son" ? 1.17 : 1)
    readonly property real boyK: mev === "ilk" ? 0.96 : (mev === "son" ? 1.05 : 1)

    readonly property real ww: width
    readonly property real hh: height
    readonly property bool hazir: hayat !== null && canlilar !== null
    readonly property bool hareketli: mod !== "" || karModel.count > 0
    readonly property bool onde: mod === "on"
    readonly property real uU: hh * 0.00085            // kulübe derinliğinde birim
    readonly property real uO: hh * 0.0070             // ön planda birim
    property real oDy: 0                 // ön planda: tabelanın arkasına geçince biraz geride durur (piksel, - geri)
    property real onKol: 60

    // ---- durum ----
    property string mod: ""              // "", uzak, ara, on
    property real bx: -0.05               // uzak: ekranın genişliği cinsinden
    property real d: 0                   // uzak: kıyıdan öne doğru (ekran yüksekliği)
    property real ox: 0                  // ön plan: piksel
    property int yon: 1
    property real dikK: 0
    property real dikHedef: 0
    property real basAci: 0
    property real agiz: 0
    property real pati: 0
    property real adim: 0
    property bool yuruyor: false
    property real ovuS: 0                // sırt sürterken yukarı aşağı
    property real egim: 0
    property bool yakin: false
    property bool balikVar: false
    property real yaslanK: 0
    property var adimlar: []
    property int ai: 0
    property real st: 0
    property real izSay: 0

    function rnd(a, b) { return a + Math.random() * (b - a); }
    function sans(p) { return Math.random() < p; }
    // kulübenin birimine (ekran yüksekliği, kulübenin ortasına göre) ve geri
    function xU(xf) { return (xf * ww - cabX * ww) / Math.max(1, hh); }
    function xF(u) { return (cabX * ww + u * hh) / Math.max(1, ww); }
    function yer(px) { return hh * (0.951 + 0.003 * Math.sin(px / Math.max(1, ww) * 11.0)) - hh * 0.004; }

    // uzak orman: kulübenin solundaki çamlardan biri (land.frag'deki ön sıra; aynı hesap)
    function md(a, m) { return a - m * Math.floor(a / m); }
    function pm(v) { return md((v * 34.0 + 1.0) * v, 289.0); }
    function h2(px, py) { px = md(Math.floor(px), 289.0); py = md(Math.floor(py), 289.0); return pm(md(pm(md(pm(px) + py, 289.0)) + 13.0, 289.0)) / 289.0; }
    function h1(n) { n = md(Math.floor(n), 289.0); return md(pm(md(pm(n) + 31.0, 289.0)), 289.0) / 289.0; }
    function vn(v) { var i = Math.floor(v), f = v - i; f = f * f * (3 - 2 * f); return h1(i) + (h1(i + 1) - h1(i)) * f; }
    function uzakCam() {
        var cx = cabX * ww / Math.max(1, hh), w = 0.0105, seed = 7.0, en = null;
        var hedef = cx - 0.135;
        for (var c = Math.floor((cx - 0.22) / w); c < Math.floor((cx - 0.10) / w); c++) {
            if (h2(c, seed * 4 + 1) < 0.18) continue;
            var tx = (c + 0.5 + (h2(c, seed * 4 + 2) - 0.5) * 0.7) * w;
            if (tx > cx - 0.098 && tx < cx + 0.115) continue;
            var h = (0.022 + 0.030 * h2(c, seed * 4 + 3)) * (0.72 + 0.56 * vn(c * 0.21 + seed * 0.37));
            if (!en || Math.abs(tx - hedef) < Math.abs(en.x - hedef)) en = { x: tx, h: h };
        }
        if (!en) en = { x: hedef, h: 0.035 };
        return { xf: en.x * hh / Math.max(1, ww), h: en.h };
    }

    // v8.3: baykuşlar ayıyı izler; ayı yanlarından geçerken bir kez durup başını kaldırır ve onlara bakar
    property var bakislar: []            // BaykusBakis (main.qml)
    readonly property bool sahnede: mod === "uzak" || mod === "on"
    readonly property real basPx: mod === "on" ? ox + yon * 14 * uO : bx * ww + yon * 14 * uU
    function bakiyor(b) {
        var s = adimlar[ai];
        if (!s || s.k !== "dur" || s.poz !== "bak" || st < 0.25) return false;
        return s.kime === b || (s.kime === undefined && (b.px - basPx) * yon > 0 && Math.abs(b.px - basPx) < b.menzil * 1.2);
    }
    function baykusaBak() {              // yürürken: sıradaki adımın önüne kısa bir duraklama koyar
        for (var i = 0; i < bakislar.length; i++) {
            var b = bakislar[i], uz = (b.px - basPx) * yon;
            if (!b.oturuyor || b.bakildi || b.agirlik < 0.95 || uz < b.bakmaYeri * 0.3 || uz > b.bakmaYeri) continue;
            b.bakildi = true;
            adimlar = adimlar.slice(0, ai).concat([{ k: "dur", poz: "bak", sure: 2.6, kime: b }], adimlar.slice(ai));
            st = 0;
            return true;
        }
        return false;
    }

    // ---- başlat / ilerlet (Canlilar.qml çağırır) ----
    function basla() {
        if (!hazir) return false;
        mod = "uzak"; ai = 0; st = 0; dikK = 0; dikHedef = 0; basAci = 0; agiz = 0; pati = 0; egim = 0; yaslanK = 0;
        bx = -0.04; d = 0; yon = 1; yakin = false; balikVar = false;
        adimlar = uzakPlan();
        return true;
    }
    function bitir() {
        if (yakin && hayat) hayat.ayiUzak();
        yakin = false; mod = ""; adimlar = []; binisMod = "";
        if (tabela) tabela.yaslan = 0;
    }
    function uzakPlan() {
        var cam = uzakCam();
        var uykulu = mev === "kis";
        var a = [{ k: "yuru", x: Math.max(0.02, cam.xf - 0.045), hiz: uykulu ? 0.006 : 0.0075 },
                 { k: "dur", poz: uykulu ? "esne" : "kokla", sure: uykulu ? 3.6 : 2.2 },
                 { k: "yuru", x: cam.xf + 13 * uU / ww, hiz: 0.005 },
                 { k: "don", yon: 1 },
                 { k: "dur", poz: "kasin", sure: rnd(5, 7.5), camX: cam.xf, camH: cam.h },
                 { k: "dur", poz: "bak", sure: 1.4 }];
        // v8 sonbahar: önce böğürtlen çalısına uğrar, böğürtlenleri tek tek yer
        if (mev === "son" && hayat && hayat.caliMeyveli && hayat.cilek > 0) {
            a.push({ k: "yuru", x: xF(-0.108 - 0.016), hiz: 0.0045, kokla: true },
                   { k: "dur", poz: "kokla", sure: 1.2 },
                   { k: "dur", poz: "cali", sure: rnd(7, 10) },
                   { k: "dur", poz: "bak", sure: 1.0 });
        }
        a.push({ k: "yuru", x: xF(-0.072), hiz: 0.0045, kokla: true });
        a.push({ k: "f", f: function () { ay.kulubeKarari(); } });
        return a;
    }
    // odun yığınına varınca: mangal varsa sosis bekler, yoksa yığını devirir, sonra buz deliği
    function kulubeKarari() {
        var ek = [];
        if (hayat.mangal && hayat.izgaraYemek > 0) {
            ek.push({ k: "dur", poz: "kokla", sure: 2.5, yukari: true },
                    { k: "f", f: function () { var u = ay.xU(ay.bx) + 0.012; if (ay.hayat.sosisAt(u) !== null) ay.balikVar = true; } },
                    { k: "dur", poz: "bak", sure: 1.3 },
                    { k: "yuru", x: xF(-0.064), hiz: 0.006, kokla: true },
                    { k: "dur", poz: "ye", sure: 3.5 },
                    { k: "f", f: function () { ay.balikVar = false; } },
                    { k: "don", yon: -1 },
                    { k: "yuru", x: -0.05, hiz: 0.007 });
        } else {
            ek.push({ k: "dur", poz: "kokla", sure: 1.5 },
                    { k: "dur", poz: "pati", sure: 1.1, f: function () { if (ay.hayat) ay.hayat.yiginDagik = true; } },
                    { k: "dur", poz: "bak", sure: 2.0 },
                    { k: "dur", poz: "kokla", sure: 2.0 });
            var balikta = hayat.disarida && (hayat.etkinlikAdi === "olta" || hayat.etkinlikAdi === "kayik");
            if (mev === "ilk") {
                // v8 bahar: aç: kapının önünü, ateş çukurunu koklar, yeri eşeler
                ek.push({ k: "yuru", x: xF(0.004), d: 0.002, hiz: 0.005, kokla: true },
                        { k: "dur", poz: "kokla", sure: rnd(3, 4.5) },
                        { k: "dur", poz: "pati", sure: 1.6 },
                        { k: "yuru", x: xF(0.058), d: 0.003, hiz: 0.005, kokla: true },
                        { k: "dur", poz: "kokla", sure: rnd(2.5, 3.5) },
                        { k: "dur", poz: "bak", sure: 1.2 });
            }
            if (!balikta && hayat.buzGor < 0.5 && (mev === "yaz" || mev === "ilk" || mev === "son")) {
                // v8 yaz: kıyıda suya girer, patisiyle balık avlar
                var kx = xF(0.074);
                ek.push({ k: "yuru", x: kx, d: 0.006, hiz: 0.005, kokla: true },
                        { k: "yuru", x: kx + 2 * uU / ww, d: 0.0115, hiz: 0.004 },
                        { k: "dur", poz: "bak", sure: rnd(2, 3.5), suda: true },
                        { k: "dur", poz: "pati", sure: rnd(2.5, 3.5), balik: mev === "yaz" ? sans(0.7) : sans(0.35), suda: true, bx: 0.082 },
                        { k: "dur", poz: "ye", sure: 2.5, suda: true },
                        { k: "dur", poz: "bak", sure: 1.2 },
                        { k: "yuru", x: xF(0.130), d: 0.004, hiz: 0.005 });
            } else if (!balikta && hayat.buzGor > 0.5) {
                var delikX = xF(0.118 - 10.5 * uU / hh);
                ek.push({ k: "yuru", x: xF(0.030), d: 0.006, hiz: 0.005, kokla: true },
                        { k: "yuru", x: delikX, d: 0.0101, hiz: 0.005 },
                        { k: "dur", poz: "pati", sure: rnd(3.5, 5), balik: sans(0.4), bx: 0.118 },
                        { k: "dur", poz: "ye", sure: 0.1 });
            }
            ek.push({ k: "yuru", x: 1.06, d: 0, hiz: 0.012 });
        }
        ek.push({ k: "f", f: function () { ay.uzakBitti(); } });
        adimlar = adimlar.slice(0, ai + 1).concat(ek);
    }
    function uzakBitti() {
        if (yakin && hayat) hayat.ayiUzak();
        yakin = false;
        if ((test || sans(0.75)) && sincap) {
            mod = "ara"; st = 0;
            adimlar = adimlar.slice(0, ai + 1).concat([{ k: "bekle", sure: test ? 3 : rnd(6, 12) }, { k: "f", f: function () { ay.onBasla(); } }]);
        } else adimlar = adimlar.slice(0, ai + 1).concat([{ k: "f", f: function () { ay.bitir(); } }]);
    }
    // v7.1: vitrin modu: kulübe kısmını atlayıp doğrudan ön planda geçer (çama sürtünme kısa, sonra tabela)
    function vitrinBasla() {
        if (!basla()) return false;
        ai = 0; st = 0; adimlar = [{ k: "bekle", sure: 0.05 }];
        onBasla(true);
        return true;
    }
    function onBasla(kisa) {
        mod = "on"; ox = ww + 30 * uO; yon = -1; dikK = 0; dikHedef = 0;
        var cam = sincap.buyukCam();
        var tabX = tabela ? tabela.nokta("tahta", 0.50, ay).x : ww * 0.15;
        // v7.2: nadiren (dört gelişte bir) dalda kızan sincap ayının sırtına atlar, bir süre dans eder
        var binis = testBinis || Math.random() < 0.25;
        var a = [{ k: "oyuru", x: cam.cx + 13 * uO, hiz: kisa ? 0.07 : 0.055 },
                 { k: "don", yon: 1 },
                 { k: "f", f: function () { if (ay.sincap && !ay.sincap.olay && (binis || Math.random() < 0.7)) ay.sincap.azarla(9); } },
                 { k: "dur", poz: "kasin", sure: kisa ? 4 : rnd(6, 8), camX: cam.cx, on: true, cam: cam },
                 { k: "f", f: function () { if (binis) ay.binisBasla(); } },
                 { k: "dur", poz: "bak", sure: 1.2 },
                 { k: "don", yon: -1 },
                 { k: "oyuru", x: tabelaVar ? tabX + 2 * uO : ww * 0.25, hiz: kisa ? 0.065 : 0.050, sallan: true }];
        if (tabelaVar && tabela) {
            a.push({ k: "f", f: function () { ay.binisIn(); if (ay.onKedi) ay.onKedi.korkut(); } },
                   { k: "dur", poz: "yaslan", sure: kisa ? 8 : rnd(9, 13) },
                   { k: "dur", poz: "bak", sure: 1.0 });
        } else a.push({ k: "dur", poz: "aya", sure: 4 });
        a.push({ k: "f", f: function () { ay.binisIn(); } },
               { k: "oyuru", x: -32 * uO, hiz: kisa ? 0.07 : 0.055, sallan: true }, { k: "f", f: function () { ay.bitir(); } });
        adimlar = adimlar.slice(0, ai + 1).concat(a);
    }
    // true: olay sürüyor
    function ilerle(dt) {
        if (mod === "") return false;
        karIlerle(dt);
        binisIlerle(dt);
        var s = adimlar[ai];
        if (!s) { bitir(); return false; }
        st += dt;
        // duruşlar yumuşakça değişir
        var hedefBas = 0, hedefAgiz = 0, hedefPati = 0;
        yuruyor = false; ovuS = 0;
        if (s.k === "bekle") { if (st >= s.sure) sonraki(); }
        else if (s.k === "f") { s.f(); if (adimlar[ai] === s) sonraki(); }
        else if (s.k === "don") { yon = s.yon; sonraki(); }
        else if ((s.k === "yuru" || s.k === "oyuru") && baykusaBak()) {}
        else if (s.k === "yuru" || s.k === "oyuru") {
            var on = s.k === "oyuru";
            var hiz = s.hiz * (on ? hh : 1) * (0.85 + 0.15 * Math.sin(st * 0.9));
            var simdi = on ? ox : bx;
            var f = s.x - simdi;
            yon = f > 0 ? 1 : -1;
            var adimX = yon * Math.min(Math.abs(f), hiz * dt);
            if (on) ox += adimX; else bx += adimX;
            if (!on && s.d !== undefined) {
                var kalanX = Math.abs(f) + 1e-6;
                d += (s.d - d) * Math.min(1, Math.abs(adimX) / kalanX);
            }
            yuruyor = true;
            adim += dt * (on ? 3.2 : 3.6);
            hedefBas = s.kokla ? 24 + 5 * Math.sin(st * 7) : 4 + 3 * Math.sin(st * 1.3);
            if (s.sallan && muzik) egim = 3.5 * Math.sin(adim * 0.5) + 2 * nabiz;
            else egim = 1.2 * Math.sin(adim * 0.5);
            izSay += Math.abs(adimX) / (on ? 1 : ww);
            var izAra = on ? uO * 7 : 0.007;
            if (izSay > izAra) { izSay = 0; izBirak(on); }
            if (Math.abs(s.x - (on ? ox : bx)) < 0.5 / (on ? 1 : ww)) sonraki();
        } else if (s.k === "dur") {
            egim *= Math.exp(-dt * 3);
            var p = s.poz, k = Math.min(1, st / s.sure);
            if (p === "esne" || p === "aya") { hedefBas = -32; hedefAgiz = Math.sin(Math.PI * Math.min(1, st / Math.min(3.2, s.sure))); }
            else if (p === "kokla") hedefBas = s.yukari ? -14 + 5 * Math.sin(st * 6) : 26 + 5 * Math.sin(st * 7);
            else if (p === "bak") hedefBas = s.kime !== undefined ? -20 : -4;
            else if (p === "ye") hedefBas = 30 + 6 * Math.sin(st * 9);
            else if (p === "pati") {
                hedefBas = 20; hedefPati = Math.abs(Math.sin(st * 3.2));
                if (s.f && !s.yapti && st > 0.6) { s.yapti = true; s.f(); }
                if (s.balik && !s.yapti2 && st > s.sure * 0.7) { s.yapti2 = true; balikCikar(s.bx); }
                if (s.suda && Math.floor(st / 0.6) !== Math.floor((st - dt) / 0.6) && hayat) hayat.halka(xU(bx) + 0.010, hayat.yG + 0.0068);
            } else if (p === "cali") {
                // v8: başını çalıya sokup böğürtlen yer; çalı sallanır, böğürtlenler azalır
                hedefBas = 18 + 8 * Math.sin(st * 5);
                hedefAgiz = Math.max(0, Math.sin(st * 6)) * 0.35;
                if (hayat && Math.floor(st / 1.3) !== Math.floor((st - dt) / 1.3)) hayat.cilekYe();
            } else if (p === "kasin") {
                ovuS = Math.sin(st * 3.4);
                hedefBas = -10 + 6 * Math.sin(st * 1.1);
                hedefAgiz = Math.max(0, Math.sin(st * 0.8)) * 0.4;       // keyiften ağzı açılır
                karDok(s, dt);
            } else if (p === "yaslan") {
                var orta = s.sure * 0.45;
                hedefBas = -8 + 4 * Math.sin(st * 0.7);
                if (st > orta && st < orta + 3.4) {   // aya bakıp esner
                    hedefBas = -38; hedefAgiz = Math.sin(Math.PI * (st - orta) / 3.4);
                }
                if (muzik) egim = 2.2 * Math.sin(st * 2.0) + 2.5 * nabiz;
            }
            var dik = (p === "kasin" || p === "yaslan") ? 1 : 0;
            dikHedef = dik;
            if (st >= s.sure && (dik === 0 || dikK > 0.9)) { dikHedef = 0; sonraki(); }
        } else sonraki();
        // tabela yaslanma
        var yHedef = (s.k === "dur" && s.poz === "yaslan" && dikK > 0.6) ? 1 : 0;
        yaslanK += (yHedef - yaslanK) * Math.min(1, dt * 2.2);
        if (tabela) tabela.yaslan = yaslanK;
        dikK += (dikHedef - dikK) * Math.min(1, dt * 1.8);
        // tabelaya yaslanırken patiler tahtanın üstüne gelsin diye biraz geride durur, kollar öne uzanır
        var yas = s.k === "dur" && s.poz === "yaslan";
        var oDyH = (yas && tabela) ? (tahtaUst() + 17.6 * uO) - yer(ox) : 0;
        oDy += (oDyH - oDy) * Math.min(1, dt * 1.5);
        onKol += ((yas ? 12 : 62) - onKol) * Math.min(1, dt * 3);
        basAci += (hedefBas - basAci) * Math.min(1, dt * 4);
        agiz += (hedefAgiz - agiz) * Math.min(1, dt * 5);
        pati += (hedefPati - pati) * Math.min(1, dt * 9);
        // kulübeye yakınlık
        if (mod === "uzak" && hayat) {
            var u = xU(bx);
            var yak = Math.abs(u) < 0.11;
            if (yak) hayat.ayiYakin(u);
            else if (yakin) hayat.ayiUzak();
            yakin = yak;
        }
        return mod !== "";
    }
    function sonraki() { ai++; st = 0; }
    function tahtaUst() { return tabela ? tabela.y + tabela.ty : hh * 0.80; }

    // ---- v7.2: sırtındaki sincap ----
    property string binisMod: ""         // "", atla (daldan sırta), bin, in (kara atlar), kac
    property real rT: 0
    property real rX: 0
    property real rY: 0
    property real rBasX: 0
    property real rBasY: 0
    property real rHedX: 0
    property real rHedY: 0
    property int rYon: -1
    property real rOpak: 1
    property real rDik: 1
    property real rAcik: 0
    readonly property real rB: hh * 0.019            // sincabın boyu (SincapOlayi ile aynı)
    function sirtX() { return ox + yon * uO * 5.5; }
    function sirtY() { return yer(ox) + oDy - uO * 16.4 - uO * 2.2 * ovuS * dikK + (yuruyor ? Math.abs(Math.sin(adim)) * uO * 0.5 : 0); }
    function binisBasla() {
        if (!sincap || binisMod !== "") return;
        var p = sincap.binisAl();
        if (!p) return;
        binisMod = "atla"; rT = 0; rOpak = 1; rYon = p.yon; rDik = 0; rAcik = 1;
        rBasX = p.x; rBasY = p.y; rX = p.x; rY = p.y;
    }
    function binisIn() {
        if (binisMod !== "bin") return;
        binisMod = "in"; rT = 0; rDik = 0; rAcik = 1; rYon = -1;
        rBasX = rX; rBasY = rY;
        rHedX = rX - uO * 22; rHedY = yer(rX - uO * 22) + hh * 0.006;
    }
    function binisIlerle(dt) {
        if (binisMod === "") return;
        rT += dt;
        if (binisMod === "atla") {
            var k = Math.min(1, rT / 0.75), sx2 = sirtX(), sy2 = sirtY();
            rX = rBasX + (sx2 - rBasX) * k;
            rY = rBasY + (sy2 - rBasY) * k - Math.sin(Math.PI * k) * hh * 0.035;
            rYon = sx2 < rBasX ? -1 : 1;
            if (k >= 1) { binisMod = "bin"; rT = 0; rDik = 1; rAcik = 0; }
        } else if (binisMod === "bin") {
            rX = sirtX(); rY = sirtY(); rYon = yon;
        } else if (binisMod === "in") {
            var q = Math.min(1, rT / 0.6);
            rX = rBasX + (rHedX - rBasX) * q;
            rY = rBasY + (rHedY - rBasY) * q - Math.sin(Math.PI * q) * hh * 0.030;
            if (q >= 1) { binisMod = "kac"; rT = 0; rDik = 0; }
        } else if (binisMod === "kac") {
            rX -= dt * ww * 0.16; rY = yer(rX) + hh * 0.006 - Math.abs(Math.sin(rT * 11)) * hh * 0.008;
            rAcik = Math.abs(Math.sin(rT * 11));
            rOpak = Math.max(0, 1 - rT / 2.2);
            if (rOpak <= 0 || rX < -hh * 0.05) binisMod = "";
        }
    }
    // dans: müzik varsa vuruşla sekip başını sallar, yoksa yavaşça kıvırır
    readonly property real dansSek: binisMod === "bin" ? (muzik ? nabiz * hh * 0.010 : Math.abs(Math.sin(rT * 3.2)) * hh * 0.004) : 0
    readonly property real dansAci: binisMod === "bin" ? (muzik ? 14 * Math.sin(rT * 7.0) * (0.4 + nabiz) : 9 * Math.sin(rT * 3.2)) : 0
    Sincap {
        visible: ay.binisMod !== "" && ay.mod === "on"
        opacity: ay.rOpak
        x: ay.rX; y: ay.rY - ay.dansSek
        rotation: ay.dansAci
        b: ay.rB
        yon: ay.rYon
        t: ay.rT
        dik: ay.rDik; pati: ay.binisMod === "bin" ? 0.6 + 0.4 * Math.sin(ay.rT * 5.0) : 0
        basAci: ay.binisMod === "bin" ? 10 * Math.sin(ay.rT * 4.0) : 0
        kuyrukDik: 1; acik: ay.rAcik
        nabiz: ay.muzik ? ay.nabiz : 0
        gozIsik: ay.gece * 0.5
        kurk: ay.carp(ay.karis(Qt.rgba(0.66, 0.36, 0.19, 1), Qt.rgba(0.36, 0.22, 0.17, 1), ay.gece), ay.parlak)
        karin: ay.carp(ay.karis(Qt.rgba(0.93, 0.86, 0.75, 1), Qt.rgba(0.50, 0.45, 0.40, 1), ay.gece), ay.parlak)
        koyu: ay.carp(ay.karis(Qt.rgba(0.23, 0.13, 0.10, 1), Qt.rgba(0.12, 0.08, 0.07, 1), ay.gece), ay.parlak)
        z: 1
    }

    // ---- izler ----
    ListModel { id: izOnModel }
    property real izSaat: 0
    Timer { interval: 2000; repeat: true; running: izOnModel.count > 0; onTriggered: { ay.izSaat = Date.now(); while (izOnModel.count > 0 && Date.now() - izOnModel.get(0).t0 > 900000) izOnModel.remove(0); } }
    function izBirak(on) {
        if (karK < 0.3) { if (!on && canlilar) canlilar.izBirak("ayi", bx, d * 1000, 1, 0); return; }   // v8: karsız: ön planda iz kalmaz (uzakta çamurdaysa kalır)
        if (on) {
            if (izOnModel.count > 60) izOnModel.remove(0);
            izOnModel.append({ px: ox - yon * uO * 4, py: yer(ox) + hh * 0.004 + (izOnModel.count % 2 ? uO * 0.8 : -uO * 0.3), t0: Date.now() });
            izSaat = Date.now();
        } else if (canlilar) canlilar.izBirak("ayi", bx, d * 1000 + ((Math.floor(adim) % 2) ? 0.6 : -0.6), 1, 0);
    }
    Repeater {
        model: izOnModel
        Rectangle {
            required property real px
            required property real py
            required property real t0
            x: px - width / 2; y: py - height / 2
            width: ay.uO * 3.4; height: ay.uO * 1.3; radius: height / 2
            color: Qt.rgba(0.30, 0.34, 0.42, 1)
            opacity: 0.40 * Math.max(0, 1 - (ay.izSaat - t0) / 900000) * Math.min(1, ay.parlak) * (0.7 + 0.3 * ay.gece)
            Rectangle { x: parent.width * 0.62; y: -parent.height * 0.35; width: parent.height * 0.45; height: width; radius: width / 2; color: parent.color }
            Rectangle { x: parent.width * 0.80; y: -parent.height * 0.20; width: parent.height * 0.45; height: width; radius: width / 2; color: parent.color }
        }
    }

    // ---- çamdan dökülen kar, buzdan çıkan balık ----
    ListModel { id: karModel }
    property real karSay: 0
    function karDok(s, dt) {
        karSay -= dt;
        if (karSay > 0) return;
        karSay = 0.07;
        if (s.on) {
            var c = s.cam, kat = 1 + Math.floor(Math.random() * Math.max(1, c.kat - 1));
            var yy = hh * 1.06 - c.h * kat / c.kat;
            var gen = c.h * 0.21 * (1 - kat / c.kat);
            karModel.append({ px: c.cx + rnd(-gen, gen), py: yy, vx: rnd(-0.01, 0.01) * hh, vy: rnd(0.02, 0.05) * hh, t: 0, b: hh * rnd(0.0025, 0.0055), son: yer(c.cx) });
        } else {
            var cx = s.camX * ww, ch = s.camH * hh, tep = (yM + 0.0005) * hh - ch;
            var yk = tep + Math.random() * ch * 0.85;
            karModel.append({ px: cx + rnd(-0.18, 0.18) * ch * (yk - tep) / ch, py: yk, vx: rnd(-0.004, 0.004) * hh, vy: rnd(0.004, 0.010) * hh,
                              t: 0, b: hh * rnd(0.0008, 0.0016), son: (yM - 0.0006) * hh });
        }
    }
    function karIlerle(dt) {
        for (var i = karModel.count - 1; i >= 0; i--) {
            var o = karModel.get(i);
            var t = o.t + dt;
            if (t > 3.2 || o.py + o.vy * t + 0.5 * hh * 0.25 * t * t > o.son) karModel.remove(i);
            else karModel.setProperty(i, "t", t);
        }
    }
    function balikCikar(x) {
        if (!hayat) return;
        hayat.parca("balik", x !== undefined ? x : 0.118, hayat.yG + 0.004, 1);
        balikVar = true;
    }
    Item {
        parent: ay.karYer ? ay.karYer : ay
        anchors.fill: parent
    Repeater {
        model: karModel
        Rectangle {
            required property real px
            required property real py
            required property real vx
            required property real vy
            required property real t
            required property real b
            x: px + vx * t - b / 2; y: py + vy * t + 0.5 * ay.hh * 0.25 * t * t - b / 2
            width: b; height: b; radius: b / 2
            // v8: karsızken çamdan kar değil, iğne yaprak dökülür
            color: ay.agacKar > 0.4 ? Qt.rgba(0.85 - 0.30 * ay.gece, 0.88 - 0.30 * ay.gece, 0.93 - 0.28 * ay.gece, 1)
                                    : Qt.rgba(0.30 - 0.15 * ay.gece, 0.33 - 0.17 * ay.gece, 0.22 - 0.10 * ay.gece, 1)
            opacity: Math.max(0, 1 - t / 3.2) * 0.9
        }
    }
    }

    // ---- çizim ----
    readonly property color renk: carp(karis(Qt.rgba(0.42, 0.32, 0.24, 1), Qt.rgba(0.20, 0.16, 0.13, 1), gece), parlak)
    readonly property color koyu: carp(karis(Qt.rgba(0.30, 0.23, 0.18, 1), Qt.rgba(0.13, 0.10, 0.09, 1), gece), parlak)
    readonly property color burun: carp(karis(Qt.rgba(0.62, 0.50, 0.40, 1), Qt.rgba(0.30, 0.25, 0.21, 1), gece), parlak)
    function karis(c1, c2, k) { return Qt.rgba(c1.r + (c2.r - c1.r) * k, c1.g + (c2.g - c1.g) * k, c1.b + (c2.b - c1.b) * k, 1); }
    function carp(cc, k) { return Qt.rgba(Math.min(1, cc.r * k), Math.min(1, cc.g * k), Math.min(1, cc.b * k), 1); }
    component Govde: Ayi {
        en: ay.en; boyK: ay.boyK
        onKol: ay.onKol
        dikK: ay.dikK; basAci: ay.basAci; agiz: ay.agiz; pati: ay.pati; adim: ay.adim; yuruyor: ay.yuruyor
        egim: ay.egim; yon: ay.yon
        renk: ay.renk; koyu: ay.koyu; burun: ay.burun
    }
    readonly property real uzakY: (yM - 0.0004 + d) * hh
    readonly property bool ondeDelik: d > 0.004
    // kulübe derinliğinde (yansımasıyla); buz deliğine inince adamın önüne geçer
    Item {
        parent: ay.uzakYer ? ay.uzakYer : ay
        anchors.fill: parent
        visible: ay.mod === "uzak"
        Govde { x: ay.bx * ay.ww; y: ay.uzakY - ay.uU * 3 * ay.ovuS * ay.dikK; u: ay.uU; visible: !ay.ondeDelik }
        Item {   // yansıma
            x: ay.bx * ay.ww; y: ay.yM * ay.hh
            opacity: 0.32
            transform: Scale { yScale: -0.8 }
            Govde { y: ay.uzakY - ay.yM * ay.hh; u: ay.uU }
        }
    }
    Item {
        parent: ay.uzakOnYer ? ay.uzakOnYer : ay
        anchors.fill: parent
        visible: ay.mod === "uzak" && ay.ondeDelik
        Govde { x: ay.bx * ay.ww; y: ay.uzakY; u: ay.uU }
    }
    // ön planda
    Govde {
        visible: ay.mod === "on"
        x: ay.ox; y: ay.yer(ay.ox) + ay.oDy - ay.uO * 2.2 * ay.ovuS * ay.dikK
        u: ay.uO
    }
    // tabelanın önüne düşen kısım: doğrulunca tahtanın üst kenarından yukarısı (patiler tahtanın önünde)
    Item {
        parent: ay.patiYer ? ay.patiYer : ay
        anchors.fill: parent
        visible: ay.mod === "on" && ay.yaslanK > 0.05 && ay.tabela !== null
        readonly property real kenar: ay.tabela ? ay.tabela.y + ay.tabela.ty + ay.hh * 0.006 : 0
        Item {
            width: parent.width; height: Math.max(0, parent.kenar)
            clip: true
            Govde { x: ay.ox; y: ay.yer(ay.ox) + ay.oDy; u: ay.uO }
        }
    }
}
