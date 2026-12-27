import QtQuick

// Nord Gece v7: kuşlar. Seyrek ve teker teker gelirler; ayı gezerken hiç gelmezler.
// - şakrak kuşları: sağ öndeki saat çitinin kazıklarına ve tahtasına konar, karı gagalar, öter;
//   sincap, kedi ya da ayı gelince birden uçup kaçar
// - dock kuşları: dock'un adacıklarına konar, müzikte vuruşla başını sallar, sert vuruşta ürküp
//   havalanır ve yeniden konar (dock'un yerini Synthwave Dock'un yazdığı dosyadan okur)
// - karga: kulübenin bacasına konar, duman gelince öksürüp mahyaya geçer, mangalda bir sosis kapar
//   (Hayat.qml çizer)
// - yaban kazları: sabah ve akşam alacakaranlığında V şeklinde gökyüzünden geçer, gölde yansıması görünür
// - kartal: gündüz sağdaki dağların üstünde ağır ağır daireler çizer, sonra süzülüp gider
// Adamın kuşlara yem serpmesi Etkinlikler.js'te ("yem").
Item {
    id: ks

    property Item hayat: null
    property Item cit: null
    property Item tabela: null           // v8: kar baykuşu bazen tabelanın üstüne konar
    property Item sincap: null
    property Item onKedi: null
    property Item ayi: null
    property Item yansimaYer: null       // kazların göldeki yansıması (yalnızca göl bandında görünür)
    property bool citVar: true
    property real gece: 1
    property real parlak: 1
    property real nabiz: 0
    property bool muzik: false
    property real seyrek: 1
    property bool durdur: false          // ayı gezerken
    property string test: ""             // sakrak, dockKus, karga, kaz, kartal
    property bool elle: false            // v7.1 vitrin: kendi kendine kuş seçmez
    property real yM: 0.669
    property string mev: "kis"           // v8: kazlar baharda kuzeye (soldan sağa), sonbaharda güneye uçar; kışın yoklar

    readonly property real ww: width
    readonly property real hh: height
    readonly property bool hareketli: olay !== ""

    property string olay: ""
    property real olayT: 0
    property real sonraki: 180 + Math.random() * 240
    property real zaman: 0
    property var sonGelis: ({ kaz: -9999, kartal: -9999, turna: -9999, karBaykusu: -9999 })

    function rnd(a, b) { return a + Math.random() * (b - a); }
    function karis(c1, c2, k) { return Qt.rgba(c1.r + (c2.r - c1.r) * k, c1.g + (c2.g - c1.g) * k, c1.b + (c2.b - c1.b) * k, 1); }
    function carp(cc, k) { return Qt.rgba(Math.min(1, cc.r * k), Math.min(1, cc.g * k), Math.min(1, cc.b * k), 1); }
    readonly property real kararma: parlak * (1.0 - 0.55 * gece)

    function sec() {
        var alaca = gece > 0.12 && gece < 0.88;
        var l = [["sakrak", citVar && cit ? 2 : 0],
                 ["dockKus", sincap ? 2 : 0],
                 ["karga", hayat && hayat.kargaDurum === "yok" ? (hayat.mangal ? 5 : 1.5) : 0],
                 ["kaz", (mev === "ilk" || mev === "son") && alaca && zaman - sonGelis.kaz > (mev === "ilk" ? 1000 : 1500) ? 4 : 0],
                 ["kartal", gece < 0.3 && zaman - sonGelis.kartal > 1200 ? 2 : 0],
                 // v8
                 ["turna", mev === "son" && gece < 0.85 && zaman - sonGelis.turna > 1800 ? 2.5 : 0],
                 ["karBaykusu", mev === "kis" && ((citVar && cit) || tabela) && zaman - sonGelis.karBaykusu > 2400 ? 1.6 : 0]];
        var top = 0, i;
        for (i = 0; i < l.length; i++) top += l[i][1];
        if (top <= 0) return "";
        var r = Math.random() * top;
        for (i = 0; i < l.length; i++) { r -= l[i][1]; if (r <= 0) return l[i][0]; }
        return "";
    }
    function basla(ad) {
        olay = ad; olayT = 0;
        if (ad === "sakrak") sakrakKur();
        else if (ad === "dockKus") dockKur();
        else if (ad === "karga") { if (hayat) hayat.kargaGelsin(); olay = ""; sonraki = rnd(240, 600) * seyrek; return; }
        else if (ad === "kaz") { kazKur(); sonGelis.kaz = zaman; }
        else if (ad === "kartal") { kartalKur(); sonGelis.kartal = zaman; }
        else if (ad === "turna") { turnaKur(); sonGelis.turna = zaman; }
        else if (ad === "karBaykusu") { baykusKur(); sonGelis.karBaykusu = zaman; }
    }
    function bitir() { olay = ""; sonraki = test !== "" ? 3 : rnd(240, 600) * seyrek; }
    function ilerle(dt) {
        zaman += dt;
        if (olay === "") {
            if (durdur || elle) return;
            if (test !== "") { if (test === "karga" && hayat && hayat.kargaDurum !== "yok") return; basla(test); return; }
            sonraki -= dt;
            if (sonraki <= 0) { var s = sec(); if (s !== "") basla(s); else sonraki = 60; }
            return;
        }
        olayT += dt;
        if (olay === "sakrak") sakrakIlerle(dt);
        else if (olay === "dockKus") dockIlerle(dt);
        else if (olay === "kaz") { if (olayT > kazSure) bitir(); }
        else if (olay === "kartal") { if (olayT > kartalSure) bitir(); }
        else if (olay === "turna") { if (olayT > turnaSure) bitir(); }
        else if (olay === "karBaykusu") baykusIlerle(dt);
    }

    // ---------- ortak: konan / kalkan bir kuş ----------
    // her kuş: { x, y, yon, durum: gel|otur|kalk|git, t, x0, y0, hx, hy, gag, sek }
    property var kuslar: []
    property int kusRev: 0
    function kusUc(k, hx, hy, sure) { k.x0 = k.x; k.y0 = k.y; k.hx = hx; k.hy = hy; k.t = 0; k.sure = sure; k.durum = "uc"; k.yon = hx > k.x ? 1 : -1; }
    function kusIlerle(k, dt) {
        k.t += dt;
        k.gag = Math.max(0, (k.gag || 0) - dt * 3);
        if (k.durum === "uc" || k.durum === "git") {
            var e = Math.min(1, k.t / k.sure), ee = k.durum === "git" ? e * e : 1 - (1 - e) * (1 - e);
            k.x = k.x0 + (k.hx - k.x0) * ee;
            k.y = k.y0 + (k.hy - k.y0) * ee - hh * 0.02 * Math.sin(Math.PI * e) * (k.durum === "git" ? 0 : 1);
            if (e >= 1) k.durum = k.durum === "git" ? "yok" : "otur";
            return;
        }
    }
    function kusRenkleri(tur) {
        if (tur === "sakrak") return { sirt: carp(Qt.rgba(0.46, 0.49, 0.56, 1), kararma * 1.2), gogus: carp(Qt.rgba(0.82, 0.38, 0.40, 1), kararma * 1.2),
                                       bas: carp(Qt.rgba(0.10, 0.11, 0.13, 1), parlak) };
        return { sirt: carp(Qt.rgba(0.40, 0.48, 0.42, 1), kararma * 1.2), gogus: carp(Qt.rgba(0.86, 0.80, 0.42, 1), kararma * 1.2),
                 bas: carp(Qt.rgba(0.10, 0.11, 0.13, 1), parlak) };
    }

    // ---------- şakrak kuşları (çit) ----------
    property real sakrakSure: 90
    function citNokta(i) {
        if (!cit) return { x: ww * 0.7, y: hh * 0.9 };
        if (i >= 7) return cit.nokta("levha", i === 7 ? 0.28 : 0.74, ks);
        var p = cit.nokta("kazik", i, ks);
        return { x: p.x, y: p.y + hh * 0.0062 };      // kazığın karlı tepesine bassın
    }
    function sakrakKur() {
        var n = 2 + Math.floor(Math.random() * 3), l = [], kul = {};
        for (var i = 0; i < n; i++) {
            var yerI;
            do { yerI = Math.floor(Math.random() * 9); } while (kul[yerI]);
            kul[yerI] = true;
            var p = citNokta(yerI);
            var k = { x: ww + rnd(0.02, 0.10) * ww, y: hh * rnd(0.55, 0.70), yer: yerI, durum: "bekle", t: -i * 0.9, gag: 0, sek: 0, yon: -1 };
            l.push(k);
        }
        kuslar = l; sakrakSure = rnd(70, 160);
    }
    function kacmali() {
        if (sincap && sincap.olay && sincap.gorunur > 0.5 && sincap.sx > ww * 0.45) return true;
        if (onKedi && onKedi.mod !== "" && onKedi.mod !== "bekle" && onKedi.mod !== "uyu") return true;
        if (ayi && ayi.onde) return true;
        return false;
    }
    function sakrakIlerle(dt) {
        var kac = kacmali() || olayT > sakrakSure;
        var hepsiGitti = true;
        for (var i = 0; i < kuslar.length; i++) {
            var k = kuslar[i];
            if (k.durum === "bekle") { k.t += dt; if (k.t >= 0) { var p = citNokta(k.yer); kusUc(k, p.x, p.y, rnd(2.2, 3.2)); } hepsiGitti = false; continue; }
            if (k.durum === "yok") continue;
            hepsiGitti = false;
            if (kac && (k.durum === "otur" || k.durum === "uc")) {
                k.x0 = k.x; k.y0 = k.y; k.hx = k.x + rnd(0.15, 0.30) * ww; k.hy = -hh * 0.05; k.t = 0; k.sure = rnd(1.4, 2.2); k.durum = "git"; k.yon = 1;
            }
            kusIlerle(k, dt);
            if (k.durum === "otur") {
                var q = citNokta(k.yer);
                k.x = q.x; k.y = q.y;
                if (Math.random() < dt * 0.25) k.gag = 1;
                if (Math.random() < dt * 0.10) k.yon = -k.yon;
                if (Math.random() < dt * 0.04) {   // başka bir kazığa seker
                    var yeni = Math.max(0, Math.min(8, k.yer + (Math.random() < 0.5 ? -1 : 1)));
                    var dolu = false;
                    for (var j = 0; j < kuslar.length; j++) if (j !== i && kuslar[j].yer === yeni) dolu = true;
                    if (!dolu) { k.yer = yeni; var r = citNokta(yeni); kusUc(k, r.x, r.y, 0.6); }
                }
            }
        }
        kusRev++;
        if (hepsiGitti) bitir();
    }

    // ---------- dock kuşları ----------
    property real dockSure: 80
    property int urkme: 0
    property real sonNabiz: 0
    function dockKur() {
        if (sincap) sincap.dockOku();
        kuslar = []; urkme = 0; dockSure = rnd(60, 130);
        dockBekle = 1.5;
    }
    property real dockBekle: 0
    property real dockOkuSay: 0
    function dockNokta(k) { var p = sincap ? sincap.pilNokta(k.ad, k.f) : null; return p; }
    function dockIlerle(dt) {
        if (dockBekle > 0) {
            dockBekle -= dt;
            if (dockBekle <= 0) {
                if (!sincap || !sincap.dockVar || sincap.parcalar.length === 0) { bitir(); return; }
                var n = 1 + Math.floor(Math.random() * 3), l = [];
                var ilk = Math.floor(Math.random() * sincap.parcalar.length);
                for (var i = 0; i < n; i++) {
                    var pil = sincap.parcalar[(ilk + i) % sincap.parcalar.length];   // her kuş başka bir adacığa
                    var k = { x: rnd(0.2, 0.8) * ww, y: -hh * 0.03, ad: pil.ad, f: rnd(0.15, 0.85), durum: "bekle", t: -i * 1.2, gag: 0, sek: 0, yon: 1 };
                    l.push(k);
                }
                kuslar = l;
            }
            return;
        }
        dockOkuSay += dt;
        if (dockOkuSay > 3) { dockOkuSay = 0; if (sincap) sincap.dockOku(); }
        var sert = muzik && nabiz > 0.92 && sonNabiz <= 0.92;
        sonNabiz = nabiz;
        if (sert) urkme++;
        var git = olayT > dockSure || urkme > 3 || kacmali() || (sincap && sincap.olay && sincap.dockIzle);
        var hepsiGitti = true;
        for (var j = 0; j < kuslar.length; j++) {
            var b = kuslar[j];
            if (b.durum === "yok") continue;
            hepsiGitti = false;
            var p = dockNokta(b);
            if (!p) { if (b.durum !== "git") { b.x0 = b.x; b.y0 = b.y; b.hx = b.x + 0.2 * ww; b.hy = -hh * 0.05; b.t = 0; b.sure = 2; b.durum = "git"; } }
            if (b.durum === "bekle") { b.t += dt; if (b.t >= 0 && p) kusUc(b, p.x, p.y, rnd(2.4, 3.4)); continue; }
            if (git && b.durum !== "git") { b.x0 = b.x; b.y0 = b.y; b.hx = b.x + rnd(-0.2, 0.2) * ww; b.hy = -hh * 0.05; b.t = 0; b.sure = rnd(1.6, 2.4); b.durum = "git"; b.yon = b.hx > b.x ? 1 : -1; }
            else if (sert && b.durum === "otur") { b.sek = 1; }   // ürküp havalanır, yeniden konar
            kusIlerle(b, dt);
            if (b.durum === "otur" && p) {
                b.sek = Math.max(0, b.sek - dt * 1.4);
                b.x = p.x; b.y = p.y - hh * 0.030 * Math.sin(Math.PI * Math.min(1, 1 - b.sek)) * (b.sek > 0 ? 1 : 0);
                if (!muzik && Math.random() < dt * 0.3) b.gag = 1;
                if (Math.random() < dt * 0.08) b.yon = -b.yon;
            }
        }
        kusRev++;
        if (hepsiGitti && kuslar.length > 0) bitir();
    }

    // konan kuşların çizimi (çit ve dock)
    Repeater {
        model: (ks.olay === "sakrak" || ks.olay === "dockKus") ? ks.kuslar.length : 0
        Kus {
            required property int index
            // her karede yeni bir kopya: aynı nesne dönerse QML değişikliği görmez
            readonly property var k: { ks.kusRev; var o = ks.kuslar[index]; return o ? Object.assign({}, o) : { x: -100, y: -100, durum: "yok" }; }
            readonly property var r: ks.kusRenkleri(ks.olay === "sakrak" ? "sakrak" : "dock")
            visible: k.durum !== "yok" && k.durum !== "bekle"
            x: k.x; y: k.y
            b: ks.hh * (ks.olay === "sakrak" ? 0.014 : 0.012)
            yon: k.yon
            ucuyor: k.durum === "uc" || k.durum === "git" || (k.sek || 0) > 0.05
            kanatFaz: ks.zaman * 24 + index * 1.3
            gagala: ks.olay === "sakrak" && k.durum === "otur" ? Math.max(0, Math.sin(ks.zaman * 2.2 + index * 2)) * 0.6 : 0
            gagaAcik: k.gag || 0
            kabarik: 0.5 + (ks.muzik && ks.olay === "dockKus" ? 0.25 * ks.nabiz : 0)
            rotation: ks.muzik && k.durum === "otur" ? 6 * ks.nabiz * (index % 2 ? 1 : -1) : 0
            sirt: r.sirt; gogus: r.gogus; basRenk: r.bas
        }
    }

    // ---------- yaban kazları ----------
    property real kazSure: 50
    property real kazY: 0.25
    property int kazYon: 1
    property int kazSay: 9
    // v8: baharda kuzeye (soldan sağa), sonbaharda güneye (sağdan sola)
    function kazKur() { kazSure = rnd(42, 58); kazY = rnd(0.18, 0.32); kazYon = mev === "ilk" ? 1 : (mev === "son" ? -1 : (Math.random() < 0.5 ? 1 : -1)); kazSay = 7 + Math.floor(Math.random() * 5); }
    readonly property real kazOnX: { var k = olayT / Math.max(1, kazSure); return kazYon > 0 ? -0.10 + 1.25 * k : 1.10 - 1.25 * k; }
    component Kaz: Item {
        id: kz
        required property int index
        property bool yansima: false
        readonly property int sira: Math.ceil(index / 2)
        readonly property int kol: index % 2 === 0 ? 1 : -1
        readonly property real gx: (ks.kazOnX - ks.kazYon * kz.sira * 0.018) * ks.ww
        readonly property real gy: ks.kazY * ks.hh + kz.sira * kz.kol * ks.hh * 0.011 + ks.hh * 0.003 * Math.sin(ks.zaman * 0.7 + index)
        readonly property real s: ks.hh * 0.0048
        visible: index < ks.kazSay
        x: gx
        y: yansima ? ks.yM * ks.hh + (ks.yM * ks.hh - gy) / 1.25 : gy
        opacity: yansima ? 0.22 : 0.85
        transform: Scale { xScale: ks.kazYon; yScale: kz.yansima ? -0.8 : 1 }
        readonly property color renk: Qt.rgba(0.12 + 0.12 * (1 - ks.gece), 0.13 + 0.12 * (1 - ks.gece), 0.16 + 0.12 * (1 - ks.gece), 1)
        Rectangle { x: -kz.s * 1.6; y: -kz.s * 0.30; width: kz.s * 3.2; height: kz.s * 0.6; radius: height / 2; color: kz.renk }   // gövde ve boyun
        Rectangle { x: kz.s * 1.3; y: -kz.s * 0.42; width: kz.s * 0.7; height: kz.s * 0.5; radius: height / 2; color: kz.renk }
        Repeater {
            model: 2
            Rectangle {
                required property int index
                x: -kz.s * 0.15; y: -kz.s * 0.10
                width: kz.s * 0.42; height: kz.s * 2.2; radius: width / 2
                color: kz.renk
                transformOrigin: Item.Top
                rotation: (index === 0 ? 180 : 0) + (index === 0 ? -1 : 1) * 25 * Math.sin(ks.zaman * 5.5 + kz.index * 0.7)
            }
        }
    }
    Repeater { model: ks.olay === "kaz" ? 12 : 0; Kaz {} }
    Item {
        parent: ks.yansimaYer ? ks.yansimaYer : ks
        anchors.fill: parent
        Item {
            width: parent.width; height: ks.hh * 0.88
            clip: true
            Repeater { model: ks.olay === "kaz" ? 12 : 0; Kaz { yansima: true } }
        }
    }


    // ---------- v8: turnalar (sonbaharda güneye göç) ----------
    // Uzun, dalgalı bir sıra: boyunlar önde, bacaklar arkada uzanır, kanatlar ağır ağır çırpılır.
    property real turnaSure: 70
    property real turnaY: 0.20
    property int turnaSay: 11
    function turnaKur() { turnaSure = rnd(60, 80); turnaY = rnd(0.12, 0.24); turnaSay = 8 + Math.floor(Math.random() * 6); }
    readonly property real turnaOnX: { var k = olayT / Math.max(1, turnaSure); return 1.10 - 1.30 * k; }
    component Turna: Item {
        id: tn
        required property int index
        property bool yansima: false
        readonly property real gx: (ks.turnaOnX + index * 0.022) * ks.ww
        readonly property real gy: ks.turnaY * ks.hh + index * ks.hh * 0.006 + ks.hh * 0.010 * Math.sin(index * 0.9 + ks.olayT * 0.25)
        readonly property real s: ks.hh * 0.0052
        visible: index < ks.turnaSay
        x: gx
        y: yansima ? ks.yM * ks.hh + (ks.yM * ks.hh - gy) / 1.25 : gy
        opacity: yansima ? 0.20 : 0.82
        transform: Scale { xScale: -1; yScale: tn.yansima ? -0.8 : 1 }
        readonly property color renk: Qt.rgba(0.20 + 0.20 * (1 - ks.gece), 0.21 + 0.20 * (1 - ks.gece), 0.23 + 0.20 * (1 - ks.gece), 1)
        Rectangle { x: -tn.s * 1.4; y: -tn.s * 0.30; width: tn.s * 2.8; height: tn.s * 0.6; radius: height / 2; color: tn.renk }    // gövde
        Rectangle { x: tn.s * 1.2; y: -tn.s * 0.16; width: tn.s * 2.4; height: Math.max(1, tn.s * 0.22); color: tn.renk }          // uzun boyun
        Rectangle { x: tn.s * 3.4; y: -tn.s * 0.26; width: tn.s * 0.5; height: tn.s * 0.40; radius: height / 2; color: tn.renk }    // baş
        Rectangle { x: -tn.s * 3.6; y: -tn.s * 0.08; width: tn.s * 2.3; height: Math.max(1, tn.s * 0.16); color: tn.renk }         // arkada uzanan bacaklar
        Repeater {
            model: 2
            Rectangle {
                required property int index
                x: -tn.s * 0.25; y: -tn.s * 0.10
                width: tn.s * 0.48; height: tn.s * 2.8; radius: width / 2
                color: tn.renk
                transformOrigin: Item.Top
                rotation: (index === 0 ? 180 : 0) + (index === 0 ? -1 : 1) * 22 * Math.sin(ks.zaman * 3.2 + tn.index * 0.5)
            }
        }
    }
    Repeater { model: ks.olay === "turna" ? 14 : 0; Turna {} }
    Item {
        parent: ks.yansimaYer ? ks.yansimaYer : ks
        anchors.fill: parent
        Item {
            width: parent.width; height: ks.hh * 0.88
            clip: true
            Repeater { model: ks.olay === "turna" ? 14 : 0; Turna { yansima: true } }
        }
    }

    // ---------- v8: kar baykuşu (kış) ----------
    // Bembeyaz, iri, sarı gözlü. Alçaktan süzülüp saat çitinin bir kazığına konar, başını yavaşça
    // neredeyse arkasına kadar çevirir, göz kırpar, sonra yine alçaktan süzülüp gider.
    property real bkX: 0
    property real bkY: 0
    property real bkX0: 0
    property real bkY0: 0
    property real bkT: 0
    property string bkDurum: ""          // gel, otur, git
    property int bkYer: 3
    property int bkYon: -1
    property real bkSure: 40
    property bool bkTabelada: false
    function bkNokta() {
        if (bkTabelada && tabela) return tabela.nokta("tahta", 0.18, ks);
        return cit ? cit.nokta("kazik", bkYer, ks) : { x: ww * 0.7, y: hh * 0.9 };
    }
    function baykusKur() {
        bkTabelada = tabela !== null && (elle || Math.random() < 0.4);
        bkYer = 1 + Math.floor(Math.random() * 5);
        bkX = bkTabelada ? -ww * 0.05 : ww * 1.05; bkY = hh * 0.80; bkX0 = bkX; bkY0 = bkY; bkT = 0; bkDurum = "gel"; bkYon = bkTabelada ? 1 : -1; bkSure = elle ? 22 : rnd(30, 55);
    }
    function baykusIlerle(dt) {
        bkT += dt;
        var p = bkNokta();
        if (!p) p = { x: ww * 0.7, y: hh * 0.9 };
        if (bkTabelada) p = { x: p.x, y: p.y - hh * 0.004 };
        if (bkDurum === "gel") {
            var k = Math.min(1, bkT / 4.0), e = 1 - (1 - k) * (1 - k);
            bkX = bkX0 + (p.x - bkX0) * e; bkY = bkY0 + (p.y + hh * 0.004 - bkY0) * e - hh * 0.025 * Math.sin(Math.PI * k);
            if (k >= 1) { bkDurum = "otur"; bkT = 0; }
        } else if (bkDurum === "otur") {
            bkX = p.x; bkY = p.y + hh * 0.004;
            if (bkT > bkSure || kacmali()) { bkDurum = "git"; bkT = 0; bkX0 = bkX; bkY0 = bkY; }
        } else if (bkDurum === "git") {
            var g = Math.min(1, bkT / 4.5), gg = g * g;
            bkX = bkX0 + (bkTabelada ? 1 : -1) * ww * 0.75 * gg; bkY = bkY0 - hh * 0.10 * gg + hh * 0.015 * Math.sin(Math.PI * g);
            if (g >= 1) { bkDurum = ""; bitir(); }
        }
    }
    Item {
        id: karBaykus
        visible: ks.olay === "karBaykusu" && ks.bkDurum !== ""
        x: ks.bkX; y: ks.bkY
        readonly property real bb: ks.hh * 0.017
        readonly property bool ucuyor: ks.bkDurum !== "otur"
        readonly property color ak: ks.carp(ks.karis(Qt.rgba(0.95, 0.95, 0.94, 1), Qt.rgba(0.55, 0.58, 0.64, 1), ks.gece), ks.parlak)
        readonly property color benek: ks.carp(ks.karis(Qt.rgba(0.38, 0.38, 0.40, 1), Qt.rgba(0.18, 0.19, 0.22, 1), ks.gece), ks.parlak)
        // başını yavaşça çevirir (otururken): -1 sola, 0 bize, 1 sağa; arada arkasına kadar
        readonly property real don: ks.bkDurum === "otur" ? Math.sin(ks.bkT * 0.35) * (Math.sin(ks.bkT * 0.11) > 0.6 ? 1.6 : 1) : 0
        readonly property bool kirp: ks.bkDurum === "otur" && Math.sin(ks.bkT * 1.3 + 0.4) > 0.97
        Rectangle { x: -karBaykus.bb * 0.45; y: -karBaykus.bb * 1.05; width: karBaykus.bb * 0.90; height: karBaykus.bb * 1.05; radius: width * 0.45; color: karBaykus.ak }   // gövde
        Repeater {   // benekler
            model: 6
            Rectangle {
                required property int index
                x: -karBaykus.bb * 0.30 + (index % 3) * karBaykus.bb * 0.22; y: -karBaykus.bb * (0.70 - Math.floor(index / 3) * 0.25)
                width: Math.max(1, karBaykus.bb * 0.09); height: Math.max(1, karBaykus.bb * 0.05); radius: height / 2; color: karBaykus.benek
            }
        }
        Item {   // baş
            x: 0; y: -karBaykus.bb * 1.10
            Rectangle { x: -karBaykus.bb * 0.36; y: -karBaykus.bb * 0.55; width: karBaykus.bb * 0.72; height: karBaykus.bb * 0.62; radius: width * 0.45; color: karBaykus.ak }
            Repeater {   // gözler: baş dönünce kayar, arkaya dönünce görünmez
                model: 2
                Rectangle {
                    required property int index
                    readonly property real ofs: karBaykus.don * karBaykus.bb * 0.22
                    visible: Math.abs(karBaykus.don) < 1.15
                    x: (index === 0 ? -0.20 : 0.06) * karBaykus.bb + ofs; y: -karBaykus.bb * 0.34
                    width: karBaykus.bb * 0.15; height: karBaykus.kirp ? Math.max(1, karBaykus.bb * 0.03) : width; radius: width / 2
                    color: "#f2cc4a"
                    Rectangle { anchors.centerIn: parent; width: parent.width * 0.45; height: Math.min(parent.height, width); radius: width / 2; color: "#141414" }
                }
            }
            Rectangle { visible: Math.abs(karBaykus.don) < 1.15; x: -karBaykus.bb * 0.025 + karBaykus.don * karBaykus.bb * 0.22; y: -karBaykus.bb * 0.22; width: karBaykus.bb * 0.06; height: karBaykus.bb * 0.08; color: "#3b3a36" }
        }
        Repeater {   // kanatlar (uçarken açılır, geniş ve yumuşak çırpar)
            model: karBaykus.ucuyor ? 2 : 0
            Rectangle {
                required property int index
                x: index === 0 ? -width : 0; y: -karBaykus.bb * 0.80
                width: karBaykus.bb * 1.30; height: karBaykus.bb * 0.30; radius: height / 2
                color: karBaykus.ak
                transformOrigin: index === 0 ? Item.Right : Item.Left
                rotation: (index === 0 ? 1 : -1) * 22 * Math.sin(ks.zaman * 6)
            }
        }
    }
    // ---------- kartal ----------
    property real kartalSure: 80
    property real kartalCx: 0.82
    property real kartalCy: 0.36
    function kartalKur() { kartalSure = rnd(70, 110); kartalCx = rnd(0.76, 0.88); kartalCy = rnd(0.30, 0.40); }
    Item {
        id: kartal
        visible: ks.olay === "kartal"
        readonly property real devir: 16
        readonly property real cikis: Math.max(0, ks.olayT - (ks.kartalSure - 14)) / 14
        readonly property real giris: Math.min(1, ks.olayT / 6)
        readonly property real a: 2 * Math.PI * ks.olayT / devir
        x: (ks.kartalCx + 0.055 * Math.cos(a) + 0.5 * kartal.cikis * kartal.cikis) * ks.ww
        y: (ks.kartalCy + 0.014 * Math.sin(a) - 0.06 * (1 - kartal.giris) - 0.05 * kartal.cikis) * ks.hh
        opacity: Math.min(1, ks.olayT / 3) * Math.max(0, 1 - Math.max(0, kartal.cikis - 0.7) / 0.3) * 0.9
        readonly property real s: ks.hh * 0.0060
        readonly property color renk: Qt.rgba(0.17 + 0.10 * (1 - ks.gece), 0.16 + 0.10 * (1 - ks.gece), 0.17 + 0.10 * (1 - ks.gece), 1)
        rotation: 12 * Math.cos(kartal.a)
        transform: Scale { origin.x: 0; xScale: 0.55 + 0.45 * Math.abs(Math.sin(kartal.a)) + 0.45 * kartal.cikis }
        // kanatlar: hafif V, uçlarında parmak gibi tüyler
        Repeater {
            model: 2
            Item {
                required property int index
                rotation: index === 0 ? 180 + 8 : -8
                Rectangle { x: 0; y: -kartal.s * 0.35; width: kartal.s * 3.6; height: kartal.s * 0.8; radius: height / 2; color: kartal.renk }
                Repeater {
                    model: 3
                    Rectangle {
                        required property int index
                        x: kartal.s * 3.2; y: -kartal.s * 0.30 + index * kartal.s * 0.22
                        width: kartal.s * 0.8; height: kartal.s * 0.14; radius: height / 2
                        rotation: (index - 1) * 14
                        color: kartal.renk
                    }
                }
            }
        }
        Rectangle { x: -kartal.s * 0.45; y: -kartal.s * 0.5; width: kartal.s * 0.9; height: kartal.s * 1.6; radius: width / 2; color: kartal.renk }
        Rectangle { x: -kartal.s * 0.38; y: kartal.s * 0.9; width: kartal.s * 0.76; height: kartal.s * 0.6; radius: kartal.s * 0.2; color: kartal.renk }
    }
}
