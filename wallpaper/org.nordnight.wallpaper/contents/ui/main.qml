import QtQuick
import QtQuick.Window
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support
import "Lyrics.js" as L
import "Mevsim.js" as M

// Nord Gece v7: canlı duvar kağıdı. v7'de: kuşlar (şakrak kuşları, dock kuşları, karga, yem serpince gelen
// serçeler, yaban kazları, kartal), yarı uyanık ayı, kar tavşanı, su samuru, kurtlar, vaşak, kayıp
// penguen; karda kalan izler; gerçek saate göre doğudan doğup batıya giden ay; Samanyolu; trenle gelen
// güncelleme paketleri; bir süredir dokunulmayınca uyuyan kedi ve sincap, bir saatte ninni modu.
// Kulübenin kapısı ve pencereleri artık önünden geçen hayvanların arkasında. Ağır katmanlar (gökyüzü,
// göl) önbellekte: hayvanlar 20 karede kıpırdarken onlar yavaş saatle güncellenir.
// v6'da: dock'ta zıplayan sincap (SincapOlayi.qml), ekranın dışından
// gelip giden tilki ve ren geyiği, ekrandan çıkıp oradan dönen kar motoru, ateşin göldeki parıltısı.
// (v5'ten:)
// v3'te: kulübedeki gece bekçisi müzik çalarken şarkı söyler, sözler pencereden (dışarıdaysa adamdan)
// ışık şeridi olarak çıkıp gölün üstünde okunur hâle gelir (Sozler.qml). Ön planda sistem tabelası ve
// VPN feneri (Tabela.qml). Adam hiç uyumaz. Yağış her zaman kar. Duraklama yalnızca öndeki pencere
// ekranı kaplıyorsa; uyanış yavaş. Karlı dağlar, çam ormanı, durgun göl, kıyıda içinde biri yaşayan
// bir kulübe, üstte kumaş gibi katlanan kuzey ışıkları ve gerçek evresiyle ay.
// - Saat: gece/gündüz/alacakaranlık, gün doğumu/batımı Open-Meteo'dan (anahtarsız).
// - Hava: bulut örtüsü, yağmur, kar (Open-Meteo, 20 dakikada bir).
// - Müzik (hud-audio, 127.0.0.1:8899/audio): vuruşlara tepki verir. Her vuruşta kuzey ışıklarında
//   bir parlama dalgası yayılır, göl kıpırdar, şömine ışığı titrer. Müziğin genel enerjisi ışıkları
//   biraz daha parlak ve hızlı yapar. Yıldızlar sabit. Servis yoksa sessizce müziksiz çalışır.
// - Kulübe (Hayat.qml): lamba oda oda gezer, perdede gölge geçer, gece yarısından sonra söner;
//   bacadan duman çıkar; birkaç dakikada bir adam çıkıp bir iş yapar (Etkinlikler.js).
// - Performans: gökyüzü yarım çözünürlükte, kara katmanı önbellekte; müzik yokken saniyede 8 kare
//   (ya da tamamen durgun), adam dışarıdayken 12, müzikte en çok 20 kare. Masaüstünü büyütülmüş ya da
//   tam ekran bir pencere örtünce tamamen durur.
WallpaperItem {
    id: root

    readonly property var cfg: root.configuration
    readonly property real hiz: cfg && cfg.hiz !== undefined ? Number(cfg.hiz) : 1.0
    readonly property real parlak: cfg && cfg.parlaklik !== undefined ? Number(cfg.parlaklik) : 1.0
    readonly property bool muzikAcik: cfg ? cfg.muzik !== false : true
    readonly property bool havaAcik: cfg ? cfg.hava !== false : true
    readonly property bool ayAcik: cfg ? cfg.ayGoster !== false : true
    readonly property bool hayatAcik: cfg ? cfg.kulubeHayati !== false : true
    readonly property int cikisSikligi: cfg && cfg.cikisSikligi !== undefined ? Number(cfg.cikisSikligi) : 1
    readonly property int sessizHareket: cfg && cfg.sessizHareket !== undefined ? Number(cfg.sessizHareket) : 1
    readonly property string audioUrl: (cfg && cfg.audioUrl) ? cfg.audioUrl : "http://127.0.0.1:8899/audio"
    readonly property bool sozAcik: cfg ? cfg.sozler !== false : true
    readonly property bool tabelaAcik: cfg ? cfg.tabela !== false : true
    readonly property int sozKaydirma: cfg && cfg.sozKaydirma !== undefined ? Number(cfg.sozKaydirma) : 0
    readonly property string oynatici: (cfg && cfg.oynatici) ? cfg.oynatici : "spotify"
    readonly property string sozSunucu: (cfg && cfg.sozSunucu) ? cfg.sozSunucu : "https://lrclib.net"
    // deneme ayarları: saati sabitle, bir işi hemen başlat
    readonly property int denemeSaat: cfg && cfg.denemeSaat !== undefined ? Number(cfg.denemeSaat) : 0
    readonly property bool onbellek: cfg ? cfg.onbellek !== false : true          // v7
    readonly property bool ayBalonAcik: cfg ? cfg.ayBalon !== false : true        // v7.1
    readonly property var denemeSaatleri: [-1, 12, 17.7, 23, 3]

    // ---------- v8: mevsimler ----------
    // Ayarlarda Otomatik (tarihe göre, kuzey iklimi: kış aralıktan marta, yaz hazirandan ağustosa; geçişler
    // haftalar sürer) ya da elle Kış, İlkbahar, Yaz, Sonbahar. Mevsim.js'e bak.
    // ---------- v8: dil ----------
    // 0 sistemin dili (Türkçeyse Türkçe, değilse İngilizce), 1 Türkçe, 2 English
    readonly property int dilSecim: cfg && cfg.dil !== undefined ? Number(cfg.dil) : 0
    readonly property bool ing: dilSecim === 2 || (dilSecim === 0 && String(Qt.locale().name).indexOf("tr") !== 0)

    readonly property int mevsimSecim: cfg && cfg.mevsim !== undefined ? Number(cfg.mevsim) : 0
    property int testMevsim: -1            // yalnızca önizleme
    property real testGun: -1              // yalnızca önizleme: yılın günü (geçişleri görmek için)
    property var mev: M.hesapla(Date.now(), 0)
    property real auroraMev: 1
    function mevHesapla() {
        var sec = testMevsim >= 0 ? testMevsim : (gosteriMevsim >= 0 ? gosteriMevsim : mevsimSecim);
        var m = testGun > 0 ? M.gundenHesapla(testGun) : M.hesapla(Date.now(), sec);
        // küçük adımlar: kara katmanı gereksiz yere yeniden çizilmesin
        var anahtar = ["kar", "agacKar", "yesil", "yaprak", "sari", "camur", "parca", "buz", "yazK", "aurora"];
        for (var i = 0; i < anahtar.length; i++) m[anahtar[i]] = Math.round(m[anahtar[i]] * 100) / 100;
        mev = m;
        var gece = M.auroraGecesi(Date.now());
        auroraMev = m.aurora + (0.62 - m.aurora) * (gece ? m.yazK : 0);
    }
    onMevsimSecimChanged: mevHesapla()
    onTestMevsimChanged: mevHesapla()
    onTestGunChanged: mevHesapla()
    Timer { interval: 600000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.mevHesapla() }
    readonly property string mevAd: mev.ad
    readonly property vector4d mevA: Qt.vector4d(mev.kar, mev.agacKar, mev.yesil, mev.yaprak)
    readonly property vector4d mevB: Qt.vector4d(mev.sari, mev.camur, mev.parca, mev.buz)
    // karsız yerin rengi (kara katmanındaki zeminRengi'nin dokusuz hâli; hayvanlar, adam, izler için)
    function zeminRengi(g) {
        function mx(a, b, k) { return [a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k]; }
        var c = mx(mx([0.50, 0.47, 0.38], [0.17, 0.16, 0.14], g), mx([0.37, 0.50, 0.35], [0.11, 0.155, 0.13], g), mev.yesil);
        c = mx(c, mx([0.60, 0.50, 0.31], [0.20, 0.17, 0.12], g), mev.sari * (1 - 0.4 * mev.yesil));
        c = mx(c, mx([0.37, 0.31, 0.26], [0.13, 0.11, 0.10], g), mev.camur * 0.35);
        return Qt.rgba(Math.min(1, c[0] * parlak), Math.min(1, c[1] * parlak), Math.min(1, c[2] * parlak), 1);
    }
    readonly property color zeminRenk: zeminRengi(gece)
    // ---------- v7.1: deneme (ayarlarda ayrı kutular, Uygula'da bir kere) ----------
    // Ayar sayfası her seçimde denemeTetik'e yeni bir değer yazar. Duvar kağıdı yalnızca bu değer
    // değişince (ve daha önce çalıştırmadığı bir değerse) seçilenleri sıraya koyup bir kere oynatır.
    // v8: listelerin sonuna mevsimlikler eklendi (eski seçimlerin sırası değişmesin diye sonda)
    readonly property var denAdamListe: ["", "odun", "gol", "kurek", "cati", "devriye", "olta", "kardanadam", "ates",
                                         "cay", "teleskop", "gitar", "kizak", "kedi", "motor", "ziyaret", "yem", "paketTasi",
                                         "kayik", "iskele", "tirmik", "odunStok"]
    readonly property var denHayvanListe: ["", "sincap", "ayi", "ayiBinis", "tavsan", "samur", "kurt", "vasak", "penguen",
                                           "tilki", "geyik", "tren", "yildiz",
                                           "tilkiYavru", "agackakan", "sincapGom", "kunduz", "dalgic", "kazYuz", "kirpi", "mus"]
    readonly property var denKusListe: ["", "kaz", "kartal", "karga", "sakrak", "dockKus", "turna", "karBaykusu"]
    readonly property var denSahneListe: ["", "paketBirak", "bosta10", "ninni", "ayBalon", "vitrin",
                                          "saganak", "ruzgar", "ilkKar", "atesBocegi"]
    // v8: mevsimlik bir deneme o mevsimde değilsek birkaç dakikalığına o mevsime (ve gerekiyorsa geceye ya da gündüze) geçer
    // [mevsim seçimi (1 kış, 2 bahar, 3 yaz, 4 sonbahar), saat (-1: dokunma)]
    readonly property var denMevsim: ({ kayik: [3, -1], iskele: [3, -1], tirmik: [4, -1], odunStok: [4, -1],
                                       tilkiYavru: [2, -1], agackakan: [2, 12], sincapGom: [4, -1], kunduz: [3, -1], dalgic: [3, -1],
                                       kazYuz: [3, 12], kirpi: [3, 23], mus: [4, -1], turna: [4, 12], karBaykusu: [1, -1],
                                       saganak: [2, 12], ruzgar: [4, 12], ilkKar: [4, 23], atesBocegi: [3, 23],
                                       olta: [1, -1], kardanadam: [1, -1], kizak: [1, -1], motor: [1, -1], kurek: [1, -1], cati: [1, -1] })
    property int gosteriMevsim: -1
    property bool denMevsimAcik: false     // mevsimlik bir deneme sürüyor (gösteri saati olsa da yağsın, kuzey ışığı mevsimine uysun)
    onGosteriMevsimChanged: mevHesapla()
    property bool denGom: false
    function denMevsimKur(ad) {
        var m = denMevsim[ad];
        if (!m) return;
        denMevsimAcik = true;
        var adlar = ["", "kis", "ilk", "yaz", "son"];
        if (mev.ad !== adlar[m[0]] || (ad === "sincapGom" && mev.ad !== "son" && mev.ad !== "ilk")) gosteriMevsim = m[0];
        if (m[1] >= 0) { gosteriSaat = m[1]; gosteriAcik = true; }
    }
    function denMevsimBitir() {
        if (vitrinAcik) return;
        denMevsimAcik = false;
        gosteriMevsim = -1;
        if (gosteriSaat >= 0) { gosteriSaat = -1; gosteriAcik = false; }
    }
    function denSec(liste, ad) { var i = cfg && cfg[ad] !== undefined ? Number(cfg[ad]) : 0; return i > 0 && i < liste.length ? liste[i] : ""; }
    readonly property string denemeTetik: cfg && cfg.denemeTetik ? String(cfg.denemeTetik) : ""
    // şu an sahneye verilen deneme isteği (her biri olay başlayınca ya da bitince boşalır)
    property string denAdam: ""
    property string denCanli: ""
    property string denKus: ""
    property bool denSincap: false
    property bool denAyi: false
    property bool denBinis: false          // v7.2: ayının sırtına sincap binsin
    property string denBosta: ""
    property bool denPaket: false          // paket denemesi sürerken gerçek sayı yığını değiştirmesin
    property var denKuyruk: []
    property var denIs: null               // { tur, ad, t, basladi }
    property real denBostaT: 0
    property real denUyuT: 0
    property string denSonTetik: ""
    property bool denHazir: false
    function denTetikOku() {
        var d = canlilar.vt(); if (!d) return "";
        var v = "";
        try { d.readTransaction(function (tx) { var r = tx.executeSql("SELECT v FROM kv WHERE k = 'denemeTetik'"); if (r.rows.length > 0) v = r.rows.item(0).v; }); } catch (e) {}
        return v;
    }
    function denTetikYaz(v) {
        var d = canlilar.vt(); if (!d) return;
        try { d.transaction(function (tx) { tx.executeSql("INSERT OR REPLACE INTO kv(k, v) VALUES('denemeTetik', ?)", [v]); }); } catch (e) {}
    }
    function denKontrol() {
        if (!denHazir || denemeTetik === "" || denemeTetik === denSonTetik) return;
        denSonTetik = denemeTetik;
        if (denTetikOku() === denemeTetik) return;     // bu seçimi zaten oynattık (Plasma yeniden açıldı)
        denTetikYaz(denemeTetik);
        denBasla();
    }
    onDenemeTetikChanged: denKontrol()
    Component.onCompleted: {
        denHazir = true; denKontrol();
        if (!ayarKonumVar) tzOkuyucu.connectSource("timedatectl show -p Timezone --value 2>/dev/null || readlink /etc/localtime");
    }
    function denBitirHepsi() {
        denAdam = ""; denCanli = ""; denKus = ""; denSincap = false; denAyi = false; denBinis = false; denIs = null; denKuyruk = [];
        if (denPaket) { denPaket = false; paketKarar(guncellemeSay >= 0 ? guncellemeSay : 0); }
        denBosta = ""; denGom = false; testAtesBocegi = false;
        denMevsimBitir();
    }
    function denBasla() {
        denBitirHepsi();
        var adam = denSec(denAdamListe, "denemeAdam"), hay = denSec(denHayvanListe, "denemeHayvan"),
            kus = denSec(denKusListe, "denemeKus"), sahne = denSec(denSahneListe, "denemeSahne");
        var q = [];
        if (adam !== "") q.push({ tur: "adam", ad: adam });
        if (hay === "ayiBinis") q.push({ tur: "canli", ad: "ayi", binis: true });
        else if (hay === "kirpi" || hay === "agackakan") q.push({ tur: "hayat", ad: hay });
        else if (hay === "sincapGom") q.push({ tur: "sincap", ad: "sincapGom" });
        else if (hay !== "") q.push({ tur: hay === "sincap" ? "sincap" : "canli", ad: hay });
        else if (sahne === "bosta10") q.push({ tur: "sincap", ad: "sincap" });   // 10 dakika: sincap da gelip dock'ta uyusun
        if (kus !== "") q.push({ tur: "kus", ad: kus });
        if (sahne === "paketBirak") q.push({ tur: "paket", ad: "tren" });
        if (sahne === "saganak" || sahne === "ruzgar" || sahne === "ilkKar" || sahne === "atesBocegi") q.push({ tur: "mevsimlik", ad: sahne });
        if (sahne === "bosta10" || sahne === "ninni") { denBosta = sahne; denBostaT = 0; }
        if (sahne === "vitrin") { console.log("NordGece: vitrin modu"); denKuyruk = []; denIs = null; vitrinBasla(); return; }
        if (sahne === "ayBalon") {
            // ay görünmüyorsa birkaç saniyeliğine gece olsun
            if (gece < 0.6 || bulutK > 0.5) { gosteriSaat = 23; gosteriAcik = true; gosteriBitis.restart(); }
            Qt.callLater(function () { ayBalon.zorla(); });
        }
        denKuyruk = q;
        console.log("NordGece: deneme", JSON.stringify(q.map(function (o) { return o.ad; })), sahne);
        denSiradaki();
    }
    function denSiradaki() {
        var q = denKuyruk.slice();
        denIs = q.length > 0 ? Object.assign({ t: 0, basladi: false }, q.shift()) : null;
        denKuyruk = q;
        denUyuT = 0;
        if (!denIs) { denMevsimBitir(); return; }
        var j = denIs;
        denMevsimKur(j.ad);
        if (j.tur === "adam") {
            if (j.ad === "paketTasi") { denPaket = true; if (hayat.paketSay === 0) hayat.paketSay = 3; hayat.paketHedef = 0; denAdam = "paket"; }
            else denAdam = j.ad;
        } else if (j.tur === "canli") {
            if (j.binis) denBinis = true;        // doğrudan ön planda gelir (aşağıda, yer boşalınca)
            else { denCanli = j.ad; if (j.ad === "ayi") denAyi = true; }
        }
        else if (j.tur === "sincap") { denSincap = true; denGom = j.ad === "sincapGom"; }
        else if (j.tur === "hayat") { if (j.ad === "kirpi") hayat.kirpiTest = true; else hayat.kakanTest = true; }
        else if (j.tur === "mevsimlik") { if (j.ad === "atesBocegi") testAtesBocegi = true; else mevsimlik.test = j.ad; }
        else if (j.tur === "kus") denKus = j.ad;
        else if (j.tur === "paket") {
            denPaket = true; hayat.paketHedef = 8;
            canlilar.paketBekleyen = Math.max(2, Math.min(3, 8 - hayat.paketSay));
            denCanli = "tren";
        }
    }
    // her yarım saniyede: sıradaki deneme başladı mı, bitti mi
    Timer {
        interval: 500; repeat: true
        running: root.denIs !== null || root.denBosta !== ""
        onTriggered: root.denIzle(0.5)
    }
    function denIzle(dt) {
        if (denBosta !== "") denBostaT += dt;
        var j = denIs;
        if (j) {
            j.t += dt;
            var basladi = false, bitti = false;
            if (j.tur === "adam") {
                basladi = hayat.disarida && hayat.etkinlikAdi !== "";
                bitti = j.basladi && !hayat.disarida && hayat.etkinlikAdi === "";
                if (basladi && !j.basladi) denAdam = "";
            } else if (j.tur === "canli" || j.tur === "paket") {
                if (j.binis && !j.basladi && canlilar.olay === "" && !sincap.olay) canlilar.vitrinAyi();
                var cad = j.ad === "tilkiYavru" ? "tilki" : j.ad;
                basladi = canlilar.olay === cad;
                bitti = j.basladi && canlilar.olay !== cad;
                if (basladi && !j.basladi) denCanli = "";
                if (bitti) { denAyi = false; denBinis = false; }
            } else if (j.tur === "sincap") {
                basladi = sincap.olay;
                if (basladi && !j.basladi) denSincap = false;
                if (sincap.bostaUyuyor) denUyuT += dt;
                bitti = j.basladi && (!sincap.olay || denUyuT > 40);
            } else if (j.tur === "hayat") {
                var hd = j.ad === "kirpi" ? hayat.kirpiDurum : hayat.kakanDurum;
                basladi = hd !== "yok";
                bitti = j.basladi && hd === "yok";
            } else if (j.tur === "mevsimlik") {
                basladi = true;
                var sure = j.ad === "saganak" ? 160 : (j.ad === "ruzgar" ? 18 : 60);
                bitti = j.t > sure;
                if (bitti && j.ad === "atesBocegi") testAtesBocegi = false;
                if (bitti && j.ad === "ilkKar") mevsimlik.ilkKarYagiyor = false;
            } else if (j.tur === "kus") {
                basladi = j.ad === "karga" ? hayat.kargaDurum !== "yok" : kuslar.olay === j.ad;
                bitti = j.basladi && (j.ad === "karga" ? hayat.kargaDurum === "yok" : kuslar.olay !== j.ad);
                if (basladi && !j.basladi) denKus = "";
            }
            if (basladi) j.basladi = true;
            // başlayamadıysa (adam başka işteyken uzun sürdü vb.) ya da çok uzadıysa sıradakine geç
            var sinir = j.basladi ? 900 : (j.tur === "adam" ? 240 : 150);
            if (bitti || j.t > sinir) {
                if (!j.basladi) console.log("NordGece: deneme başlayamadı, atlanıyor:", j.ad);
                denAdam = ""; denCanli = ""; denKus = ""; denSincap = false; denAyi = false; denBinis = false; denGom = false;
                if (j.tur === "paket" || j.ad === "paketTasi") { denPaket = false; paketKarar(guncellemeSay >= 0 ? guncellemeSay : 0); }
                denSiradaki();
            }
        }
        // sahne durumu (boşta / ninni): sıra bitene kadar ve en az 2,5 dakika sürer, en çok 15 dakika
        if (denBosta !== "" && ((denIs === null && denBostaT > 150) || denBostaT > 900)) denBosta = "";
    }


    // sahne sabitleri (gölgelendiricilerle aynı)
    readonly property real yH: 0.665          // uzak kıyı
    readonly property real yM: yH + 0.004     // göl yüzeyinin başladığı çizgi
    readonly property real yB: yH + 0.003     // kulübenin tabanı
    readonly property real cabX: 0.20         // kulübe
    readonly property real aspect: height > 0 ? width / height : 16 / 9

    // ---------- dinlenme ----------
    PencereGozcusu {
        id: gozcu
        name: "nordgece"
        onPanel: false
        onde: true
        screenGeometry: root.Window.window && root.Screen.width > 0
            ? Qt.rect(root.Screen.virtualX, root.Screen.virtualY, root.Screen.width, root.Screen.height)
            : Qt.rect(0, 0, 0, 0)
    }
    readonly property bool live: !gozcu.paused

    // ---------- yavaş uyanış ----------
    // Durduktan sonra her şey birden başlamasın: kare hızı birkaç saniyede yükselir, ses, şarkı sözü
    // ve tabela okumaları sırayla açılır. Duran süre "yetiştirilmez", sahne kaldığı yerden devam eder.
    property real uyanis: 1
    property bool sesUyandi: true
    property bool sozUyandi: true
    property bool tabelaUyandi: true
    onLiveChanged: {
        if (live) {
            uyanis = 0.15;
            uyanisSaat.adim = 0;
            uyanisSaat.restart();
        } else {
            uyanisSaat.stop();
            uyanis = 0; sesUyandi = false; sozUyandi = false; tabelaUyandi = false;
        }
    }
    Timer {
        id: uyanisSaat
        property int adim: 0
        interval: 500; repeat: true
        onTriggered: {
            adim++;
            root.uyanis = Math.min(1, 0.15 + adim * 0.11);
            if (adim === 3) root.sesUyandi = true;
            if (adim === 5) root.sozUyandi = true;
            if (adim === 7) root.tabelaUyandi = true;
            if (root.uyanis >= 1 && adim >= 7) stop();
        }
    }

    // ---------- saat ----------
    property real testGece: -1          // yalnızca önizleme için
    property real testSaat: -1          // yalnızca önizleme için (ayarlardaki denemeyi ezer)
    property string testEtkinlik: ""
    property string testCanli: ""        // yalnızca önizleme: tren, tilki, geyik, yildiz
    property real dogus: -1
    property real batis: -1
    property real gece: 1
    // v7.1: vitrin modu ve ay balonu denemesi saati geçici olarak geceye alır (açık gök, tam kuzey ışığı)
    property real gosteriSaat: -1
    property bool gosteriAcik: false
    Timer { id: gosteriBitis; interval: 12000; onTriggered: if (!root.vitrinAcik) { root.gosteriSaat = -1; root.gosteriAcik = false; } }
    readonly property real sabitSaat: testSaat >= 0 ? testSaat : gosteriSaat >= 0 ? gosteriSaat : (denemeSaat > 0 && denemeSaat < denemeSaatleri.length ? denemeSaatleri[denemeSaat] : -1)
    onSabitSaatChanged: { geceHesapla(); ayHesapla(); var d = new Date(); gunSaati = sabitSaat >= 0 ? sabitSaat : d.getHours() + d.getMinutes() / 60; }
    function geceHesapla() {
        if (testGece >= 0) { gece = testGece; return; }
        if (sabitSaat >= 0) {          // deneme: saat sabit (varsayılan gün doğumu 06:45, batımı 17:30)
            function sm2(x) { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x); }
            var hs = sabitSaat;
            var g0 = Math.max(0, Math.min(1, 1 - sm2((hs - 6.0) / 1.5) + sm2((hs - 16.75) / 1.5)));
            gece = Math.round(g0 * 50) / 50;
            return;
        }
        var simdi = new Date();
        var t = simdi.getTime();
        if (!havaVar ? gunesGunu !== simdi.toDateString() : (dogus < 0 || batis < 0 || Math.abs(t - dogus) > 30 * 3600000)) gunesTahmin(simdi);
        var d = dogus, b = batis;
        var ramp = 45 * 60000;
        function sm(x) { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x); }
        var sabah = sm((t - (d - ramp)) / (2 * ramp));
        var aksam = sm((t - (b - ramp)) / (2 * ramp));
        var g = Math.max(0, Math.min(1, 1 - sabah + aksam));
        gece = Math.round(g * 50) / 50;     // küçük adımlar: kara katmanı sık sık yeniden çizilmesin
    }
    // v8: hava kapalıysa ya da Open-Meteo'ya ulaşılamazsa gün doğumu ve batımı konumdan ve tarihten hesaplanır
    // (yaklaşık, birkaç dakika şaşar; kutup gününde/gecesinde de bozulmaz)
    function gunesTahmin(simdi) {
        var lat = parseFloat(enlem) * Math.PI / 180, lon = parseFloat(boylam);
        if (isNaN(lat) || isNaN(lon)) { lat = 59.91 * Math.PI / 180; lon = 10.75; }
        // yerel takvim günü (gün doğumu o günün sabahı olsun)
        var Y = simdi.getFullYear(), Mo = simdi.getMonth(), G = simdi.getDate();
        var n = Math.floor((Date.UTC(Y, Mo, G) - Date.UTC(Y, 0, 1)) / 86400000) + 1;
        var egim = 23.44 * Math.PI / 180 * Math.sin(2 * Math.PI * (284 + n) / 365);
        var B = 2 * Math.PI * (n - 81) / 364;
        var zd = 9.87 * Math.sin(2 * B) - 7.53 * Math.cos(B) - 1.5 * Math.sin(B);     // zaman denklemi, dakika
        var ogle = 12 - lon / 15 - zd / 60;                                              // UTC saat
        var cosH = (Math.sin(-0.833 * Math.PI / 180) - Math.sin(lat) * Math.sin(egim)) / (Math.cos(lat) * Math.cos(egim));
        var yarim = cosH <= -1 ? 11.5 : (cosH >= 1 ? 0 : Math.acos(cosH) * 180 / Math.PI / 15);
        var bas = Date.UTC(Y, Mo, G);
        gunesGunu = simdi.toDateString();
        dogus = bas + (ogle - yarim) * 3600000;
        batis = bas + (ogle + yarim) * 3600000;
    }
    property string gunesGunu: ""
    onEnlemChanged: if (!havaVar) { gunesGunu = ""; geceHesapla(); }
    onTestGeceChanged: geceHesapla()
    Timer { interval: 60000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.geceHesapla() }

    // ---------- hava (Open-Meteo) ----------
    property real bulut: 0
    property string yagis: ""
    property bool havaVar: false
    property string testYagis: ""        // yalnızca önizleme için
    // v8: konum ayarlardan (şehir adı ya da enlem/boylam). Boşsa sistemin saat diliminin şehri
    // (Europe/Istanbul -> Istanbul) Open-Meteo'nun adres aramasıyla bulunur; o da olmazsa Oslo.
    readonly property string ayarEnlem: cfg && cfg.enlem ? String(cfg.enlem).trim() : ""
    readonly property string ayarBoylam: cfg && cfg.boylam ? String(cfg.boylam).trim() : ""
    readonly property bool ayarKonumVar: !isNaN(parseFloat(ayarEnlem)) && !isNaN(parseFloat(ayarBoylam))
    property string tzEnlem: ""
    property string tzBoylam: ""
    readonly property string enlem: ayarKonumVar ? ayarEnlem : (tzEnlem !== "" ? tzEnlem : "59.9139")
    readonly property string boylam: ayarKonumVar ? ayarBoylam : (tzBoylam !== "" ? tzBoylam : "10.7522")
    P5Support.DataSource {
        id: tzOkuyucu
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            disconnectSource(source);
            var tz = String(data["stdout"] || "").trim().split("\n")[0];
            var i = tz.indexOf("zoneinfo/");
            if (i >= 0) tz = tz.substring(i + 9);
            var sehir = tz.split("/").pop().replace(/_/g, " ");
            if (sehir === "" || tz.indexOf("/") < 0) return;          // UTC vb.: Oslo'da kal
            root.konumAra(sehir, function (en, boy) { root.tzEnlem = en; root.tzBoylam = boy; });
        }
    }
    function konumAra(ad, bitti) {
        var xhr = new XMLHttpRequest();
        xhr.open("GET", "https://geocoding-api.open-meteo.com/v1/search?count=1&format=json&name=" + encodeURIComponent(ad));
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE || xhr.status !== 200) return;
            try {
                var r = JSON.parse(xhr.responseText).results;
                if (r && r.length) bitti(String(r[0].latitude), String(r[0].longitude));
            } catch (e) {}
        };
        xhr.send();
    }
    onAyarKonumVarChanged: if (!ayarKonumVar && tzEnlem === "") tzOkuyucu.connectSource("timedatectl show -p Timezone --value 2>/dev/null || readlink /etc/localtime #2")
    readonly property string havaUrl: "https://api.open-meteo.com/v1/forecast?latitude="
        + enlem + "&longitude=" + boylam
        + "&current=cloud_cover,weather_code&daily=sunrise,sunset&timeformat=unixtime&timezone=auto&forecast_days=1"
    function havaGetir() {
        var xhr = new XMLHttpRequest();
        xhr.open("GET", havaUrl);
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE) return;
            if (xhr.status !== 200) { havaSaat.interval = 120000; return; }
            try {
                var js = JSON.parse(xhr.responseText);
                root.bulut = Number(js.current.cloud_cover) || 0;
                var kod = Number(js.current.weather_code) || 0;
                root.yagis = ((kod >= 51 && kod <= 67) || (kod >= 80 && kod <= 82) || kod >= 95) ? "yagmur"
                           : ((kod >= 71 && kod <= 77) || kod === 85 || kod === 86) ? "kar" : "";
                if (js.daily && js.daily.sunrise && js.daily.sunrise.length) {
                    root.dogus = js.daily.sunrise[0] * 1000;
                    root.batis = js.daily.sunset[0] * 1000;
                    root.geceHesapla();
                }
                root.havaVar = true;
                havaSaat.interval = 20 * 60000;
            } catch (e) { havaSaat.interval = 120000; }
        };
        xhr.send();
    }
    onHavaUrlChanged: havaYeniden.restart()
    Timer { id: havaYeniden; interval: 1500; onTriggered: root.havaGetir() }
    Timer { id: havaSaat; interval: 20 * 60000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.havaGetir() }
    readonly property real bulutK: havaAcik && havaVar && !gosteriAcik ? Math.round(bulut / 5) / 20 : 0
    // v8: kışın her yağış kar; baharda ve yazın yağmur; sonbaharda yağmur, sonlarına doğru geceleri ilk kar taneleri.
    // Gerçek havanın yanında baharda ara sıra kısa bir sağanak (sonrasında gün ışığında gökkuşağı).
    readonly property string gercekYagis: testYagis !== "" ? testYagis : (havaAcik && havaVar && !gosteriAcik ? yagis : "")
    function yagisCevir(y) {
        if (y === "") return "";
        if (mev.kar >= 0.5) return "kar";
        if (y === "kar" && (mev.kar > 0.05 || mev.ad === "son" || mev.ad === "ilk")) return "kar";
        if (mev.ilkKar && gece > 0.6 && mev.ad === "son" && mevsimlik.ilkKarGecesi) return "kar";
        return "yagmur";
    }
    readonly property string yagisTur: testYagis !== "" ? (testYagis === "yagmur" ? "yagmur" : yagisCevir(testYagis))
                                     : gercekYagis !== "" ? yagisCevir(gercekYagis)
                                     : (mevsimlik.saganak && mevYagisSerbest ? "yagmur" : (mevsimlik.ilkKarYagiyor && mevYagisSerbest ? "kar" : ""))
    // gösteride gök açık kalsın; ama mevsim denemesi (sağanak, ilk kar) seçildiyse yağsın
    readonly property bool mevYagisSerbest: !gosteriAcik || (denMevsimAcik && !vitrinAcik)

    // ---------- müzik: vuruşlar ----------
    // Servisin "bass" değeri müzik boyunca hep 0,4 civarında durur; ona değil, vuruşlara bakıyoruz:
    // servisin "beat" sayacı her artışında (yoksa bas ortalamanın belirgin üstüne sıçradığında) bir darbe.
    property bool sesVar: false
    property double sonSes: 0
    property int sesTik: 0
    property real bassOrt: 0
    property real sonBeat: -1
    property double sonBeatDegisim: 0     // servisin sayacı en son ne zaman arttı
    property double sonVurus: 0
    property real enerjiT: 0              // servisten gelen ses düzeyi (hedef)
    property real enerji: 0               // yavaş izleyen enerji 0..1
    property real nabiz: 0                // vuruş darbesi, hızla söner
    property real nabizX: 1.0             // dalganın çıktığı yer (genişlik birimi)
    property real nabizYas: 10
    readonly property bool muzikCalar: muzikAcik && sesVar && (sesTik >= 0) && Date.now() - sonSes < 3000
    function vurus(guc) {
        var simdi = Date.now();
        if (simdi - sonVurus < 200) return;
        sonVurus = simdi;
        nabiz = Math.max(nabiz * 0.5, Math.min(1, guc));
        nabizYas = 0;
        nabizX = (0.10 + Math.random() * 0.80) * root.aspect;
        hayat.vuru();
    }
    function sesOku() {
        var xhr = new XMLHttpRequest();
        xhr.open("GET", root.audioUrl);
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE) return;
            if (xhr.status !== 200) { root.sesVar = false; root.enerjiT = 0; return; }
            var js;
            try { js = JSON.parse(xhr.responseText); } catch (e) { return; }
            root.sesVar = true;
            var lv = Number(js.level) || 0;
            var simdi = Date.now();
            if (lv <= 0.03) { root.enerjiT = 0; return; }
            root.sonSes = simdi;
            root.enerjiT = Math.min(1, lv * 1.8);
            var b = Math.max(0, Math.min(1, Number(js.bass) || 0));
            var ort = root.bassOrt > 0 ? root.bassOrt : b;
            var sicrama = b - ort;
            root.bassOrt = ort + (b - ort) * 0.07;          // yaklaşık 1 saniyelik ortalama
            var bt = js.beat !== undefined ? Number(js.beat) : NaN;
            var vuruldu = false;
            if (!isNaN(bt)) {
                if (root.sonBeat >= 0 && bt > root.sonBeat) { vuruldu = true; root.sonBeatDegisim = simdi; }
                root.sonBeat = bt;
            }
            // sayaç son 4 saniyedir artmıyorsa basın sıçramasına bak
            if (!vuruldu && simdi - root.sonBeatDegisim > 4000 && sicrama > 0.05 && b > 0.12) vuruldu = true;
            if (vuruldu) root.vurus(0.65 + Math.max(0, sicrama) * 3.0);
        };
        xhr.send();
    }
    Timer {
        id: sesSaat
        interval: !root.sesVar ? 10000 : (root.muzikCalar ? 50 : 1000)
        running: root.live && root.sesUyandi && root.muzikAcik
        repeat: true
        triggeredOnStart: true
        onTriggered: { root.sesTik++; root.sesOku(); }
        onRunningChanged: if (!running) { root.enerjiT = 0; root.sesVar = false; }
    }

    // ---------- kare saati ----------
    // v7: iki hız. Sahnenin saati (t: gökyüzü, göl, kuzey ışıkları) müzik yokken yavaş akar; hayvanlar ve
    // adam kıpırdarken kare hızı 20'ye çıkar ama önbellekteki gökyüzü ve göl yalnızca sahnenin saati
    // ilerleyince yeniden çizilir. "Önbellek" kapalıysa v6'daki gibi her şey aynı saatle ilerler.
    property real t: 37
    property real aurT: 37                 // kuzey ışıklarının saati (ninni modunda yavaş)
    property real sahneBirikim: 0
    readonly property int sessizFps: sessizHareket <= 0 ? 0 : (sessizHareket === 1 ? 8 : 15)
    readonly property int sahneFps: (muzikCalar || sozCalar) ? 20 : Math.max(sessizFps, (yagisTur === "yagmur" ? 15 : (yagisTur !== "" ? 8 : 0)),
                                                                (nabiz > 0.02 || enerji > 0.02) ? 12 : 0)
    readonly property bool canliHareket: vitrinAcik || vitrinEkSay > 0 || ayBalon.hareketli || hayat.hareketli || canlilar.hareketli || kuslar.hareketli || ayi.hareketli || onKedi.hareketli
                                         || mevsimlik.hareketli
    readonly property int canliFps: sessizFps <= 0 ? 0 : (sincap.hareketli || ((canliHareket) && onbellek) ? 20 : (canliHareket ? 12 : 0))
    readonly property int fps: Math.max(sahneFps, canliFps)
    readonly property int kareHizi: root.fps > 0 ? Math.max(2, Math.round(root.fps * root.uyanis)) : 0
    function tikla(dt) {
        // sahnenin saati: önbellek açıksa en çok sahneFps kadar ilerler
        sahneBirikim += dt;
        var esik = (onbellek && sahneFps > 0) ? 1 / sahneFps - 0.004 : 0;
        if (sahneBirikim >= esik && sahneFps > 0 || !onbellek) {
            var ds = sahneBirikim;
            sahneBirikim = 0;
            root.t = (root.t + ds * root.hiz * (1 + 0.6 * root.enerji)) % 20000;
            root.aurT = (root.aurT + ds * root.hiz * (1 + 0.6 * root.enerji) * (bosta.bosta60 ? 0.35 : 1)) % 20000;
            root.enerji += (root.enerjiT - root.enerji) * Math.min(1, ds / 1.5);
            if (root.enerji < 0.003 && root.enerjiT === 0) root.enerji = 0;
            root.nabiz *= Math.exp(-ds / 0.45);
            if (root.nabiz < 0.003) root.nabiz = 0;
            root.nabizYas += ds;
        } else if (sahneFps === 0) sahneBirikim = 0;
        hayat.ilerle(dt);
        canlilar.ilerle(dt);
        if (vitrinAcik || vitrinEkSay > 0) vitrinIlerle(dt);   // vitrin sahnenin saatiyle ilerler (duvar kağıdı durunca o da durur)
        for (var vi = 0; vi < vitrinEk.count; vi++) { var ve = vitrinEk.itemAt(vi); if (ve) ve.ilerle(dt); }
        if (vitrinKus.count > 0 && vitrinKus.itemAt(0)) vitrinKus.itemAt(0).ilerle(dt);
        sincap.ilerle(dt);
        kuslar.ilerle(dt);
        onKedi.ilerle(dt);
        mevsimlik.ilerle(dt);
        root.sarkiSaati();
    }
    KareSaati {
        fps: Math.max(1, root.kareHizi)
        running: root.live && root.kareHizi > 0
        onTick: dt => root.tikla(dt)
    }
    // yalnızca önizleme: sahneyi saniyelerce ileri sar
    function simIlerle(sn, dt) {
        var d = dt > 0 ? dt : 0.05;
        for (var i = 0; i < Math.round(sn / d); i++) root.tikla(d);
    }

    // ---------- v7: ay gökyüzünde gezer ----------
    // Gerçek gün batımında doğuda (solda) doğar, gece boyunca gökte yay çizer, gün doğumunda batıda
    // (sağda) batar. Evresi gerçek (Ay.qml); her gece bir ay vardır. "Saati sabitle" ayı o saatin yerine koyar.
    property real ayP: 0.5               // gecenin ne kadarı geçti (0 batış .. 1 doğuş)
    property real ayEvre: 0.5
    function ayHesapla() {
        var hs, bat, dog;
        if (sabitSaat >= 0) { hs = sabitSaat; bat = 17.5; dog = 6.75; }
        else {
            var simdi = new Date();
            hs = simdi.getHours() + simdi.getMinutes() / 60;
            var bas = new Date(simdi); bas.setHours(0, 0, 0, 0);
            bat = batis > 0 && Math.abs(batis - bas.getTime()) < 36 * 3600000 ? (batis - bas.getTime()) / 3600000 : 17.5;
            dog = dogus > 0 && Math.abs(dogus - bas.getTime()) < 36 * 3600000 ? (dogus - bas.getTime()) / 3600000 : 6.75;
            bat = ((bat % 24) + 24) % 24; dog = ((dog % 24) + 24) % 24;
        }
        var gecU = (24 - bat) + dog;             // gecenin uzunluğu (saat)
        var gecen = hs >= bat ? hs - bat : (hs < dog ? hs + 24 - bat : -1);
        if (gecen < 0) gecen = hs > 12 ? -(bat - hs) : gecU + (hs - dog);   // gündüz: ufkun altında
        ayP = gecen / gecU;
        var g = (Date.now() - Date.UTC(2000, 0, 6, 18, 14)) / 86400000;
        var e = (g / 29.530588853) % 1;
        ayEvre = e < 0 ? e + 1 : e;
    }
    onDogusChanged: ayHesapla()
    Timer { interval: 60000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.ayHesapla() }
    readonly property real ayPk: Math.max(-0.08, Math.min(1.08, ayP))
    readonly property real ayXf: 0.06 + 0.88 * ayPk
    readonly property real ayYf: 0.60 - 0.47 * Math.sin(Math.PI * Math.max(0, Math.min(1, ayPk)))
    readonly property bool ayYukarda: ayP > 0.04 && ayP < 0.96

    // ---------- v7: boşta kalma, güncelleme paketleri ----------
    Bosta {
        id: bosta
        calis: root.live
        test: root.denBosta !== "" ? root.denBosta : root.testBosta
    }
    property string testBosta: ""          // yalnızca önizleme
    HoverHandler { onPointChanged: bosta.dokunuldu() }
    Connections { target: gozcu; function onLastInfoChanged() { bosta.dokunuldu(); } }
    // Synthwave Dock (v21+) bekleyen güncellemeleri sayıp ~/.cache/synthwave-dock/guncelleme.txt'ye yazar;
    // duvar kağıdı yalnızca bu dosyayı okur (10 dakikada bir). Her 5 güncelleme bir paket, en çok 8.
    property int guncellemeSay: -1
    P5Support.DataSource {
        id: paketOkuyucu
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            disconnectSource(source);
            var m = String(data["stdout"] || "").match(/N:(\d+)/);
            if (m) root.paketKarar(parseInt(m[1]));
        }
    }
    property int paketN: 0
    Timer {
        interval: 600000; repeat: true; triggeredOnStart: true
        running: root.live && root.hayatAcik
        onTriggered: paketOkuyucu.connectSource("f=\"$HOME/.cache/synthwave-dock/guncelleme.txt\"; [ -f \"$f\" ] && echo \"N:$(grep -c -E '^(R|A)\\|' \"$f\")\" #P" + (root.paketN = root.paketN % 20 + 1))
    }
    function paketKarar(n) {
        guncellemeSay = n;
        if (denPaket) return;
        var hedef = n <= 0 ? 0 : Math.min(8, Math.ceil(n / 5));
        hayat.paketHedef = hedef;
        canlilar.paketBekleyen = Math.max(0, hedef - hayat.paketSay);
    }
    Connections {
        target: canlilar
        function onPaketDustu() { hayat.paketGeldi(); }
    }

    // ---------- görünüm hesapları ----------
    readonly property real muzikNabiz: muzikAcik ? nabiz : 0
    readonly property real muzikEnerji: muzikAcik ? enerji : 0
    readonly property bool auroraTam: cfg ? cfg.auroraTam !== false : true
    readonly property real auroraK: parlak * (0.10 + 0.90 * gece) * (auroraTam || gosteriAcik ? 1 : (1 - 0.50 * bulutK) * (yagisTur !== "" ? 0.85 : 1))
                                    * (vitrinAcik || (gosteriAcik && !denMevsimAcik) ? 1 : auroraMev)       // v8: yazın kısa, aydınlık gecelerinde nadir
    readonly property real yildizK: gece * Math.max(0, 1 - bulutK * 1.3)
    readonly property real dpr: root.Screen.devicePixelRatio > 0 ? root.Screen.devicePixelRatio : 1
    // alt pencerenin ekrandaki yeri (Hayat.qml ile aynı)
    readonly property real penX: (cabX * aspect - 0.0156) / aspect
    readonly property real penY: yB - 0.0208

    Rectangle { anchors.fill: parent; color: "#2e3440" }

    // 1) gökyüzü
    Item {
        id: gokKatman
        anchors.fill: parent
        layer.enabled: true
        layer.smooth: true
        layer.mipmap: true          // göl yansıması bulanıklığı için
        layer.textureSize: Qt.size(Math.max(16, Math.round(width * root.dpr * 0.5)), Math.max(16, Math.round(height * root.dpr * 0.5)))
        ShaderEffect {
            anchors.fill: parent
            property real time: root.t
            property real enerji: root.muzikEnerji
            property real nabiz: root.muzikNabiz
            property real nabizX: root.nabizX
            property real nabizYas: root.nabizYas
            property real aspect: root.aspect
            property real gece: root.gece
            property real bulut: root.bulutK
            property real aurora: root.auroraK
            property real stars: root.yildizK
            property real parlak: root.parlak
            property real aurT: root.aurT
            property real yazK: root.mev.yazK
            fragmentShader: Qt.resolvedUrl("shaders/sky.frag.qsb")
            onStatusChanged: if (status === ShaderEffect.Error) console.warn("NordGece: gökyüzü gölgelendiricisi yüklenemedi:", log)
        }
        // v8: yağmurdan sonra gökkuşağı (bir kez çizilir, yalnızca saydamlığı değişir)
        Canvas {
            id: gokkusagi
            anchors.fill: parent
            visible: opacity > 0.01
            opacity: mevsimlik.gokkusagi * 0.55 * Math.min(1, root.parlak)
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                var cx = width * 0.64, cy = height * root.yH + height * 0.06, r = height * 0.50;
                var renk = [[0.75, 0.38, 0.42], [0.82, 0.53, 0.44], [0.92, 0.80, 0.55], [0.64, 0.75, 0.55], [0.53, 0.75, 0.82], [0.51, 0.63, 0.76], [0.71, 0.56, 0.68]];
                var bant = height * 0.0075;
                ctx.save();
                ctx.beginPath(); ctx.rect(0, 0, width, height * root.yH); ctx.clip();
                for (var i = 0; i < renk.length; i++) {
                    ctx.beginPath();
                    ctx.arc(cx, cy, r - i * bant, Math.PI * 1.04, Math.PI * 1.96, false);
                    ctx.lineWidth = bant * 1.15;
                    ctx.strokeStyle = Qt.rgba(renk[i][0], renk[i][1], renk[i][2], 0.55);
                    ctx.stroke();
                }
                // ufka yakın uçları soluk
                var g = ctx.createLinearGradient(0, height * (root.yH - 0.20), 0, height * root.yH);
                g.addColorStop(0, "rgba(0,0,0,0)"); g.addColorStop(1, "rgba(0,0,0,1)");
                ctx.globalCompositeOperation = "destination-out";
                ctx.fillStyle = g;
                ctx.fillRect(0, height * (root.yH - 0.20), width, height * 0.20);
                ctx.restore();
            }
        }
        Ay {
            visible: ayGorunur.visible
            opacity: ayGorunur.opacity
            x: ayGorunur.x; y: ayGorunur.y; width: ayGorunur.width; height: ayGorunur.height
            renk: "#eceff4"; golge: "#3b4252"; parilti: 0.25
        }
    }
    Ay {
        id: ayGorunur
        visible: root.ayAcik && opacity > 0.02
        opacity: Math.max(0, (root.gece - 0.25) / 0.75) * (1 - 0.85 * root.bulutK) * Math.min(1, root.parlak)
        width: root.height * 0.055; height: width
        x: root.width * root.ayXf - width / 2           // v7: gerçek saate göre gökte gezer
        y: root.height * root.ayYf - height / 2 + ayBalon.bob
        renk: "#eceff4"; golge: "#3b4252"; parilti: 0.25 + 0.15 * root.muzikNabiz
    }
    // v7.1: ay ara sıra şarkıya eşlik eder (karikatür balonunda tek bir söz)
    AyBalon {
        id: ayBalon
        anchors.fill: parent
        lines: sozDeposu.lines
        senkron: sozDeposu.synced
        ms: root.sarkiMs + root.sozKaydirma + sozDeposu.songOffset
        calar: root.sozCalar
        acik: root.ayBalonAcik && root.ayAcik
        sarki: oynaticiOku.trackKey
        ayX: ayGorunur.x + ayGorunur.width / 2
        ayY: root.height * root.ayYf
        ayR: ayGorunur.width / 2
        ayGorunur: ayGorunur.visible && ayGorunur.opacity > 0.35 && root.ayYukarda
    }

    // 2) göl. v7: iki parça. Taban (gökyüzü ve dağların yansıması) önbellekte, yalnızca sahnenin saatiyle
    // yeniden çizilir; kulübenin önündeki küçük parça (adamın, pencerelerin, ateşin yansıması) her karede.
    property bool golYedek: false          // bulanık yansıma textureLod ister; kart desteklemezse bulanıksız yedek
    Item {
        id: golKatman
        x: 0; y: root.height * root.yH
        width: root.width; height: root.height - y
        layer.enabled: root.onbellek
        ShaderEffect {
            id: gol
            anchors.fill: parent
            property real time: root.t
            property real enerji: root.muzikEnerji
            property real nabiz: root.muzikNabiz
            property real aspect: root.aspect
            property rect alan: Qt.rect(0, root.yH, 1, 1 - root.yH)
            property real yM: root.yM
            property real gece: root.gece
            property real parlak: root.parlak
            property var gokTex: gokKatman
            property var karaTex: karaKatman
            property real parca: root.mev.parca
            property real yazK: root.mev.yazK
            fragmentShader: root.golYedek ? Qt.resolvedUrl("shaders/gol_taban_basit.frag.qsb") : Qt.resolvedUrl("shaders/gol_taban.frag.qsb")
            onStatusChanged: if (status === ShaderEffect.Error) {
                console.warn("NordGece: göl gölgelendiricisi yüklenemedi" + (root.golYedek ? "" : ", yedeğe geçiliyor") + ":", log);
                if (!root.golYedek) root.golYedek = true;
            }
        }
    }
    // kulübenin önündeki parça: hayat katmanlarının yansıması ve ışık şeritleri
    readonly property rect hayatEkran: root.width > 0 ? Qt.rect(hayatKatman.x / root.width, hayatKatman.y / root.height,
                                                                hayatKatman.width / root.width, hayatKatman.height / root.height)
                                                      : Qt.rect(0, 0, 0, 0)
    ShaderEffect {
        id: golUst
        readonly property real x0: Math.max(0, root.hayatEkran.x - 0.012)
        readonly property real x1: Math.min(1, root.hayatEkran.x + root.hayatEkran.width + 0.012)
        x: x0 * root.width; y: root.height * root.yM
        width: (x1 - x0) * root.width; height: Math.min(root.height * 0.32, root.height - y)
        property real time: root.t
        property real enerji: root.muzikEnerji
        property real nabiz: root.muzikNabiz
        property real aspect: root.aspect
        property rect alan: Qt.rect(x0, root.yM, x1 - x0, height / Math.max(1, root.height))
        property real yM: root.yM
        property real gece: root.gece
        property real parlak: root.parlak
        property real glow: hayat.pencereIsik
        property point win: Qt.point(root.penX, root.penY)
        property rect hayatR: root.hayatEkran
        // ateş çukurunun (mangal, kamp ateşi) göldeki parıltısı; gündüz çok hafif, gece belirgin
        property point ates: root.width > 0 ? Qt.point((hayatKatman.x + (hayat.sol + hayat.atesX) * root.height) / root.width,
                                                       (hayatKatman.y + (hayat.ust + hayat.yG - 0.004) * root.height) / root.height)
                                            : Qt.point(0, 0)
        property real atesIsik: hayat.atesGuc * (0.25 + 0.75 * root.gece)
        property var gokTex: gokKatman
        property var karaTex: karaKatman
        property var hayatTex: hayatKatman
        property var hayatArkaTex: hayatArkaKatman
        property real parca: root.mev.parca
        property real yazK: root.mev.yazK
        fragmentShader: root.golYedek ? Qt.resolvedUrl("shaders/gol_ust_basit.frag.qsb") : Qt.resolvedUrl("shaders/gol_ust.frag.qsb")
        onStatusChanged: if (status === ShaderEffect.Error) {
            console.warn("NordGece: göl (kulübe) gölgelendiricisi yüklenemedi:", log);
            if (!root.golYedek) root.golYedek = true;
        }
    }
    // v7: kazların göldeki yansıması (kıyıdaki karın altında kalır)
    Item { id: kusYansimaYeri; anchors.fill: parent }
    Item { id: sisYeri; anchors.fill: parent }          // v8: sabah sisi gölün üstünde

    // v8.3: ağaçların ve kulübenin önceden çizilmiş malzeme resimleri (bir kez yüklenir; renkleri,
    // karı ve yaprakları land.frag verir). Yalnızca kara katmanı yeniden çizilirken okunurlar.
    component Malzeme: Image { visible: false; asynchronous: false; cache: false; smooth: true; mipmap: true }
    Malzeme { id: resimOnCam; source: Qt.resolvedUrl("resim/oncam.png") }
    Malzeme { id: resimOrman; source: Qt.resolvedUrl("resim/orman.png") }
    Malzeme { id: resimKulube; source: Qt.resolvedUrl("resim/kulube.png") }

    // 3) kara: önbellekte, yalnızca saat/hava/parlaklık değişince yeniden çizilir
    Item {
        id: karaKatman
        anchors.fill: parent
        layer.enabled: true
        layer.smooth: true
        layer.mipmap: true
        ShaderEffect {
            anchors.fill: parent
            property real aspect: root.aspect
            property real gece: root.gece
            property real bulut: root.bulutK
            property real parlak: root.parlak
            property real px: root.height > 0 ? 1.0 / (root.height * root.dpr) : 0.001
            property real yH: root.yH
            property real cabX: root.cabX
            property real bandY0: 0
            property real bandY1: 1
            property real yalnizOrman: 0
            property real bandX0: 0
            property real bandX1: 1
            property real yiginDagik: hayat.yiginDagik ? 1 : 0
            property vector4d mevA: root.mevA
            property vector4d mevB: root.mevB
            property var onCamTex: resimOnCam; property var ormanTex: resimOrman; property var kulubeTex: resimKulube
            fragmentShader: Qt.resolvedUrl("shaders/land.frag.qsb")
            onStatusChanged: if (status === ShaderEffect.Error) console.warn("NordGece: kara gölgelendiricisi yüklenemedi:", log)
        }
    }

    // 5b) uzaktaki canlılar: tren, tilki, ren geyiği, kayan yıldız (ara ara, teker teker)
    Canlilar {
        id: canlilar
        anchors.fill: parent
        gece: root.gece
        parlak: root.parlak
        adamDisarida: hayat.disarida && !hayat.uzakta
        yH: root.yH; yM: root.yM
        test: root.testCanli !== "" ? root.testCanli
            : root.denCanli
        kulubeX: root.cabX * root.width
        kulubeYari: 0
        // v7
        seyrek: bosta.bosta60 ? 2 : 1
        ayDolunay: Math.abs(root.ayEvre - 0.5) < 0.085
        ayYukarda: root.ayYukarda
        ayNokta: Qt.point(root.ayXf, root.ayYf)
        bulut: root.bulutK
        ayi: ayi
        elle: root.vitrinAcik
        ormanMaske: ormanKatman
        maskeY0: ormanKatman.b0
        maskeY1: ormanKatman.b1
        mev: root.mevAd; karK: root.mev.kar; camurK: root.mev.camur; agacKar: root.mev.agacKar; zeminRenk: root.zeminRenk
    }
    // v7.1 vitrin modu: aynı anda birden fazla hayvan gezebilsin diye birkaç ek kopya (yalnızca vitrinde)
    Repeater {
        id: vitrinEk
        model: root.vitrinEkSay
        Canlilar {
            anchors.fill: parent
            elle: true
            gece: root.gece
            parlak: root.parlak
            adamDisarida: hayat.disarida && !hayat.uzakta
            yH: root.yH; yM: root.yM
            kulubeX: root.cabX * root.width
            kulubeYari: 0
            ayDolunay: true
            ayYukarda: true
            ayNokta: Qt.point(root.ayXf, root.ayYf)
            bulut: 0
            mev: root.mevAd; karK: root.mev.kar; camurK: root.mev.camur; agacKar: root.mev.agacKar; zeminRenk: root.zeminRenk
        }
    }
    // v7: kulübenin duvarındakiler (pencereler, kapı, duman, karga): kıyıdaki hayvanların arkasında.
    // Göl bu katmanı da yansıtır.
    Item {
        id: hayatArkaKatman
        parent: canlilar.kulubeYeri
        x: hayatKatman.x; y: hayatKatman.y
        width: hayatKatman.width; height: hayatKatman.height
        layer.enabled: true
        layer.smooth: true
        layer.mipmap: true
    }
    // v5: uzak orman, kulübe ve ön plan çamları bir kez daha, yalnızca kıyı bandında: tren ağaçların
    // ve kulübenin arkasından geçsin diye trenin önüne çizilir (önbellekte, dakikada en çok bir kez çizilir)
    Item {
        id: ormanKatman
        parent: canlilar.ormanYeri
        readonly property real b0: root.yH - 0.080
        readonly property real b1: root.yM + 0.004
        x: 0; y: root.height * b0
        width: root.width; height: root.height * (b1 - b0)
        layer.enabled: true
        layer.smooth: true
        ShaderEffect {
            anchors.fill: parent
            property real aspect: root.aspect
            property real gece: root.gece
            property real bulut: root.bulutK
            property real parlak: root.parlak
            property real px: root.height > 0 ? 1.0 / (root.height * root.dpr) : 0.001
            property real yH: root.yH
            property real cabX: root.cabX
            property real bandY0: ormanKatman.b0
            property real bandY1: ormanKatman.b1
            property real yalnizOrman: 1
            property real bandX0: 0
            property real bandX1: 1
            property real yiginDagik: hayat.yiginDagik ? 1 : 0
            property vector4d mevA: root.mevA
            property vector4d mevB: root.mevB
            property var onCamTex: resimOnCam; property var ormanTex: resimOrman; property var kulubeTex: resimKulube
            fragmentShader: Qt.resolvedUrl("shaders/land.frag.qsb")
        }
    }

    // 4) kulübedeki hayat (küçük bir katman; göl bunu da yansıtır)
    Item {
        id: hayatKatman
        x: root.cabX * root.width - hayat.sol * root.height
        y: root.yB * root.height - hayat.ust * root.height
        width: hayat.width; height: hayat.height
        layer.enabled: true
        layer.smooth: true
        layer.mipmap: true
        Hayat {
            id: hayat
            eh: root.height
            gece: root.gece
            parlak: root.parlak
            acik: root.hayatAcik
            siklik: root.cikisSikligi
            kar: root.yagisTur === "kar"
            nabiz: root.muzikNabiz
            muzik: root.muzikCalar || root.sozCalar
            testSaat: root.sabitSaat
            testEtkinlik: root.testEtkinlik !== "" ? root.testEtkinlik
                        : root.denAdam
            // v6: kar motoru ekranın sağ kenarının dışına kadar sürer (kulübeye göre, ekran yüksekliği biriminde)
            sagKenar: root.height > 0 ? root.width * (1 - root.cabX) / root.height + 0.07 : 1.5
            arkaYer: hayatArkaKatman
            ucusYeri: baykusUcusYeri
            ninni: bosta.bosta60
            // v8
            mev: root.mevAd
            karK: root.mev.kar
            agacKar: root.mev.agacKar
            buzK: root.mev.buz
            yesilK: root.mev.yesil
            sariK: root.mev.sari
            camurK: root.mev.camur
            yaprakK: root.mev.yaprak
            zeminRenk: root.zeminRenk
            bakis: agacBakis
        }
    }
    // v7: ayı kulübenin önündeki buz deliğine inince adamın önüne geçer
    Item { id: ayiOnYeri; anchors.fill: parent }
    // v8.1: baykuş uçarken kulübe katmanının kenarında kesilmesin diye onun dışında, buraya çizilir
    Item { id: baykusUcusYeri; x: hayatKatman.x + hayat.sol * root.height; y: hayatKatman.y + hayat.ust * root.height }

    // 5) pencere ışığı (titreyen hale; bir kez çizilir, yalnızca saydamlığı değişir)
    Canvas {
        id: hale
        parent: canlilar.kulubeYeri
        width: root.height * 0.075; height: width
        x: root.penX * root.width - width / 2; y: root.penY * root.height - height / 2
        opacity: Math.max(0, Math.min(1, hayat.pencereIsik * root.parlak * (0.35 + 0.65 * root.gece)))
        onWidthChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var r = width / 2;
            var g = ctx.createRadialGradient(r, r, 0, r, r, r);
            g.addColorStop(0.00, Qt.rgba(1.0, 0.86, 0.60, 0.50));
            g.addColorStop(0.12, Qt.rgba(0.92, 0.80, 0.55, 0.26));
            g.addColorStop(0.45, Qt.rgba(0.92, 0.80, 0.55, 0.06));
            g.addColorStop(1.00, Qt.rgba(0.92, 0.80, 0.55, 0.0));
            ctx.fillStyle = g;
            ctx.fillRect(0, 0, width, height);
        }
    }

    // 5c) v6: kulübenin katmanından çıkan kar motoru ve üstündeki adam (ekranın sağına kadar sürer).
    // Hayat.qml'deki motorun ve adamın aynısı; göldeki yansıması trenin yansıması gibi soluk bir ters kopya.
    component DisMotor: Item {
        id: dm
        property bool yansima: false
        readonly property real eh: root.height
        readonly property real ox: hayatKatman.x + hayat.sol * eh
        readonly property real oy: hayatKatman.y + hayat.ust * eh
        visible: hayat.motorDisarda && hayat.motorOpak > 0.01
        opacity: yansima ? 0.35 : 1
        transform: Scale { origin.y: root.yM * root.height; yScale: dm.yansima ? -0.8 : 1 }
        Motor {
            x: dm.ox + hayat.motorX * dm.eh; y: dm.oy + (hayat.yer(hayat.motorX) + 0.0004) * dm.eh
            eh: dm.eh; t: hayat.zaman
            yon: hayat.motorYon
            far: hayat.motorFar && !dm.yansima
            kizak: hayat.motorKizak; yuk: hayat.motorYuk
            titre: hayat.motorBinili ? 1 : 0
            govde: hayat.carp(hayat.karis(Qt.rgba(0.50, 0.27, 0.29, 1), Qt.rgba(0.24, 0.14, 0.16, 1), hayat.gece), hayat.parlak)
            koyu: hayat.carp(Qt.rgba(0.10, 0.11, 0.13, 1), hayat.parlak)
            metal: hayat.carp(hayat.karis(Qt.rgba(0.50, 0.54, 0.60, 1), Qt.rgba(0.28, 0.31, 0.36, 1), hayat.gece), hayat.parlak)
            tahta: hayat.odunRenk
        }
        Adam {
            visible: hayat.motorBinili && hayat.adamOpak > 0.01
            x: dm.ox + hayat.adamX * dm.eh; y: dm.oy + hayat.adamY * dm.eh
            boyPx: hayat.boy * dm.eh
            yon: hayat.yon
            poz: hayat.poz
            faz: hayat.pozT
            nod: hayat.nod
            oturma: hayat.oturma
            renk: hayat.siluet
            bere: hayat.carp(hayat.karis(Qt.rgba(0.75, 0.38, 0.42, 1), Qt.rgba(0.36, 0.17, 0.20, 1), hayat.gece), hayat.parlak)
            tahta: hayat.odunRenk; gece: hayat.gece; parlak: hayat.parlak
            metal: hayat.carp(hayat.karis(Qt.rgba(0.55, 0.60, 0.66, 1), Qt.rgba(0.30, 0.33, 0.38, 1), hayat.gece), hayat.parlak)
        }
    }
    DisMotor { yansima: true }
    DisMotor {}

    // 5d) v6: sağdaki büyük ön plan çamları bir kez daha, yalnızca kıyı bandında: kıyıdan geçen tilki,
    // geyik ve kar motoru çamların arkasından geçsin diye (önbellekte, dakikada en çok bir kez çizilir)
    Item {
        id: onCamKatman
        readonly property real b0: root.yH - 0.080
        readonly property real b1: root.yM + 0.030
        readonly property real x0: 0.80
        x: root.width * x0; y: root.height * b0
        width: root.width * (1 - x0); height: root.height * (b1 - b0)
        layer.enabled: true
        layer.smooth: true
        ShaderEffect {
            anchors.fill: parent
            property real aspect: root.aspect
            property real gece: root.gece
            property real bulut: root.bulutK
            property real parlak: root.parlak
            property real px: root.height > 0 ? 1.0 / (root.height * root.dpr) : 0.001
            property real yH: root.yH
            property real cabX: root.cabX
            property real bandY0: onCamKatman.b0
            property real bandY1: onCamKatman.b1
            property real yalnizOrman: 2
            property real bandX0: onCamKatman.x0
            property real bandX1: 1
            property real yiginDagik: 0
            property vector4d mevA: root.mevA
            property vector4d mevB: root.mevB
            property var onCamTex: resimOnCam; property var ormanTex: resimOrman; property var kulubeTex: resimKulube
            fragmentShader: Qt.resolvedUrl("shaders/land.frag.qsb")
        }
    }

    // v8.3: baykuşların ayıyı izlemesi
    BaykusBakis {
        id: agacBakis
        ayi: ayi; yon: 1; menzil: root.height * 0.11; bakmaYeri: root.height * 0.055
        oturuyor: root.hayatAcik && hayat.baykusDurum === "dal" && hayat.baykusOpak > 0.9
        px: root.cabX * root.width + hayat.baykusX * root.height
    }
    BaykusBakis {
        id: karBakis
        ayi: ayi; yon: kuslar.bkYon; menzil: root.width * 0.30; bakmaYeri: root.width * 0.16
        oturuyor: kuslar.baykusOturuyor
        px: kuslar.bkX
    }

    // 5e) v7: ayı (kulübe derinliğindeki kısmı canlıların arasında, ön plandaki kısmı burada, tabelanın arkasında)
    AyiOlayi {
        id: ayi
        anchors.fill: parent
        hayat: hayat
        canlilar: canlilar
        sincap: sincap
        tabela: root.tabelaAcik ? tabela : null
        tabelaVar: root.tabelaAcik
        onKedi: onKedi
        uzakYer: canlilar
        uzakOnYer: ayiOnYeri
        patiYer: root.tabelaAcik ? tabela.ayiYeri : ayiPatiYeri
        karYer: ayiKarYeri
        cabX: root.cabX
        yM: root.yM
        gece: root.gece
        parlak: root.parlak
        muzik: root.muzikCalar || root.sozCalar
        nabiz: root.muzikNabiz
        ayNokta: Qt.point(root.ayXf, root.ayYf)
        test: root.denAyi || root.testCanli === "ayi"
        testBinis: root.denBinis || root.vitrinAcik
        bakislar: [agacBakis, karBakis]
        mev: root.mevAd; karK: root.mev.kar; agacKar: root.mev.agacKar
    }

    // 5f) v7.2: sağ alttaki büyük çamlar bir kez daha, bu kez tam boylarıyla: ön plandaki ayı ve izleri
    // çamların arkasından geçsin (v7'de önlerinden geçip havada yürüyor gibi görünüyordu). Önbellekte.
    Item {
        id: onCamAltKatman
        readonly property real b0: 0.36
        readonly property real b1: 1.0
        readonly property real x0: 0.80
        x: root.width * x0; y: root.height * b0
        width: root.width * (1 - x0); height: root.height * (b1 - b0)
        layer.enabled: true
        layer.smooth: true
        ShaderEffect {
            anchors.fill: parent
            property real aspect: root.aspect
            property real gece: root.gece
            property real bulut: root.bulutK
            property real parlak: root.parlak
            property real px: root.height > 0 ? 1.0 / (root.height * root.dpr) : 0.001
            property real yH: root.yH
            property real cabX: root.cabX
            property real bandY0: onCamAltKatman.b0
            property real bandY1: onCamAltKatman.b1
            property real yalnizOrman: 2
            property real bandX0: onCamAltKatman.x0
            property real bandX1: 1
            property real yiginDagik: 0
            property vector4d mevA: root.mevA
            property vector4d mevB: root.mevB
            property var onCamTex: resimOnCam; property var ormanTex: resimOrman; property var kulubeTex: resimKulube
            fragmentShader: Qt.resolvedUrl("shaders/land.frag.qsb")
        }
    }

    Item { id: ayiKarYeri; anchors.fill: parent }      // v7.2: ayının çamdan döktüğü kar, çamların önünde

    // v8: mevsimlik süsler (ateş böcekleri, sonbahar yaprakları, sabah sisi, bahar sağanağı, gökkuşağı, ilk kar)
    Mevsimlik {
        id: mevsimlik
        anchors.fill: parent
        mev: root.mev
        t: root.t
        gece: root.gece
        parlak: root.parlak
        bulut: root.bulutK
        yH: root.yH; yM: root.yM
        saat: root.gunSaati
        dogusSaat: root.dogusSaati
        yagis: root.yagisTur
        gercekYagis: root.gercekYagis !== ""
        seyrek: bosta.bosta60 ? 2 : 1
        sisYer: sisYeri
        testAtesBocegi: root.testAtesBocegi
        testSis: root.testSis
    }
    property bool testAtesBocegi: false     // yalnızca önizleme
    property bool testSis: false
    // günün saati (0..24) ve gün doğumunun saati: sis için
    property real gunSaati: 12
    Timer { interval: 60000; running: true; repeat: true; triggeredOnStart: true
            onTriggered: { var d = new Date(); root.gunSaati = root.sabitSaat >= 0 ? root.sabitSaat : d.getHours() + d.getMinutes() / 60; } }
    readonly property real dogusSaati: {
        if (dogus <= 0) return 6.75;
        var d = new Date(dogus); return d.getHours() + d.getMinutes() / 60;
    }

    // 6) ön plandaki tabela (sistem bilgisi + VPN feneri)
    Tabela {
        id: tabela
        z: 1
        visible: root.tabelaAcik
        calis: root.live && root.tabelaUyandi && root.tabelaAcik
        eh: root.height
        x: root.width * 0.085
        y: root.height * 0.958 - height
        gece: root.gece
        parlak: root.parlak
        t: root.t
        karK: root.mev.kar; zeminRenk: root.zeminRenk; ing: root.ing
    }

    // v7: ayının tahtaya dayadığı patiler tabelanın önünde
    Item { id: ayiPatiYeri; anchors.fill: parent; z: 1.05 }
    // v7: on dakikadır dokunulmayınca kedi tabelanın üstünde uyur
    OnKedi {
        id: onKedi
        anchors.fill: parent
        z: 1.2
        hayat: hayat
        tabela: tabela
        tabelaVar: root.tabelaAcik && root.hayatAcik
        bosta: bosta.bosta10
        gece: root.gece
        parlak: root.parlak
    }

    // 7) şarkı sözleri: oynatıcı (MPRIS) ve söz deposu (LRCLIB, diskte önbellek; Senkron Sözler ile ortak)
    PlayerBackend {
        id: oynaticiOku
        preferred: root.oynatici
        active: root.sozAcik && root.live && root.sozUyandi
        kendiSaati: false
    }
    LyricsStore {
        id: sozDeposu
        apiBase: root.sozSunucu
    }
    function sozAra() {
        if (!oynaticiOku.hasPlayer || !oynaticiOku.title) { sozDeposu.clear(); return; }
        sozDeposu.request({ title: oynaticiOku.title, artist: oynaticiOku.artist, firstArtist: oynaticiOku.firstArtist,
                            album: oynaticiOku.album, durationSec: oynaticiOku.lengthMs / 1000 }, false);
    }
    Timer { id: sozGecikme; interval: 700; onTriggered: root.sozAra() }
    Connections {
        target: oynaticiOku
        function onTrackKeyChanged() { sozGecikme.restart(); }
    }
    property real sarkiMs: 0
    // ses servisi kapalıysa oynatıcının "çalıyor" demesine güven
    readonly property bool sozCalar: sozAcik && oynaticiOku.playing && (muzikCalar || !sesVar)
    function sarkiSaati() {
        if (!oynaticiOku.hasPlayer) return;
        var p = oynaticiOku.basePos + (oynaticiOku.playing ? Date.now() - oynaticiOku.baseAt : 0);
        if (oynaticiOku.lengthMs > 0) p = Math.min(p, oynaticiOku.lengthMs);
        sarkiMs = Math.max(0, p);
    }
    // sözlerin okunduğu yer: gölün ortası; adam göl kıyısında gökyüzüne bakıyorsa tam önündeki su
    readonly property real kaynakX: hayatKatman.x + hayat.kaynakX
    readonly property real kaynakY: hayatKatman.y + hayat.kaynakY
    property real hedefX: hayat.golde ? Math.max(width * 0.33, Math.min(width * 0.66, kaynakX + width * 0.125)) : width * 0.535
    property real hedefY: hayat.golde ? height * 0.728 : height * 0.752
    Behavior on hedefX { NumberAnimation { duration: 1800; easing.type: Easing.InOutQuad } }
    Behavior on hedefY { NumberAnimation { duration: 1800; easing.type: Easing.InOutQuad } }
    Sozler {
        anchors.fill: parent
        lines: sozDeposu.lines
        senkron: sozDeposu.synced
        ms: root.sarkiMs + root.sozKaydirma + sozDeposu.songOffset
        calar: root.sozCalar
        hedefX: root.hedefX
        hedefY: root.hedefY
        nabiz: root.muzikNabiz
        t: root.t
    }

    // 7b) sağ öndeki küçük çit: çalan şarkının adı ve sanatçısı
    Cit {
        id: cit
        visible: root.sozAcik
        eh: root.height
        x: root.width * 0.655
        y: root.height * 0.962 - height
        gece: root.gece
        parlak: root.parlak
        calar: root.sozCalar
        calis: root.live
        baslik: oynaticiOku.title
        sanatci: oynaticiOku.artist
        karK: root.mev.kar; zemin: root.zeminRenk; ing: root.ing
    }

    // 7c) v6: sincap (çamdan iner, çitte, dock'ta ve tabelada gezer). Tabelanın arkasına geçerken
    // tabelanın altına (z 0,5), başka zaman üstüne (z 1,5) çizilir; kar hep en üstte.
    SincapOlayi {
        id: sincap
        anchors.fill: parent
        z: arkada ? 0.5 : 1.5
        gece: root.gece
        parlak: root.parlak
        t: root.t
        nabiz: root.muzikNabiz
        muzik: root.muzikCalar || root.sozCalar
        karYagiyor: root.yagisTur === "kar"
        kediDisarida: hayat.kediMod !== "ic" && hayat.kediOpak > 0.5
        test: root.denSincap || root.testSincap
        tabela: tabela
        cit: cit
        tabelaVar: root.tabelaAcik
        citVar: root.sozAcik
        tohum: root.testTohum
        bosta: bosta.bosta10
        mev: root.mevAd; karK: root.mev.kar; agacKar: root.mev.agacKar; zeminRenk: root.zeminRenk
        testGom: root.denGom || root.vitrinAcik
    }
    // v7: kuşlar (çit, dock, karga, kazlar, kartal)
    Kuslar {
        id: kuslar
        anchors.fill: parent
        z: 1.6
        hayat: hayat
        cit: cit
        citVar: root.sozAcik
        sincap: sincap
        onKedi: onKedi
        ayi: ayi
        yansimaYer: kusYansimaYeri
        gece: root.gece
        parlak: root.parlak
        nabiz: root.muzikNabiz
        muzik: root.muzikCalar || root.sozCalar
        seyrek: bosta.bosta60 ? 2 : 1
        durdur: canlilar.olay === "ayi"
        bakis: karBakis
        yM: root.yM
        test: root.testKus !== "" ? root.testKus : root.denKus
        elle: root.vitrinAcik
        mev: root.mevAd
        tabela: root.tabelaAcik ? tabela : null
    }
    Repeater {
        id: vitrinKus
        model: root.vitrinEkSay > 0 ? 1 : 0
        Kuslar {
            anchors.fill: parent
            z: 1.6
            elle: true
            hayat: root.vHayat
            cit: root.vCit
            citVar: root.sozAcik
            sincap: root.vSincap
            onKedi: root.vOnKedi
            ayi: root.vAyi
            yansimaYer: kusYansimaYeri
            gece: root.gece
            parlak: root.parlak
            nabiz: root.muzikNabiz
            muzik: root.muzikCalar || root.sozCalar
            yM: root.yM
            mev: root.mevAd
            tabela: root.vTabela
        }
    }

    // ---------- v7.1: vitrin modu (2 dakikalık gösteri, arkadaşına video çekmek için) ----------
    // Gece, açık gök, tam kuzey ışığı. Olaylar sırayla girer, bir öncekinin bitmesini beklemez; gökyüzü,
    // kıyı ve ön plan ayrı ayrı kullanıldığı için üst üste binmez. Sonunda sahne kendiliğinden normale döner.
    property bool vitrinAcik: false
    // tekrarlayıcının içindeki kopyalar kendi aynı adlı özelliklerini görmesin diye
    readonly property var vHayat: hayat
    readonly property var vCit: cit
    readonly property var vSincap: sincap
    readonly property var vOnKedi: onKedi
    readonly property var vAyi: ayi
    readonly property var vTabela: root.tabelaAcik ? tabela : null
    property real vitrinT: 0
    property int vitrinEkSay: 0
    property var vitrinPlan: []
    property int vitrinI: 0
    readonly property real vitrinSure: 120
    function vek(i) { return i < vitrinEk.count ? vitrinEk.itemAt(i) : null; }
    function vkus() { return vitrinKus.count > 0 ? vitrinKus.itemAt(0) : null; }
    function vcanli(i, ad) { var c = vek(i); if (!c || c.olay !== "") return false; c.basla(ad); return true; }
    function vitrinBasla() {
        // sahnede yarım kalanları toparla, temiz başlasın
        if (canlilar.olay !== "" && canlilar.olay !== "ayi") canlilar.bitir();
        if (kuslar.olay !== "") kuslar.bitir();
        gosteriSaat = 23; gosteriAcik = true;
        vitrinEkSay = 5; vitrinT = 0; vitrinI = 0;
        var ma = mev.ad;
        vitrinPlan = [
            // v8: ilk kuş mevsime göre: baharda ve sonbaharda kazlar (sonbaharda turnalar), kışın kar baykuşu, yazın gölde kazlar
            [1,   function () { if (kuslar.olay !== "") return false;
                                if (ma === "kis") kuslar.basla("karBaykusu"); else if (ma === "son") kuslar.basla("turna");
                                else if (ma === "yaz") return root.vcanli(3, "kazYuz"); else kuslar.basla("kaz"); }],
            [3,   function () { var k = root.vkus(); if (!k || k.olay !== "") return false; k.basla("sakrak"); }],   // çitte şakraklar
            [6,   function () { return root.vcanli(0, "yildiz"); }],
            [12,  function () { return root.vcanli(1, "samur"); }],
            [17,  function () { if (canlilar.olay !== "" || sincap.olay) return false; canlilar.vitrinAyi(); }],  // ayı: şakraklar kaçar, sincap sırtına biner, tabela
            [22,  function () { hayat.hemenBasla("kedi"); }],
            [26,  function () { return root.vcanli(0, "kurt"); }],
            [44,  function () { return root.vcanli(2, "vasak"); }],
            [56,  function () { hayat.kargaGelsin(); }],
            [62,  function () { if (kuslar.olay !== "") return false; kuslar.basla("dockKus"); }],
            [66,  function () { if (root.sozCalar) ayBalon.zorla(); }],
            [70,  function () { if (canlilar.olay !== "") return false;      // ayı gidene kadar bekler
                                root.denPaket = true; hayat.paketHedef = 8;
                                canlilar.paketBekleyen = Math.max(2, Math.min(3, 8 - hayat.paketSay)); canlilar.basla("tren"); }],
            [76,  function () { if (sincap.olay) return false; sincap.basla(); }],               // sincap çitten dock'a
            [80,  function () { return root.vcanli(2, "yildiz"); }],
            [86,  function () { return root.vcanli(1, "penguen"); }],
            [94,  function () { return root.vcanli(0, "tavsan"); }],
            [106, function () { return root.vcanli(2, "yildiz"); }]
        ];
        // v8: mevsimin konukları
        var ek = ma === "yaz" ? [[8, function () { return root.vcanli(4, "dalgic"); }], [40, function () { hayat.kirpiTest = true; }],
                                 [82, function () { return root.vcanli(3, "kunduz"); }]]
               : ma === "ilk" ? [[8, function () { return root.vcanli(3, "tilkiYavru"); }], [60, function () { return root.vcanli(4, "kazYuz") && false; }]]
               : ma === "son" ? [[8, function () { return root.vcanli(3, "mus"); }], [40, function () { mevsimlik.testBasla("ruzgar"); }],
                                 [64, function () { if (kuslar.olay !== "") return false; kuslar.basla("kaz"); }], [96, function () { mevsimlik.testBasla("ruzgar"); }]]
               : [];
        if (ma === "ilk") ek.pop();
        var p = vitrinPlan.concat(ek);
        p.sort(function (a, b) { return a[0] - b[0]; });
        vitrinPlan = p;
        vitrinAcik = true;
    }
    function vitrinIlerle(dt) {
        if (!vitrinAcik) {
            // vitrin bitti; ek kopyalar ellerindeki işi bitirince kaldırılır
            if (vitrinEkSay > 0) {
                var bos = true;
                for (var i = 0; i < vitrinEk.count; i++) { var c = vitrinEk.itemAt(i); if (c && c.hareketli) bos = false; }
                var k = vkus(); if (k && k.hareketli) bos = false;
                if (bos) vitrinEkSay = 0;
            }
            return;
        }
        vitrinT += dt;
        while (vitrinI < vitrinPlan.length && vitrinPlan[vitrinI][0] <= vitrinT) {
            var sonuc = true;
            try { sonuc = vitrinPlan[vitrinI][1](); } catch (e) { console.warn("NordGece: vitrin adımı:", e); }
            // false: yer henüz boş değil, biraz bekle (en çok 15 sn), sonraki adımlar sırasını bozmadan gelir
            if (sonuc === false && vitrinT < vitrinPlan[vitrinI][0] + 15) {
                var p = vitrinPlan.slice(), bekleyen = p.splice(vitrinI, 1)[0];
                bekleyen = [vitrinT + 1, bekleyen[1]];
                var j = vitrinI;
                while (j < p.length && p[j][0] <= bekleyen[0]) j++;
                p.splice(j, 0, bekleyen);
                vitrinPlan = p;
                continue;
            }
            vitrinI++;
        }
        if (vitrinT >= vitrinSure) vitrinBitir();
    }
    function vitrinBitir() {
        vitrinAcik = false;
        gosteriSaat = -1; gosteriAcik = false;
        if (denPaket) { denPaket = false; paketKarar(guncellemeSay >= 0 ? guncellemeSay : 0); }
        console.log("NordGece: vitrin bitti");
    }
    property string testKus: ""          // yalnızca önizleme
    property bool testSincap: false      // yalnızca önizleme
    property int testTohum: 0            // yalnızca önizleme: sincabın rastgeleliği tohumlu

    // 8) kar
    Yagis {
        z: 2
        anchors.fill: parent
        tur: root.yagisTur
        calis: root.live
        t: root.t
        renk: "#d8dee9"
        visible: tur !== ""
    }
}
