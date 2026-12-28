import QtQuick

// Kulübede yaşayan adam: uzaktan koyu bir siluet, kırmızı bereli. Ayaklarının ortası (0,0) noktasıdır.
// v8.3: kaban, atkı, eldiven, çizme, sakal (misafirinde uzun saç); kolların dirseği, bacakların dizi
// var. pozHesapla hâlâ kol ve bacak için tek açı verir; dirsek ve diz, el ve ayak o açının gösterdiği
// yere varsın diye hesaplanır (eklem). Elinde alet tutabilir, kucağında odun taşıyabilir. Hareketler "poz" adıyla seçilir, "faz" o pozun başından beri geçen süredir (sn).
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
    // v8.3: giysi ve yüz renkleri (geceye göre koyulaşır)
    property real gece: 1
    property real parlak: 1
    readonly property real gk: (1 - 0.56 * gece) * Math.min(1.15, parlak)
    function ton(r, g, b) { return Qt.rgba(Math.min(1, r * gk), Math.min(1, g * gk), Math.min(1, b * (gk + 0.03 * gece)), 1); }
    readonly property color ten: ton(0.76, 0.585, 0.485)
    readonly property color atki: sac ? ton(0.66, 0.51, 0.64) : ton(0.72, 0.60, 0.38)
    readonly property color eldiven: sac ? ton(0.62, 0.50, 0.60) : ton(0.40, 0.31, 0.25)
    readonly property color cizme: sac ? ton(0.44, 0.33, 0.27) : ton(0.30, 0.235, 0.20)
    readonly property color kurk: ton(0.70, 0.66, 0.60)
    readonly property color kac: sac ? sacRenk : ton(0.33, 0.235, 0.175)
    readonly property color pant: Qt.darker(renk, 1.28)
    readonly property color isikli: Qt.lighter(renk, 1.34)
    readonly property color golgeli: Qt.darker(renk, 1.32)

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
            r.cok = 0.034 * Math.abs(s);                 // v8.3: adım açılınca kalça alçalır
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

    // ---- eklemler (boy = 100 birim) ----
    readonly property real u: boyPx / 100
    readonly property real kalcaY: -a.boyPx * (0.47 - q.cok)
    // kökten (0,0) hedefe iki eşit kemik; dt: aşağıya göre hedefin açısı (derece), D uzaklık, L kemik boyu,
    // yön 1 ise eklem öne (diz), -1 ise arkaya kırılır (dirsek). Döner: [üst kemiğin, alt kemiğin açısı]
    function eklem(dt, D, L, yon) {
        var al = Math.acos(Math.max(-1, Math.min(1, D / (2 * L)))) * 180 / Math.PI;
        return [dt + yon * al, dt - yon * al];
    }
    // ayak hedefi: [açı, uzaklık, ayağın yere göre açısı]
    function ayak(on) {
        var h = 47 - 100 * q.cok, th = on ? q.bOn : q.bArka;
        if (poz === "yuru") {         // ayak yerde kayar, öne gelirken kalkar
            var f = 2 * Math.PI * faz / dongu("yuru") + (on ? 0 : Math.PI);
            var fx = 19 * Math.sin(f), kalk = Math.max(0, Math.cos(f)), fy = h - 6.5 * kalk;
            return [Math.atan2(fx, fy) * 180 / Math.PI, Math.min(47.3, Math.sqrt(fx * fx + fy * fy)), -26 * kalk * Math.max(0, 1 - (Math.sin(f) + 1) * 0.6) + 10 * Math.max(0, Math.sin(f)) * kalk];
        }
        if (q.bacak !== undefined) return [th, 100 * q.bacak, -th * 0.6 - 14];           // iskelede sallanan ayaklar
        if (oturan[poz]) return [th, Math.min(47, 46.8 - 60 * q.cok), 0];
        return [th, Math.max(20, Math.min(47.3, h / Math.max(0.5, Math.cos(th * Math.PI / 180)))), 0];
    }
    readonly property var ayOn: ayak(true)
    readonly property var ayArka: ayak(false)
    readonly property var bkOn: eklem(ayOn[0], ayOn[1], 23.7, 1)
    readonly property var bkArka: eklem(ayArka[0], ayArka[1], 23.7, 1)
    // elin omuzdan uzaklığı: aletlerin sapı 31'de; içerken ve yerken el ağza gelsin diye kısalır
    readonly property real elD: {
        if (poz === "cay") return 31 - 13 * Math.max(0, Math.min(1, (q.kolOn - 40) / 95));
        if (poz === "ye") return 31 - 13 * Math.max(0, Math.min(1, (q.kolOn - 45) / 85));
        if (poz === "isin" || poz === "gitar") return 26;
        if (tasiyor) return 29;
        if (poz === "teleskop" || poz === "saril") return 25;
        return 31;
    }
    readonly property var klOn: eklem(q.kolOn, elD, 16.5, -1)
    readonly property var klArka: eklem(q.kolArka, Math.min(elD, poz === "gitar" ? 24 : 31), 16.5, -1)

    component BacakE: Item {     // uyluk, baldır, çizme
        id: bc
        property var k: [0, 0]
        property real ayakAci: 0
        property color kr: a.pant
        rotation: -k[0]
        Sekil { u: a.u; renk: bc.kr; d: "M-6.8 -2C-7.2 8 -5.8 18 -4.9 24.4C-2 26.8 2.6 26.8 4.9 24.2C5.9 17 6.8 8 6.4 -2Z" }
        Item {
            y: 23.7 * a.u
            rotation: bc.k[0] - bc.k[1]
            Sekil { u: a.u; renk: bc.kr; d: "M-4.9 -1.2C-5.5 6 -4.8 12 -4.4 17.5L4.5 17.5C4.9 11 5.1 5 4.8 -1.2C2 -3.6 -2 -3.6 -4.9 -1.2Z" }
            Item {
                y: 18.9 * a.u
                rotation: bc.k[1] - bc.ayakAci
                Sekil { u: a.u; renk: a.cizme; d: "M-5 -7.4C-1.6 -8.4 1.8 -8.4 5 -7.4C5 -3.6 5 -1.4 6 -.2C8.8 .4 11.8 1.2 12 3.6L11.8 5L-5.3 5C-6 1 -5.8 -3.6 -5 -7.4Z" }
                Sekil { u: a.u; renk: a.kurk; d: "M-5.8 -8.6C-2 -9.8 2 -9.8 5.8 -8.6C6.3 -7.6 6.2 -6.6 5.7 -6C2 -7 -2 -7 -5.6 -5.8C-6.3 -6.6 -6.4 -7.6 -5.8 -8.6Z" }
                Sekil { u: a.u; renk: Qt.darker(a.cizme, 1.7); d: "M-5.4 3.7L12 3.7L11.8 5.2L-5.3 5.2Z" }
            }
        }
    }
    component KolE: Item {      // omuzdan ele: kolun üstü, altı, bilek ve eldiven
        id: kl
        property var k: [0, 0]
        property color kr: a.renk
        y: -31 * a.u
        rotation: -k[0]
        Sekil { u: a.u; renk: kl.kr; d: "M-5.2 -2.4C-6 3 -5.2 12 -4.4 17C-2 19.4 2.4 19.4 4.6 17C5.2 12 5.8 3 4.8 -2.2C2 -5.2 -2.6 -5.2 -5.2 -2.4Z" }
        Item {
            y: 16.5 * a.u
            rotation: kl.k[0] - kl.k[1]
            Sekil { u: a.u; renk: a.eldiven; d: "M-3.1 11C-4.2 14.6 -3.8 19.2 -.5 19.6C2.6 19.9 3.9 17.6 3.6 14.8C4.6 14.6 5.4 13.4 4.8 12.2C4.4 11.4 3.6 11 3.4 11Z" }
            Sekil { u: a.u; renk: kl.kr; d: "M-4.6 -1.4C-4.8 5 -4 9.6 -3.7 12.4L3.8 12.4C4.4 8.4 4.8 4 4.5 -1.4C2 -3.8 -2 -3.8 -4.6 -1.4Z" }
            Sekil { u: a.u; renk: Qt.lighter(kl.kr, 1.42); d: "M-4 10.6L4.2 10.6L4 12.8L-3.9 12.8Z" }
        }
    }

    // ---- bacaklar ----
    BacakE { y: a.kalcaY; k: a.bkArka; ayakAci: a.ayArka[2]; kr: Qt.darker(a.pant, 1.18) }
    BacakE { y: a.kalcaY; k: a.bkOn; ayakAci: a.ayOn[2] }

    // ---- gövde (baş ve kollar gövdeyle birlikte eğilir) ----
    Item {
        id: govde
        x: 0; y: a.kalcaY
        rotation: a.q.lean
        transformOrigin: Item.TopLeft

        KolE { k: a.klArka; kr: a.golgeli }      // arka kol (gövdenin arkasında)

        // kaban
        Sekil { u: a.u; renk: a.renk; d: a.sac ? "M-7 -35.5C-9.6 -33.5 -10.4 -27 -9.8 -20C-9.4 -14 -11.8 -4 -13.2 6.6C-5 9.2 6 9 12.4 6.2C11.6 -3 9.4 -11 9.8 -18C10.2 -26 9.4 -33 6.2 -35.8C2 -37.4 -3 -37.4 -7 -35.5Z"
                                               : "M-7.8 -35.6C-11.4 -33.4 -12.8 -26 -12.7 -16C-12.7 -8 -13 -1 -12.4 5.4C-4 7.4 5 7.4 12 5.2C13 -2 13.4 -10 12.7 -19C12.2 -27 10.6 -33 7 -35.8C2 -37.6 -3.4 -37.6 -7.8 -35.6Z" }
        Sekil { u: a.u; renk: a.golgeli; d: a.sac ? "M-7 -35.5C-9.6 -33.5 -10.4 -27 -9.8 -20C-9.4 -14 -11.8 -4 -13.2 6.6C-11 7.4 -8.6 7.9 -6.2 8.2C-7.6 -2 -6 -12 -6.6 -20C-7 -27 -6 -32 -3 -36.4C-4.6 -36.4 -6 -36 -7 -35.5Z"
                                                  : "M-7.8 -35.6C-11.4 -33.4 -12.8 -26 -12.7 -16C-12.7 -8 -13 -1 -12.4 5.4C-10.4 5.9 -8.6 6.3 -6.4 6.6C-7.6 -2 -7.6 -12 -7.4 -19C-7.2 -27 -5.6 -32 -3 -36.8C-4.8 -36.8 -6.4 -36.3 -7.8 -35.6Z" }
        Sekil { u: a.u; renk: a.isikli; cizgi: 1.1; d: a.sac ? "M7.2 -33C6 -24 6 -10 8.4 6.6M-9.4 -17.4C-3 -15.6 4 -15.8 9.6 -17.2" : "M8 -33C8.6 -22 8.4 -8 7.8 5.8M-.6 -8.6L5.4 -9.4L5.6 -3.4L-.2 -2.8Z" }       // fermuar, cep; misafirinde kuşak

        // kucaktaki kutu
        Rectangle {
            visible: a.tasiyor && a.tasiTur === "kutu"
            x: a.boyPx * 0.08; y: -a.boyPx * 0.34
            width: a.boyPx * 0.30; height: a.boyPx * 0.22; radius: a.boyPx * 0.02
            color: Qt.lighter(a.tahta, 1.25)
            Rectangle { x: 0; y: parent.height * 0.45; width: parent.width; height: Math.max(1, parent.height * 0.1); color: Qt.darker(a.tahta, 1.3) }
        }
        // gitar: kucakta, sapı öne yukarı (v8.3: beli ince gövde, perdeli sap)
        Item {
            visible: a.alet === "gitar"
            x: 8 * a.u; y: -8 * a.u; rotation: -28
            Sekil { u: a.u; renk: Qt.darker(a.tahta, 1.6); d: "M12 -2L34 -2L34 1.4L12 1.4Z M33 -3L40 -3.4L40 2.6L33 2.2Z" }
            Sekil { u: a.u; renk: Qt.lighter(a.tahta, 1.35); d: "M-12 -.4C-12.4 -7.6 -7 -9.8 -2.6 -8C.4 -6.8 2 -6.4 5 -7C10 -8 14.6 -5 14.6 -.4C14.6 4.4 10 7.2 5 6.2C2 5.6 .4 6 -2.6 7.2C-7 9 -11.8 6.6 -12 -.4Z" }
            Sekil { u: a.u; renk: Qt.darker(a.tahta, 2.4); d: "M8.6 -.4A2.9 2.9 0 1 1 2.8 -.4A2.9 2.9 0 1 1 8.6 -.4Z M-7 -2.6L-5.8 -2.6L-5.8 1.8L-7 1.8Z" }
            Sekil { u: a.u; renk: Qt.lighter(a.metal, 1.3); cizgi: 0.5; d: "M-6.4 -.9L38 -1M-6.4 .4L38 .4" }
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
                    Rectangle { x: parent.width - width; width: parent.height; height: parent.height; radius: height / 2; color: Qt.lighter(a.tahta, 1.5) }
                }
            }
        }
        // atkının sarkan ucu: yürürken geriye savrulur
        Item {
            x: (a.sac ? -4 : 4.5) * a.u; y: -34 * a.u
            rotation: -a.q.lean * 0.8 + (a.poz === "yuru" ? 14 + 9 * Math.sin(4 * Math.PI * a.faz / 0.9) : (a.poz === "surus" ? 62 + 6 * Math.sin(a.faz * 9) : 2 * Math.sin(a.faz * 1.3)))
            Sekil { u: a.u; renk: Qt.darker(a.atki, 1.18); d: "M-2.6 -1L2.8 -1C3 5 3.4 10 3.2 15.4L-2.8 15.8C-2.4 10 -2.8 5 -2.6 -1Z" }
            Sekil { u: a.u; renk: Qt.darker(a.atki, 1.18); cizgi: 0.8; d: "M-2.2 15.4L-2.6 18M-.4 15.4L-.4 18.2M1.4 15.4L1.6 18M2.9 15.2L3.4 17.6" }
        }
        // baş
        Item {
            x: 0; y: -a.boyPx * 0.36
            rotation: a.q.bas
            Sekil { visible: a.sac; u: a.u; renk: a.kac; d: "M0 -15.4C-8 -16.6 -10.6 -10 -10.6 -3C-10.7 3.4 -13 8.6 -11 13.6C-7.4 16 -3 13.8 -2.4 8C-1.8 2 -2.4 -4 0 -9Z" }      // uzun saç
            Sekil { visible: !a.sac; u: a.u; renk: a.kac; d: "M-6.4 -11.6C-9 -8.4 -8.8 -3 -6 -1.4C-4.4 -4 -4 -8 -3.4 -11.6Z" }                                          // ense
            Sekil { u: a.u; renk: a.ten; d: "M-6.4 -8C-7 -14 -4 -17.5 1 -17.5C6 -17.5 8.4 -14 8.6 -10.8C10.4 -9.6 11 -8.4 10.5 -7.5C10 -6.8 9 -6.8 8.6 -6.4C8.4 -2.8 6.4 .4 2 .5C-3 .6 -6 -2.6 -6.4 -8Z" }
            Sekil { visible: !a.sac; u: a.u; renk: a.kac; d: "M8.9 -5.6C9.4 -1.4 6.8 2.6 2 2.7C-3 2.8 -6 -.6 -6.4 -6.4C-5.6 -9.6 -4.2 -11 -2.8 -11C-1.8 -7.6 .8 -5.6 4 -5.4C5.6 -7 7.6 -6.8 8.9 -5.6Z" }     // sakal, bıyık
            Sekil { visible: a.sac; u: a.u; renk: a.kac; d: "M8.6 -13C5 -11.6 1.4 -11 -1.4 -8.6C-3.4 -6.4 -3 -2.4 -4.2 1.6C-7 -1 -8 -8.4 -6 -13Z" }                              // yandan düşen perçem
            Sekil { u: a.u; renk: "#17130f"; d: "M6.7 -9.6A.95 1.2 0 1 1 4.8 -9.6A.95 1.2 0 1 1 6.7 -9.6Z" }                                                              // göz
            Sekil { visible: a.sac; u: a.u; renk: Qt.rgba(0.80 * a.gk, 0.36 * a.gk, 0.36 * a.gk, 0.75); d: "M5.2 -5.6A1.7 1.2 0 1 1 1.8 -5.6A1.7 1.2 0 1 1 5.2 -5.6Z" }   // yanak
            Sekil { visible: a.sac; u: a.u; renk: Qt.darker(a.ten, 1.9); cizgi: 0.6; d: "M5.6 -3.9Q7 -3 8.2 -4" }
            // bere: örgü çizgileri, kıvrık kenar, ponpon
            Sekil { u: a.u; renk: a.bere; d: "M-9 -11.5C-10.2 -19.6 -4.8 -24.4 .8 -24.2C6.6 -24 10.2 -19 9.6 -12.6C4 -14.6 -3.5 -14 -9 -11.5Z" }
            Sekil { u: a.u; renk: Qt.darker(a.bere, 1.28); cizgi: 0.55; d: "M-5.6 -13.6C-6.2 -17.4 -4.6 -21 -2.2 -23M-1.6 -14.6C-1.8 -18 -1 -21.4 .2 -23.8M2.6 -14.9C3 -18 2.8 -21.2 1.8 -23.8M6.4 -14.2C7 -17.4 6 -20.6 4 -23" }
            Sekil { u: a.u; renk: Qt.lighter(a.bere, 1.22); d: "M-9.9 -11.4C-4 -14.9 4.2 -15.6 10.1 -13.5C11 -12 10.8 -10.2 10.1 -9.3C4 -11.4 -3.6 -10.8 -9.2 -7.6C-10.4 -8.4 -10.6 -10.2 -9.9 -11.4Z" }
            Sekil { u: a.u; renk: Qt.lighter(a.bere, 1.38); d: "M3.4 -26.2A3.5 3.4 0 1 1 -3.6 -26.2A3.5 3.4 0 1 1 3.4 -26.2Z" }
        }
        // boynu saran atkı (çenenin altında, başın önünde)
        Sekil { u: a.u; renk: a.atki; d: "M-7.6 -38.6C-3 -35.8 4 -35.8 8 -38.8C9.6 -36.8 9.4 -33.4 7.6 -32.2C2 -29.8 -4.4 -30.2 -8.4 -32.8C-9.4 -35 -9 -37.4 -7.6 -38.6Z" }
        Sekil { u: a.u; renk: Qt.darker(a.atki, 1.25); cizgi: 0.7; d: "M-8.2 -35.6C-3 -32.8 4 -32.8 8.8 -35.8" }
        // ön kol ve elindeki alet
        Item {
            readonly property real kay: (31 - a.elD) * a.u      // el omza yaklaşınca aleti de getir
            x: -kay * Math.sin(a.q.kolOn * Math.PI / 180); y: -a.boyPx * 0.31 - kay * Math.cos(a.q.kolOn * Math.PI / 180)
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
        }
        KolE { k: a.klOn; kr: Qt.lighter(a.renk, 1.10) }
    }
}
