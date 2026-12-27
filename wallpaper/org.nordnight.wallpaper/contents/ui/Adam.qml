import QtQuick

// Kulübede yaşayan adam: koyu bir siluet, kırmızı bereli. Ayaklarının ortası (0,0) noktasıdır.
// Eklemleri basit: iki bacak, gövde, baş, iki kol (dirseksiz). Elinde alet tutabilir, kucağında odun
// taşıyabilir. Hareketler "poz" adıyla seçilir, "faz" o pozun başından beri geçen süredir (sn).
// Yeni bir hareket eklemek için: donguler'e süresini, pozHesapla'ya açılarını ekle
// (olay varsa olaylar'a da), sonra Etkinlikler.js'te kullan.
Item {
    id: a
    width: 0; height: 0

    property real boyPx: 50                  // boy (piksel)
    property int yon: 1                  // 1 sağa, -1 sola bakar
    property string poz: "dur"
    property real faz: 0
    property real nod: 0                 // müzik: vuruşta baş sallama (0..1, hızla söner)
    property real oturma: 0.23           // oturma pozlarında oturağın yüksekliği (boy biriminde)
    property string tasiTur: "odun"      // kucağında ne var: "odun" ya da "kutu"
    property bool sac: false             // v5: uzun saç (misafir arkadaş)
    property color sacRenk: "#4a3328"
    property string alet: ""             // "", "balta", "kurek", "supurge"
    property bool tasiyor: false         // kucağında odun
    property color renk: "#15181e"
    property color bere: "#7a3a40"
    property color tahta: "#6b5848"
    property color metal: "#7d8796"

    // hareket süreleri (sn) ve hareket içindeki olay anları (0..1)
    readonly property var donguler: ({ dur: 3.0, yuru: 0.9, balta: 1.9, egil: 1.6, bak: 4.0, gerin: 3.2,
                                       kurek: 2.4, supur: 1.3, nefes: 2.5,
                                       otur: 4.0, olta: 5.0, cay: 7.0, gitar: 1.0, isin: 4.5, surus: 2.0,
                                       teleskop: 6.0, comel: 3.0, saril: 3.0, cevir: 2.2, ye: 6.0, salla: 0.8,
                                       at: 1.1, serp: 1.5, don: 3.0,
                                       sark: 3.4, tirmikla: 1.6, kurekCek: 1.8 })
    readonly property var olaylar: ({ balta: [0.60, "yonga"], kurek: [0.68, "karAt"], supur: [0.50, "catiKar"],
                                      gitar: [0.45, "tel"], cay: [0.40, "buhar"], cevir: [0.50, "duman"] })
    // oturarak yapılan hareketler (bacaklar öne uzanır, kalça oturağa iner)
    readonly property var oturan: ({ otur: true, olta: true, cay: true, gitar: true, isin: true, surus: true, ye: true, kurekCek: true })
    function dongu(p) { return donguler[p] !== undefined ? donguler[p] : 2.0; }

    function ease(x) { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x); }
    function lerp(p, q, k) { return p + (q - p) * k; }

    // açılar derece; kollar ve bacaklar için "ileri" pozitif. lean: gövde öne eğilir (+).
    function pozHesapla(p, tt) {
        var r = { lean: 2, bas: 0, kolOn: 6, kolArka: -4, bOn: 0, bArka: 0, cok: 0 };
        var T = dongu(p), u = (tt / T) % 1, s, e;
        if (p === "yuru") {
            s = Math.sin(2 * Math.PI * tt / T);
            r.bOn = 24 * s; r.bArka = -24 * s; r.lean = 5;
            r.kolOn = 4 - 16 * s; r.kolArka = 16 * s;
            r.cok = 0.018 * Math.abs(Math.cos(2 * Math.PI * tt / T));
            if (a.tasiyor) { r.kolOn = 74; r.kolArka = 68; r.lean = -2; }
            else if (a.alet === "kurek" || a.alet === "supurge" || a.alet === "tirmik") { r.kolOn = 38 + 3 * s; }
        } else if (p === "balta") {
            var A, L;
            if (u < 0.12) { A = 62; L = 18; }
            else if (u < 0.55) { e = ease((u - 0.12) / 0.43); A = lerp(62, 200, e); L = lerp(18, -6, e); r.bas = -10 * e; }
            else if (u < 0.61) { e = (u - 0.55) / 0.06; A = lerp(200, 62, e * e); L = lerp(-6, 18, e); r.cok = 0.03 * e; }
            else { e = ease((u - 0.61) / 0.39); A = 62; L = 18; r.cok = 0.03 * (1 - e); }
            r.kolOn = A; r.kolArka = A - 8; r.lean = L; r.bOn = 12; r.bArka = -12;
        } else if (p === "egil") {
            e = Math.sin(Math.PI * Math.min(1, tt / T));
            r.lean = 62 * e; r.kolOn = r.lean + 22 * e; r.kolArka = r.lean + 16 * e;
            r.cok = 0.10 * e; r.bOn = 18 * e; r.bArka = -6 * e; r.bas = 10 * e;
        } else if (p === "bak") {
            s = Math.sin(2 * Math.PI * tt / T);
            r.bas = -36 - 4 * s; r.lean = -4; r.kolOn = 4; r.kolArka = -3; r.cok = 0.004 * s;
        } else if (p === "gerin") {
            e = Math.sin(Math.PI * Math.min(1, tt / T));
            r.kolOn = 5 + 172 * e; r.kolArka = -4 + 178 * e; r.lean = -10 * e; r.bas = -25 * e;
        } else if (p === "kurek") {
            var K, Lk;
            if (u < 0.35) { K = 72; Lk = 30; r.cok = 0.05; }
            else if (u < 0.60) { e = ease((u - 0.35) / 0.25); K = lerp(72, 88, e); Lk = lerp(30, 12, e); r.cok = 0.05 * (1 - e); }
            else if (u < 0.72) { e = ease((u - 0.60) / 0.12); K = lerp(88, 140, e); Lk = lerp(12, -2, e); }
            else { e = ease((u - 0.72) / 0.28); K = lerp(140, 72, e); Lk = lerp(-2, 30, e); r.cok = 0.05 * e; }
            r.kolOn = K; r.kolArka = K - 6; r.lean = Lk; r.bOn = 14; r.bArka = -10;
        } else if (p === "supur") {
            s = Math.sin(2 * Math.PI * u);
            r.kolOn = 162 + 16 * s; r.kolArka = 150 + 14 * s; r.lean = -5; r.bas = -24; r.bOn = 6; r.bArka = -6;
        } else if (p === "nefes") {
            s = Math.sin(2 * Math.PI * tt / T);
            r.lean = 8 + 2 * s; r.kolOn = 22; r.kolArka = 16; r.bas = 4 * s;
        } else if (a.oturan[p]) {
            // kalça oturağın yüksekliğine iner, bacaklar öne-aşağı uzanıp yere değer
            var h = Math.max(0.05, Math.min(0.40, a.oturma));
            r.cok = 0.47 - h;
            var L = 0.48 - r.cok * 0.6;
            var th = Math.acos(Math.max(-1, Math.min(1, h / L))) * 180 / Math.PI;
            r.bOn = th; r.bArka = th - 8; r.lean = -4;
            s = Math.sin(2 * Math.PI * tt / T);
            if (p === "otur") { r.kolOn = 30; r.kolArka = 24; r.bas = 2 * s; }
            else if (p === "olta") { r.kolOn = 62 + 2 * s; r.kolArka = 50; r.lean = 6; r.bas = 6; }
            else if (p === "cay") {   // arada fincanı ağzına götürür
                var yud = u > 0.30 && u < 0.55 ? Math.sin(Math.PI * (u - 0.30) / 0.25) : 0;
                r.kolOn = 40 + 95 * yud; r.kolArka = 22; r.bas = -8 * yud;
            }
            else if (p === "gitar") {   // tel vuruşu: ön kol aşağı yukarı
                var vur = u < 0.45 ? ease(u / 0.45) : 1 - ease((u - 0.45) / 0.55);
                r.kolOn = 20 + 30 * vur; r.kolArka = 70; r.lean = 4; r.bas = 6 + 4 * vur;
            }
            else if (p === "isin") { r.kolOn = 70 + 4 * s; r.kolArka = 64; r.lean = 10 + 3 * s; }
            else if (p === "surus") { r.kolOn = 78; r.kolArka = 72; r.lean = 12; }
            else if (p === "kurekCek") {   // v8: kayıkta kürek çeker: kollar öne uzanıp göğse çekilir
                var ck = 0.5 - 0.5 * Math.cos(2 * Math.PI * u);
                r.kolOn = 90 - 55 * ck; r.kolArka = 84 - 52 * ck; r.lean = 18 - 26 * ck; r.bas = 4 - 6 * ck;
            }
            else if (p === "ye") {   // tabaktan alıp ağzına götürür
                var lok = u > 0.35 && u < 0.55 ? Math.sin(Math.PI * (u - 0.35) / 0.20) : 0;
                r.kolOn = 45 + 85 * lok; r.kolArka = 50; r.bas = -6 * lok + 4; r.lean = 2;
            }
        } else if (p === "teleskop") {
            s = Math.sin(2 * Math.PI * tt / T);
            r.lean = 22; r.bas = -12 + 2 * s; r.kolOn = 80; r.kolArka = 60; r.bOn = 8; r.bArka = -8;
        } else if (p === "saril") {   // sarılma: kollar öne ve hafif yukarı
            s = Math.sin(2 * Math.PI * tt / T);
            r.kolOn = 85; r.kolArka = 78; r.lean = 8; r.bas = 6 + 2 * s;
        } else if (p === "cevir") {   // mangalda maşayla çevirir
            s = Math.sin(2 * Math.PI * u);
            r.kolOn = 60 + 18 * s; r.kolArka = 30; r.lean = 12; r.bas = 12;
        } else if (p === "salla") {   // el sallar
            s = Math.sin(2 * Math.PI * u);
            r.kolOn = 150 + 18 * s; r.kolArka = -4; r.bas = -4;
        } else if (p === "at") {      // v7: elindekini öne doğru atar (ayıya sosis)
            if (u < 0.45) { e = ease(u / 0.45); r.kolOn = lerp(10, -40, e); r.lean = lerp(2, -6, e); }
            else if (u < 0.62) { e = ease((u - 0.45) / 0.17); r.kolOn = lerp(-40, 120, e); r.lean = lerp(-6, 12, e); }
            else { e = ease((u - 0.62) / 0.38); r.kolOn = lerp(120, 20, e); r.lean = lerp(12, 2, e); }
            r.kolArka = -6; r.bOn = 10; r.bArka = -10;
        } else if (p === "serp") {    // v7: kuşlara yem serper: kol yarım daire çizer
            s = Math.sin(2 * Math.PI * u);
            r.kolOn = 55 + 35 * s; r.kolArka = 20; r.lean = 10 + 4 * s; r.bas = 8;
        } else if (p === "don") {     // v7: donup kalır (ayı!): kollar biraz açık, gövde geride
            s = Math.sin(2 * Math.PI * tt / 0.5);
            r.kolOn = 24 + 1.5 * s; r.kolArka = 18; r.lean = -7; r.bas = -4; r.cok = 0.006;
        } else if (p === "sark") {    // v8: iskelenin ucunda oturur, ayaklarını suda sallar
            s = Math.sin(2 * Math.PI * tt / T);
            r.cok = 0.47; r.bacak = 0.42;
            r.bOn = 14 + 16 * s; r.bArka = 6 - 16 * s;
            r.lean = -8; r.kolOn = -28; r.kolArka = -34; r.bas = -10 + 4 * Math.sin(2 * Math.PI * tt / 9.0);
        } else if (p === "tirmikla") {   // v8: tırmıkla yaprak toplar: öne uzanıp kendine çeker
            e = 0.5 - 0.5 * Math.cos(2 * Math.PI * u);
            r.kolOn = 62 - 22 * e; r.kolArka = 52 - 20 * e; r.lean = 22 - 10 * e; r.bOn = 14; r.bArka = -12; r.bas = 14;
        } else if (p === "comel") {   // çömelir, kediyle oynar
            s = Math.sin(2 * Math.PI * tt / T);
            r.lean = 30; r.cok = 0.16; r.bOn = 40; r.bArka = -20; r.kolOn = 55 + 25 * s; r.kolArka = 30; r.bas = 15;
        } else { // dur
            s = Math.sin(2 * Math.PI * tt / 3.0);
            r.kolOn = 6 + 2 * s; r.cok = 0.004 * s;
        }
        if (a.nod > 0.01 && (p === "dur" || p === "bak" || p === "nefes" || p === "yuru")) {
            r.bas += 9 * a.nod;              // başı vuruşta öne düşer
            r.cok += 0.010 * a.nod;          // dizleri hafifçe kırılır
            if (p === "bak") { r.kolOn += 14 * a.nod; r.kolArka -= 6 * a.nod; }
        }
        return r;
    }
    readonly property var q: pozHesapla(poz, faz)

    transform: Scale { xScale: a.yon }

    // ---- bacaklar ----
    readonly property real kalcaY: -a.boyPx * (0.47 - q.cok)
    Rectangle {   // arka bacak
        x: -width / 2; y: a.kalcaY
        width: a.boyPx * 0.12; height: a.boyPx * (a.q.bacak !== undefined ? a.q.bacak : 0.48 - a.q.cok * 0.6); radius: width * 0.3
        transformOrigin: Item.Top; rotation: -a.q.bArka
        color: Qt.darker(a.renk, 1.15)
    }
    Rectangle {   // ön bacak
        x: -width / 2; y: a.kalcaY
        width: a.boyPx * 0.12; height: a.boyPx * (a.q.bacak !== undefined ? a.q.bacak : 0.48 - a.q.cok * 0.6); radius: width * 0.3
        transformOrigin: Item.Top; rotation: -a.q.bOn
        color: a.renk
    }

    // ---- gövde (baş ve kollar gövdeyle birlikte eğilir) ----
    Item {
        id: govde
        x: 0; y: a.kalcaY
        rotation: a.q.lean
        transformOrigin: Item.TopLeft

        // arka kol (gövdenin arkasında)
        Item {
            x: 0; y: -a.boyPx * 0.31
            rotation: -a.q.kolArka
            Rectangle { x: -width / 2; y: 0; width: a.boyPx * 0.09; height: a.boyPx * 0.36; radius: width / 2; color: Qt.darker(a.renk, 1.2) }
        }
        // mont
        Rectangle {
            x: -a.boyPx * 0.13; y: -a.boyPx * 0.35
            width: a.boyPx * 0.26; height: a.boyPx * 0.38; radius: a.boyPx * 0.07
            color: a.renk
        }
        // kucaktaki kutu
        Rectangle {
            visible: a.tasiyor && a.tasiTur === "kutu"
            x: a.boyPx * 0.08; y: -a.boyPx * 0.34
            width: a.boyPx * 0.30; height: a.boyPx * 0.22; radius: a.boyPx * 0.02
            color: Qt.lighter(a.tahta, 1.25)
            Rectangle { x: 0; y: parent.height * 0.45; width: parent.width; height: Math.max(1, parent.height * 0.1); color: Qt.darker(a.tahta, 1.3) }
        }
        // gitar: kucakta, sapı sola yukarı
        Item {
            visible: a.alet === "gitar"
            Rectangle { x: a.boyPx * 0.02; y: -a.boyPx * 0.16; width: a.boyPx * 0.24; height: a.boyPx * 0.17; radius: height / 2; color: Qt.lighter(a.tahta, 1.3) }
            Rectangle { x: a.boyPx * 0.10; y: -a.boyPx * 0.11; width: a.boyPx * 0.06; height: width; radius: width / 2; color: Qt.darker(a.tahta, 2.0) }
            Rectangle { x: a.boyPx * 0.20; y: -a.boyPx * 0.30; width: a.boyPx * 0.035; height: a.boyPx * 0.24; color: a.tahta; rotation: 55; transformOrigin: Item.Bottom }
        }
        // kucaktaki odunlar
        Item {
            visible: a.tasiyor && a.tasiTur !== "kutu"
            Repeater {
                model: 3
                Rectangle {
                    required property int index
                    x: a.boyPx * (0.10 + (index % 2) * 0.03); y: -a.boyPx * (0.27 - index * 0.055)
                    width: a.boyPx * 0.26; height: a.boyPx * 0.065; radius: height / 2
                    rotation: index === 1 ? -6 : 4
                    color: index === 1 ? Qt.lighter(a.tahta, 1.15) : a.tahta
                }
            }
        }
        // baş
        Item {
            x: 0; y: -a.boyPx * 0.36
            rotation: a.q.bas
            Rectangle {   // uzun saç (başın arkasından omuzlara iner)
                visible: a.sac
                x: -a.boyPx * 0.12; y: -a.boyPx * 0.16; width: a.boyPx * 0.17; height: a.boyPx * 0.26; radius: a.boyPx * 0.06
                color: a.sacRenk
            }
            Rectangle { x: -width / 2; y: -height * 0.95; width: a.boyPx * 0.20; height: width; radius: width / 2; color: a.renk }
            Rectangle { x: a.boyPx * 0.075; y: -a.boyPx * 0.12; width: a.boyPx * 0.05; height: a.boyPx * 0.04; radius: height / 2; color: a.renk }   // burun
            // bere
            Rectangle { x: -a.boyPx * 0.105; y: -a.boyPx * 0.215; width: a.boyPx * 0.21; height: a.boyPx * 0.10; radius: a.boyPx * 0.05; color: a.bere }
            Rectangle { x: -a.boyPx * 0.035; y: -a.boyPx * 0.265; width: a.boyPx * 0.07; height: width; radius: width / 2; color: Qt.lighter(a.bere, 1.25) }
        }
        // ön kol ve elindeki alet
        Item {
            x: 0; y: -a.boyPx * 0.31
            rotation: -a.q.kolOn
            // balta: sap kolun devamında, ağzı vuruş yönüne (yerel -x) bakar
            Item {
                visible: a.alet === "balta"
                Rectangle { x: -a.boyPx * 0.018; y: a.boyPx * 0.30; width: a.boyPx * 0.036; height: a.boyPx * 0.44; radius: width / 2; color: a.tahta }
                Rectangle { x: -a.boyPx * 0.15; y: a.boyPx * 0.68; width: a.boyPx * 0.17; height: a.boyPx * 0.075; radius: a.boyPx * 0.015; color: a.metal }
            }
            Item {
                visible: a.alet === "kurek"
                Rectangle { x: -a.boyPx * 0.017; y: a.boyPx * 0.30; width: a.boyPx * 0.034; height: a.boyPx * 0.46; color: a.tahta }
                Rectangle { x: -a.boyPx * 0.075; y: a.boyPx * 0.74; width: a.boyPx * 0.15; height: a.boyPx * 0.14; radius: a.boyPx * 0.02; color: a.metal }
            }
            Item {   // v8: tırmık: uzun sap, ucunda dişli tarak
                visible: a.alet === "tirmik"
                Rectangle { x: -a.boyPx * 0.016; y: a.boyPx * 0.30; width: a.boyPx * 0.032; height: a.boyPx * 0.62; color: a.tahta }
                Rectangle { x: -a.boyPx * 0.11; y: a.boyPx * 0.90; width: a.boyPx * 0.22; height: a.boyPx * 0.035; color: a.metal }
                Repeater {
                    model: 5
                    Rectangle { required property int index; x: -a.boyPx * 0.10 + index * a.boyPx * 0.048; y: a.boyPx * 0.93; width: a.boyPx * 0.016; height: a.boyPx * 0.06; color: a.metal }
                }
            }
            Item {
                visible: a.alet === "supurge"
                Rectangle { x: -a.boyPx * 0.016; y: a.boyPx * 0.30; width: a.boyPx * 0.032; height: a.boyPx * 0.52; color: a.tahta }
                Rectangle { x: -a.boyPx * 0.07; y: a.boyPx * 0.80; width: a.boyPx * 0.14; height: a.boyPx * 0.12; radius: a.boyPx * 0.02; color: Qt.lighter(a.tahta, 1.35) }
            }
            Item {   // tabak
                visible: a.alet === "tabak"
                Rectangle { x: -a.boyPx * 0.07; y: a.boyPx * 0.33; width: a.boyPx * 0.14; height: a.boyPx * 0.035; radius: height / 2; color: "#d8dee9" }
            }
            Item {   // mangal maşası
                visible: a.alet === "masa"
                Rectangle { x: -a.boyPx * 0.012; y: a.boyPx * 0.30; width: a.boyPx * 0.024; height: a.boyPx * 0.30; color: a.metal; rotation: -25; transformOrigin: Item.Top }
            }
            Item {   // fincan
                visible: a.alet === "fincan"
                Rectangle { x: -a.boyPx * 0.04; y: a.boyPx * 0.31; width: a.boyPx * 0.08; height: a.boyPx * 0.08; radius: a.boyPx * 0.015; color: a.bere }
            }
            Item {   // olta: kolun ucundan ileri uzanan ince kamış
                visible: a.alet === "olta"
                Rectangle { x: -a.boyPx * 0.012; y: a.boyPx * 0.30; width: a.boyPx * 0.024; height: a.boyPx * 1.10; color: a.tahta; rotation: -40; transformOrigin: Item.Top }
            }
            Rectangle { x: -width / 2; y: 0; width: a.boyPx * 0.09; height: a.boyPx * 0.36; radius: width / 2; color: a.renk }
        }
    }
}
