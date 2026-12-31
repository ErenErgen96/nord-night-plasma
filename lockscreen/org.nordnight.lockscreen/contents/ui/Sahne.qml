import QtQuick
import "Mevsim.js" as M
import "Parcalar.js" as T

// Nord Gece kilit ekranı: adamın evinin içi. Bu dosya saati, mevsimi, havayı, açılışı ve oda ışığını sürer;
// kim ne yapıyor sorusunun cevabı Yonetmen.qml'de, çizim Oda.qml'de.
Item {
    id: s
    property var ayar: ({})               // main.qml'den: ayarlar
    property bool arayuz: false           // Plasma'nın şifre kutusu açık mı (sahne arkada bulanık)
    property bool muzik: false
    readonly property bool hata: oda.hata
    property bool dondur: false           // önizleme: saat elle ilerler
    property bool duraklat: false         // ekran görünmüyor: çizme

    // ---------- saat, mevsim, hava ----------
    property real sabitSaat: -1           // ayar: saati sabitle
    property int mevsimSecim: 0
    property real enlem: 50; property real boylam: 0
    property bool havaVar: false; property real havaBulut: 0; property string havaYagis: ""
    property string testYagis: ""
    property var mev: M.hesapla(Date.now(), mevsimSecim)
    onMevsimSecimChanged: mev = M.hesapla(Date.now(), mevsimSecim)
    readonly property vector4d mevA: Qt.vector4d(mev.kar, mev.agacKar, mev.yesil, mev.yaprak)
    readonly property vector4d mevB: Qt.vector4d(mev.sari, mev.camur, mev.parca, mev.buz)
    readonly property real aurora: (0.10 + 0.90 * gece) * mev.aurora
    property real gece: 1
    property real ayP: 0.4
    property real t: 37
    property real aurT: 37
    property real gt: 0                   // gerçek geçen süre
    // hava dosyası yoksa: mevsime uygun, üç saatte bir değişen sakin bir hava uydurulur
    property real uyK: faz === "yasa" ? 1 : 0.15   // açılışta gök açık (duvar kağıdıyla arada sırıtmasın)
    Behavior on uyK { NumberAnimation { duration: 20000 } }
    property real uyBulut: 0; property string uyYagis: ""
    readonly property real bulut: Math.max(0.95 * yon.tipi, testYagis !== "" ? 0.8 : havaVar ? havaBulut : uyBulut * uyK)
    readonly property string yagis: { var y = yon.tipi > 0.06 ? "yagmur" : testYagis === "yok" ? "" : testYagis !== "" ? testYagis : havaVar ? havaYagis : (faz === "yasa" && u > 14 ? uyYagis : ""); return y === "" ? "" : (mev.kar >= 0.5 ? "kar" : y); }
    readonly property real gunesK: Math.max(0.12, 1 - bulut * 1.1) * (yagis !== "" ? 0.4 : 1)
    function sm(x) { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x); }
    function saatHesapla() {
        var n = new Date(), hs = sabitSaat >= 0 ? sabitSaat : n.getHours() + n.getMinutes() / 60, dog = 6.75, bat = 17.5;
        if (sabitSaat < 0) {              // güneşin doğuşu ve batışı konumdan (birkaç dakika şaşar)
            var g = M.yilinGunu(n.getTime()), la = enlem * Math.PI / 180, eg = 23.44 * Math.PI / 180 * Math.sin(2 * Math.PI * (284 + g) / 365), B = 2 * Math.PI * (g - 81) / 364;
            var zd = 9.87 * Math.sin(2 * B) - 7.53 * Math.cos(B) - 1.5 * Math.sin(B), ogle = 12 - boylam / 15 - zd / 60 - n.getTimezoneOffset() / 60;
            var c = (Math.sin(-0.0145) - Math.sin(la) * Math.sin(eg)) / (Math.cos(la) * Math.cos(eg)), yr = c <= -1 ? 11.5 : c >= 1 ? 0.2 : Math.acos(c) * 12 / Math.PI;
            dog = ogle - yr; bat = ogle + yr;
        }
        gece = Math.round((1 - sm((hs - dog + 0.75) / 1.5) + sm((hs - bat + 0.75) / 1.5)) * 50) / 50;
        var gu = 24 - bat + dog, gc = hs >= bat ? hs - bat : (hs < dog ? hs + 24 - bat : (hs > 12 ? hs - bat : gu + hs - dog)); ayP = gc / gu;
        mev = M.hesapla(n.getTime(), mevsimSecim);
        var x = Math.sin((Math.floor(n.getTime() / 10800000)) * 12.9898) * 43758.5453; x -= Math.floor(x); var z = Math.sin((Math.floor(n.getTime() / 10800000)) * 78.233) * 12543.123; z -= Math.floor(z);
        uyBulut = x < 0.5 ? 0.05 : x < 0.72 ? 0.30 : 0.60; uyYagis = x > 0.72 ? "yagmur" : "";
    }
    onSabitSaatChanged: saatHesapla()
    onEnlemChanged: saatHesapla()
    Timer { interval: 60000; running: true; repeat: true; triggeredOnStart: true; onTriggered: s.saatHesapla() }

    // ---------- açılış ----------
    property int acilis: 0                // 0 uzun (duvar kağıdından içeri), 1 kısa (karanlık oda, ateş), 2 yok
    property string oneri: ""             // ayardan: denenecek olay
    property string faz: "bekle"          // bekle, ac (kibrit, ateş ya da perde), yasa
    property real u: 0
    property bool gunAcilis: false
    property real atesH: 0.9
    property real kozT: 0                 // ne zamandır kilitli (sn): ateş yavaşça iner
    property real gozParla: 0
    property bool disBitti: false         // Dis.qml içeri girince doğru olur

    function basla() {
        oda.resimler.hepsi(Object.keys(T.P));
        saatHesapla(); gunAcilis = gece < 0.5; faz = "ac"; u = 0; zu = 0;
        if (acilis === 0) { zl = 0; disIsik = 1; disY.active = true; }
        oda.gunVar = Qt.binding(function () { return s.gece < 0.98; }); oda.geceVar = Qt.binding(function () { return s.gece > 0.02; });
        if (acilis === 2) { bitirAcilis(true); return; }
        if (gunAcilis) {
            oda.perde = 0; yon.perdeH = 0; oda.ates = 0; oda.kor = 0.12; oda.yay = 99;
            adam.kx = yon.pencere[0]; adam.d = yon.pencere[1]; adam.yon = -1; adam.poz = "bak"; adam.otur0(); kedi.poz = "otur"; kedi.kx = 0.05; kedi.d = 6.15; kedi.yon = -1;
        } else {
            oda.perde = 1; yon.perdeH = 1; oda.ates = 0; oda.kor = 0.10; oda.yay = 0.3; oda.ayAc = 0.42; gozParla = 1;
            adam.kx = 2.02; adam.d = 6.62; adam.yon = 1; adam.poz = "comel"; adam.otur0(); kedi.poz = "bak"; kedi.kx = 1.12; kedi.d = 5.98; kedi.yon = 1;
        }
    }
    function bitirAcilis(hemen) {
        faz = "yasa"; gozParla = 0; oda.ayAc = 1; oda.kibritGuc = 0; oda.yay = 99; adam.alet = ""; adam.aletAci = 0;
        if (hemen) {
            oda.perde = 1; yon.perdeH = 1; oda.ates = gunAcilis ? 0 : 0.9; oda.kor = gunAcilis ? 0.12 : 1;
            adam.kx = yon.koltuk[0]; adam.d = yon.koltuk[1]; adam.yon = 1; adam.poz = "otur"; adam.otur0(); yon.oturuyor = true;
            kedi.poz = gunAcilis ? "yan" : "uyku"; var m = gunAcilis ? yon.gunesY : yon.minder; kedi.kx = m[0]; kedi.d = m[1]; kedi.yon = gunAcilis ? 1 : -1; yon.kediBekle = 30;
        }
        yon.calis = true; yon.oneri = oneri; if (oneri !== "") yon.olayBekle = 0;
    }
    // zoom: önce duvar kağıdı olduğu gibi durur, sonra tek bir kesintisiz uçuş (ivmelenir, sabit gider, camdan yavaşlayarak geçer)
    property real zu: 0
    readonly property real zDur: 0.7; readonly property real zSure: 7.0; readonly property real zSon: 6.4
    function zEgri(k) {                   // 0..1 -> 0..1: hız yamuk biçimli, uçları yumuşak
        var a = 0.26, b = 0.22, v = 1 / (1 - a / 2 - b / 2);
        if (k < a) { var q = k / a; return v * a * (q * q * q - q * q * q * q / 2); }
        if (k < 1 - b) return v * (a / 2 + k - a);
        var w = Math.min(1, (1 - k) / b); return 1 - v * b * (w * w * w - w * w * w * w / 2);
    }
    function acilisIlerle(dt) {
        if (zl < 50) {
            if (disY.status !== Loader.Ready) { zu = 0; return; }
            zu += dt; var zk = (zu - zDur) / zSure;
            // yakın çekim resmi henüz gelmediyse kamera kulübenin önünde bekler (birkaç kare)
            if (zk > 0 && s.dis.bz > 2.0 && !s.dis.yakinHazir && zu < 12) { zu -= dt; return; }
            zl = zSon * zEgri(Math.max(0, Math.min(1, zk)));
            // yaklaşınca adam lambayı söndürür: camın arkası kararır, iki kedi gözü kalır
            // gaz biter: birkaç kez titrer, söner
            var g = (zu - zDur - 0.585 * zSure) / 1.25, gt_ = Math.max(0, Math.min(1, g));
            disIsik = gunAcilis ? 1 : Math.max(0, 1 - sm(g * 1.15)) * (1 - 0.55 * Math.sin(Math.PI * gt_) * (0.5 + 0.5 * Math.sin(g * 31))); oda.lamba = gunAcilis ? 0 : disIsik * 1.15;
            if (zk < 1) { oda.t += 0; if (zk < 0.80) return; } else { zoomBitir(); oda.lamba = 0; }
        }
        u += dt;
        if (gunAcilis) {                  // gündüz: adam perdeyi açar, güneş yere düşer, kedi oraya yatar
            if (u > 1.0 && adam.poz === "bak") { adam.poz = "perde"; adam.pt = 0; }
            yon.perdeH = sm((u - 1.7) / 2.4); oda.perde = yon.perdeH;
            if (u > 4.6 && yon.kis === "") yon.kbasla("ac", yon.uyuAdim());
            if (u > 4.6) { yon.kediIlerle(dt); }
            if (u > 4.4 && adam.poz === "perde") { adam.poz = "gerin"; adam.pt = 0; }
            if (u > 7.4) bitirAcilis(false);
            return;
        }
        // gece: karanlık, iki kedi gözü, kibrit, çıra, yayılan ateş
        var P = function (p) { if (adam.poz !== p) { adam.poz = p; adam.pt = 0; } };
        var k = 0;
        if (u > 0.9 && u < 2.3) { P("cak"); adam.alet = "kibrit"; adam.aletHedef = 28; k = (u > 1.12 && u < 1.24) ? 0.35 : u > 1.82 ? Math.min(1, (u - 1.82) / 0.08) * (1.35 - 0.45 * sm((u - 1.82) / 0.5)) : 0; }
        else if (u >= 2.3 && u < 4.2) { P("uzat"); adam.aletHedef = 70; k = 0.95 * (1 - sm((u - 3.7) / 0.4)); }
        else if (u >= 4.2 && u < 6.3) { P("ufle"); adam.alet = ""; }
        else if (u >= 6.3 && u < 7.4) { P("comel"); }
        else if (u >= 7.4) { P("gerin"); }
        oda.kibritGuc = k * (0.92 + 0.08 * Math.sin(u * 31) + 0.05 * Math.sin(u * 47));
        oda.kibX = adam.kx + adam.avx + (u < 2.3 ? 0.045 : 0.07); oda.kibY = adam.avy + (u < 2.3 ? 0.045 : 0.0); oda.kibD = 6.60;
        var uf = u > 4.2 && u < 6.3 ? 0.10 * Math.max(0, Math.sin((u - 4.2) * 2.6)) : 0;
        oda.ates = u < 3.1 ? 0 : 0.03 + 0.17 * sm((u - 3.1) / 1.6) + 0.72 * sm((u - 4.8) / 4.0) + uf;
        oda.kor = 0.10 + 0.90 * sm((u - 4.0) / 5.0);
        oda.ayAc = 0.42 + 0.58 * sm((u - 4.5) / 5.0);
        var q = Math.max(0, (u - 3.0) / 6.4); oda.yay = u > 9.4 ? 99 : 0.7 + 10.5 * q * q * (1.6 - 0.6 * q);
        gozParla = 1 - sm((u - 4.6) / 1.6);
        if (u > 5.6 && kedi.poz === "bak") { kedi.poz = "otur"; }
        if (u > 9.6) { atesH = 0.92; bitirAcilis(false); yon.kediBekle = 0.5; }
    }

    // yanlış şifre: kedi dönüp ekrana bakar, adam da göz ucuyla
    function yanlis() {
        if (faz !== "yasa" || yon.olay !== "" || yon.kucakta || kedi.ky > 0.05) return;
        yon.kbasla("yanlis", [{ p: "otur", s: 0.5 }, { p: "bak", s: 11 }].concat(yon.uyuAdim()));
        if (adam.poz === "otur" || adam.poz === "cay" || adam.poz === "izle") { adam.yuz = "B"; yuzGeri.restart(); }
    }
    Timer { id: yuzGeri; interval: 6000; onTriggered: adam.yuz = "" }

    // ---------- her kare ----------
    property real tF: 0                   // ateşin titremesi
    property bool uyandi: false
    onArayuzChanged: if (arayuz && faz === "yasa" && gece > 0.5) { kozT = Math.min(kozT, 60); if (oda.ates < 0.55) yon.oneri = "odun"; }
    function ilerle(dt) {
        gt += dt; t = (t + dt) % 20000; aurT = (aurT + dt) % 20000; oda.t += dt; tF += dt;
        // titreme: birkaç yavaş ve hızlı dalganın toplamı
        oda.tr1 = 0.45 * Math.sin(tF * 7.3 + Math.sin(tF * 2.1) * 2) + 0.35 * Math.sin(tF * 13.7 + 1.3) + 0.20 * Math.sin(tF * 23.1);
        oda.tr2 = 0.60 * Math.sin(tF * 2.9 + Math.sin(tF * 1.3) * 1.7) + 0.40 * Math.sin(tF * 6.1 + 0.6);
        if (faz === "ac") acilisIlerle(dt);
        else if (faz === "yasa") {
            if (u < 100) u += dt;
            kozT += dt;
            // uzun süre kilitli kalınca ateş köze iner (yirmi dakikada); fare kıpırdayınca adam odun atar
            var h = gunAcilis && gece < 0.5 ? 0 : 0.92 - 0.74 * sm((kozT - 240) / 1200);
            if (gece < 0.35) h = 0; else if (gece < 0.7) h *= 0.8;
            if (yon.olay !== "firtina") atesH = h;
            var hd = yon.olay === "firtina" && yon.evre < 2 ? Math.min(0.45, atesH) : atesH;
            oda.ates += (hd - oda.ates) * Math.min(1, dt * 0.35); oda.kor += ((h > 0.02 ? 0.55 + 0.45 * h : 0.12) - oda.kor) * Math.min(1, dt * 0.2);
            oda.perde += (yon.perdeH - oda.perde) * Math.min(1, dt * 9);
            oda.lamba += (yon.lambaH - oda.lamba) * Math.min(1, dt * 2.2);
        }
        oda.kivilcim = Math.max(0, oda.kivilcim - dt * 0.35);
        oda.atesRuzgar = -yon.ruzgar * (0.8 + 0.4 * Math.sin(tF * 6)); oda.perdeTitre = yon.ruzgar;
        yon.ilerle(dt);
        adam.nabiz = muzik ? Math.max(0, Math.sin(t * 5.2)) * 0.35 : 0;
        adam.ilerle(dt); kedi.ilerle(dt); fincan.ilerle(dt); kitapO.ilerle(dt); misirO.ilerle(dt); kumandaO.ilerle(dt); ucan.ilerle(dt); sincapO.ilerle(dt); tvO.ilerle(dt);
        if (yon.kucakta) { kedi.kx = adam.kx + 0.24; kedi.ky = 0.625; kedi.d = 6.38; }
    }
    function simIlerle(sn, dt) { var d = dt > 0 ? dt : 0.05; for (var i = 0; i < Math.round(sn / d); i++) ilerle(d); }
    FrameAnimation {
        running: !s.dondur && !s.duraklat && s.visible && s.faz !== "bekle"
        property real birik: 0
        // 30 kare yeter: ateş ve yürüyüş akıcı, ekran kartı boş yere yorulmaz
        onTriggered: { birik += Math.min(0.1, frameTime); if (birik >= 0.0305) { s.ilerle(birik); birik = 0; } }
    }

    // müzik çalıyor mu ve (varsa) duvar kağıdının yazdığı hava: ayrı dosyada, o parça yüklenemezse sahne onsuz yaşar
    Loader { source: "Kulak.qml"; active: !s.dondur; onLoaded: item.s = s }

    // ---------- görüntü ----------
    // Açılışta oda, kulübenin penceresinin içinde küçük durur; kamera yaklaştıkça büyür, camdan geçince ekranı kaplar.
    property real zl: 99                  // ln(büyütme); 99: dışarısı yok, odadayız
    readonly property bool zoomda: disY.status === Loader.Ready && zl < 50
    Loader {
        id: disY
        anchors.fill: parent; active: false
        source: "Dis.qml"
        onLoaded: { item.s = s; item.zl = Qt.binding(function () { return Math.min(8, s.zl); }); item.isikK = Qt.binding(function () { return s.disIsik; }); kabuk.parent = item.odaYeri; }
        onStatusChanged: if (status === Loader.Error) { console.warn("Nord Night lock screen: the outside view did not load, starting inside the room"); s.zoomBitir(); }
    }
    property real disIsik: 1
    readonly property var dis: disY.item
    function zoomBitir() { zl = 99; kabuk.parent = s; disY.active = false; }
    Item {
        id: kabuk
        readonly property bool pn: s.zoomda && s.dis !== null
        readonly property rect p: pn ? s.dis.pencere : Qt.rect(0, 0, 0, 0)
        x: pn ? Math.max(0, p.x) : 0; y: pn ? Math.max(0, p.y) : 0
        width: pn ? Math.max(1, Math.min(s.width, p.x + p.width) - x) : s.width
        height: pn ? Math.max(1, Math.min(s.height, p.y + p.height) - y) : s.height
        clip: true
        visible: !pn || s.dis.yakin > 0.001
        Rectangle { anchors.fill: parent; visible: kabuk.pn; readonly property real l: s.gunAcilis ? 0 : s.disIsik; color: Qt.rgba(0.095 + 0.10 * l, 0.076 + 0.055 * l, 0.070 + 0.025 * l, 1) }   // oda resminin bittiği ince kenar tavan renginde kalsın
    Oda {
        id: oda
        s: s
        // 16:9 resim ekranı doldurur; başka oranlarda kenarlardan taşar
        readonly property real k: Math.max(s.width / 16, s.height / 9)
        readonly property real ux: kabuk.pn ? Math.max(0, 110 / s.dis.bz - 110 / Math.exp(s.zSon)) : 0
        readonly property real uw: s.sm((ux - 1.2) / 4)
        readonly property real sk: (1 + 0.014 * ux) * (1 - uw) + 40 / (40 + ux) * uw        // odanın ortasına uzaklıkla küçülme
        readonly property real gx: kabuk.pn ? (s.dis.wx + s.dis.px) * s.width : s.width / 2
        readonly property real gy: kabuk.pn ? (s.dis.wy + s.dis.py) * s.height + (s.height - height) * 0 : s.height / 2 - 0.045 * height
        width: k * 16; height: k * 9
        x: gx - 0.5 * width - kabuk.x; y: gy - 0.455 * height - kabuk.y
        transform: Scale { origin.x: oda.width * 0.5; origin.y: oda.height * 0.455; xScale: oda.sk; yScale: oda.sk }
        adam: adam; kedi: kedi; gece: s.gece
        Yama { oda: oda; ad: "gitar"; yer: Qt.rect(0.100, 0.300, 0.085, 0.230); gor: yon.gitarDuvar ? 0 : 1; iste: gor > 0 || yon.is === "gitar"; z: 0.5 }
        Kapi { oda: oda; s: s; acik: yon.kapi; z: 1.5 }
        Adam { id: adam; oda: oda; kx: 2.0; d: 6.6 }
        Kedi { id: kedi; oda: oda; kx: 1.5; d: 6.0 }
        Fincan { id: fincan; oda: oda }
        Esya { id: kitapO; oda: oda; ad: "e_kitapk"; durum: "elde" }
        Esya { id: misirO; oda: oda; ad: "e_misir"; Component.onCompleted: yerles(yon.misirM) }
        Esya { id: kumandaO; oda: oda; ad: "e_kumanda"; Component.onCompleted: yerles(yon.kumandaK) }
        Karakter {   // tencerede duran kepçe
            id: kepceO
            oda: oda; kx: yon.kepceY[0]; ky: yon.kepceY[1]; d: yon.kepceY[2]; gor: yon.kepceElde ? 0 : 1; solM: 0.3; sagM: 0.3; ustM: 0.2; altM: 0.5
            Item { x: -0.3 * kepceO.m; width: 0.6 * kepceO.m; y: -0.2 * kepceO.m; height: (0.2 + kepceO.ky - 0.704) * kepceO.m; clip: true
                Item { x: 0.3 * kepceO.m; y: 0.2 * kepceO.m; rotation: 10; Parca { ad: "e_kepce"; kr: kepceO; rs: oda.resimler } } }
        }
        Karakter {   // ateşe uçan odun
            id: ucan
            property real ut: -1; property real x0; property real y0; property real d0
            oda: oda; gor: ut >= 0 && ut < 0.55 ? 1 : 0; solM: 0.3; sagM: 0.3; ustM: 0.3; altM: 0.3
            function at(x, y, d) { x0 = x; y0 = y; d0 = d; ut = 0; }
            function ilerle(dt) { if (ut < 0) return; ut += dt; var k = Math.min(1, ut / 0.5); kx = x0 + (2.76 - x0) * k; ky = y0 + (0.46 - y0) * k + 0.22 * 4 * k * (1 - k) * 0.5; d = d0 + (7.38 - d0) * k; if (ut >= 0.55) { ut = -1; oda.kivilcim = 1; s.kozT = 0; oda.ates = Math.min(1, oda.ates + 0.12); } }
            Parca { ad: "e_odun"; kr: ucan; rs: oda.resimler; rotation: 240 * Math.max(0, ucan.ut) }
        }
        Plak { oda: oda; donuyor: yon.plakDonuyor }
        Televizyon { id: tvO; oda: oda; s: s; acik: yon.tvAcik; kanal: yon.tvKanal; parazit: yon.tvParazit; onKomik: yon.tvKomik = true }
        Raf { oda: oda; titre: yon.rafTitre }
        IcKar { oda: oda; s: s; guc: yon.karIceri; yerde: yon.karYerde }
        // karanlıkta parlayan kedi gözleri: tam çizili gözlerin üstünde, kedi hangi yöne ve poza dönerse dönsün
        Repeater {
            model: [0, 1]
            Item {
                required property int index
                readonly property var g: kedi.gozler[index] || null
                readonly property real m: oda.mpx(kedi.d)
                z: 60; visible: s.gozParla > 0.01 && g !== null
                opacity: s.gozParla
                x: g ? oda.ex(kedi.kx + kedi.yonG * g[0], kedi.d) : 0; y: g ? oda.ey(kedi.ky + g[1], kedi.d) : 0
                Image { source: Qt.resolvedUrl("resim/hale.png"); width: parent.m * 0.13; height: width; x: -width / 2; y: -height / 2; opacity: 0.50; asynchronous: true }
                Rectangle { width: parent.m * 0.0265; height: width * 1.06; radius: width / 2; x: -width / 2; y: -height / 2; color: "#e9bf4e"
                    Rectangle { width: parent.width * 0.28; height: parent.height * 0.80; radius: width / 2; x: parent.width * (0.36 + (parent.parent.g && parent.parent.g[2] ? kedi.yon * parent.parent.g[2] : 0)); anchors.verticalCenter: parent.verticalCenter; color: "#14100a" } }
            }
        }
    }
    }
    // camın dışındakiler: sincap ve ayı (pencere camının arkasına çizilir)
    CamKarakter { id: sincapO; parent: oda.camOnu; oda: oda; ad: kare_; property string kare_: "s_otur"; property real cik: 1; property real vurdu: 0; property real kemir: 0; property real st: 0; function ilerle(dt) { st += dt; }
        px: 0.60; py: 1.0 + (1 - cik) * 0.9 - 0.012 * Math.abs(Math.sin(st * 22)) * kemir; boy: 0.60; ayna: -1; koyu: 0.55 }
    CamKarakter { id: ayiO; parent: oda.camOnu; oda: oda; property real yuk: 0; property real burun: 0; ad: (oda.t % 5.3) > 5.12 ? "b_ayiK" : "b_ayi"
        px: 0.5 + 0.006 * Math.sin(oda.t * 0.8); py: 1.62 - 0.50 * yuk; boy: 1.12 * (1 + 0.10 * burun); koyu: 0.45 }
    Yonetmen { id: yon; s: s; oda: oda; adam: adam; kedi: kedi; fincan: fincan; ucan: ucan; kitap: kitapO; misir: misirO; kumanda: kumandaO; tvKanalN: tvO.kanalN; sincap: sincapO; ayi: ayiO }
    Binding { target: oda; property: "buguY"; value: Qt.point(0.5, 0.60) }
    readonly property alias odaO: oda
    readonly property alias yonO: yon
    readonly property alias adamO: adam
    readonly property alias kediO: kedi
    readonly property alias fincanO: fincan
    readonly property alias tvO_: tvO
}
