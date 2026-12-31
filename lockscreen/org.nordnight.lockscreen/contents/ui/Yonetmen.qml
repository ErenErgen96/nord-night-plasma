import QtQuick

// Yönetmen: adamın ve kedinin o an ne yaptığını seçer, rastgele olayları başlatır. Her iş bir adım listesidir:
//   {git:[x,d]}  yürü      {yon:1|-1}  dön       {p:"poz", s:sn}  pozda dur
//   {ulas:[x,y,d], tut:"eşya", s:sn}   elini o noktaya uzatır; {oturus:1|-1}  koltuğa oturur / kalkar
//   {f: function}          anında bir şey yap    {bekle: function}  doğru dönene kadar dur
Item {
    id: y
    property var s; property var oda; property var adam; property var kedi; property var fincan; property var ucan
    property var kitap; property var misir; property var kumanda
    property bool gece: s ? s.gece > 0.5 : true
    property bool calis: false
    property real siklik: 1               // olay aralığı çarpanı

    // ---- yerler ----
    readonly property var on: [1.06, 6.86]          // koltuğun önü
    readonly property var koltuk: [0.66, 6.52]
    readonly property var ocak: [1.93, 6.60]
    readonly property var tencere: [1.90, 6.74]
    readonly property var pencere: [0.80, 7.98]
    readonly property var gitarY: [-2.86, 7.55]
    // eşyaların yeri (dünya: x, y, d)
    readonly property var kepceY: [2.44, 1.00, 7.28]
    readonly property var fincanM: [-0.93, 0.704, 6.42]
    readonly property var kitapM: [-1.12, 0.775, 6.66]
    readonly property var misirM: [-1.36, 0.704, 6.86]
    readonly property var kumandaK: [0.70, 0.722, 6.13]
    readonly property var kolYakin: [0.86, 0.722, 6.14]
    readonly property var kolUzak: [0.80, 0.722, 6.87]
    readonly property var minder: [1.70, 6.02]      // kedinin halıdaki yeri
    readonly property var gunesY: [-0.52, 6.55]     // güneşin düştüğü yer

    // ---- adam ----
    property var ad: []                    // adımlar
    property int ai: 0
    property real at: 0
    property var kay0: [0, 0]
    property string is: ""
    property bool oturuyor: false
    property real hiz: 0.78
    function basla(ad_, l) { is = ad_; ad = l; ai = 0; at = 0; }
    function poz(p) { if (adam.poz !== p) { adam.poz = p; adam.pt = 0; } }
    function adamIlerle(dt) {
        if (ai >= ad.length) { if (is !== "") { is = ""; } return; }
        var q = ad[ai]; at += dt;
        var bitti = false;
        if (q.f) { q.f(); bitti = true; }
        else if (q.yon) { adam.yon = q.yon; bitti = true; }
        else if (q.git) {
            if (!q.yl) q.yl = yolBul([adam.kx, adam.d], typeof q.git === "function" ? q.git() : q.git);
            var he = q.yl[0], sonu = q.yl.length === 1, dx = he[0] - adam.kx, dd = he[1] - adam.d, L = Math.sqrt(dx * dx + dd * dd), h = (q.h || hiz) * Math.min(1, 0.35 + at * 2.2) * (sonu ? Math.min(1, 0.45 + L * 3) : 1);
            if (L < (sonu ? 0.02 : 0.06)) { if (sonu) { adam.kx = he[0]; adam.d = he[1]; adam.yuruyor = false; bitti = true; } else q.yl.shift(); }
            else {
                if (!adam.yuruyor) { adam.yuruyor = true; if (adam.poz !== "tasi") poz("dur"); }
                if (Math.abs(dx) > 0.05) adam.yon = dx > 0 ? 1 : -1;
                var a = Math.min(L, h * dt); adam.kx += dx / L * a; adam.d += dd / L * a; adam.adim = (adam.adim + a / 0.72) % 1;
            }
        } else if (q.oturus) {
            if (at - dt <= 0) poz("oturus");
            var T = q.oturus > 0 ? at : adam.oturS - at * 1.12; adam.oturT = Math.max(0, Math.min(adam.oturS, T)); adam.kx = adam.ara(adam.otK, adam.oturT, 1); adam.d = adam.ara(adam.otK, adam.oturT, 2); bitti = q.oturus > 0 ? T >= adam.oturS : T <= 0;
        } else if (q.ulas) {
            if (at - dt <= 0) { adam.hedef = typeof q.ulas === "function" ? q.ulas() : q.ulas; adam.hedefU = q.uzak || null; adam.tutulan = q.tut || ""; poz(oturuyor ? "kolca" : "ulas"); }
            bitti = at >= (q.s || 0.8);
        } else if (q.p) { if (at - dt <= 0) poz(q.p); if (q.a) q.a(at, dt); bitti = at >= (q.s || 0.5); }
        else if (q.bekle) { bitti = q.bekle() || at > 40; }
        else bitti = true;
        if (bitti) { ai++; at = 0; }
    }
    function otur(p) { return [{ git: on }, { yon: 1 }, { oturus: 1 }, { f: function () { y.oturuyor = true; y.poz(p || "otur"); } }]; }
    function kalkZ() { return [{ f: function () { adam.uyku = false; adam.yuz = ""; y.kucaktanIn(); y.oturuyor = false; } }, { oturus: -1 }, { p: "dur", s: 0.1 }]; }
    function kalk() { return oturuyor ? kalkZ() : []; }
    // yol koltuğun içinden geçiyorsa arkasından dolanır
    function yolBul(a, b) {
        var x0 = -0.02, x1 = 1.02, d1 = 7.08, kes = false, i;
        for (i = 1; i < 40; i++) { var q = i / 40, x = a[0] + (b[0] - a[0]) * q, dd = a[1] + (b[1] - a[1]) * q; if (x > x0 + 0.02 && x < x1 && dd < d1 && dd > 6.0) { kes = true; break; } }
        if (!kes) return [b];
        var sag = [1.08, 7.14], sol = [-0.06, 7.14], l = [];
        if (a[1] < d1) l.push(a[0] > 0.5 ? sag : sol); if (b[1] < d1) l.push(b[0] > 0.5 ? sag : sol); else if ((a[0] > 0.5) !== (b[0] > 0.5) && l.length === 0) l.push(a[0] > 0.5 ? sag : sol);
        if (l.length === 2 && l[0][0] === l[1][0]) l.pop();
        return l.concat([b]);
    }
    // h noktasına uzanmak için nerede durulur: dm derinliğinde, yn yönüne bakıp uz kadar uzakta
    function durY(h, dm, yn, uz) { return [h[0] * dm / h[2] - yn * uz, dm]; }
    function ulasAdim(h, tut, dm, yn, uz, fn, sn) { return [{ git: durY(h, dm, yn, uz) }, { yon: yn }, { ulas: h, tut: tut, s: sn || 0.85 }, { f: fn }]; }
    function eline(a_) { adam.alet = a_; }
    function fincanAl() { return ulasAdim([fincan.kx, fincan.ky, fincan.d], "fincan", 6.85, -1, 0.42, function () { fincan.durum = "elde"; y.eline("fincan"); }).concat([{ p: "tasi", s: 0.35 }]); }
    function fincanKoy() { return ulasAdim(fincanM, "fincan", 6.85, -1, 0.42, function () { fincan.koy(adam, y.fincanM); y.eline(""); }).concat([{ p: "dur", s: 0.35 }]); }
    function rs(a, b) { return a + Math.random() * (b - a); }

    // ---- lamba ----
    property real lambaH: 0
    // ---- işler ----
    property var sonIsler: []
    function isSec() {
        var l = [["cay", 3], ["oku", gece ? 3.4 : 2], ["gitar", 2.4], ["corba", 2.2], ["bak", 1.6], ["uyukla", gece ? 1.4 : 0.8], ["odun", gece ? 1.2 : 0.0], ["kadeh", 0.9], ["otur", 1], ["tv", 3.4]];
        if (kucakta) { var z = Math.random(); return z < 0.35 ? "sev" : z < 0.65 ? "otur" : "uyukla"; }      // kucağında kedi uyurken kalkılmaz
        if (tvAcik) return "tv";
        if (fincan.durum === "kolda" || misir.durum === "yerinde" && misir.kx > 0) return "geri";
        if (fincan.durum === "yerde") return "topla";
        if (s.muzik && !plakDonuyor) return "plak";
        if (gece && oda.ates < 0.62) return "odun";
        var t = 0, i; for (i = 0; i < l.length; i++) { if (sonIsler.indexOf(l[i][0]) >= 0) l[i][1] = 0; t += l[i][1]; }
        var r = Math.random() * t; for (i = 0; i < l.length; i++) { r -= l[i][1]; if (r <= 0) return l[i][0]; } return "otur";
    }
    function isBasla(n) {
        sonIsler = [n].concat(sonIsler).slice(0, 3);
        var k = kalk(), S = y;
        if (n === "otur") return basla(n, oturuyor ? [{ p: "otur", s: rs(12, 25) }] : otur().concat([{ p: "otur", s: rs(12, 25) }]));
        if (n === "uyukla") return basla(n, (oturuyor ? [] : otur()).concat([{ p: "otur", s: 5 }, { p: "uyukla", s: rs(25, 45), a: function (t) { adam.uyku = t > 2.5; } }, { f: function () { adam.uyku = false; } }, { p: "otur", s: 4 }]));
        if (n === "sev") return basla(n, [{ p: "sev", s: rs(9, 16) }, { p: "otur", s: 4 }]);
        if (n === "cay" || n === "kadeh") {
            var ic = n === "kadeh" ? [{ p: "cay", s: 5.6 }, { f: function () { adam.yuz = "B"; } }, { p: "kadeh", s: 2.8 }, { f: function () { adam.yuz = ""; } }, { p: "cay", s: 15.5 }] : [{ p: "cay", s: 24.5 + 9 * Math.floor(rs(0, 2)) }];
            return basla(n, k.concat(fincanAl(), otur("cay"), ic, kalkZ(), fincanKoy(), otur()));
        }
        if (n === "geri") {               // yarım kalan bardak ya da kâse masaya döner
            var m_ = fincan.durum === "kolda", al_ = m_ ? [{ ulas: kolYakin, tut: "fincan", s: 0.6 }, { f: function () { fincan.durum = "elde"; S.eline("fincan"); } }] : [{ ulas: kolYakin, tut: "misir", s: 0.6 }, { f: function () { misir.al(); S.eline("misir"); } }];
            return basla(n, (oturuyor ? [] : otur()).concat(al_, kalkZ(), m_ ? fincanKoy() : misirKoy(), otur()));
        }
        if (n === "oku") {
            var once = kitap.gor > 0.5 ? (oturuyor ? [] : otur()).concat([{ p: "otur", s: 0.6 }, { ulas: kolUzak, tut: "kitapk", s: 0.7 }, { f: function () { kitap.al(); S.eline("kitapk"); } }, { p: "oku", s: 0.5 }])
                : k.concat(gece && lambaH < 0.5 ? ulasAdim([-1.63, 0.83, 6.58], "", 7.14, -1, 0.42, function () { S.lambaH = 1; }, 1.0).concat([{ p: "dur", s: 0.3 }]) : [],
                    ulasAdim(kitapM, "kitapk", 6.98, -1, 0.42, function () { S.eline("kitapk"); }), [{ p: "tasi", s: 0.4 }], otur("oku"), [{ p: "oku", s: 0.5 }]);
            return basla(n, once.concat([{ f: function () { if (S.gece) S.lambaH = 1; S.eline("kitap"); } }, { p: "oku", s: rs(30, 50) }],
                Math.random() < 0.55 ? [{ p: "uyukla", s: rs(16, 26), a: function (t) { adam.uyku = t > 3; } }, { f: function () { adam.uyku = false; adam.yuz = "B"; } }, { p: "otur", s: 1.8 }, { f: function () { adam.yuz = ""; } }, { p: "oku", s: 14 }] : [],
                [{ f: function () { S.eline("kitapk"); } }, { p: "oku", s: 0.5 }, { ulas: kolUzak, tut: "kitapk", s: 0.7 }, { f: function () { kitap.koy(adam, S.kolUzak); S.eline(""); } }, { p: "otur", s: 4 }]));
        }
        if (n === "gitar") return basla(n, k.concat([{ git: gitarY }, { yon: -1 }, { ulas: [-3.47, 1.40, 8.53], uzak: [-3.60, 1.34, 8.53], s: 0.9 }, { f: function () { adam.gitarHal = "duvar"; adam.gitarYerles(); adam.gitar = true; S.gitarDuvar = false; } }, { f: function () { adam.gitarHal = "tasi"; } }, { p: "tasi", s: 0.9 }], otur("gitar"), [{ f: function () { adam.gitarHal = "cal"; } }, { p: "gitar", s: rs(45, 75) },
                { f: function () { adam.gitarHal = "tasi"; } }, { p: "otur", s: 0.7 }], kalkZ(), [{ git: gitarY }, { yon: -1 }, { f: function () { adam.gitarHal = "duvar"; } }, { p: "tasi", s: 1.1 }, { f: function () { S.gitarDuvar = true; adam.gitar = false; } }, { p: "dur", s: 0.7 }], Math.random() < 0.5 ? otur() : []));
        if (n === "corba") return basla(n, k.concat([{ git: tencere }, { yon: 1 }, { ulas: kepceY, tut: "kepce", s: 0.8 }, { f: function () { S.kepceElde = true; adam.aletIlk = 10; adam.aletAci = 10; S.eline("kepce"); } }, { p: "corba", s: rs(9, 14) }, { p: "tat", s: 5.2 }, { p: "corba", s: rs(5, 8) }, { ulas: kepceY, tut: "kepce", s: 0.6 }, { f: function () { S.kepceElde = false; S.eline(""); } }, { p: "dur", s: 0.4 }], otur()));
        if (n === "odun") return basla(n, k.concat(odunAdim()));
        if (n === "topla") return toplaBasla([]);
        if (n === "tv") return tvBasla();
        if (n === "bak") return basla(n, k.concat([{ git: pencere }, { yon: -1 }, { f: function () { adam.yuz = "A"; } }, { p: "bak", s: rs(8, 15) }, { f: function () { adam.yuz = ""; } }, { p: "dur", s: 0.5 }]));
        if (n === "plak") return basla(n, k.concat(ulasAdim([-1.60, 0.99, 8.30], "", 7.85, -1, 0.42, function () { S.plakDonuyor = true; }, 1.2), [{ p: "dur", s: 3 }], otur()));
    }
    function odunAdim() {
        return ulasAdim([1.96, 0.60, 7.42], "odun", 7.02, 1, 0.36, function () { y.eline("odun"); }).concat([{ p: "tasi", s: 0.5 }, { git: ocak }, { yon: 1 }, { p: "tasi", s: 0.25 },
                { p: "at", s: 0.30 }, { f: function () { ucan.at(adam.kx + adam.avx + 0.05, adam.avy + 0.03, 6.62); y.eline(""); } }, { p: "at", s: 0.8 }, { p: "dur", s: 1.4 }]);
    }
    property bool kepceElde: false

    // ---- televizyon ----
    property bool tvAcik: false
    property int tvKanal: 0               // Televizyon.qml'deki kanal listesinin sırası
    property int tvKanalN: 1
    property real tvParazit: 0            // 0..1: fırtınada yayın karlanır
    property bool tvKomik: false          // kanal "şimdi gülünür" diyor
    function misirKoy() { return ulasAdim(misirM, "misir", 7.16, -1, 0.44, function () { misir.koy(adam, y.misirM); y.eline(""); }).concat([{ p: "dur", s: 0.35 }]); }
    function kumandaBas(fn) {              // kolçaktan kumandayı alır, basar, geri koyar
        return [{ ulas: kumandaK, tut: "kumanda", s: 0.6 }, { f: function () { kumanda.al(); y.eline("kumanda"); } }, { p: "kumanda", s: 0.75 }, { f: fn }, { p: "kumanda", s: 0.45 }, { ulas: kumandaK, tut: "kumanda", s: 0.6 }, { f: function () { kumanda.koy(adam, y.kumandaK); y.eline(""); } }];
    }
    function izleAdim(sn) {                // sn kadar izler: arada mısır, komik yerde kahkaha
        return [{ p: "izle", s: sn, a: function (t) {
            if (adam.poz === "gul") { if (adam.pt > 3.0) y.poz("izle"); return; }
            if (y.tvKomik && adam.alet === "") { y.tvKomik = false; y.poz("gul"); return; }
            if (adam.kase && adam.poz === "izle" && adam.pt > y.misirBekle) { y.poz("patlak"); y.misirBekle = y.rs(2.5, 8); }
            else if (adam.poz === "patlak" && adam.pt > 3.3) y.poz("izle");
        } }];
    }
    property real misirBekle: 4
    function tvBasla() {
        oda.tvYuk = true;                 // ışık resmi televizyon açılmadan hazır olsun
        var S = y, k = kalk(), l, i, devam = tvAcik, n = devam ? 1 : 2 + Math.floor(rs(0, 2)), kaseVar = misir.durum === "yerinde" && misir.kx < 0;
        if (devam || !kaseVar) l = oturuyor ? [] : otur("izle");
        else l = k.concat(ulasAdim(misirM, "misir", 7.16, -1, 0.44, function () { misir.al(); S.eline("misir"); }), [{ p: "tasi", s: 0.3 }], otur("izle"), [{ f: function () { adam.kaseAl(); S.eline(""); } }, { p: "izle", s: 0.8 }]);
        if (!devam) l = l.concat(kumandaBas(function () { S.tvAcik = true; S.kediTv(); }));
        for (i = 0; i < n; i++) { l = l.concat(izleAdim(rs(25, 36))); if (i < n - 1 && tvKanalN > 1) l = l.concat(kumandaBas(function () { S.tvKanal = (S.tvKanal + 1) % S.tvKanalN; })); }
        l = l.concat(kumandaBas(function () { S.tvAcik = false; }), [{ p: "izle", s: 1.2 }, { p: "otur", s: 0.4 }]);
        if (!devam && kaseVar) l = l.concat([{ f: function () { if (adam.kase) { adam.kase = false; S.eline("misir"); } } }], kalkZ(), misirKoy(), otur());
        basla("tv", l);
        if (devam) kediTv();
    }
    function kediTv() { if (!kucakta && kis === "" || kis === "uyu") if (Math.random() < 0.75) kbasla("tv", [{ git: [1.62, 6.00] }, { yon: 1 }, { p: "otur", s: rs(18, 34) }].concat(uyuAdim())); }
    property bool gitarDuvar: true
    property bool plakDonuyor: false

    // ---- kedi ----
    property var kd: []
    property int ki: 0
    property real kt: 0
    property var kk0: [0, 0, 0]
    property string kis: ""
    property real kediBekle: 25
    function kbasla(n, l) { kis = n; kd = l; ki = 0; kt = 0; }
    function kediDon(dt) { kedi.yonG += Math.max(-dt * 15, Math.min(dt * 15, kedi.yon - kedi.yonG)); if (Math.abs(kedi.yonG) < 0.35) kedi.yonG = 0.35 * kedi.yon; }
    function kpoz(p) { if (kedi.poz !== p) { kedi.poz = p; kedi.pt = 0; } }
    function kediIlerle(dt) {
        if (ki >= kd.length) { kis = ""; kediBekle -= dt; if (kediBekle <= 0) kediSec(); return; }
        var q = kd[ki]; kt += dt; var bitti = false;
        if (q.f) { q.f(); bitti = true; }
        else if (q.yon) { kedi.yon = q.yon; bitti = true; }
        else if (q.git) {
            var dx = q.git[0] - kedi.kx, dd = q.git[1] - kedi.d, L = Math.sqrt(dx * dx + dd * dd), h = (q.h || 0.42) * Math.min(1, 0.4 + kt * 2);
            if (L < 0.015) { bitti = true; kpoz("otur"); }
            else { kpoz("yuru"); if (Math.abs(dx) > 0.03) kedi.yon = dx > 0 ? 1 : -1; var a = Math.min(L, h * dt); kedi.kx += dx / L * a; kedi.d += dd / L * a; kedi.adim = (kedi.adim + a / 0.30) % 1; }
        } else if (q.zip) {                 // zıpla: [x, y, d]
            if (kt - dt <= 0) { kk0 = [kedi.kx, kedi.ky, kedi.d]; kpoz("zipla"); if (Math.abs(q.zip[0] - kedi.kx) > 0.03) kedi.yon = q.zip[0] > kedi.kx ? 1 : -1; }
            var k = Math.min(1, kt / (q.s || 0.55)), yk = Math.max(kk0[1], q.zip[1]) + 0.20 - (kk0[1] + (q.zip[1] - kk0[1]) * 0.5);
            kedi.kx = kk0[0] + (q.zip[0] - kk0[0]) * k; kedi.d = kk0[2] + (q.zip[2] - kk0[2]) * k; kedi.ky = kk0[1] + (q.zip[1] - kk0[1]) * k + yk * 4 * k * (1 - k) * 0.62; kedi.egim = -26 + 58 * k; bitti = k >= 1;
            if (bitti) { kedi.ky = q.zip[1]; kedi.egim = 0; }
        } else if (q.p) { if (kt - dt <= 0) kpoz(q.p); if (q.a) q.a(kt, dt); bitti = kt >= (q.s || 1); }
        else if (q.bekle) bitti = q.bekle() || kt > 60;
        else bitti = true;
        if (bitti) { ki++; kt = 0; }
    }
    property bool kucakta: false
    function kucaktanIn() { if (kucakta) { kucakta = false; kbasla("in", [{ zip: [1.42, 0.0, 6.20] }, { p: "otur", s: 3 }].concat(uyuAdim())); } }
    function uyuAdim() {
        return gece ? [{ git: minder }, { yon: -1 }, { p: "gerin", s: 1.6 }, { p: "otur", s: 2.5 }, { p: "mahmur", s: 1.5 }, { p: "uyku", s: rs(60, 130) }]
                    : [{ git: gunesY }, { yon: 1 }, { p: "gerin", s: 1.6 }, { p: "otur", s: 2 }, { p: "mahmur", s: 1.2 }, { p: "yan", s: rs(60, 130) }];
    }
    function kediSec() {
        kediBekle = rs(3, 9);
        var r = Math.random();
        if (kucakta) { kbasla("kucak", [{ p: "uyku", s: 20 }]); return; }
        if (oturuyor && !adam.gitar && (adam.poz === "otur" || adam.poz === "oku" || adam.poz === "uyukla") && r < 0.40) { kediKucak(); return; }
        if (r < 0.62) kbasla("gez", [{ git: [rs(-0.6, 0.1), rs(5.7, 6.2)] }, { p: "bak", s: rs(3, 6) }, { p: "otur", s: rs(3, 6) }].concat(uyuAdim()));
        else kbasla("uyu", uyuAdim());
    }
    function kediKucak() {
        kbasla("kucak", [{ git: [1.44, 6.22] }, { yon: -1 }, { p: "otur", s: 1.2 }, { zip: [0.98, 0.62, 6.38] }, { f: function () { y.kucakta = true; } }, { yon: 1 }, { p: "otur", s: 1.6 }, { p: "mahmur", s: 1 }, { p: "uyku", s: rs(35, 70), a: function (t) { if (!y.oturuyor) y.kucaktanIn(); } }, { f: function () { y.kucaktanIn(); } }]);
        if (is === "otur" || is === "cay") { }
    }

    // ---- olaylar ----
    property string olay: ""
    property real olayT: 0
    property real olayBekle: 40
    property var sonOlay: []
    property real rafTitre: 0
    property real kapi: 0                  // 0 kapalı .. 1 açık
    property real ruzgar: 0
    property real karIceri: 0
    property real karYerde: 0
    property real perdeH: 1
    property string oneri: ""             // deneme: bu olayı hemen başlat
    function olaySec() {
        var l = [["bardak", 1.3], ["sincap", s.mev.ad === "kis" ? 1.2 : 1.6], ["ayi", s.mev.ad === "kis" ? 0.7 : 1.1], ["tren", 1.6], ["firtina", s.yagis !== "" ? 1.5 : 0.7]];
        var t = 0, i; for (i = 0; i < l.length; i++) { if (sonOlay.indexOf(l[i][0]) >= 0) l[i][1] = 0; t += l[i][1]; }
        var r = Math.random() * t; for (i = 0; i < l.length; i++) { r -= l[i][1]; if (r <= 0) return l[i][0]; } return "tren";
    }
    function olayBasla(n) {
        if (n === "gitar" || n === "corba" || n === "oku" || n === "odun" || n === "cay" || n === "bak" || n === "kadeh" || n === "uyukla" || n === "plak" || n === "tv") { birak(); isBasla(n); return; }
        if (n === "kucak") { isBasla("otur"); kediBekle = 1e6; kbasla("bekle", [{ bekle: function () { return y.oturuyor; } }, { f: function () { y.kediBekle = 5; y.kediKucak(); } }]); return; }
        olay = n; olayT = 0; sonOlay = [n].concat(sonOlay).slice(0, 2); evre = 0;
        if (n === "bardak") bardakBasla();
    }
    function olayBitir() { olay = ""; olayBekle = rs(45, 110) * siklik; }
    property int evre: 0

    // bir pati darbesi: uzanır, değer, iter (gövdesi de biraz öne gelir), patisini geri çeker
    function pati(son, sn) {
        var x0 = 0, bas = false;
        return [{ p: "pati", s: sn, a: function (t) {
            var q = t / sn; if (!bas) { bas = true; x0 = kedi.kx; }
            kedi.patiK = q < 0.70 ? 1 + 2 * Math.min(1, q / 0.35) : 3 - 2.4 * Math.min(1, (q - 0.70) / 0.22);
            var it = y.sm((q - 0.36) / 0.26);
            kedi.kx = x0 + 0.017 * it;
            if (q > 0.38 && q < 0.66 && fincan.durum === "masada") fincan.hx = Math.max(fincan.hx, kedi.kx + y.patiUc);
            if (son && q > 0.60 && fincan.durum === "masada") { fincan.dusur(); y.irkil(); }
        } }, { f: function () { if (son && fincan.durum === "masada") { fincan.dusur(); y.irkil(); } } }];
    }
    readonly property real patiUc: 0.243
    function bardakBasla() {
        if (fincan.durum !== "masada") { olayBitir(); return; }
        var S = y;
        if (kucakta) kucakta = false;
        kbasla("bardak", [{ git: [-0.62, 6.25] }, { yon: -1 }, { p: "otur", s: 1.4 }, { zip: [-1.176, 0.704, 6.44], s: 0.6 }, { yon: 1 }, { p: "otur", s: 1.8 }, { p: "bak", s: 1.6 }].concat(pati(false, 1.05), [{ p: "bak", s: 1.7 }], pati(false, 0.95), [{ p: "bak", s: 2.2 }], pati(true, 0.8), [
            { p: "otur", s: 1.6 }, { p: "bak", s: 4.5 }, { p: "otur", s: 1 }, { bekle: function () { return fincan.durum === "masada"; } }, { p: "bak", s: 2.2 }, { zip: [-1.62, 0, 5.80], s: 0.6 }, { p: "otur", s: 1 }, { f: function () { if (S.olay === "bardak") S.olayBitir(); } }], uyuAdim()));
    }
    // adam sese başını çevirir, sonra gidip fincanı kaldırır
    function irkil() {
        if (!oturuyor && is !== "" || mesgul()) return;
        birak();
        var l = [{ f: function () { adam.yuz = "B"; } }, { p: oturuyor ? "otur" : "dur", s: 2.4 }, { f: function () { adam.yuz = ""; } }];
        toplaBasla(l);
    }
    function toplaBasla(l) {
        var S = y;
        // bardağın soluna geçer, çömelir, alır; masaya geri koyar
        basla("topla", l.concat(kalk(), [{ git: function () { return [Math.max(-0.96, fincan.kx - 0.44), fincan.d + 0.10]; } }, { yon: 1 }, { ulas: function () { return [fincan.kx - 0.02, 0.03, fincan.d]; }, tut: "fincan", s: 1.1 }, { f: function () { fincan.durum = "elde"; adam.aletAci = 60; S.eline("fincan"); } }, { p: "tasi", s: 0.6 }], fincanKoy(), otur()));
    }
    // elindekini bırakır: otururken kolçağa, kucağındaki kâseyi de
    // o an işini bölemez: otururken-kalkarken, elinde bir şeyle yürürken, gitarla
    function mesgul() { return adam.poz === "oturus" || adam.gitar || !oturuyor && (adam.alet !== "" && adam.alet !== "kepce" || adam.poz === "ulas"); }
    function birak() {
        adam.yuz = ""; adam.uyku = false;
        if (adam.alet === "fincan") fincan.koy(adam, kolYakin, "kolda");
        else if (adam.alet === "kitap" || adam.alet === "kitapk") kitap.koy(adam, kolUzak);
        else if (adam.alet === "kumanda") kumanda.koy(adam, kumandaK);
        else if (adam.alet === "misir") misir.koy(adam, kolYakin);
        else if (adam.alet === "kepce") kepceElde = false;
        if (adam.kase) { adam.kase = false; adam.alet = "misir"; misir.koy(adam, kolYakin); }
        adam.alet = ""; if (adam.gitar) { adam.gitar = false; gitarDuvar = true; }
    }
    function sm(x) { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x); }

    readonly property var sincapEl: [-0.05, 1.27, 8.55]
    property var sincap; property var ayi
    // kapı: menteşe solda, kanat içeri açılır; el kanadın kenarına yakın bir yerde
    function kapiEl(k) { var a = k * 80 / 57.29578; return [1.14 + 0.63 * Math.cos(a) - 0.02 * Math.sin(a), 0.98, 8.58 - 0.63 * Math.sin(a)]; }
    function kapiDur(k) { var e = kapiEl(k), dm = e[2] - 0.10 - 0.06 * (1 - k); return [e[0] * dm / e[2] - 0.57, dm]; }
    function olayIlerle(dt) {
        olayT += dt; var S = y, T = olayT;
        if (olay === "tren") {
            oda.tren = T / 17; var g = Math.sin(Math.PI * Math.min(1, Math.max(0, (T - 2) / 11))); rafTitre = Math.max(0, g);
            if (T > 17) { oda.tren = -1; rafTitre = 0; olayBitir(); }
        } else if (olay === "sincap") {
            if (perdeH < 0.5) { olayBitir(); return; }
            if (evre === 0) { sincap.gor = 1; sincap.kare_ = "s_otur"; sincap.cik = sm(T / 0.7); if (T > 1.6) { evre = 1; olayT = 0; } }
            else if (evre === 1) {          // cama vurur
                var v = T % 1.9; sincap.kare_ = v < 0.75 && Math.floor(v / 0.125) % 2 === 0 ? "s_vur" : "s_otur"; sincap.vurdu = v < 0.75 ? 1 : 0;
                if (T > 3.2 && is !== "findik" && !mesgul()) {
                    birak(); basla("findik", kalk().concat([{ git: [0.36, 7.96] }, { yon: -1 }, { f: function () { adam.alet = "findik"; } }, { ulas: S.sincapEl, tut: "findik", s: 1.5 }, { f: function () { adam.alet = ""; sincap.kare_ = "s_findik"; S.evre = 2; S.olayT = 0; } }, { p: "bak", s: 5.0 }, { p: "dur", s: 0.5 }]));
                }
                if (T > 40) { evre = 3; olayT = 0; }
            } else if (evre === 2) { sincap.kare_ = "s_findik"; sincap.kemir = 1; if (T > 6.5) { evre = 3; olayT = 0; sincap.kemir = 0; } }
            else { sincap.cik = 1 - sm(T / 0.5); if (T > 0.6) { sincap.gor = 0; olayBitir(); } }
        } else if (olay === "ayi") {
            if (evre === 0) { ayi.gor = 1; ayi.yuk = sm(T / 5.5); oda.bugu = 0; if (T > 6.0) { evre = 1; olayT = 0; if (kis === "" || !kucakta) kbasla("ayi", [{ p: "bak", s: 1.5 }, { yon: -1 }, { p: "otur", s: 26 }]); } }
            else if (evre === 1) {
                ayi.yuk = 1; ayi.burun = sm(T / 0.8);
                var nf = 0.5 - 0.5 * Math.cos(T * 1.9); oda.bugu = Math.min(1, sm(T / 2.5) * (0.62 + 0.38 * nf)); oda.buguR = 0.17 + 0.16 * sm(T / 7) + 0.03 * nf;
                if (T > 2.6 && is !== "ayi" && !mesgul()) {
                    birak(); var os = oturuyor;
                    basla("ayi", [{ f: function () { adam.yuz = "B"; } }, { p: os ? "otur" : "don", s: 1.0 }, { f: function () { adam.yuz = ""; } }].concat(kalk(), [{ p: "don", s: 1.7 }, { git: pencere, h: 0.42 }, { yon: -1 }, { p: "perde", s: 0.8 },
                        { p: "perde", s: 1.7, a: function (t) { S.perdeH = 1 - S.sm(t / 1.6); } }, { f: function () { S.evre = 2; S.olayT = 0; adam.yuz = "B"; } }, { p: "don", s: 2.6 }, { f: function () { adam.yuz = ""; } }, { bekle: function () { return S.evre >= 4; } }, { p: "don", s: 1.5 }, { p: "perde", s: 0.6 },
                        { p: "perde", s: 1.6, a: function (t) { S.perdeH = S.sm(t / 1.5); } }, { f: function () { adam.yuz = "A"; } }, { p: "bak", s: 4 }, { f: function () { adam.yuz = ""; S.olayBitir(); } }, { p: "silk", s: 0.7 }], otur()));
                }
                if (T > 45) { evre = 3; olayT = 0; }
            } else if (evre === 2) { oda.perdeGolge = 1; oda.bugu *= Math.exp(-dt * 0.05); if (T > 4.0) { evre = 3; olayT = 0; } }
            else if (evre === 3) { oda.perdeGolge = 1 - sm(T / 2.2); ayi.yuk = 1 - sm(T / 2.4); ayi.burun = 0; if (T > 2.5) { ayi.gor = 0; evre = 4; olayT = 0; } }
            else { oda.bugu *= Math.exp(-dt * 0.12); if (T > 60) olayBitir(); }
        } else if (olay === "firtina") {
            if (evre === 0) { ruzgar = sm(T / 3.0) * (0.55 + 0.25 * Math.sin(T * 5) + 0.2 * Math.sin(T * 11)); if (T > 6.0) { evre = 1; olayT = 0; } }
            else if (evre === 1) {
                kapi = T < 0.35 ? sm(T / 0.35) * 0.98 : 0.93 + 0.07 * Math.cos((T - 0.35) * 9) * Math.exp(-(T - 0.35) * 1.2) + 0.03 * Math.sin(T * 6); ruzgar = 0.9 + 0.1 * Math.sin(T * 9); karIceri = sm(T / 0.5); karYerde = Math.min(1, karYerde + dt * 0.14); if (oda.ates > 0.45) oda.ates += (0.45 - oda.ates) * Math.min(1, dt * 1.2);
                if (T > 0.7 && is !== "kapi" && !mesgul()) {
                    birak(); adam.yuz = "";
                    basla("kapi", [{ p: oturuyor ? "otur" : "don", s: 0.5 }].concat(kalk(), [{ git: function () { return S.kapiDur(1); }, h: 1.5 }, { yon: 1 }, { f: function () { adam.hedef = S.kapiEl(S.kapi); } }, { p: "it", s: 0.7, a: function () { adam.hedef = S.kapiEl(S.kapi); } }, { f: function () { S.evre = 2; S.olayT = 0; adam.yuruyor = true; } },
                        { p: "it", s: 2.8, a: function (t, dt_) { var q = S.kapiDur(S.kapi), mx = q[0] - adam.kx, md = q[1] - adam.d; adam.kx = q[0]; adam.d = q[1]; adam.adim = (adam.adim + Math.sqrt(mx * mx + md * md) / 0.50) % 1; adam.hedef = S.kapiEl(S.kapi); adam.yuruyor = t < 2.45; } },
                        { p: "it", s: 0.7 }, { p: "silk", s: 1.5 }, { p: "dur", s: 0.6 }], odunAdim(), otur()));
                    if (!kucakta) kbasla("kac", [{ git: [-1.4, 5.95], h: 1.3 }, { p: "otur", s: 8 }].concat(uyuAdim()));
                }
                if (T > 30) { evre = 2; olayT = 0; }
            } else if (evre === 2) { var k = sm(T / 2.5); kapi = Math.max(0, 1 - k) * (1 - 0.10 * Math.max(0, Math.sin(T * 8)) * (1 - k)); karIceri = 1 - sm(T / 2.5); ruzgar = 1 - k; if (T > 2.7) { kapi = 0; karIceri = 0; evre = 3; olayT = 0; } }
            else { ruzgar *= Math.exp(-dt); if (T > 3) { ruzgar = 0; olayBitir(); } }
        }
    }
    property real tipi: 0; property real tipiT: 0      // dışarıdaki tipi
    function ilerle(dt) {
        if (!calis) return;
        adamIlerle(dt); kediIlerle(dt); kediDon(dt);
        tvParazit += ((olay === "firtina" && evre < 3 ? 1 : 0) - tvParazit) * Math.min(1, dt * 1.5);
        karYerde = Math.max(0, karYerde - (olay === "firtina" && evre < 2 ? 0 : dt * 0.022));
        var tipH = olay === "firtina" && evre < 3 ? 1 : 0; tipi += (tipH - tipi) * Math.min(1, dt * (tipH > tipi ? 0.55 : 0.07)); if (tipi < 0.004) tipi = 0; tipiT += dt * tipi * 0.55;
        if (!s.muzik) plakDonuyor = false;
        if (gece && lambaH > 0 && is !== "oku" && Math.random() < dt / 90) lambaH = 0;
        if (!gece) lambaH = 0;
        if (olay !== "") olayIlerle(dt);
        else if (oneri !== "") { var o = oneri; oneri = ""; olayBasla(o); }
        else { olayBekle -= dt; if (olayBekle <= 0 && (is === "" || oturuyor) && !mesgul()) olayBasla(olaySec()); }
        if (is === "" && ai >= ad.length) {
            if ((olay === "sincap" || olay === "ayi" || olay === "firtina") && evre < 2) basla("bekle", [{ p: oturuyor ? "otur" : "dur", s: 0.8 }]);     // olay sürerken yeni işe kalkmaz
            else isBasla(isSec());
        }
    }
}
