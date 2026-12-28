import QtQuick
import QtQuick.LocalStorage
import "Etkinlikler.js" as E

// Kulübedeki hayat: yaşayan lamba (oda oda gezen ışık, perdede geçen gölge), şömine titremesi, bacadan
// duman, kapı ve arada dışarı çıkıp bir iş yapan adam (Etkinlikler.js), karda sönen ayak izleri.
// v3: adam gece bekçisi, hiç uyumaz; gece ışığı hiç sönmez (iki pencere birden kararmaz).
// Müzik çalarken içerideyse şarkı söyler: perdedeki gölgesi vuruşla sallanır, pencere ışığı vuruşla atar.
// Dışarıdaysa balta, kürek ve süpürge darbeleri vuruşa denk gelir, durup bakarken başını sallar.
// v4: kedi (pencerede oturur, adamla dışarı çıkar), kuru ağaçta baykuş, kardan adam (birkaç gecede
// tamamlanır, diskte saklanır), ateş çukuru, verandada sandalye, kızak tepesi, buzda olta deliği,
// teleskop ve kar motosikleti (gidip 3-5 dakika sonra yükle döner).
// v7: kulübenin duvarındakiler (pencereler, kapı, duman, çatıdaki karga) ayrı bir katmanda çizilir
// (arkaYer); kıyıdan geçen hayvanlar o katmanın önünden, adamın ve eşyaların arkasından geçer
// (v6'da geyik kapının arkasında kalıyordu). Yeni: kuşlara yem serpme, karga, güncelleme paketleri,
// ayının devirdiği odun yığını, ayıya sosis atma, ninni modu (gece ateş başında yavaş gitar).
// Bu öğe kulübenin çevresini kaplayan küçük bir katmandır; göl onu da yansıtır.
// İçerideki "o" noktası kulübenin tabanının ortasıdır; her şey ekran yüksekliği (U) biriminde çizilir.
Item {
    id: h

    // ---- girişler ----
    property real eh: 1000                 // ekran yüksekliği (piksel)
    property real gece: 1
    property real parlak: 1
    property bool acik: true              // kulübe hayatı açık mı (kapalıysa yalnızca akşam lambası ve duman)
    property int siklik: 1                // 0 sık, 1 normal, 2 seyrek
    property bool kar: false              // kar yağıyor mu
    property real nabiz: 0                // müzik vuruşu (şömine, pencere ışığı)
    property bool muzik: false            // müzik çalıyor mu (şarkı söyleme, ritim)
    property real testSaat: -1            // önizleme: saati sabitle (0..24)
    property string testEtkinlik: ""      // önizleme: bu işi hemen başlat
    // ---- v8: mevsim (main.qml verir) ----
    property string mev: "kis"            // kis, ilk, yaz, son
    property real karK: 1                 // yerdeki kar
    property real agacKar: 1              // çatıdaki, ağaçtaki kar
    property real buzK: 1                 // kıyının buzu (balık deliği); azalınca iskele ve kayık görünür
    property real yesilK: 0
    property real sariK: 0
    property real camurK: 0
    property real yaprakK: 0
    property color zeminRenk: "#5a6050"   // karsız yerin rengi
    readonly property real buzGor: Math.max(0, Math.min(1, (buzK - 0.35) / 0.30))
    readonly property real iskeleGor: 1 - buzGor
    readonly property bool iskeleAcik: iskeleGor > 0.5
    readonly property real karGor: Math.max(0, Math.min(1, (karK - 0.30) / 0.35))
    readonly property color yerRenk: karis(zeminRenk, karRenk, karGor)
    readonly property real sol: 0.19      // o noktasının öğe içindeki yeri (birim)
    readonly property real ust: 0.17
    width: eh * 0.43; height: eh * 0.19

    // zemin: kulübenin önü düz; uzaklaştıkça göl kıyısındaki kar şeridine iner (kara katmanıyla aynı eğri)
    function yer(x) { return Math.min(yG, 0.001 + 0.0095 * Math.exp(-Math.pow((x - 0.012) / 0.115, 4)) - 0.0015); }
    // kızak tepesi (sol)
    function tepe(x) { var q = (x - E.TEPE) / 0.026; return q * q < 1 ? 0.010 * (1 - q * q) : 0; }
    function zemin(x) {
        if (iskeleAcik && x > E.ISKELE_BAS - 0.002 && x <= E.ISKELE_UC + 0.0005) return E.ISKELE_Y;   // v8: iskelenin tahtası
        return yer(x) - tepe(x);
    }

    // ---- çıkışlar ----
    readonly property bool hareketli: (disarida && !uzakta) || kizVar || kapiAcik > 0.001 || parcaModel.count > 0
                                      || (kediMod !== "ic" && kediMod !== "uzakta")
                                      || yemDurum !== "yok" || kargaDurum !== "yok" || paketBelir < 1
                                      || baykusDurum === "gidiyor" || baykusDurum === "geliyor"
                                      || kirpiDurum !== "yok" || kakanDurum !== "yok" || halkaModel.count > 0
    property real pencereIsik: 0          // alt pencerenin parlaklığı (hale ve göldeki şerit için)
    // şarkı sözlerinin çıktığı yer (bu öğenin içinde, piksel): içerideyse pencere, dışarıdaysa adamın başı
    readonly property bool sesDisarida: disarida && adamOpak > 0.5 && !(motorBinili && motorDisarda)
    readonly property real kaynakX: sesDisarida ? (sol + adamX + yon * 0.002) * eh : (sol + pen.x + pen.width / 2) * eh
    readonly property real kaynakY: sesDisarida ? (ust + adamY - boy * 0.92) * eh : (ust + pen.y + pen.height * 0.45) * eh
    // göl kıyısında durmuş gökyüzüne bakıyor mu (sözler önündeki suda açılır)
    readonly property bool golde: disarida && etkinlikAdi === "gol" && Math.abs(adamX - E.GOL) < 0.004 && adamOpak > 0.5

    // ---- sabit yerler (birim) ----
    readonly property real yG: 0.0045                 // kulübenin önündeki zemin (taban çizgisinin altı)
    readonly property real boy: 0.0235                // adamın boyu
    readonly property rect pen: Qt.rect(-0.0156 - 0.00845, -0.0208 - 0.00975, 0.0169, 0.0195)
    readonly property rect catiPen: Qt.rect(-0.0052, -0.0494 - 0.00585, 0.0104, 0.0117)
    readonly property rect kapi: Qt.rect(0.0104, -0.0273, 0.0130, 0.0273)
    readonly property point baca: Qt.point(0.0189, -0.0820)

    // ---- saat ----
    property real zaman: 0                // kendi saati (sn, gerçek zaman)

    // ---- müziğin vuruş saati ----
    property real vurusAralik: 0.5        // iki vuruş arası (sn), ortalama
    property real sonVuru: -10
    property int vuruSay: 0
    readonly property bool ritim: muzik && zaman - sonVuru < 2.0
    readonly property real vuruFaz: Math.max(0, Math.min(0.999, (zaman - sonVuru) / vurusAralik))
    readonly property real nod: ritim ? Math.exp(-(zaman - sonVuru) / 0.16) : 0
    function vuru() {
        var a = zaman - sonVuru;
        if (a > 0.25 && a < 1.5) vurusAralik += (a - vurusAralik) * 0.25;
        sonVuru = zaman;
        vuruSay++;
    }
    function rnd() { return Math.random(); }

    // ---- renkler ----
    function karis(c1, c2, k) { return Qt.rgba(c1.r + (c2.r - c1.r) * k, c1.g + (c2.g - c1.g) * k, c1.b + (c2.b - c1.b) * k, 1); }
    function carp(c, k) { return Qt.rgba(Math.min(1, c.r * k), Math.min(1, c.g * k), Math.min(1, c.b * k), 1); }
    readonly property color sicak: "#ebcb8b"
    readonly property color camRenk: carp(karis(Qt.rgba(0.30, 0.34, 0.42, 1), Qt.rgba(0.07, 0.08, 0.10, 1), gece), parlak)
    readonly property color ahsap: carp(karis(Qt.rgba(0.33, 0.31, 0.33, 1), Qt.rgba(0.16, 0.15, 0.17, 1), gece), parlak)
    readonly property color siluet: carp(karis(Qt.rgba(0.21, 0.23, 0.28, 1), Qt.rgba(0.065, 0.075, 0.095, 1), gece), parlak)
    readonly property color karRenk: carp(karis(Qt.rgba(0.925, 0.937, 0.957, 1), Qt.rgba(0.47, 0.52, 0.61, 1), gece), parlak)
    readonly property color pervaz: carp(karis(Qt.rgba(0.70, 0.69, 0.66, 1), Qt.rgba(0.29, 0.295, 0.33, 1), gece), parlak)      // v8.3: pencere kayıtları
    readonly property color kapiRenk: carp(karis(Qt.rgba(0.44, 0.195, 0.185, 1), Qt.rgba(0.185, 0.085, 0.092, 1), gece), parlak)
    readonly property color bereRenk: carp(karis(Qt.rgba(0.75, 0.38, 0.42, 1), Qt.rgba(0.36, 0.17, 0.20, 1), gece), parlak)
    readonly property color odunRenk: carp(karis(Qt.rgba(0.55, 0.45, 0.36, 1), Qt.rgba(0.30, 0.25, 0.21, 1), gece), parlak)
    function pencereRengi(k) { return karis(camRenk, carp(sicak, (0.60 + 0.55 * k) * parlak), Math.min(1, k * 1.15)); }

    // =====================================================================
    // Evin içi: lambalar ve şömine
    // =====================================================================
    property real lambaAlt: 0             // alt kat (oturma odası, şömine)
    property real lambaUst: 0             // çatı katı (yatak odası)
    property real ates: 1                 // şömine (duman da buna bağlı)
    property real titreme: 0
    property real hedefAlt: 0
    property real hedefUst: 0
    property real hedefAtes: 1
    property bool uyuyor: false
    property real ustKatBitis: -1         // adamın kısa bir süre yukarı çıktığı an (oda gezme)
    property real sonrakiGezme: 90

    function gunTohum(gun) { var x = Math.sin(gun * 91.7 + 13.1) * 43758.5453; return x - Math.floor(x); }
    function evHesapla() {
        // v8: kar çekilince kardan adam erir; kar gelince sonbaharın yaprak yığını kaybolur
        if (karK < 0.35 && kardanAsama > 0) { kardanAsama = 0; kardanYaz(); }
        if (karK > 0.6 && yaprakYigin > 0) { yaprakYigin = 0; yaprakYaz(); }
        if (mev !== "son" && mev !== "kis" && yaprakYigin > 0) { yaprakYigin = 0; yaprakYaz(); }
        var simdi = new Date();
        var hr = testSaat >= 0 ? testSaat : simdi.getHours() + simdi.getMinutes() / 60;
        var karanlik = Math.max(0, Math.min(1, (h.gece - 0.25) / 0.35));
        uyuyor = false;
        hedefAtes = 1;
        if (!h.acik) { hedefAlt = karanlik; hedefUst = karanlik * 0.62; return; }
        // gece bekçisi: hiç uyumaz. Gece yarısından sonra lamba biraz kısılır ama hiç sönmez,
        // çatı katında da hep hafif bir ışık kalır.
        var kis = (hr >= 0 && hr < 5) ? 0.82 : 1.0;
        hedefAlt = karanlik * kis;
        hedefUst = karanlik * 0.62;
        if (h.ninni) { hedefAlt *= 0.55; hedefUst *= 0.45; }   // v7: ninni modu: ışıklar kısılır
        if (zaman < ustKatBitis) { hedefUst = karanlik * 0.8; hedefAlt = karanlik * kis * 0.5; }
    }

    // =====================================================================
    // Perdede gölge
    // =====================================================================
    property int golgeDurum: 0            // 0 yok, 1 geçiyor, 2 oturuyor, 3 şarkı söylüyor
    property real golgeT: 0
    property real golgeSure: 3
    property int golgeYon: 1
    property real sonrakiGolge: 20
    readonly property real golgeX: golgeDurum === 1 ? (golgeYon > 0 ? -0.35 + 1.7 * golgeT / golgeSure : 1.35 - 1.7 * golgeT / golgeSure)
                                 : golgeDurum === 3 ? 0.5 + 0.11 * Math.sin(Math.PI * (vuruSay + vuruFaz) / 2)
                                 : 0.28 + 0.02 * Math.sin(zaman * 0.5)
    readonly property real golgeA: golgeDurum === 1 ? 0.62
                                 : golgeDurum === 3 ? 0.78 * Math.min(1, golgeT / 0.8)
                                 : golgeDurum === 2 ? 0.55 * Math.min(1, golgeT / 1.5, (golgeSure - golgeT) / 1.5) : 0
    readonly property real golgeYukari: golgeDurum === 3 ? 0.30 - 0.05 * nod : (golgeDurum === 2 ? 0.42 : 0.22)

    // =====================================================================
    // Dışarı çıkan adam
    // =====================================================================
    property bool disarida: false
    property var adimlar: []
    property int ai: 0
    property real adimT: 0
    property real adimBas: 0              // adımın başladığı x
    property real adamX: E.KAPI
    property real adamY: 0                // tabana göre (aşağı +)
    property real adamOpak: 0
    property int yon: 1
    property string poz: "dur"
    property real pozT: 0
    property string alet: ""
    property bool tasiyor: false
    property bool fenerElde: false
    property bool fenerYerde: false
    property real fenerX: 0
    property int kutukDurum: 0            // 0 yok, 1 kütükte odun, 2 yarıldı
    property bool baltaKutukte: true
    property real kapiAcik: 0
    property real kapiHedef: 0
    property real sonrakiCikis: 25 + Math.random() * 30
    property real izSay: 0
    property int izTaraf: 1
    property string etkinlikAdi: ""
    property int vuruk: 0                 // bu adımda kaç darbe vurdu
    property int sonVuruSay: 0
    property real vurukZaman: 0

    // ---- v4: yeni durumlar ----
    property real oturma: 0.23            // oturma pozlarında oturağın yüksekliği (adamın boyu biriminde)
    property string tasiTur: "odun"
    // kedi
    property string kediMod: "ic"         // ic, takip, oyna, karsila, gir
    property bool kediPencerede: true
    property real kediSonraki: 150
    property real kediX: E.KAPI
    property real kediYon: 1
    property real kediOpak: 0
    property string kediPoz: "otur"
    property real kediZipY: 0
    property real kediT: 0
    property bool kediYuruyor: false      // v7
    property real kediHiz: 0              // v7: kalkarken yavaşça hızlanır
    // baykuş
    property string baykusDurum: "dal"    // dal, gidiyor, yok, geliyor
    property real baykusT: 0
    property real baykusSonraki: 300 + Math.random() * 300
    readonly property point baykusDal: Qt.point(E.AGAC + 0.0118, zemin(E.AGAC) - 0.0424)   // v8.1: dalın üstüne basar (v8'de altında asılı duruyordu)
    property real baykusX: baykusDal.x
    property real baykusY: baykusDal.y
    property real baykusOpak: 1
    // kardan adam (aşama diskte saklanır)
    property int kardanAsama: 0
    property real kardanBelir: 1
    property var db: null
    // ateş çukuru, teleskop, kızak
    property real atesGuc: 0
    property real atesHedef: 0
    property bool teleskopKurulu: false
    property real teleskopX: 0
    property real kizakX: E.KIZAK_SON
    property bool kizakBinili: false
    property bool kizakCekili: false
    property bool kediEslik: false
    // v5: misafir arkadaş (ara sıra ziyarete gelir, birlikte mangal yapıp yerler)
    property bool kizVar: false
    property real kizX: 0.235
    property real kizY: yG
    property real kizHedef: 0.235
    property int kizYon: -1
    property int kizIstekYon: -1
    property string kizPoz: "dur"
    property string kizIstek: "dur"
    property real kizPozT: 0
    property real kizOturma: 0.15
    property string kizAlet: ""
    property bool kizGidiyor: false
    readonly property bool kizVardi: kizVar && Math.abs(kizX - kizHedef) < 0.0008
    readonly property real kizOpak: kizVar ? Math.max(0, Math.min(1, (0.215 - kizX) / 0.035)) : 0
    property bool mangal: false
    // kar motosikleti
    property real motorX: E.MOTOR
    property int motorYon: 1
    property bool motorFar: false
    property bool motorKizak: false
    property bool motorYuk: false
    property bool motorBinili: false
    property bool uzakta: false
    // v6: motor ekranın sağ kenarına kadar sürer, orada kaybolmaz; dönerken de oradan gelir.
    // sagKenar: ekranın sağ kenarının biraz dışı (kulübenin tabanına göre, U biriminde; main.qml verir).
    // Bu katmanın sağ kenarını (0,205) geçince motor ile adam main.qml'deki dış katmanda çizilir.
    property real sagKenar: 1.5
    readonly property real atesX: E.ATES      // v6: ateş çukuru (göldeki parıltı için)
    readonly property real icSinir: 0.205
    readonly property bool motorDisarda: motorX > icSinir
    readonly property real motorOpak: motorX > sagKenar - 0.01 ? 0 : 1

    // ---- v7 ----
    property Item arkaYer: null           // duvardakilerin çizileceği katman (main.qml verir; yoksa burada)
    property Item ucusYeri: null          // v8.1: baykuş uçarken buraya çizilir (kulübe katmanının dışına taşar)
    property bool ninni: false            // bir saattir dokunulmadı: lambalar kısılır, adam ateş başında gitar çalar
    property int paketSay: 0              // kulübenin yanında bekleyen güncelleme paketleri
    property int paketHedef: 0            // olması gereken (main.qml: bekleyen güncelleme sayısından)
    property real paketBelir: 1           // en son gelen paket yavaşça belirir
    property bool yiginDagik: false       // ayı odun yığınını devirdi
    property bool donmus: false           // ayı yakında: adam (ve misafiri) donup kalır
    property real donYonX: 0              // donunca baktığı yer (bu öğenin biriminde)
    property int izgaraYemek: 3           // mangaldaki sosisler (karga ya da ayı alabilir)
    readonly property bool kediEvde: kediMod === "ic"
    readonly property bool kediUzakta: kediMod === "uzaklas" || kediMod === "uzakta"
    // yem kuşları
    property string yemDurum: "yok"       // yok, geliyor, yerde, gidiyor
    property real yemT: 0
    property real yemX: E.YEM
    // karga
    property string kargaDurum: "yok"     // yok, geliyor, baca, cati, kapiyor, donuyor, gidiyor
    property real kargaT: 0
    property real kargaSure: 0
    property real kargaX: 0.25
    property real kargaY: -0.16
    property real kargaX0: 0
    property real kargaY0: 0
    property int kargaYon: -1
    property bool kargaSosis: false
    property real kargaGak: 0
    readonly property point kargaBaca: Qt.point(0.0192, -0.0822)
    readonly property point kargaMahya: Qt.point(-0.0030, -0.0722 - 0.0040 * agacKar)


    // ---- v8: kayık, su halkaları, yaprak yığını, kirpi, ağaçkakan, böğürtlen ----
    property real kayikX: E.KAYIK_X
    property real kayikY: E.KAYIK_Y
    property bool kayikBinili: false
    property real kurBasX: 0
    property real kurBasY: 0
    property real kurekFaz: 0
    readonly property bool kayikta: kayikBinili
    ListModel { id: halkaModel }
    function halka(x, y) { if (halkaModel.count < 14) halkaModel.append({ x0: x, y0: y, t0: zaman }); }
    property int yaprakYigin: 0
    property real yaprakBelir: 1
    function yaprakOku() {
        var d = vtAc(); if (!d) return;
        try { d.readTransaction(function (tx) { var r = tx.executeSql("SELECT v FROM kv WHERE k = 'yaprakYigin'"); if (r.rows.length > 0) yaprakYigin = Math.max(0, Math.min(4, parseInt(r.rows.item(0).v) || 0)); }); } catch (e) {}
    }
    function yaprakYaz() {
        var d = vtAc(); if (!d) return;
        try { d.transaction(function (tx) { tx.executeSql("INSERT OR REPLACE INTO kv(k, v) VALUES('yaprakYigin', ?)", [String(yaprakYigin)]); }); } catch (e) {}
    }
    // böğürtlen çalısı: yazın sonundan sonbaharın sonuna kadar meyveli; ayı gelip yer
    property int cilek: 7
    readonly property real caliGor: Math.max(0, Math.min(1, 1 - (karK - 0.25) / 0.35))
    readonly property bool caliMeyveli: (mev === "son" || (mev === "yaz" && sariK > 0.02) || yesilK > 0.85 && mev === "yaz") && karK < 0.3
    property real caliSalla: 0
    function cilekYe() { if (cilek > 0) cilek--; caliSalla = 1; }
    onMevChanged: if (mev === "yaz") cilek = 7
    // kirpi: yaz gecelerinde verandada dolaşır; adam yakına gelirse top olur
    property string kirpiDurum: "yok"     // yok, yuru, kokla, top
    property real kirpiX: -0.06
    property int kirpiYon: 1
    property real kirpiT: 0
    property real kirpiHedef: 0.07
    property real kirpiSonraki: 240 + Math.random() * 360
    property bool kirpiTest: false
    function kirpiGelsin() { if (kirpiDurum !== "yok") return; kirpiYon = Math.random() < 0.5 ? 1 : -1; kirpiX = kirpiYon > 0 ? -0.062 : 0.090; kirpiHedef = kirpiYon > 0 ? 0.095 : -0.066; kirpiDurum = "yuru"; kirpiT = 0; kirpiDur = 2 + Math.floor(Math.random() * 2); }
    property int kirpiDur: 2
    function kirpiIlerle(dt) {
        if (kirpiDurum === "yok") {
            if (mev !== "yaz" && !kirpiTest) return;
            if (!kirpiTest && h.gece < 0.65) return;
            kirpiSonraki -= dt;
            if (kirpiSonraki <= 0 || kirpiTest) { kirpiTest = false; kirpiSonraki = 900 + Math.random() * 1200; kirpiGelsin(); }
            return;
        }
        kirpiT += dt;
        var adamYakin = disarida && adamOpak > 0.5 && Math.abs(adamX - kirpiX) < 0.020;
        if (adamYakin && kirpiDurum !== "top") { kirpiDurum = "top"; kirpiT = 0; return; }
        if (kirpiDurum === "top") { if (kirpiT > 6 && !adamYakin) { kirpiDurum = "yuru"; kirpiT = 0; } return; }
        if (kirpiDurum === "kokla") { if (kirpiT > 2.5 + Math.random() * 0.05) { kirpiDurum = "yuru"; kirpiT = 0; } return; }
        var f = kirpiHedef - kirpiX;
        kirpiX += kirpiYon * Math.min(Math.abs(f), 0.0055 * dt);
        if (kirpiDur > 0 && kirpiT > 4 + Math.random() * 0.1 && Math.random() < dt * 0.25) { kirpiDur--; kirpiDurum = "kokla"; kirpiT = 0; }
        if (Math.abs(f) < 0.0005) kirpiDurum = "yok";
    }
    // ağaçkakan: baharda gündüz kuru ağacın gövdesine konar, tık tık vurur, biraz tırmanır, uçar
    property string kakanDurum: "yok"     // yok, gel, vur, tirman, git
    property real kakanT: 0
    property real kakanY: -0.030
    property real kakanVur: 0
    property real kakanSonraki: 300 + Math.random() * 400
    property bool kakanTest: false
    property int kakanSeri: 0
    function kakanGelsin() { if (kakanDurum !== "yok") return; kakanDurum = "gel"; kakanT = 0; kakanY = -0.026 - Math.random() * 0.010; kakanSeri = 3 + Math.floor(Math.random() * 3); }
    function kakanIlerle(dt) {
        if (kakanDurum === "yok") {
            if ((mev !== "ilk" || h.gece > 0.4) && !kakanTest) return;
            kakanSonraki -= dt;
            if (kakanSonraki <= 0 || kakanTest) { kakanTest = false; kakanSonraki = 600 + Math.random() * 900; kakanGelsin(); }
            return;
        }
        kakanT += dt;
        kakanVur = Math.max(0, kakanVur - dt * 9);
        if (kakanDurum === "gel") { if (kakanT > 2.6) { kakanDurum = "vur"; kakanT = 0; } }
        else if (kakanDurum === "vur") {
            // bir seride 6-9 hızlı vuruş, sonra kısa bir ara
            var seriT = kakanT % 3.2;
            if (seriT < 1.1 && Math.floor(kakanT * 8) !== Math.floor((kakanT - dt) * 8)) {
                kakanVur = 1;
                if (Math.random() < 0.35) parca("kabuk", E.AGAC + 0.0018, kakanY, 1);
            }
            if (kakanT > 3.2 * 3) { kakanSeri--; kakanT = 0; kakanDurum = kakanSeri > 0 ? "tirman" : "git"; }
        } else if (kakanDurum === "tirman") {
            kakanY -= 0.0016 * dt;
            if (kakanT > 1.4) { kakanDurum = "vur"; kakanT = 0; }
        } else if (kakanDurum === "git") { if (kakanT > 2.8) kakanDurum = "yok"; }
    }

    function vtAc() {
        if (db) return db;
        try {
            db = LocalStorage.openDatabaseSync("NordGece", "", "Nord Gece duvar kağıdı", 100000);
            db.transaction(function (tx) { tx.executeSql("CREATE TABLE IF NOT EXISTS kv(k TEXT PRIMARY KEY, v TEXT)"); });
        } catch (e) { db = null; }
        return db;
    }
    function kardanOku() {
        var d = vtAc(); if (!d) return;
        try {
            d.readTransaction(function (tx) {
                var r = tx.executeSql("SELECT v FROM kv WHERE k = 'kardan'");
                if (r.rows.length > 0) {
                    var o = JSON.parse(r.rows.item(0).v);
                    // tamamlanan kardan adam üç gün durur, sonra erir ve yeniden başlanır
                    if (o.a >= 4 && Date.now() - o.t > 3 * 86400000) kardanAsama = 0;
                    else kardanAsama = Math.max(0, Math.min(4, o.a | 0));
                }
            });
        } catch (e) {}
    }
    function kardanYaz() {
        var d = vtAc(); if (!d) return;
        var v = JSON.stringify({ a: kardanAsama, t: Date.now() });
        try { d.transaction(function (tx) { tx.executeSql("INSERT OR REPLACE INTO kv(k, v) VALUES('kardan', ?)", [v]); }); } catch (e) {}
    }
    Component.onCompleted: { kardanOku(); paketOku(); yaprakOku(); baykusDurum = h.gece > 0.4 ? "dal" : "yok"; baykusOpak = baykusDurum === "dal" ? 1 : 0; }
    readonly property bool fenerVar: gece > 0.5

    ListModel { id: izModel }
    ListModel { id: parcaModel }

    function durum() { return { gece: h.gece, kar: h.kar, saat: new Date().getHours(), r: Math.random,
                                mev: h.mev, karK: h.karK, agacKar: h.agacKar, buz: h.buzK,
                                kardan: h.kardanAsama, muzik: h.muzik, deneme: h.testEtkinlik !== "", sag: h.sagKenar,
                                paketFazla: h.paketSay - h.paketHedef, yiginDagik: h.yiginDagik, ninni: h.ninni,
                                kediEvde: h.kediEvde, gun: h.gece < 0.5 }; }
    // v7.1 vitrin: adam içerideyse bu işe hemen çıkar
    function hemenBasla(ad) {
        if (!acik || disarida || etkinlikAdi !== "") return false;
        golgeDurum = 0; basla(E.bul(ad));
        return true;
    }
    function basla(et) {
        if (!et) return;
        etkinlikAdi = et.ad;
        // v5: kedi bazen (her işte değil) adamın peşine takılır
        kediEslik = ["odun", "gol", "kurek", "cati", "devriye", "kardanadam", "ates", "cay", "gitar", "teleskop", "olta",
                     "iskele", "tirmik", "odunStok"].indexOf(et.ad) >= 0
                    && Math.random() < 0.35;
        adimlar = et.adimlar(durum());
        ai = 0; adimT = 0; adimBas = adamX;
        disarida = true;
    }
    function sonrakiAdim() {
        ai++; adimT = 0; adimBas = adamX;
        if (ai >= adimlar.length) {
            disarida = false; adamOpak = 0; poz = "dur"; alet = ""; tasiyor = false; fenerElde = false;
            fenerYerde = false; kutukDurum = 0; etkinlikAdi = "";
            oturma = 0.23; tasiTur = "odun"; teleskopKurulu = false; kizakBinili = false; kizakCekili = false;
            atesHedef = 0; uzakta = false; motorBinili = false; motorFar = false; mangal = false; kediEslik = false;
            if (kayikBinili) { kayikBinili = false; kayikX = E.KAYIK_X; kayikY = E.KAYIK_Y; }
            if (kizVar && !kizGidiyor) { kizHedef = 0.24; kizIstek = "dur"; kizGidiyor = true; kizAlet = ""; }
            if (motorX > E.MOTOR + 0.001 && !motorKizak) { motorX = E.MOTOR; motorYon = 1; }
            if (kediMod !== "ic" && !kediUzakta && kediMod !== "kac") kediMod = "gir";
            var tab = h.siklik === 0 ? [60, 120] : (h.siklik === 2 ? [480, 420] : [180, 240]);
            sonrakiCikis = tab[0] + Math.random() * tab[1];
        }
    }
    function iz() {
        if (karK < 0.3 && camurK < 0.25) return;          // v8: karsız, kuru yerde iz kalmaz
        if (iskeleAcik && adamX > E.ISKELE_BAS) return;     // iskelenin tahtasında da
        izTaraf = -izTaraf;
        izModel.append({ x0: adamX + izTaraf * 0.0011, y0: zemin(adamX), t0: zaman });
        if (izModel.count > 70) izModel.remove(0);
    }
    function parca(tur, x, y, adet) {
        for (var i = 0; i < adet; i++) {
            var vx, vy, b;
            if (tur === "yonga") { vx = (Math.random() - 0.5) * 0.06; vy = -0.02 - Math.random() * 0.03; b = 0.0011 + Math.random() * 0.0007; }
            else if (tur === "karAt") { vx = yon * (0.012 + Math.random() * 0.025); vy = -0.012 - Math.random() * 0.02; b = 0.0013 + Math.random() * 0.0013; }
            else if (tur === "buhar") { vx = 0.002 + Math.random() * 0.002; vy = -0.004 - Math.random() * 0.002; b = 0.0016 + Math.random() * 0.0010; }
            else if (tur === "balik") { vx = -yon * 0.020; vy = -0.035; b = 0.0030; }
            else if (tur === "yem") { vx = yon * (0.010 + Math.random() * 0.020); vy = -0.010 - Math.random() * 0.012; b = 0.0006 + Math.random() * 0.0004; }
            else if (tur === "yaprak") { vx = -yon * (0.006 + Math.random() * 0.012); vy = -0.008 - Math.random() * 0.010; b = 0.0010 + Math.random() * 0.0006; }
            else if (tur === "kabuk") { vx = (Math.random() - 0.5) * 0.03; vy = -0.012 - Math.random() * 0.01; b = 0.0006 + Math.random() * 0.0004; }
            else { vx = (Math.random() - 0.5) * 0.012; vy = Math.random() * 0.006; b = 0.0014 + Math.random() * 0.0016; }
            parcaModel.append({ tur: tur, x0: x + (Math.random() - 0.5) * 0.004, y0: y, vx: vx, vy: vy, b: b, t0: zaman });
        }
    }
    function olay(ad) {
        if (ad === "yonga") parca("yonga", E.KUTUK, yG - 0.0068, 3);
        else if (ad === "karAt") parca("karAt", adamX + yon * 0.016, yG - 0.006, 6);
        else if (ad === "catiKar") parca("catiKar", 0.050, -0.0375, 5);
        else if (ad === "buhar") parca("buhar", adamX + yon * 0.004, adamY - 0.016, 2);
        else if (ad === "duman") parca("buhar", E.ATES, yG - 0.006, 3);
    }

    function adimIlerle(dt) {
        var s = adimlar[ai];
        if (!s) { sonrakiAdim(); return; }
        adimT += dt;
        if (s.k === "cik") {
            if (adimT <= dt + 1e-6 && kediEslik && kediMod === "ic") { kediMod = "takip"; kediX = E.KAPI; kediOpak = 0; }
            kapiHedef = adimT < 1.5 ? 1 : 0;
            yon = 1;
            if (adimT > 0.45) {
                adamOpak = Math.min(1, (adimT - 0.45) / 0.35);
                if (adimT < 0.5 + dt) { fenerElde = fenerVar; adamX = E.KAPI; adamY = 0; }
            }
            if (adimT > 0.8) { var k = Math.min(1, (adimT - 0.8) / 0.6); adamY = yG * k; poz = k < 1 ? "yuru" : "dur"; pozT += dt; }
            if (adimT > 2.0) { adamY = zemin(adamX); poz = "dur"; sonrakiAdim(); }
        } else if (s.k === "gir") {
            kapiHedef = adimT < 1.1 ? 1 : 0;
            if (adimT > 0.4) { var g = Math.min(1, (adimT - 0.4) / 0.6); adamY = yG * (1 - g); adamOpak = 1 - g; poz = "yuru"; pozT += dt; }
            if (adimT > 1.7) { adamOpak = 0; fenerElde = false; sonrakiAdim(); }
        } else if (s.k === "yuru") {
            var hiz = tasiyor ? 0.016 : 0.020;
            var fark = s.x - adamX;
            if (Math.abs(fark) < 0.0005) { adamX = s.x; adamY = zemin(adamX); poz = "dur"; sonrakiAdim(); return; }
            yon = fark > 0 ? 1 : -1;
            adamY = zemin(adamX);
            if (kizakCekili) kizakX = adamX - yon * 0.010;
            if (poz !== "yuru") { poz = "yuru"; pozT = 0; }
            pozT += dt;
            adamX += yon * Math.min(Math.abs(fark), hiz * dt);
            izSay += dt;
            if (izSay > 0.45) { izSay = 0; iz(); }
        } else if (s.k === "poz") {
            var T = adam.dongu(s.p);
            var sure = s.sure !== undefined ? s.sure : (s.n || 1) * T;
            if (adimT <= dt + 1e-6) { poz = s.p; pozT = 0; vuruk = 0; sonVuruSay = vuruSay; if (s.oturma !== undefined) oturma = s.oturma; }
            var ol = adam.olaylar[s.p];
            if (ol && ritim && s.p === "gitar") {
                // gitar: tel vuruşu müziğin vuruşuna denk gelir, süre dolunca biter
                pozT = ((ol[0] + vuruFaz) % 1) * T;
                if (adimT >= sure) { poz = "dur"; pozT = 0; sonrakiAdim(); }
                return;
            }
            if (ol && ritim && s.sure === undefined) {
                // müzik: darbe anı vuruşa denk gelir. Bir hareket kaç vuruş sürsün (1, 2 ya da 4)?
                var m = T / vurusAralik;
                var nv = m < 1.5 ? 1 : (m < 3 ? 2 : 4);
                pozT = (((ol[0] + ((vuruSay % nv) + vuruFaz) / nv) % 1) + 1) % 1 * T;
                if (vuruSay !== sonVuruSay) {
                    sonVuruSay = vuruSay;
                    if (vuruSay % nv === 0) { vuruk++; vurukZaman = zaman; olay(ol[1]); }
                }
                if (s.dx) adamX += yon * s.dx / (nv * vurusAralik) * dt;
                // son darbeden sonra hareket tamamlanınca (kol geri gelince) biter
                if ((vuruk >= (s.n || 1) && zaman - vurukZaman >= (1 - ol[0]) * nv * vurusAralik * 0.92) || adimT > sure * 3) {
                    poz = "dur"; pozT = 0; sonrakiAdim();
                }
                return;
            }
            var onceki = pozT;
            pozT += dt;
            if (ol) {
                var a1 = Math.floor((onceki - ol[0] * T) / T), a2 = Math.floor((pozT - ol[0] * T) / T);
                if (a2 > a1 && pozT <= sure + 1e-6) olay(ol[1]);
            }
            if (s.dx) adamX += yon * s.dx / T * dt;
            if (s.p === "sark" && Math.floor(pozT / (T / 2)) !== Math.floor(onceki / (T / 2))) halka(adamX + yon * 0.0045, E.ISKELE_Y + 0.0090);
            if (s.p === "tirmikla" && Math.floor(pozT / (T * 0.5)) !== Math.floor(onceki / (T * 0.5))) parca("yaprak", adamX + yon * 0.020, yG - 0.001, 2);
            if (adimT >= sure) { poz = "dur"; pozT = 0; sonrakiAdim(); }
        } else if (s.k === "sur") {
            // kar motosikleti: yavaşça kalkar, hızlanır; kenara varınca ormanda kaybolur
            var hz = s.hiz || 0.045;
            var kalan = s.x - motorX;
            motorYon = kalan > 0 ? 1 : -1;
            var v = hz * Math.min(1, 0.25 + adimT / 2.0) * Math.min(1, Math.abs(kalan) / 0.02 + 0.2);
            motorX += motorYon * Math.min(Math.abs(kalan), v * dt);
            yon = motorYon;
            adamX = motorX - motorYon * 0.004;
            adamY = yer(motorX) - 0.0072;
            adamOpak = motorOpak;
            if (Math.abs(s.x - motorX) < 0.0004) { motorX = s.x; sonrakiAdim(); }
        } else if (s.k === "kur") {
            // v8: kürekle kayığı götürür: yavaşça hızlanır, yavaşlayarak durur; arkasında halkalar
            if (adimT <= dt + 1e-6) { kurBasX = kayikX; kurBasY = kayikY; poz = "kurekCek"; pozT = 0; oturma = 0.09; }
            var kq = Math.min(1, adimT / s.sure), ke = kq * kq * (3 - 2 * kq);
            kayikX = kurBasX + (s.x - kurBasX) * ke; kayikY = kurBasY + (s.y - kurBasY) * ke;
            yon = s.x >= kurBasX ? 1 : -1;
            adamX = kayikX - yon * 0.0010; adamY = kayikY - 0.0016;
            pozT += dt;
            kurekFaz = pozT / 1.8;
            if (Math.floor(pozT / 1.8) !== Math.floor((pozT - dt) / 1.8)) { halka(kayikX - yon * 0.006, kayikY + 0.0012); halka(kayikX + yon * 0.0035, kayikY + 0.0018); }
            if (kq >= 1) { poz = "otur"; pozT = 0; sonrakiAdim(); }
        } else if (s.k === "ninniCal") {
            // v7: ninni modu sürdükçe ateşin başında yavaşça gitar çalar (adam hiç uyumaz)
            if (adimT <= dt + 1e-6) { poz = "gitar"; pozT = 0; oturma = 0.15; }
            pozT += dt * 0.55;
            if (!h.ninni && adimT > 4) { poz = "dur"; pozT = 0; sonrakiAdim(); }
        } else if (s.k === "kizBekle") {
            if (kizVardi || adimT > 40) sonrakiAdim();
        } else if (s.k === "uzak" || s.k === "bekle") {
            if (s.k === "uzak") { uzakta = true; adamOpak = 0; }
            if (adimT >= s.sure) { uzakta = false; sonrakiAdim(); }
        } else if (s.k === "kay") {
            // kızakla tepeden aşağı: önce yavaş, sonra hızlanır, sonunda yavaşlayıp durur
            var kk = Math.min(1, adimT / s.sure);
            var e2 = kk < 0.7 ? 0.7 * Math.pow(kk / 0.7, 2) * 0.85 : 0.595 + 0.405 * (1 - Math.pow(1 - (kk - 0.7) / 0.3, 2));
            adamX = adimBas + (s.x - adimBas) * e2;
            kizakX = adamX;
            adamY = zemin(adamX) - 0.0016;
            if (kk >= 1) sonrakiAdim();
        } else {
            if (s.k === "don") yon = s.yon;
            else if (s.k === "alet") alet = s.a;
            else if (s.k === "tasi") { tasiyor = s.v; if (s.tur) tasiTur = s.tur; }
            else if (s.k === "kedi") {
                if (!kediUzakta && kediMod !== "kac") {   // v7: kedi tabelada uyuyorsa ya da kaçıyorsa karışma
                    if ((s.v === "takip" || s.v === "karsila") && kediMod === "ic") { kediX = E.KAPI; kediOpak = 0; }
                    if (s.v !== "gir" || kediMod !== "ic") kediMod = s.v;
                }
            }
            else if (s.k === "motor") {
                if (s.v === "bin") { motorBinili = true; motorFar = true; yon = motorYon; adamX = motorX - motorYon * 0.004; adamY = yer(motorX) - 0.0072; poz = "surus"; oturma = 0.25; }
                else if (s.v === "in") { motorBinili = false; motorFar = false; adamX = motorX + motorYon * 0.012; adamY = zemin(adamX); poz = "dur"; oturma = 0.23; yon = -motorYon; }
                else if (s.v === "donus") { motorX = h.sagKenar; motorYon = -1; motorKizak = true; motorYuk = true; motorBinili = true; motorFar = true; uzakta = false; yon = -1; poz = "surus"; oturma = 0.25; }
                else if (s.v === "bosalt") motorYuk = false;
                else if (s.v === "kizakCoz") { motorKizak = false; motorYon = 1; }
            }
            else if (s.k === "kiz") {
                if (s.v === "gel") { kizVar = true; kizGidiyor = false; kizX = 0.235; kizHedef = s.x; kizIstek = "dur"; kizIstekYon = -1; kizAlet = ""; }
                else if (s.v === "git") { kizHedef = s.x; kizIstek = "dur"; kizAlet = ""; if (s.x > 0.2) kizGidiyor = true; }
                else if (s.v === "otur") { kizHedef = s.x; kizIstek = "otur"; kizOturma = s.oturma || 0.15; kizIstekYon = s.yon || -1; }
                else if (s.v === "ye") { kizIstek = "ye"; kizAlet = "tabak"; }
                else if (s.v === "kalk") { kizIstek = "dur"; kizAlet = ""; }
                else if (s.v === "saril") { kizIstek = "saril"; kizIstekYon = s.yon || -1; }
                else if (s.v === "dur") { kizIstek = "dur"; if (s.yon) kizIstekYon = s.yon; }
                else if (s.v === "salla") { kizIstek = "salla"; }
            }
            else if (s.k === "kayik") {
                if (s.v === "bin") { kayikBinili = true; adamX = kayikX - 0.0010; adamY = kayikY - 0.0016; poz = "otur"; oturma = 0.09; halka(kayikX, kayikY + 0.002); }
                else if (s.v === "in") { kayikBinili = false; adamX = E.KAYIK_X + 0.004; adamY = E.ISKELE_Y; poz = "dur"; oturma = 0.23; }
            }
            else if (s.k === "kizak") {
                if (s.v === "bin") { kizakBinili = true; kizakCekili = false; kizakX = adamX; poz = "otur"; oturma = 0.09; adamY = zemin(adamX) - 0.0016; }
                else if (s.v === "in") { kizakBinili = false; adamY = zemin(adamX); poz = "dur"; oturma = 0.23; }
                else if (s.v === "cek") kizakCekili = true;
                else if (s.v === "birak") { kizakCekili = false; }
            }
            else if (s.k === "fener") {
                if (s.yer === "yer" && fenerElde) { fenerElde = false; fenerYerde = true; fenerX = adamX - yon * 0.0075; }
                else if (s.yer === "el" && fenerYerde) { fenerYerde = false; fenerElde = true; }
            } else if (s.k === "olay") {
                if (s.ad === "kutukKoy") kutukDurum = 1;
                else if (s.ad === "kutukYar") { kutukDurum = 2; parca("yonga", E.KUTUK, yG - 0.006, 4); }
                else if (s.ad === "kutukAl") kutukDurum = 0;
                else if (s.ad === "baltaAl") { baltaKutukte = false; alet = "balta"; }
                else if (s.ad === "baltaBirak") { baltaKutukte = true; alet = ""; }
                else if (s.ad === "atesYak") atesHedef = 1;
                else if (s.ad === "teleskopKur") { teleskopKurulu = true; teleskopX = adamX + yon * 0.0085; }
                else if (s.ad === "teleskopTopla") teleskopKurulu = false;
                else if (s.ad === "kardanAdam") { if (kardanAsama < 4) { kardanAsama++; kardanBelir = 0; kardanYaz(); } }
                else if (s.ad === "balik") parca("balik", E.BUZ_DELIK, yG + 0.004, 1);
                else if (s.ad === "mangalKur") { mangal = true; izgaraYemek = 3; }
                else if (s.ad === "mangalTopla") mangal = false;
                // v7
                else if (s.ad === "yemSerp") { yemX = adamX + yon * 0.016; parca("yem", yemX, yG - 0.010, 9); }
                else if (s.ad === "kuslarGelsin") kuslarGelsin();
                else if (s.ad === "kuslarGitsin") kuslarGitsin();
                else if (s.ad === "paketAl") { if (paketSay > 0) { paketSay--; paketYaz(); } }
                else if (s.ad === "yiginTopla") yiginDagik = false;
                // v8
                else if (s.ad === "yaprakTopla") { yaprakYigin = Math.min(4, yaprakYigin + 1); yaprakBelir = 0; yaprakYaz(); }
                else if (s.ad === "balikKayik") { parca("balik", adamX + yon * 0.030, kayikY + 0.002, 1); halka(adamX + yon * 0.030, kayikY + 0.003); }
            }
            sonrakiAdim();
        }
    }

    // Ana sahnenin kare saatinden çağrılır (dt: gerçek saniye)
    property real evSay: 10
    function ilerle(dt) {
        zaman += dt;
        evSay += dt;
        if (evSay > 2) { evSay = 0; evHesapla(); }
        // lambalar: yanarken çabuk, sönerken yavaş
        var kA = Math.min(1, dt / (hedefAlt > lambaAlt ? 0.5 : 2.5)), kU = Math.min(1, dt / (hedefUst > lambaUst ? 0.5 : 2.5));
        lambaAlt += (hedefAlt - lambaAlt) * kA;
        lambaUst += (hedefUst - lambaUst) * kU;
        ates += (hedefAtes - ates) * Math.min(1, dt / 8);
        titreme = 0.05 * Math.sin(zaman * 2.3) + 0.035 * Math.sin(zaman * 5.7 + 1.3) + 0.025 * Math.sin(zaman * 11.3 + 0.4)
                + h.nabiz * 0.35;
        pencereIsik = Math.max(0, Math.min(1.25, (lambaAlt * 0.80 + ates * (0.18 + 0.30 * titreme) * Math.max(0.25, lambaAlt))
                                          * (1 + (h.muzik ? 0.28 * h.nabiz : 0))));
        // kapı
        kapiAcik += (kapiHedef - kapiAcik) * Math.min(1, dt / 0.18);
        if (Math.abs(kapiAcik - kapiHedef) < 0.002) kapiAcik = kapiHedef;

        if (!h.acik) { if (disarida) { disarida = false; adamOpak = 0; } return; }

        // oda gezme ve perdede gölge (yalnızca uyanıkken, içerideyken)
        var icerde = !disarida && lambaAlt > 0.3;
        var soyluyor = h.muzik && !disarida && zaman >= ustKatBitis && lambaAlt > 0.2;
        sonrakiGezme -= dt;
        if (sonrakiGezme <= 0) {
            sonrakiGezme = 70 + Math.random() * 130;
            if (icerde && Math.random() < 0.35) ustKatBitis = zaman + 25 + Math.random() * 35;
        }
        if (soyluyor) {
            if (golgeDurum !== 3) { golgeDurum = 3; golgeT = 0; }
            golgeT += dt;
        } else if (golgeDurum === 3) {
            golgeDurum = 0;
        } else if (golgeDurum > 0) {
            golgeT += dt;
            if (golgeT >= golgeSure || !icerde) golgeDurum = 0;
        } else {
            sonrakiGolge -= dt;
            if (sonrakiGolge <= 0) {
                sonrakiGolge = 25 + Math.random() * 70;
                if (icerde && zaman > ustKatBitis) {
                    golgeT = 0;
                    if (Math.random() < 0.3) { golgeDurum = 2; golgeSure = 60 + Math.random() * 180; }   // oturup okur
                    else { golgeDurum = 1; golgeSure = 2.5 + Math.random() * 1.5; golgeYon = Math.random() < 0.5 ? 1 : -1; }
                }
            }
        }

        // dışarı çıkma
        if (testEtkinlik !== "" && !disarida && etkinlikAdi === "") { golgeDurum = 0; basla(E.bul(testEtkinlik)); }
        if (disarida) {
            golgeDurum = 0;
            if (donmus) {   // v7: ayı yakında: kıpırdamaz, ayıya bakar
                if (!motorBinili && !kizakBinili && poz !== "at") { if (h.oturanPoz.indexOf(poz) < 0) { poz = "don"; } yon = donYonX < adamX ? -1 : 1; }
                pozT += dt;
                if (poz === "at" && pozT >= 1.1) { poz = "don"; pozT = 0; }
            } else adimIlerle(Math.min(dt, 0.12));
        } else {
            sonrakiCikis -= dt;
            if (sonrakiCikis <= 0) {
                if (zaman >= ustKatBitis && testEtkinlik === "") { golgeDurum = 0; basla(E.sec(durum())); }
                else sonrakiCikis = 30;
            }
        }
        kediIlerle(dt);
        baykusIlerle(dt);
        kirpiIlerle(dt);
        kakanIlerle(dt);
        while (halkaModel.count > 0 && zaman - halkaModel.get(0).t0 > 2.6) halkaModel.remove(0);
        yaprakBelir = Math.min(1, yaprakBelir + dt / 1.5);
        caliSalla = Math.max(0, caliSalla - dt * 0.8);
        kizIlerle(dt);
        yemIlerle(dt);
        kargaIlerle(dt);
        paketBelir = Math.min(1, paketBelir + dt / 1.2);
        atesGuc += (atesHedef - atesGuc) * Math.min(1, dt / (atesHedef > atesGuc ? 3 : 100));
        if (atesGuc < 0.003 && atesHedef === 0) atesGuc = 0;
        kardanBelir = Math.min(1, kardanBelir + dt / 2.5);
        // izler ve parçalar
        while (izModel.count > 0 && zaman - izModel.get(0).t0 > 110) izModel.remove(0);
        while (parcaModel.count > 0 && zaman - parcaModel.get(0).t0 > 2.2) parcaModel.remove(0);
    }

    // misafir arkadaş: hedefine yürür, varınca istenen hareketi yapar; giderken sağda ağaçların arasında kaybolur
    function kizIlerle(dt) {
        if (!kizVar) return;
        kizPozT += dt;
        if (donmus) { if (kizPoz === "yuru" || kizPoz === "saril" || kizPoz === "salla") kizPoz = "don"; kizYon = donYonX < kizX ? -1 : 1; return; }
        var f = kizHedef - kizX;
        if (Math.abs(f) > 0.0008) {
            kizYon = f > 0 ? 1 : -1;
            kizX += kizYon * Math.min(Math.abs(f), 0.018 * dt);
            if (kizPoz !== "yuru") { kizPoz = "yuru"; kizPozT = 0; }
            kizY = zemin(kizX);
        } else {
            kizX = kizHedef;
            if (kizGidiyor && kizX > 0.2) { kizVar = false; kizGidiyor = false; return; }
            if (kizPoz !== kizIstek) { kizPoz = kizIstek; kizPozT = 0; }
            kizYon = kizIstekYon;
            kizY = zemin(kizX);
        }
    }

    // kedi: içerideyken arada pencere pervazına çıkar; dışarıda adamın peşinden gider, karda zıplar
    function sm(a, b, x) { var q = Math.max(0, Math.min(1, (x - a) / (b - a))); return q * q * (3 - 2 * q); }
    function kediIlerle(dt) {
        kediT += dt;
        if (kediMod === "ic") {
            kediOpak = 0;
            kediSonraki -= dt;
            if (kediSonraki <= 0) {
                kediPencerede = !kediPencerede;
                kediSonraki = kediPencerede ? 150 + Math.random() * 300 : 50 + Math.random() * 120;
            }
            return;
        }
        if (kediMod === "uzakta") { kediOpak = 0; return; }
        if (kediMod === "uzaklas") {   // v7: kapıdan çıkıp soldaki tepenin ardına, ön plandaki tabelaya doğru gider
            kediOpak = Math.min(1, kediOpak + dt / 0.5) * Math.max(0, Math.min(1, (kediX + 0.135) / 0.03));
            kediYon = -1; kediPoz = "yuru";
            kediX -= 0.024 * dt;
            if (kediX < -0.135) { kediMod = "uzakta"; kediOpak = 0; }
            kediZipY = 0;
            return;
        }
        if (kediMod === "kac") {       // v7: ayıyı gördü: kabarır, sonra koşarak içeri girer
            kediZipY = 0;
            kediOpak = Math.min(1, kediOpak + dt / 0.5);
            if (kediT < 1.3) { kediPoz = "kabar"; kediYon = donYonX < kediX ? -1 : 1; return; }
            var fk = E.KAPI - kediX;
            if (Math.abs(fk) < 0.001) { kediMod = "ic"; kediOpak = 0; kediPencerede = true; return; }
            kediYon = fk > 0 ? 1 : -1; kediPoz = "kos";
            kediX += kediYon * Math.min(Math.abs(fk), 0.075 * dt);
            return;
        }
        kediOpak = Math.min(1, kediOpak + dt / 0.5);
        var hedef = kediX, hiz = 0.028, zip = false;
        if (kediMod === "takip") hedef = (disarida && adamOpak > 0.5) ? adamX - yon * 0.011 : E.KAPI;
        else if (kediMod === "oyna") { hedef = adamX + yon * 0.012 + 0.010 * Math.sin(kediT * 1.2); zip = true; hiz = 0.022; }
        else if (kediMod === "karsila") hedef = E.KAPI + 0.011;
        else if (kediMod === "gir") hedef = E.KAPI;
        var f = hedef - kediX;
        // v7: yürüyüş titremesin diye eşik: adamın ardından gelirken hedef her karede biraz kayar;
        // v6'da kedi her karede otur-yürü arasında gidip geliyor, yönü de dönüp duruyordu.
        // Artık ancak hedef biraz uzaklaşınca kalkar, varınca oturur; hızı yumuşakça değişir.
        var esik = (kediMod === "takip" || kediMod === "oyna") ? 0.006 : 0.0008;
        if (!kediYuruyor && Math.abs(f) > esik) kediYuruyor = true;
        if (kediYuruyor && Math.abs(f) > 0.0008) {
            var yeniYon = f > 0 ? 1 : -1;
            if (yeniYon !== kediYon) kediHiz = 0;
            kediYon = yeniYon;
            kediHiz = Math.min(hiz, kediHiz + hiz * dt / 0.35);
            kediX += kediYon * Math.min(Math.abs(f), kediHiz * dt);
            kediPoz = zip ? "zipla" : "yuru";
        } else {
            kediYuruyor = false; kediHiz = 0;
            if (kediMod === "gir") { kediMod = "ic"; kediOpak = 0; return; }
            kediPoz = kediMod === "karsila" ? "karsila" : (zip ? "zipla" : "otur");
            // otururken adama döner ama her küçük kıpırtıda dönüp durmaz
            if (kediMod !== "oyna" && disarida && Math.abs(adamX - kediX) > 0.004) kediYon = adamX < kediX ? -1 : 1;
        }
        kediZipY = kediPoz === "zipla" ? 0.0035 * Math.abs(Math.sin(kediT * 5.5)) : 0;
    }

    // ---------------- v7 ----------------
    readonly property var oturanPoz: ["otur", "olta", "cay", "gitar", "isin", "surus", "ye", "comel"]
    // ayı: main.qml yakınlaşınca çağırır (x bu öğenin biriminde, kulübenin ortasına göre)
    function ayiYakin(x) {
        donYonX = x;
        if (disarida && adamOpak > 0.5 && !uzakta) donmus = true;
        if (kizVar) donmus = true;
        if (kediMod !== "ic" && kediMod !== "uzakta" && kediMod !== "uzaklas" && kediMod !== "kac") { kediMod = "kac"; kediT = 0; }
    }
    function ayiUzak() { donmus = false; if (poz === "don") { poz = "dur"; pozT = 0; } if (kizPoz === "don") kizPoz = kizIstek; }
    // mangal yapılıyorsa adam ayıya bir sosis atar; atılan sosisin yere düştüğü yeri döndürür (yoksa null)
    function sosisAt(x) {
        if (!mangal || izgaraYemek <= 0) return null;
        izgaraYemek--;
        donYonX = x;
        if (disarida && adamOpak > 0.5) { poz = "at"; pozT = 0; yon = x < adamX ? -1 : 1; }
        var ax = disarida ? adamX : E.ATES;
        parcaModel.append({ tur: "sosis", x0: ax + (x < ax ? -0.004 : 0.004), y0: yG - 0.016, vx: (x - ax) / 0.9, vy: -0.05, b: 0.0026, t0: zaman });
        return x;
    }
    // kedi tabelaya gider (bir süredir dokunulmadı); main.qml ön plandaki kediyi gösterir
    function kediTabelayaGitsin() {
        if (kediMod !== "ic" || disarida) return false;
        kediMod = "uzaklas"; kediX = E.KAPI; kediOpak = 0; kediT = 0;
        return true;
    }
    function kediDondu() { if (kediMod === "uzakta" || kediMod === "uzaklas") { kediMod = "ic"; kediOpak = 0; kediPencerede = true; } }
    // ---- güncelleme paketleri (diskte saklanır) ----
    function paketOku() {
        var d = vtAc(); if (!d) return;
        try {
            d.readTransaction(function (tx) {
                var r = tx.executeSql("SELECT v FROM kv WHERE k = 'paket'");
                if (r.rows.length > 0) paketSay = Math.max(0, Math.min(8, parseInt(r.rows.item(0).v) || 0));
            });
        } catch (e) {}
    }
    function paketYaz() {
        var d = vtAc(); if (!d) return;
        try { d.transaction(function (tx) { tx.executeSql("INSERT OR REPLACE INTO kv(k, v) VALUES('paket', ?)", [String(paketSay)]); }); } catch (e) {}
    }
    function paketGeldi() { if (paketSay < 8) { paketSay++; paketBelir = 0; paketYaz(); } }
    // ---- yem kuşları: adam yem serpince gelir, gagalar, hep birlikte uçup gider ----
    readonly property var yemKuslar: [[-0.010, 0.4, 0.00], [-0.004, 1.1, 0.35], [0.003, 0.7, 0.70], [0.009, 1.5, 0.15], [0.014, 0.2, 0.55], [-0.015, 1.8, 0.85]]
    function kuslarGelsin() { if (yemDurum === "yok") { yemDurum = "geliyor"; yemT = 0; } }
    function kuslarGitsin() { if (yemDurum === "geliyor" || yemDurum === "yerde") { yemDurum = "gidiyor"; yemT = 0; } }
    function yemIlerle(dt) {
        if (yemDurum === "yok") return;
        yemT += dt;
        if (yemDurum === "geliyor" && yemT > 3.2) { yemDurum = "yerde"; yemT = 0; }
        else if (yemDurum === "yerde" && (yemT > 60 || (!disarida && yemT > 8))) { yemDurum = "gidiyor"; yemT = 0; }
        else if (yemDurum === "gidiyor" && yemT > 3.5) { yemDurum = "yok"; yemT = 0; }
    }
    // kuşun konumu (birim), her kuş kendi gecikmesiyle iner ve kalkar
    function yemKusu(i) {
        var k = yemKuslar[i], gx = yemX + k[0], gy = yG;
        var uzakX = yemX + 0.20 + i * 0.015, uzakY = -0.13 - i * 0.008;
        if (yemDurum === "geliyor") {
            var e = Math.max(0, Math.min(1, (yemT - k[2] * 0.8) / 2.2)); e = 1 - (1 - e) * (1 - e);
            return { x: uzakX + (gx - uzakX) * e, y: uzakY + (gy - uzakY) * e - 0.012 * Math.sin(Math.PI * e), ucuyor: e < 1, yon: -1 };
        }
        if (yemDurum === "gidiyor") {
            var g = Math.max(0, Math.min(1, (yemT - k[2] * 0.25) / 2.4)); g = g * g;
            return { x: gx + (uzakX - gx) * g, y: gy + (uzakY - 0.04 - gy) * g, ucuyor: g > 0, yon: 1 };
        }
        // yerde: gagalar, arada seker
        var sek = Math.max(0, Math.sin(yemT * 1.3 + k[1] * 3.0)) > 0.97 ? 0.0015 : 0;
        return { x: gx + 0.002 * Math.sin(yemT * 0.4 + k[1]), y: gy - sek, ucuyor: false, yon: Math.sin(yemT * 0.3 + k[1] * 2) > 0 ? 1 : -1 };
    }
    // ---- karga: bacaya konar, duman gelince öksürüp mahyaya geçer; mangalda bir sosis kapar ----
    function kargaGelsin() {
        if (kargaDurum !== "yok") return;
        kargaX = 0.26; kargaY = -0.17; kargaYon = -1;
        kargaUc(kargaBaca.x, kargaBaca.y, 4.5, "baca");
    }
    property string kargaSonra: ""
    function kargaUc(x, y, sure, sonra) {
        kargaX0 = kargaX; kargaY0 = kargaY; kargaHedefX = x; kargaHedefY = y;
        kargaSure = sure; kargaT = 0; kargaSonra = sonra; kargaDurum = "ucuyor";
        kargaYon = x < kargaX ? -1 : 1;
    }
    property real kargaHedefX: 0
    property real kargaHedefY: 0
    property real kargaBekle: 0
    readonly property bool kargaUcuyor: kargaDurum === "ucuyor"
    function kargaIlerle(dt) {
        if (kargaDurum === "yok") return;
        kargaT += dt;
        kargaGak = Math.max(0, kargaGak - dt * 2.5);
        if (kargaDurum === "ucuyor") {
            var k = Math.min(1, kargaT / kargaSure), e = k * k * (3 - 2 * k);
            kargaX = kargaX0 + (kargaHedefX - kargaX0) * e;
            kargaY = kargaY0 + (kargaHedefY - kargaY0) * e - 0.018 * Math.sin(Math.PI * k);
            if (k >= 1) {
                kargaDurum = kargaSonra; kargaT = 0;
                if (kargaDurum === "baca") kargaBekle = 8 + Math.random() * 14;
                else if (kargaDurum === "cati") kargaBekle = 20 + Math.random() * 40;
                else if (kargaDurum === "kapti") { if (izgaraYemek > 0) { izgaraYemek--; kargaSosis = true; } kargaUc(kargaMahya.x, kargaMahya.y, 2.2, "cati"); kargaGak = 1; }
                else if (kargaDurum === "git") kargaDurum = "yok";
            }
            return;
        }
        if (kargaDurum === "baca") {
            // duman üstüne gelince öksürür, mahyaya kaçar
            if (kargaT > kargaBekle) { kargaGak = 1; kargaYon = -1; kargaUc(kargaMahya.x, kargaMahya.y, 1.4, "cati"); }
            return;
        }
        if (kargaDurum === "cati") {
            if (Math.random() < dt * 0.12) kargaGak = 1;
            if (kargaT > kargaBekle * 0.4 && !kargaSosis && mangal && izgaraYemek > 0 && Math.abs(adamX - E.ATES) > 0.009 && Math.random() < dt * 0.08) {
                kargaUc(E.ATES + 0.004, yG - 0.0068, 1.6, "kapti"); return;
            }
            if (kargaT > kargaBekle) { kargaUc(-0.30, -0.20, 5.0, "git"); kargaSosis = false; }
        }
    }

    // baykuş: geceleri kuru ağacın dalında oturur, arada süzülerek uçup gider, sonra döner
    property var bakis: null             // v8.3: baykuş ayıyı izlesin (BaykusBakis)
    function baykusIlerle(dt) {
        if (bakis) bakis.ilerle(dt);
        var gecede = h.gece > 0.4;
        var uzak = Qt.point(E.AGAC - 0.06, -0.085);
        if (baykusDurum === "dal") {
            baykusX = baykusDal.x; baykusY = baykusDal.y;
            baykusOpak = Math.min(1, baykusOpak + dt / 2);
            baykusSonraki -= dt;
            if (!gecede || baykusSonraki <= 0) { baykusDurum = "gidiyor"; baykusT = 0; }
        } else if (baykusDurum === "gidiyor" || baykusDurum === "geliyor") {
            baykusT += dt;
            var k = Math.min(1, baykusT / 4.0);
            var e = baykusDurum === "gidiyor" ? k : 1 - k;
            baykusX = baykusDal.x + (uzak.x - baykusDal.x) * e;
            baykusY = baykusDal.y + (uzak.y - baykusDal.y) * e * e - 0.012 * Math.sin(Math.PI * e);
            baykusOpak = baykusDurum === "gidiyor" ? 1 - Math.max(0, (k - 0.6) / 0.4) : Math.min(1, k / 0.4);
            if (k >= 1) {
                if (baykusDurum === "gidiyor") { baykusDurum = "yok"; baykusSonraki = 60 + Math.random() * 150; }
                else { baykusDurum = "dal"; baykusSonraki = 360 + Math.random() * 540; }
            }
        } else {
            baykusOpak = 0;
            baykusSonraki -= dt;
            if (gecede && baykusSonraki <= 0) { baykusDurum = "geliyor"; baykusT = 0; }
        }
    }

    // =====================================================================
    // Çizim
    // =====================================================================
    // v7: kulübenin duvarındakiler (duman, pencereler, kapı, çatıdaki karga). main.qml bunları kıyıdan
    // geçen hayvanların ARKASINA, ayrı bir katmana koyar (arkaYer); göl iki katmanı birlikte yansıtır.
    Item {
        id: oArka
        parent: h.arkaYer ? h.arkaYer : h
        x: h.sol * h.eh; y: h.ust * h.eh
        // ---- bacadan duman ----
        Repeater {
            model: 10
            Canvas {
                required property int index
                readonly property real omur: 15
                readonly property real p: ((h.zaman / omur) + index / 10) % 1
                readonly property real bas: h.eh * 0.02
                width: bas; height: bas
                x: (h.baca.x + p * 0.024 + 0.0045 * Math.sin(h.zaman * 0.33 + index * 2.1 + p * 5.0) * p) * h.eh - width / 2
                y: (h.baca.y - p * 0.090) * h.eh - height / 2
                scale: (0.20 + p * 0.85)
                opacity: h.ates * (0.30 + 0.12 * (1 - h.gece)) * Math.min(1, p / 0.10) * Math.pow(1 - p, 1.2)
                visible: opacity > 0.005
                onWidthChanged: requestPaint()
                onPaint: {
                    var ctx = getContext("2d");
                    ctx.reset();
                    var r = width / 2;
                    var g = ctx.createRadialGradient(r, r, 0, r, r, r);
                    g.addColorStop(0.0, Qt.rgba(0.85, 0.87, 0.91, 0.9));
                    g.addColorStop(0.5, Qt.rgba(0.85, 0.87, 0.91, 0.45));
                    g.addColorStop(1.0, Qt.rgba(0.85, 0.87, 0.91, 0.0));
                    ctx.fillStyle = g;
                    ctx.fillRect(0, 0, width, height);
                }
            }
        }

        // ---- alt pencere (oturma odası) ----
        Item {
            x: h.pen.x * h.eh; y: h.pen.y * h.eh
            width: h.pen.width * h.eh; height: h.pen.height * h.eh
            clip: true
            Rectangle { anchors.fill: parent; color: h.pencereRengi(h.pencereIsik) }
            // perdede gölge: baş ve omuzlar
            Item {
                visible: h.golgeA > 0.01
                opacity: h.golgeA * Math.min(1, h.pencereIsik * 1.5)
                x: h.golgeX * parent.width - width / 2
                y: parent.height * h.golgeYukari
                width: parent.width * 0.55; height: parent.height
                Rectangle { x: parent.width * 0.32; y: 0; width: parent.width * 0.36; height: width; radius: width / 2; color: Qt.rgba(0.20, 0.14, 0.10, 1) }
                Rectangle { x: 0; y: parent.width * 0.32; width: parent.width; height: parent.height; radius: parent.width * 0.3; color: Qt.rgba(0.20, 0.14, 0.10, 1) }
            }
            // pervazdaki kedi
            Kedi {
                visible: h.kediMod === "ic" && h.kediPencerede && h.pencereIsik > 0.15
                x: parent.width * 0.70; y: parent.height * 0.99
                b: parent.height * 0.62
                poz: "otur"; yon: -1
                t: h.kediT + h.zaman
                renk: Qt.rgba(0.09, 0.06, 0.05, 1)
                gozIsik: 0
            }
            // perdeler (iki yanda)
            Rectangle { x: 0; y: 0; width: parent.width * 0.20; height: parent.height; color: Qt.rgba(0.55, 0.30, 0.22, 0.55 * Math.min(1, h.pencereIsik + 0.2)) }
            Rectangle { x: parent.width * 0.80; y: 0; width: parent.width * 0.20; height: parent.height; color: Qt.rgba(0.55, 0.30, 0.22, 0.55 * Math.min(1, h.pencereIsik + 0.2)) }
            // kayıtlar
            Rectangle { x: parent.width / 2 - width / 2; y: 0; width: Math.max(1, parent.width * 0.075); height: parent.height; color: h.pervaz }
            Rectangle { x: 0; y: parent.height * 0.46 - height / 2; width: parent.width; height: Math.max(1, parent.width * 0.065); color: h.pervaz }
        }

        // ---- çatı penceresi (yatak odası) ----
        Item {
            x: h.catiPen.x * h.eh; y: h.catiPen.y * h.eh
            width: h.catiPen.width * h.eh; height: h.catiPen.height * h.eh
            Rectangle { anchors.fill: parent; color: h.pencereRengi(h.lambaUst * 0.85) }
            Rectangle { x: parent.width / 2 - width / 2; y: 0; width: Math.max(1, parent.width * 0.11); height: parent.height; color: h.pervaz }
            Rectangle { x: 0; y: parent.height * 0.48 - height / 2; width: parent.width; height: Math.max(1, parent.width * 0.09); color: h.pervaz }
        }

        // ---- kapı: açılınca içerinin sıcak ışığı görünür ----
        Item {
            x: h.kapi.x * h.eh; y: h.kapi.y * h.eh
            width: h.kapi.width * h.eh; height: h.kapi.height * h.eh
            Rectangle {
                anchors.fill: parent
                color: h.karis(Qt.rgba(0.10, 0.08, 0.07, 1), h.carp(h.sicak, 0.85 * h.parlak), Math.min(1, Math.max(h.pencereIsik, 0.35 * h.ates)))
            }
            Rectangle {   // kapı kanadı, sol menteşede döner (v8.3: tahtalı, küçük camlı)
                id: kanat
                width: parent.width; height: parent.height
                color: h.kapiRenk
                transform: Scale { xScale: 1 - 0.85 * h.kapiAcik }
                Repeater {
                    model: 3
                    Rectangle { required property int index; x: kanat.width * (0.25 * (index + 1)) - width / 2; width: Math.max(1, kanat.width * 0.035); height: kanat.height; color: Qt.darker(h.kapiRenk, 1.7) }
                }
                Rectangle { x: 0; width: Math.max(1, kanat.width * 0.05); height: kanat.height; color: Qt.lighter(h.kapiRenk, 1.25) }
                Rectangle { y: kanat.height * 0.15; width: kanat.width * 0.62; height: Math.max(1, kanat.height * 0.028); color: "#1b1d22" }     // menteşeler
                Rectangle { y: kanat.height * 0.80; width: kanat.width * 0.62; height: Math.max(1, kanat.height * 0.028); color: "#1b1d22" }
                Rectangle {   // kapının camı: içerideki ışık sızar
                    x: kanat.width * 0.30; y: kanat.height * 0.24; width: kanat.width * 0.40; height: kanat.height * 0.20
                    color: h.pencereRengi(h.pencereIsik * 0.9); border.width: Math.max(1, kanat.width * 0.06); border.color: Qt.darker(h.kapiRenk, 1.9)
                }
                Rectangle { x: parent.width * 0.80; y: parent.height * 0.54; width: Math.max(1, parent.width * 0.09); height: width; radius: width / 2; color: h.carp(Qt.rgba(0.75, 0.65, 0.45, 1), h.parlak) }
            }
        }


        // ---- v7: karga (bacada, mahyada; mangaldan sosis kapar) ----
        Kus {
            visible: h.kargaDurum !== "yok"
            opacity: Math.max(0, Math.min(1, (0.236 - h.kargaX) / 0.025))      // v8.1: katmanın kenarında kesilmez, belirerek gelir
            x: h.kargaX * h.eh; y: h.kargaY * h.eh
            b: 0.0068 * h.eh
            yon: h.kargaYon
            ucuyor: h.kargaUcuyor
            kanatFaz: h.zaman * 11
            gagaAcik: h.kargaGak
            kuyrukBoy: 0.72; kuyrukAci: -4; gagaBoy: 1.7; ince: 1
            kanat: h.carp(Qt.rgba(0.08, 0.09, 0.11, 1), h.parlak)
            sirt: h.carp(Qt.rgba(0.11, 0.12, 0.14, 1), h.parlak); gogus: h.carp(Qt.rgba(0.13, 0.14, 0.16, 1), h.parlak)
            basRenk: h.carp(Qt.rgba(0.10, 0.11, 0.13, 1), h.parlak); gaga: "#16181c"; ayak: "#16181c"; goz: "#3b4252"
        }
        Rectangle {   // gagasındaki sosis
            visible: h.kargaSosis && h.kargaDurum !== "yok"
            x: (h.kargaX + h.kargaYon * 0.0042) * h.eh - width / 2; y: (h.kargaY - 0.0046) * h.eh
            width: 0.0024 * h.eh; height: 0.0009 * h.eh; radius: height / 2
            color: h.carp(Qt.rgba(0.55, 0.28, 0.20, 1), h.parlak * (1.15 - 0.4 * h.gece))
        }
    }

    // v8.3: oturma kütüğü: kabuklu gövde, kesik ucunda halkalar (0,0: ortası, zemin)
    component OturmaKutugu: Item {
        id: ok
        readonly property real u: 0.001 * h.eh
        Sekil { u: ok.u; renk: Qt.darker(h.odunRenk, 1.45); d: "M-4.6 -3.2C-1.6 -3.7 2 -3.6 3.8 -3.5L3.9 .2C1 .5 -2.6 .5 -4.6 .2C-5.4 -.6 -5.4 -2.6 -4.6 -3.2Z" }
        Sekil { u: ok.u; renk: Qt.darker(h.odunRenk, 1.12); d: "M-4.4 -3.1C-1.6 -3.6 2 -3.5 3.8 -3.4L3.8 -1.9C1 -2.2 -2 -2 -4.9 -1.9C-4.9 -2.4 -4.8 -2.8 -4.4 -3.1Z" }
        Sekil { u: ok.u; renk: Qt.darker(h.odunRenk, 2.0); cizgi: 0.3; d: "M-3.8 -1.3L-1.4 -1.4M-.6 -2.3L2 -2.4M-2.8 -.4L.4 -.5M1.2 -1.2L2.6 -1.2" }
        Sekil { u: ok.u; renk: Qt.lighter(h.odunRenk, 1.35); d: "M4.8 -1.65A1 1.85 0 1 1 2.8 -1.65A1 1.85 0 1 1 4.8 -1.65Z" }
        Sekil { u: ok.u; renk: Qt.darker(h.odunRenk, 1.25); cizgi: 0.25; d: "M4.35 -1.65A.55 1.05 0 1 1 3.25 -1.65A.55 1.05 0 1 1 4.35 -1.65Z" }
        Sekil { u: ok.u; renk: h.karRenk; opacity: h.karGor; visible: h.karGor > 0.02; d: "M-5 -2.8C-4.2 -4.2 -2.4 -3.9 -1.2 -4.1C.4 -4.3 2.4 -4.2 3.7 -3.6C3 -3.1 1.8 -3.4 .6 -3C-1 -2.8 -2.2 -3.2 -3.2 -2.8C-4 -2.4 -4.6 -2.4 -5 -2.8Z" }
    }

    Item {
        id: o
        x: h.sol * h.eh; y: h.ust * h.eh

        // =================== v4: kulübenin çevresi ===================
        // kızak tepesi (sol) ve üstündeki kuru ağaç
        // v8.3: tepe, adamın yürüdüğü eğrinin (tepe()) aynısı, etekleri yere yayılır
        Item {
            id: tepecik
            x: E.TEPE * h.eh; y: h.yer(E.TEPE) * h.eh
            readonly property real u: 0.001 * h.eh
            Sekil { u: tepecik.u; renk: h.yerRenk; d: "M-38 1.2C-30 .6 -26 -.6 -22 -3.2C-15.5 -7.6 -8 -10 0 -10C8 -10 15.5 -7.6 22 -3.2C26 -.6 31 .7 40 1.2Z" }
            Sekil { u: tepecik.u; renk: Qt.darker(h.yerRenk, 1.10); d: "M-38 1.2C-30 .6 -26 -.6 -22 -3.2C-17 -6.6 -12 -8.5 -8 -9.2C-12 -6.4 -10 -3 -14 -1.2C-18 .4 -24 .4 -30 1.2Z" }
            Sekil { u: tepecik.u; renk: Qt.darker(h.yerRenk, 1.05); d: "M-4 1.2C2 -.6 6 -3 14 -3.6C20 -4 24 -1.6 30 1.2Z" }
        }
        // v8.3: kuru ağaç: kırık tepeli yaşlı gövde; baykuş sağ alt dalına konar, ağaçkakan gövdeyi oyar
        Item {
            id: kuruAgac
            x: E.AGAC * h.eh; y: (h.zemin(E.AGAC) + 0.001) * h.eh
            readonly property real u: 0.001 * h.eh
            readonly property color ko: h.carp(h.karis(Qt.rgba(0.36, 0.31, 0.29, 1), Qt.rgba(0.135, 0.125, 0.140, 1), h.gece), h.parlak)
            readonly property color ac: h.carp(h.karis(Qt.rgba(0.56, 0.50, 0.46, 1), Qt.rgba(0.225, 0.215, 0.235, 1), h.gece), h.parlak)
            Sekil { u: kuruAgac.u; renk: kuruAgac.ko; cizgi: 0.62; d: "M-10.4 -53.4L-13.6 -55.8M-7.4 -51.8L-9.4 -48.8M-5 -30.6L-6.2 -34.4M5.4 -57.2L9 -58.4M6.8 -60.4L6.2 -63.6M15 -43.9L19.6 -44.1M14 -43.7L17.6 -47.4M7 -42.6L9.4 -46.4M-9.4 -48.8L-12 -48.4" }
            Sekil { u: kuruAgac.u; renk: kuruAgac.ko; d: "M-3.4 1.4C-2.2 .4 -1.8 -3 -1.7 -10C-1.6 -16 -1.7 -22 -1.5 -26.4C-3.4 -28.4 -5.6 -30 -6.8 -33.6L-6 -33.8C-4.8 -31 -3 -29.8 -1.4 -29.2C-1.5 -36 -1.3 -42 -1.2 -46.6C-4 -49.6 -7.6 -51.2 -12.4 -54.2L-12 -55C-7.6 -52.8 -3.6 -51.6 -1.1 -49.6C-1.1 -54 -.9 -57 -.8 -59.4L-.4 -62.8L0 -60.6L.5 -64L.9 -59.6C.9 -57.8 1 -56 1 -54.6C3 -56 4.6 -58.2 6.6 -61.2L7.3 -60.8C5.8 -57.4 3.6 -54.2 1.1 -52C1.2 -48.6 1.3 -45 1.3 -42.4C5 -42.5 8.6 -43 11.8 -43.5C13.6 -43.8 15 -44.4 16.6 -45.4L17 -44.7C15.2 -43.1 13.4 -42.5 11.6 -42.2C8 -41.5 4.6 -40.6 1.4 -39.4C1.6 -30 1.6 -20 1.8 -10C1.9 -3.6 2.4 .2 4 1.4Z" }
            Sekil { u: kuruAgac.u; renk: kuruAgac.ac; d: "M.5 -57C.8 -44 1 -30 1.1 -18C1.2 -9 1.5 -3 2.2 -.2C1 -1.8 .5 -6 .5 -12C.4 -28 .3 -44 .5 -57Z" }
            Sekil { u: kuruAgac.u; renk: Qt.darker(kuruAgac.ko, 1.7); cizgi: 0.34; d: "M-.7 -8C-.6 -16 -.7 -22 -.5 -27M-.3 -33C-.3 -40 -.4 -44 -.3 -48M.1 -12L.1 -20M1 -34L1 -38" }
            Sekil { u: kuruAgac.u; renk: "#17161a"; d: "M.75 -36.4A.75 1.05 0 1 1 -.75 -36.4A.75 1.05 0 1 1 .75 -36.4Z" }     // kovuk
            Item {   // dalların karı
                opacity: Math.min(1, h.agacKar * 1.5); visible: opacity > 0.02
                Sekil { u: kuruAgac.u; renk: h.karRenk; d: "M1.4 -42.2C3.6 -43.4 6 -43.3 8.4 -43.8C11 -44.4 13.4 -44.5 16 -45.6C14 -43.9 12 -43.4 9.6 -43C6.6 -42.6 4 -42.2 1.4 -42.2ZM-2.2 -50.4C-5.4 -52.8 -8.6 -53.8 -11.8 -55.4C-8.6 -53.4 -5.4 -51.8 -2.2 -50.4ZM1.4 -54.6C3 -56.6 4.8 -58.4 6.2 -61C5 -58.2 3.4 -56 1.4 -54.6ZM-.9 -59.8L-.3 -63.4L.2 -61.2L.6 -64.6L1 -59.8C.4 -60.4 -.3 -60.4 -.9 -59.8Z" }
                Sekil { u: kuruAgac.u; renk: h.karRenk; d: "M-6.4 1.6C-5 -.4 -2.8 -1.2 -1.4 -1C.6 -1.6 3 -1.2 5.6 1.6Z" }
            }
        }
        // baykuş (v8.1: Baykus.qml). Gidiyorken önce çırpar, sonra süzülür; gelirken tersi.
        Baykus {
            parent: ucuyor && h.ucusYeri ? h.ucusYeri : o
            visible: h.baykusOpak > 0.01
            opacity: h.baykusOpak
            x: h.baykusX * h.eh; y: h.baykusY * h.eh
            b: 0.0078 * h.eh
            kulakli: true; kuyruk: true
            yon: h.baykusDurum === "gidiyor" ? -1 : 1
            ucuyor: h.baykusDurum === "gidiyor" || h.baykusDurum === "geliyor"
            faz: h.zaman * 8
            readonly property real kt: h.baykusDurum === "gidiyor" ? h.baykusT : 4 - h.baykusT      // daldan uzaklık (sn)
            guc: 1 - h.sm(1.4, 1.9, kt) + h.sm(2.8, 3.2, kt)
            konma: h.baykusDurum === "geliyor" ? 1 - h.sm(0.1, 0.9, kt) : 0.8 * (1 - h.sm(0, 0.7, kt))
            readonly property real kendi: 0.8 * Math.sin(h.zaman * 0.23) * (0.6 + 0.4 * Math.sin(h.zaman * 0.071))
            don: ucuyor ? 0 : (h.bakis ? h.bakis.karistir(kendi) : kendi)
            kirp: (h.bakis && h.bakis.agirlik > 0.5) ? h.bakis.kirp : Math.sin(h.zaman * 0.4 + 1.0) > 0.985
            // gözler: fener yakındaysa ışığı yansıtır
            gozIsik: (h.disarida && h.fenerVar && (h.fenerElde || h.fenerYerde)) ? 1 : (h.pencereIsik > 0.4 ? 0.62 : 0.42)
            readonly property real isik: h.parlak * (1.2 - 0.6 * h.gece)
            renk: h.carp(Qt.rgba(0.40, 0.33, 0.27, 1), isik)
            golge: h.carp(Qt.rgba(0.30, 0.25, 0.21, 1), isik)
            yuz: h.carp(Qt.rgba(0.56, 0.47, 0.38, 1), isik)
            desen: h.carp(Qt.rgba(0.20, 0.16, 0.13, 1), isik)
            goz: "#f0b545"; gaga: h.carp(Qt.rgba(0.15, 0.14, 0.13, 1), isik)
        }

        // v8: ağaçkakan (baharda gündüz kuru ağaçta)
        Item {
            visible: h.kakanDurum !== "yok"
            readonly property real k: h.kakanDurum === "gel" ? Math.min(1, h.kakanT / 2.6) : (h.kakanDurum === "git" ? 1 - Math.min(1, h.kakanT / 2.8) : 1)
            readonly property bool ucuyor: h.kakanDurum === "gel" || h.kakanDurum === "git"
            readonly property real e: k * k * (3 - 2 * k)
            x: (E.AGAC + 0.0019 + (1 - e) * 0.09) * h.eh - h.kakanVur * 0.0005 * h.eh
            y: (h.kakanY - (1 - e) * 0.05 - 0.01 * Math.sin(Math.PI * e)) * h.eh
            opacity: Math.min(1, k * 3)
            readonly property real bb: 0.0054 * h.eh
            id: kakan
            readonly property color siyah: h.carp(Qt.rgba(0.12, 0.12, 0.14, 1), h.parlak)
            readonly property color ak: h.carp(Qt.rgba(0.88, 0.88, 0.86, 1), h.parlak * (1.1 - 0.5 * h.gece))
            readonly property color al: h.carp(Qt.rgba(0.78, 0.24, 0.26, 1), h.parlak * (1.1 - 0.4 * h.gece))
            readonly property real u: bb / 10
            // v8.1: gövdeye tutunmuş alacalı ağaçkakan: kuyruğuna dayanır, başıyla vurur
            Item {
                visible: !kakan.ucuyor
                x: kakan.u * 2.4
                rotation: 6
                Sekil { u: kakan.u; renk: kakan.siyah; d: "M.4 3.4L2.2 3.6C1.6 5.6 .2 7.6 -1.8 9.2L-1.9 8.4C-1 6.8 -.2 5.2 .4 3.4Z" }                                    // sert kuyruk
                Sekil { u: kakan.u; renk: "#2a2c31"; cizgi: 0.5; d: "M-.8 1.4L-3 .9M-.6 2.6L-2.8 2.4" }                                                             // ayaklar
                Sekil { u: kakan.u; renk: kakan.ak; d: "M-.6 -5.4C-1.7 -3.4 -1.7 -.4 -.9 2C-.5 3.2 .3 4.2 1.4 4.4C3 3.2 4 .8 3.9 -2C3.8 -4.4 2.6 -6 1.2 -6.4Z" }
                Sekil { u: kakan.u; renk: kakan.al; d: "M-.9 2C-.5 3.2 .3 4.2 1.4 4.4C1.9 4 2.3 3.5 2.6 2.9C1.4 2.9 .2 2.6 -.9 2Z" }                                  // kızıl kuyruk altı
                Sekil { u: kakan.u; renk: kakan.siyah; d: "M1.2 -6.4C2.6 -6 3.8 -4.4 3.9 -2C4 .8 3 3.2 1.4 4.6C1.2 2.6 .2 .6 .3 -1.8C.4 -3.6 .8 -5 1.2 -6.4Z" }        // sırt ve kanat
                Sekil { u: kakan.u; renk: kakan.ak; d: "M1.2 -3.6C2 -3.2 2.2 -1.8 1.9 -.4C1.3 -1.2 1.1 -2.4 1.2 -3.6Z" }
                Sekil { u: kakan.u; renk: kakan.ak; cizgi: 0.42; d: "M2.6 .4h.8M2.2 1.6h.8M1.9 2.7h.6" }
                Item {   // baş: vururken ileri atılır
                    x: kakan.u * 0.6; y: -kakan.u * 6.0
                    rotation: 8 - 20 * h.kakanVur
                    Sekil { u: kakan.u; renk: "#2a2c31"; d: "M-1.7 -2.2L-5.3 -1.2L-1.6 -.6Z" }
                    Sekil { u: kakan.u; renk: kakan.siyah; d: "M-2.1 -1.2C-2.2 -2.8 -1 -3.8 .5 -3.7C2 -3.6 2.9 -2.4 2.6 -.8C2.3 .6 1 1.1 -.2 .9C-1.2 .7 -2 0 -2.1 -1.2Z" }
                    Sekil { u: kakan.u; renk: kakan.ak; d: "M-1.9 -1.4C-1 -2.2 .4 -2.2 1.2 -1.4C1 -.4 .2 .2 -.8 .1C-1.4 -.1 -1.8 -.7 -1.9 -1.4Z" }
                    Sekil { u: kakan.u; renk: kakan.al; d: "M.8 -3.65C2 -3.4 2.8 -2.4 2.6 -1C2 -1.4 1.2 -2.4 .8 -3.65Z" }                                              // kızıl ense
                    Rectangle { x: -kakan.u * 1.1; y: -kakan.u * 2.5; width: Math.max(1, kakan.u * 0.7); height: width; radius: width / 2; color: "#0e1013" }
                }
            }
            Kus {
                visible: kakan.ucuyor
                y: kakan.u * 4
                b: kakan.bb * 1.05
                yon: h.kakanDurum === "gel" ? -1 : 1
                ucuyor: kakan.ucuyor; kanatFaz: h.zaman * 22
                gagaBoy: 1.7; kuyrukBoy: 0.5
                sirt: kakan.siyah; gogus: kakan.ak; basRenk: kakan.siyah; yanak: kakan.ak; kanat: Qt.lighter(kakan.siyah, 1.5)
            }
        }
        // kızak
        Item {
            visible: h.karGor > 0.02
            opacity: h.karGor
            x: h.kizakX * h.eh
            y: (h.zemin(h.kizakX) + 0.0006) * h.eh
            rotation: h.kizakBinili ? 0 : 0
            Rectangle { x: -0.0075 * h.eh; y: -0.0013 * h.eh; width: 0.015 * h.eh; height: 0.0009 * h.eh; radius: height / 2; color: h.carp(Qt.rgba(0.45, 0.48, 0.53, 1), h.parlak) }
            Rectangle { x: -0.0068 * h.eh; y: -0.0030 * h.eh; width: 0.013 * h.eh; height: 0.0017 * h.eh; radius: 0.0004 * h.eh; color: Qt.lighter(h.odunRenk, 1.15) }
            Rectangle { x: 0.0058 * h.eh; y: -0.0040 * h.eh; width: 0.0012 * h.eh; height: 0.0028 * h.eh; radius: width / 2; color: Qt.lighter(h.odunRenk, 1.15); rotation: 30 }
        }
        // kardan adam (aşama aşama)
        Item {
            x: E.KARDAN * h.eh; y: (h.zemin(E.KARDAN) + 0.0008) * h.eh
            opacity: h.karGor
            visible: h.karGor > 0.02
            readonly property color kr: Qt.lighter(h.karRenk, 1.06)
            Rectangle { visible: h.kardanAsama >= 1; opacity: h.kardanAsama === 1 ? h.kardanBelir : 1
                        x: -width / 2; y: -height; width: 0.0092 * h.eh; height: 0.0082 * h.eh; radius: width / 2; color: parent.kr }
            Rectangle { visible: h.kardanAsama >= 2; opacity: h.kardanAsama === 2 ? h.kardanBelir : 1
                        x: -width / 2; y: -0.0074 * h.eh - height; width: 0.0068 * h.eh; height: 0.0062 * h.eh; radius: width / 2; color: parent.kr }
            Rectangle { visible: h.kardanAsama >= 3; opacity: h.kardanAsama === 3 ? h.kardanBelir : 1
                        x: -width / 2; y: -0.0130 * h.eh - height; width: 0.0050 * h.eh; height: 0.0048 * h.eh; radius: width / 2; color: parent.kr }
            Item {   // şapka, havuç burun, atkı, dal kollar
                visible: h.kardanAsama >= 4; opacity: h.kardanAsama === 4 ? h.kardanBelir : 1
                Rectangle { x: -0.0026 * h.eh; y: -0.0196 * h.eh; width: 0.0052 * h.eh; height: 0.0009 * h.eh; color: "#22252b" }
                Rectangle { x: -0.0017 * h.eh; y: -0.0222 * h.eh; width: 0.0034 * h.eh; height: 0.0028 * h.eh; color: "#22252b" }
                Rectangle { x: 0.0018 * h.eh; y: -0.0158 * h.eh; width: 0.0022 * h.eh; height: 0.0007 * h.eh; radius: height / 2; color: h.carp(Qt.rgba(0.85, 0.47, 0.20, 1), h.parlak * (1.15 - 0.5 * h.gece)) }
                Rectangle { x: -0.0030 * h.eh; y: -0.0133 * h.eh; width: 0.0060 * h.eh; height: 0.0011 * h.eh; radius: height / 2; color: h.bereRenk }
                Rectangle { x: 0.0030 * h.eh; y: -0.0110 * h.eh; width: 0.0060 * h.eh; height: 0.0006 * h.eh; color: Qt.darker(h.ahsap, 1.2); rotation: -30; transformOrigin: Item.Left }
                Rectangle { x: -0.0090 * h.eh; y: -0.0110 * h.eh; width: 0.0060 * h.eh; height: 0.0006 * h.eh; color: Qt.darker(h.ahsap, 1.2); rotation: 30; transformOrigin: Item.Right }
            }
        }
        // verandada sandalye (kapının sağında, göle bakar)
        Item {
            id: sandalye
            x: E.SANDALYE * h.eh; y: h.yG * h.eh
            readonly property real u: 0.001 * h.eh
            readonly property color sc: h.carp(h.karis(Qt.rgba(0.52, 0.42, 0.35, 1), Qt.rgba(0.235, 0.195, 0.180, 1), h.gece), h.parlak)
            Sekil { u: sandalye.u; renk: Qt.darker(sandalye.sc, 1.5); d: "M-1.4 .1L-1.1 -5L-.5 -5L-.7 .1ZM3.4 .1L3 -4.8L3.6 -4.8L4 .1Z" }          // arkadaki ayaklar
            Sekil { u: sandalye.u; renk: sandalye.sc; d: "M-3.4 .3L-2.7 -5.4L-3.9 -11.4L-2.8 -11.7L-1.6 -6L3.2 -5.8L3.5 -4.7L2.9 -4.6L3.2 .3L2.2 .3L1.9 -4.6L-1.8 -4.8L-2.4 .3Z" }
            Sekil { u: sandalye.u; renk: Qt.lighter(sandalye.sc, 1.12); cizgi: 0.75; d: "M-3 -8.6L2.4 -8.4M1.9 -8.2L2.2 -5.4M-2 -2.2L2.3 -2.1" }
        }
        // ateş çukuru ve oturma kütüğü
        Item {
            x: E.ATES * h.eh; y: h.yG * h.eh
            // v8.3: külün çevresinde taş halkası, ortada çatılmış odunlar
            readonly property color tas: h.carp(Qt.rgba(0.44, 0.44, 0.47, 1), h.parlak * (1.05 - 0.55 * h.gece))
            id: atesCukuru
            readonly property real u: 0.001 * h.eh
            Sekil { u: atesCukuru.u; renk: Qt.darker(atesCukuru.tas, 1.35); d: "M-5.6 -.5C-5.8 -1.7 -4.2 -2 -3.4 -1.6C-2.8 -2.2 -1.4 -2.2 -.9 -1.7C-.2 -2.3 1.3 -2.3 1.8 -1.7C2.6 -2.2 3.8 -2 4 -1.5C5.2 -1.8 6 -1 5.6 -.4Z" }
            Sekil { u: atesCukuru.u; renk: Qt.rgba(0.10 * h.parlak, 0.09 * h.parlak, 0.095 * h.parlak, 1); d: "M-6 0C-5 -1.2 -2.6 -1.4 0 -1.4C2.8 -1.4 5 -1.2 6 0C4 .9 -4 .9 -6 0Z" }
            Sekil { u: atesCukuru.u; renk: Qt.darker(h.odunRenk, 1.5); cizgi: 1.0; d: "M-3.2 -.3L2.4 -2.6M3.2 -.3L-2.2 -2.8M-1.2 -.1L.6 -3.2" }
            Sekil { u: atesCukuru.u; renk: atesCukuru.tas; d: "M-7.2 .7C-7.6 -.4 -6.6 -1.2 -5.6 -1C-4.6 -.8 -4.4 .2 -4.7 .9C-5.4 1.3 -6.6 1.2 -7.2 .7ZM-4.6 1C-4.8 .1 -3.8 -.6 -2.9 -.4C-1.9 -.3 -1.6 .6 -1.9 1.2C-2.6 1.6 -4 1.5 -4.6 1ZM-1.7 1.3C-1.8 .3 -.8 -.3 .1 -.2C1.2 -.1 1.5 .8 1.2 1.4C.4 1.8 -1 1.7 -1.7 1.3ZM1.4 1.2C1.4 .2 2.4 -.4 3.3 -.3C4.3 -.1 4.6 .7 4.3 1.2C3.6 1.6 2 1.6 1.4 1.2ZM4.5 .9C4.4 -.1 5.2 -.9 6.1 -.8C7.1 -.7 7.6 .1 7.1 .7C6.4 1.1 5.2 1.2 4.5 .9Z" }
            Sekil { u: atesCukuru.u; renk: h.karGor > 0.5 ? h.karRenk : Qt.lighter(atesCukuru.tas, 1.35); d: "M-6.9 -.2C-6.5 -1 -5.6 -1.2 -4.9 -.7C-5.6 -.6 -6.3 -.5 -6.9 -.2ZM-4.3 .2C-3.9 -.5 -2.9 -.6 -2.2 -.1C-2.9 0 -3.6 0 -4.3 .2ZM-1.4 .4C-.9 -.3 .2 -.4 .9 .2C.2 .2 -.7 .2 -1.4 .4ZM1.7 .3C2.2 -.4 3.3 -.5 4 .1C3.2 .1 2.4 .1 1.7 .3ZM4.8 0C5.2 -.8 6.3 -1 7 -.3C6.3 -.3 5.5 -.2 4.8 0Z" }
            Canvas {   // ateşin ışığı (bir kez çizilir)
                width: 0.08 * h.eh; height: width
                x: -width / 2; y: -0.004 * h.eh - height / 2
                visible: h.atesGuc > 0.02
                opacity: h.atesGuc * (0.55 + 0.08 * Math.sin(h.zaman * 9.0) + 0.05 * Math.sin(h.zaman * 15.0)) * (0.35 + 0.65 * h.gece)
                onWidthChanged: requestPaint()
                onPaint: {
                    var ctx = getContext("2d");
                    ctx.reset();
                    var r = width / 2;
                    var g = ctx.createRadialGradient(r, r, 0, r, r, r);
                    g.addColorStop(0.00, Qt.rgba(1.0, 0.70, 0.35, 0.55));
                    g.addColorStop(0.15, Qt.rgba(0.95, 0.60, 0.30, 0.22));
                    g.addColorStop(0.50, Qt.rgba(0.92, 0.55, 0.28, 0.05));
                    g.addColorStop(1.00, Qt.rgba(0.92, 0.55, 0.28, 0.0));
                    ctx.fillStyle = g;
                    ctx.fillRect(0, 0, width, height);
                }
            }
            Repeater {   // alevler
                model: h.atesGuc > 0.02 ? 3 : 0
                Rectangle {
                    required property int index
                    readonly property real fl: 0.75 + 0.25 * Math.sin(h.zaman * (8 + index * 3) + index * 2)
                    width: (0.0034 - index * 0.0008) * h.eh; height: (0.0075 - index * 0.0018) * h.eh * fl * h.atesGuc
                    x: (index - 1) * 0.0012 * h.eh - width / 2; y: -0.0010 * h.eh - height
                    radius: width / 2
                    color: index === 0 ? "#e08a3c" : (index === 1 ? "#f2b45a" : "#ffe29a")
                }
            }
            OturmaKutugu { x: (E.ATES_KUTUK - E.ATES) * h.eh }
        }
        // buzda olta deliği (kıyının önündeki donmuş parça) ve kova
        Item {
            x: E.BUZ_DELIK * h.eh; y: (h.yG + 0.0062) * h.eh
            visible: h.buzGor > 0.02
            opacity: h.buzGor
            // v8.3: kenarı girintili buz levhası, içinde testereyle açılmış delik ve kenara yığılmış buz kırıkları
            id: buzLevha
            readonly property real u: 0.001 * h.eh
            Sekil { u: buzLevha.u; renk: Qt.rgba(h.karRenk.r * 0.62, h.karRenk.g * 0.70, h.karRenk.b * 0.80, 0.75); d: "M-14 .6C-13 -.8 -9 -1.5 -5 -1.5L6 -1.6C10 -1.6 13.4 -.6 13.6 .6C13.2 2 9.4 2.4 5.6 2.4C1.6 2.9 -2.8 2.7 -6.4 2.4C-10.4 2.4 -13.8 1.9 -14 .6Z" }
            Sekil { u: buzLevha.u; renk: Qt.rgba(h.karRenk.r * 0.90, h.karRenk.g * 0.94, h.karRenk.b * 0.99, 1); d: "M-13.6 .1C-12.6 -1.2 -10.6 -1.3 -8.6 -1.8C-6 -2.3 -4 -1.8 -1.6 -2.1C1.4 -2.5 4 -2 6.4 -2C9.4 -1.9 12.4 -1.3 13.2 -.1C13 .9 11 1 9.4 1.5C7 2 4.6 1.6 2 2C-1 2.3 -3.6 1.8 -6 1.8C-9 1.9 -13 1.4 -13.6 .1Z" }
            Sekil { u: buzLevha.u; renk: Qt.rgba(h.karRenk.r * 0.66, h.karRenk.g * 0.74, h.karRenk.b * 0.84, 1); d: "M-3 .1C-2.6 -.8 -1 -1 .2 -1C1.6 -1 3 -.6 3.1 .1C2.9 .9 1.2 1.1 0 1.1C-1.4 1.1 -2.9 .8 -3 .1Z" }
            Sekil { u: buzLevha.u; renk: "#0f141b"; d: "M-2.4 .2C-2 -.4 -.8 -.6 .2 -.6C1.4 -.6 2.4 -.3 2.5 .2C2.3 .8 1 .9 0 .9C-1.2 .9 -2.3 .7 -2.4 .2Z" }
            Sekil { u: buzLevha.u; renk: Qt.lighter(h.karRenk, 1.08); d: "M3.4 -.2L4.2 -1.3L5.2 -.9L5.4 .1L4 .4ZM5.2 .3L6 -.5L6.9 -.1L6.7 .6ZM-4.6 .7L-4.2 -.2L-3.3 .2L-3.6 1Z" }
            Sekil { u: buzLevha.u; renk: Qt.rgba(h.karRenk.r * 0.72, h.karRenk.g * 0.80, h.karRenk.b * 0.90, 0.8); cizgi: 0.25; d: "M-4.8 -.9L-7.4 -.5L-9.2 -.9M7.6 .6L9.4 .2L11 .5M-7.4 -.5L-8 .8" }
        }

        // =================== v8: mevsimlik ===================
        // iskele (buz çözülünce görünür)
        Item {
            visible: h.iskeleGor > 0.02
            opacity: h.iskeleGor
            readonly property color tc: Qt.lighter(h.ahsap, 1.30)
            Repeater {
                model: 4
                Rectangle {
                    required property int index
                    x: (E.ISKELE_BAS + 0.012 + index * 0.0105) * h.eh; y: (E.ISKELE_Y - 0.0004) * h.eh
                    width: Math.max(1, 0.0011 * h.eh); height: (0.0040 + index * 0.0006) * h.eh
                    color: Qt.darker(h.ahsap, 1.35)
                }
            }
            Rectangle { x: E.ISKELE_BAS * h.eh; y: (E.ISKELE_Y - 0.0009) * h.eh; width: (E.ISKELE_UC - E.ISKELE_BAS) * h.eh; height: Math.max(1, 0.0011 * h.eh); color: parent.tc }
            Rectangle { x: E.ISKELE_BAS * h.eh; y: (E.ISKELE_Y + 0.0002) * h.eh; width: (E.ISKELE_UC - E.ISKELE_BAS) * h.eh; height: Math.max(1, 0.0004 * h.eh); color: Qt.darker(parent.tc, 1.5) }
            Rectangle { x: (E.ISKELE_UC - 0.0012) * h.eh; y: (E.ISKELE_Y - 0.0042) * h.eh; width: Math.max(1, 0.0012 * h.eh); height: 0.0040 * h.eh; color: Qt.darker(h.ahsap, 1.15) }   // bağlama kazığı
            Rectangle {   // kayığın ipi (bağlıyken)
                visible: !h.kayikBinili && Math.abs(h.kayikX - E.KAYIK_X) < 0.002
                readonly property real ax: (E.ISKELE_UC - 0.0006) * h.eh
                readonly property real ay: (E.ISKELE_Y - 0.0034) * h.eh
                readonly property real bx: (h.kayikX + 0.0095) * h.eh - ax
                readonly property real by: (h.kayikY - 0.0026) * h.eh - ay
                x: ax; y: ay; width: Math.max(1, 0.0004 * h.eh); height: Math.sqrt(bx * bx + by * by)
                transformOrigin: Item.Top; rotation: -Math.atan2(bx, by) * 180 / Math.PI
                color: h.carp(Qt.rgba(0.62, 0.56, 0.46, 1), h.parlak * (1.1 - 0.5 * h.gece))
            }
        }
        // su halkaları (kürek, ayak, balık)
        Repeater {
            model: halkaModel
            Rectangle {
                required property real x0
                required property real y0
                required property real t0
                readonly property real k: Math.min(1, (h.zaman - t0) / 2.6)
                width: (0.002 + 0.014 * k) * h.eh; height: width * 0.22
                x: x0 * h.eh - width / 2; y: y0 * h.eh - height / 2
                radius: height / 2
                color: "transparent"
                border.width: Math.max(1, 0.0004 * h.eh)
                border.color: Qt.rgba(0.85, 0.90, 0.95, 0.45 * (1 - k) * h.parlak * (1 - 0.4 * h.gece))
            }
        }
        // sonbaharda tırmıkla toplanan yaprak yığını
        Item {
            visible: h.yaprakYigin > 0
            x: E.YAPRAK * h.eh; y: (h.yG + 0.0004) * h.eh
            Repeater {
                model: h.yaprakYigin * 3
                Rectangle {
                    required property int index
                    readonly property real sira: Math.floor(index / 3)
                    readonly property real kb: (0.0040 + sira * 0.0010) * h.eh
                    x: ((index % 3) - 1) * kb * 0.55 + (sira % 2 ? kb * 0.2 : -kb * 0.1) - kb / 2
                    y: -kb * 0.55 - sira * 0.0004 * h.eh
                    width: kb; height: kb * 0.55; radius: height / 2
                    opacity: sira === h.yaprakYigin - 1 ? h.yaprakBelir : 1
                    color: h.carp([Qt.rgba(0.80, 0.48, 0.20, 1), Qt.rgba(0.70, 0.30, 0.19, 1), Qt.rgba(0.82, 0.62, 0.26, 1)][index % 3], h.parlak * (1.05 - 0.6 * h.gece))
                }
            }
        }
        // böğürtlen çalısı (yazın sonundan sonbaharın sonuna meyveli)
        Item {
            visible: h.caliGor > 0.02
            opacity: h.caliGor
            x: E.CALI * h.eh; y: (h.zemin(E.CALI) + 0.0006) * h.eh
            rotation: 3 * h.caliSalla * Math.sin(h.zaman * 16)
            transformOrigin: Item.Bottom
            readonly property color yr: h.carp(h.karis(h.karis(Qt.rgba(0.30, 0.42, 0.28, 1), Qt.rgba(0.72, 0.36, 0.20, 1), h.sariK), Qt.rgba(0.45, 0.40, 0.33, 1), (h.mev === "ilk" ? 0.4 : 0) * (1 - h.yesilK)), h.parlak * (1.1 - 0.65 * h.gece))
            Repeater {
                model: 6
                Rectangle {
                    required property int index
                    readonly property var p: [[-0.0062, 0.0036, 0.0058], [-0.0018, 0.0052, 0.0066], [0.0030, 0.0040, 0.0060], [-0.0040, 0.0068, 0.0046], [0.0012, 0.0074, 0.0048], [0.0056, 0.0026, 0.0040]][index]
                    x: p[0] * h.eh - width / 2; y: -p[1] * h.eh - height / 2
                    width: p[2] * h.eh; height: width * 0.82; radius: height / 2
                    color: index % 2 ? parent.yr : Qt.darker(parent.yr, 1.12)
                }
            }
            Repeater {
                model: h.caliMeyveli ? h.cilek : 0
                Rectangle {
                    required property int index
                    readonly property var p: [[-0.0060, 0.0042], [-0.0022, 0.0064], [0.0028, 0.0048], [-0.0042, 0.0076], [0.0010, 0.0082], [0.0050, 0.0030], [-0.0008, 0.0036]][index]
                    x: p[0] * h.eh - width / 2; y: -p[1] * h.eh - height / 2
                    width: Math.max(1.5, 0.0011 * h.eh); height: width; radius: width / 2
                    color: h.carp(Qt.rgba(0.42, 0.13, 0.24, 1), h.parlak * (1.2 - 0.6 * h.gece))
                }
            }
        }
        // kirpi (yaz geceleri verandada)
        Item {
            visible: h.kirpiDurum !== "yok"
            x: h.kirpiX * h.eh; y: (h.zemin(h.kirpiX) + 0.0004) * h.eh
            readonly property bool topak: h.kirpiDurum === "top"
            readonly property color kc: h.carp(h.karis(Qt.rgba(0.40, 0.34, 0.28, 1), Qt.rgba(0.17, 0.15, 0.13, 1), h.gece), h.parlak)
            id: kirpi
            readonly property real u: 0.00082 * h.eh
            readonly property color ys: h.carp(h.karis(Qt.rgba(0.70, 0.60, 0.47, 1), Qt.rgba(0.32, 0.28, 0.23, 1), h.gece), h.parlak)      // yüzü
            readonly property color ko: Qt.darker(kc, 1.7)
            readonly property bool yuruyor: h.kirpiDurum === "yuru"
            transform: Scale { xScale: h.kirpiYon }
            // v8.1: sırtı diken diken bir kubbe, sivri burun, minik ayaklar; korkunca dikenli top olur
            function dikenli(cx, cy, r, n, uz) {
                var s = "";
                for (var i = 0; i < n * 2; i++) { var a = Math.PI * i / n, q = i % 2 ? r : r + uz; s += (i ? "L" : "M") + (cx + q * Math.cos(a)).toFixed(2) + " " + (cy + q * Math.sin(a)).toFixed(2); }
                return s + "Z";
            }
            Item {
                visible: !kirpi.topak
                rotation: kirpi.yuruyor ? 1.5 * Math.sin(h.zaman * 12) : 0
                Repeater {   // ayaklar
                    model: 2
                    Rectangle {
                        required property int index
                        x: kirpi.u * (-2.6 + index * 4.0 + (kirpi.yuruyor ? 0.5 * Math.sin(h.zaman * 12 + index * Math.PI) : 0)); y: -kirpi.u * 0.9
                        width: kirpi.u * 1.2; height: kirpi.u * 0.9; radius: height / 2; color: kirpi.ko
                    }
                }
                Item {   // baş: koklarken yere iner
                    x: kirpi.u * 2.2; y: -kirpi.u * 2.0
                    rotation: (h.kirpiDurum === "kokla" ? 18 : 0) + 4 * Math.sin(h.zaman * 14)
                    Sekil { u: kirpi.u; renk: kirpi.ys; d: "M-.8 -1.8C.8 -1.7 2 -.8 3.4 .1C3.8 .4 3.6 .8 3.1 .9C2 1.3 .4 1.5 -.9 1.3Z" }
                    Sekil { u: kirpi.u; renk: "#17130f"; d: "M3.9 .25A.42 .4 0 1 1 3.06 .25A.42 .4 0 1 1 3.9 .25ZM1.8 -.35A.3 .3 0 1 1 1.2 -.35A.3 .3 0 1 1 1.8 -.35Z" }
                    Sekil { u: kirpi.u; renk: Qt.darker(kirpi.ys, 1.25); d: "M.5 -.9A.6 .65 0 1 1 -.7 -.9A.6 .65 0 1 1 .5 -.9Z" }
                }
                Sekil { u: kirpi.u; renk: kirpi.kc; d: "M-4.2 -.5L-5.4 -1L-4.7 -1.7L-5.7 -2.6L-4.6 -2.9L-5.1 -4.1L-3.9 -4L-3.8 -5.3L-2.7 -4.8L-2.1 -6L-1.2 -5.1L-.2 -6L.3 -4.9L1.5 -5.4L1.6 -4.2L2.8 -4.2L2.5 -3.1C2.8 -2.2 2.6 -1.2 2 -.5Z" }
                Sekil { u: kirpi.u; renk: kirpi.ko; cizgi: 0.28; d: "M-3.4 -1.6l-.7 -.9M-2 -1.5l-.7 -1M-.6 -1.5l-.6 -1.1M.8 -1.6l-.5 -1.1M-3 -3.1l-.6 -.9M-1.6 -3.2l-.6 -1M-.2 -3.2l-.4 -1M1.2 -3l-.3 -.9" }
            }
            Item {
                visible: kirpi.topak
                y: -kirpi.u * 2.9
                rotation: 2 * Math.sin(h.zaman * 9)
                Sekil { u: kirpi.u; renk: kirpi.kc; d: kirpi.dikenli(0, 0, 2.6, 15, 1.0) }
                Sekil { u: kirpi.u; renk: kirpi.ko; cizgi: 0.28; d: "M0 -.6L0 -1.8M-.9 -.4L-1.7 -1.3M.9 -.4L1.7 -1.3M-1 .5L-2.1 .6M1 .5L2.1 .6M-.6 1.2L-1.2 2.1M.6 1.2L1.2 2.1M0 .3L0 -.1" }
            }
        }

        Rectangle {   // kova (balık tutarken üstüne oturur)
            visible: h.etkinlikAdi === "olta"
            x: (E.BUZ - 0.0022) * h.eh; y: (h.yG - 0.0040) * h.eh
            width: 0.0044 * h.eh; height: 0.0040 * h.eh; radius: 0.0005 * h.eh
            color: h.carp(Qt.rgba(0.40, 0.45, 0.52, 1), h.parlak)
        }
        Rectangle {   // olta ipi: kamışın ucundan deliğe (v8: kayıktaysa kayığın önündeki suya)
            readonly property bool k: h.kayikta
            readonly property real ux: (k ? h.adamX + h.yon * 0.0242 : E.BUZ + 0.0242) * h.eh
            readonly property real uy: (k ? h.adamY - 0.0098 : h.yG - 0.0116) * h.eh
            readonly property real dx: (k ? h.adamX + h.yon * 0.033 : E.BUZ_DELIK) * h.eh - ux
            readonly property real dy: (k ? h.kayikY + 0.0026 : h.yG + 0.0058) * h.eh - uy
            visible: (h.etkinlikAdi === "olta" || h.etkinlikAdi === "kayik") && h.poz === "olta"
            x: ux; y: uy
            width: Math.max(1, h.eh * 0.0003); height: Math.sqrt(dx * dx + dy * dy)
            transformOrigin: Item.Top
            rotation: -Math.atan2(dx, dy) * 180 / Math.PI
            color: Qt.rgba(0.85, 0.88, 0.92, 0.55)
        }
        // teleskop (sehpa üstünde)
        Item {
            visible: h.teleskopKurulu
            x: h.teleskopX * h.eh; y: h.zemin(h.teleskopX) * h.eh
            Rectangle { x: -0.0040 * h.eh; y: -0.0120 * h.eh; width: 0.0007 * h.eh; height: 0.0125 * h.eh; color: "#2a2e36"; rotation: -14; transformOrigin: Item.Top }
            Rectangle { x: 0.0002 * h.eh; y: -0.0120 * h.eh; width: 0.0007 * h.eh; height: 0.0125 * h.eh; color: "#2a2e36"; rotation: 14; transformOrigin: Item.Top }
            Rectangle { x: -0.0100 * h.eh; y: -0.0150 * h.eh; width: 0.0150 * h.eh; height: 0.0026 * h.eh; radius: height / 2
                        color: h.carp(Qt.rgba(0.55, 0.58, 0.62, 1), h.parlak); rotation: -32 }
        }
        // kar motosikleti
        Motor {
            x: h.motorX * h.eh; y: (h.yer(h.motorX) + 0.0004) * h.eh
            visible: h.motorOpak > 0.01 && !h.motorDisarda && (h.karGor > 0.02 || h.motorBinili)
            opacity: h.motorOpak * (h.motorBinili ? 1 : h.karGor)
            eh: h.eh; t: h.zaman
            yon: h.motorYon
            far: h.motorFar
            kizak: h.motorKizak; yuk: h.motorYuk
            titre: h.motorBinili ? 1 : 0
            govde: h.carp(h.karis(Qt.rgba(0.50, 0.27, 0.29, 1), Qt.rgba(0.24, 0.14, 0.16, 1), h.gece), h.parlak)
            koyu: h.carp(Qt.rgba(0.10, 0.11, 0.13, 1), h.parlak)
            metal: h.carp(h.karis(Qt.rgba(0.50, 0.54, 0.60, 1), Qt.rgba(0.28, 0.31, 0.36, 1), h.gece), h.parlak)
            tahta: h.odunRenk
        }
        // dışarıdaki kedi
        Kedi {
            visible: h.kediOpak > 0.01 && h.kediMod !== "ic"
            opacity: h.kediOpak
            x: h.kediX * h.eh; y: (h.zemin(h.kediX) + 0.0004 - h.kediZipY) * h.eh
            b: 0.0095 * h.eh
            yon: h.kediYon; poz: h.kediPoz; t: h.kediT
            renk: h.carp(h.karis(Qt.rgba(0.22, 0.22, 0.25, 1), Qt.rgba(0.07, 0.075, 0.09, 1), h.gece), h.parlak)
            gozIsik: (h.fenerElde || h.fenerYerde) && h.fenerVar ? 0.9 : 0.2
        }

        // ---- v7: güncelleme paketleri (trenle gelir, güncelleyince adam içeri taşır) ----
        Repeater {
            model: h.paketSay
            Rectangle {
                required property int index
                readonly property var yer: [[0, 0], [1, 0], [2, 0], [0.5, 1], [1.5, 1], [1, 2], [-1, 0], [3, 0]][index]
                readonly property real kb: 0.0042 * h.eh
                x: (E.PAKET + (yer[0] - 1) * 0.0044 + (index % 2) * 0.0004) * h.eh - kb / 2
                y: (h.yG + 0.0003) * h.eh - kb * (yer[1] + 1) * 0.92
                width: kb; height: kb * 0.92; radius: kb * 0.08
                rotation: [-4, 3, -2, 6, -5, 2, 8, -6][index]
                opacity: index === h.paketSay - 1 ? h.paketBelir : 1
                color: h.carp(h.karis(Qt.rgba(0.62, 0.50, 0.38, 1), Qt.rgba(0.30, 0.25, 0.21, 1), h.gece), h.parlak)
                Rectangle { x: parent.width * 0.44; width: parent.width * 0.12; height: parent.height; color: Qt.darker(parent.color, 1.35) }   // bant
                Rectangle { y: -parent.height * 0.10; width: parent.width; height: parent.height * 0.16; radius: height / 2; color: h.karRenk; visible: index >= h.paketSay - 2 && h.agacKar > 0.5 }
            }
        }
        // ---- v7: ayının devirdiği odun yığını ----
        Repeater {
            model: h.yiginDagik ? 7 : 0
            Rectangle {
                required property int index
                readonly property var p: [[-0.0520, 0.0008, -8], [-0.0455, 0.0016, 12], [-0.0390, 0.0004, -20], [-0.0600, 0.0022, 30],
                                          [-0.0330, 0.0024, 5], [-0.0480, 0.0032, -35], [-0.0255, 0.0036, 18]][index]
                x: p[0] * h.eh; y: (h.yG - 0.0024 + p[1]) * h.eh
                width: 0.0062 * h.eh; height: 0.0026 * h.eh; radius: height / 2
                rotation: p[2]
                color: index % 2 ? Qt.lighter(h.odunRenk, 1.15) : h.odunRenk
                Rectangle { x: parent.width - width; width: parent.height; height: parent.height; radius: width / 2; color: Qt.lighter(h.odunRenk, 1.45) }
            }
        }
        // ---- v7: yem serpince gelen kuşlar ----
        Repeater {
            model: h.yemDurum !== "yok" ? h.yemKuslar.length : 0
            Kus {
                required property int index
                readonly property var q: { h.yemT; return h.yemKusu(index); }
                x: q.x * h.eh; y: q.y * h.eh
                opacity: Math.max(0, Math.min(1, (0.236 - q.x) / 0.025)) * Math.max(0, Math.min(1, (q.y + 0.166) / 0.02))
                b: 0.0034 * h.eh
                yon: q.yon
                ucuyor: q.ucuyor
                kanatFaz: h.zaman * 22 + index
                gagala: !q.ucuyor ? Math.max(0, Math.sin(h.yemT * (3.0 + index * 0.4) + index * 1.7)) : 0
                kabarik: 0.6
                sirt: h.carp(h.karis(Qt.rgba(0.52, 0.42, 0.34, 1), Qt.rgba(0.24, 0.20, 0.18, 1), h.gece), h.parlak)
                gogus: h.carp(h.karis(Qt.rgba(0.80, 0.74, 0.66, 1), Qt.rgba(0.38, 0.36, 0.34, 1), h.gece), h.parlak)
                basRenk: h.carp(h.karis(Qt.rgba(0.40, 0.32, 0.26, 1), Qt.rgba(0.20, 0.17, 0.15, 1), h.gece), h.parlak)
                yanak: h.carp(h.karis(Qt.rgba(0.80, 0.74, 0.66, 1), Qt.rgba(0.38, 0.36, 0.34, 1), h.gece), h.parlak)
            }
        }

        // ---- kütük üstündeki odun, yarılmış odunlar, kütüğe saplı balta ----
        Rectangle {
            visible: h.kutukDurum === 1
            x: (E.KUTUK - 0.0026) * h.eh; y: (h.yG - 0.0066 - 0.0068) * h.eh
            width: 0.0052 * h.eh; height: 0.0068 * h.eh; radius: width * 0.15
            color: h.odunRenk
        }
        Repeater {
            model: h.kutukDurum === 2 ? 2 : 0
            Rectangle {
                required property int index
                x: (E.KUTUK + (index === 0 ? -0.0105 : 0.0045)) * h.eh; y: (h.yG - 0.0022) * h.eh
                width: 0.0062 * h.eh; height: 0.0024 * h.eh; radius: height / 2
                rotation: index === 0 ? -8 : 10
                color: index === 0 ? h.odunRenk : Qt.lighter(h.odunRenk, 1.2)
            }
        }
        Item {
            visible: h.baltaKutukte
            x: (E.KUTUK + 0.0012) * h.eh; y: (h.yG - 0.0064) * h.eh
            rotation: 38
            Rectangle { x: -width / 2; y: -height; width: 0.0009 * h.eh; height: 0.0105 * h.eh; color: h.odunRenk }
            Rectangle { x: -0.0026 * h.eh; y: -0.0004 * h.eh; width: 0.0040 * h.eh; height: 0.0018 * h.eh; color: h.carp(Qt.rgba(0.49, 0.53, 0.59, 1), h.parlak) }
        }

        // ---- karda ayak izleri ----
        Repeater {
            model: izModel
            Rectangle {
                required property real x0
                required property real y0
                required property real t0
                x: x0 * h.eh - width / 2
                y: (y0 + 0.0005) * h.eh
                width: 0.0028 * h.eh; height: 0.0010 * h.eh; radius: height / 2
                color: h.carp(karis2(), 1.0)
                function karis2() { return h.karK >= 0.3 ? h.karis(Qt.rgba(0.62, 0.68, 0.78, 1), Qt.rgba(0.27, 0.31, 0.38, 1), h.gece)
                                                         : h.karis(Qt.rgba(0.28, 0.23, 0.19, 1), Qt.rgba(0.10, 0.09, 0.08, 1), h.gece); }
                opacity: 0.6 * Math.max(0, 1 - (h.zaman - t0) / 110)
            }
        }

        // ---- yerdeki fener ----
        Fener {
            visible: h.fenerYerde && h.fenerVar
            x: h.fenerX * h.eh; y: (h.yG + 0.0002) * h.eh
            eh: h.eh; t: h.zaman; parlak: h.parlak
        }

        // ---- v5: mangal ızgarası (ateş çukurunun üstünde) ----
        Item {
            visible: h.mangal
            x: E.ATES * h.eh; y: h.yG * h.eh
            Rectangle { x: -0.0075 * h.eh; y: -0.0052 * h.eh; width: 0.0150 * h.eh; height: Math.max(1, 0.0007 * h.eh); color: "#2a2e36" }
            Repeater {
                model: 5
                Rectangle {
                    required property int index
                    x: (-0.0065 + index * 0.0032) * h.eh; y: -0.0056 * h.eh
                    width: Math.max(1, 0.0005 * h.eh); height: 0.0010 * h.eh; color: "#2a2e36"
                }
            }
            Repeater {   // ızgaradaki yemekler (v7: karga ya da ayı bir tane alabilir)
                model: h.izgaraYemek
                Rectangle {
                    required property int index
                    x: (-0.0055 + index * 0.0040) * h.eh; y: -0.0064 * h.eh
                    width: 0.0026 * h.eh; height: 0.0011 * h.eh; radius: height / 2
                    color: h.carp(Qt.rgba(0.55, 0.28, 0.20, 1), h.parlak * (1.15 - 0.4 * h.gece))
                }
            }
            Rectangle { x: -0.0068 * h.eh; y: -0.0052 * h.eh; width: Math.max(1, 0.0006 * h.eh); height: 0.0052 * h.eh; color: "#2a2e36" }
            Rectangle { x: 0.0062 * h.eh; y: -0.0052 * h.eh; width: Math.max(1, 0.0006 * h.eh); height: 0.0052 * h.eh; color: "#2a2e36" }
        }
        // ateşin sol yanındaki ikinci oturma kütüğü (ziyaret sırasında)
        OturmaKutugu { visible: h.mangal; x: E.ATES_SOL * h.eh; y: h.yG * h.eh }

        // ---- v5: misafir arkadaş ----
        Adam {
            visible: h.kizOpak > 0.01
            opacity: h.kizOpak
            x: h.kizX * h.eh; y: h.kizY * h.eh
            boyPx: h.boy * 0.93 * h.eh
            yon: h.kizYon
            poz: h.kizPoz
            faz: h.kizPozT
            alet: h.kizAlet
            oturma: h.kizOturma / 0.93
            nod: h.nod
            sac: true
            sacRenk: h.carp(h.karis(Qt.rgba(0.42, 0.28, 0.20, 1), Qt.rgba(0.22, 0.15, 0.11, 1), h.gece), h.parlak)
            renk: h.carp(h.karis(Qt.rgba(0.20, 0.26, 0.30, 1), Qt.rgba(0.07, 0.085, 0.10, 1), h.gece), h.parlak)
            bere: h.carp(h.karis(Qt.rgba(0.90, 0.88, 0.84, 1), Qt.rgba(0.50, 0.50, 0.50, 1), h.gece), h.parlak)
            tahta: h.odunRenk; gece: h.gece; parlak: h.parlak
            metal: h.carp(h.karis(Qt.rgba(0.55, 0.60, 0.66, 1), Qt.rgba(0.30, 0.33, 0.38, 1), h.gece), h.parlak)
        }

        // ---- adam ----
        Adam {
            id: adam
            visible: h.adamOpak > 0.01 && !(h.motorBinili && h.motorDisarda)
            opacity: h.adamOpak
            x: h.adamX * h.eh; y: h.adamY * h.eh
            boyPx: h.boy * h.eh
            yon: h.yon
            poz: h.poz
            faz: h.pozT
            nod: h.nod
            oturma: h.oturma
            tasiTur: h.tasiTur
            alet: h.alet
            tasiyor: h.tasiyor
            renk: h.siluet
            bere: h.carp(h.karis(Qt.rgba(0.75, 0.38, 0.42, 1), Qt.rgba(0.36, 0.17, 0.20, 1), h.gece), h.parlak)
            tahta: h.odunRenk; gece: h.gece; parlak: h.parlak
            metal: h.carp(h.karis(Qt.rgba(0.55, 0.60, 0.66, 1), Qt.rgba(0.30, 0.33, 0.38, 1), h.gece), h.parlak)
        }

        // ---- v8: kayık (adamın önünde: içine oturunca bacakları gövdenin arkasında kalır) ----
        Item {
            id: kayikCizim
            visible: h.iskeleGor > 0.02
            opacity: h.iskeleGor
            x: h.kayikX * h.eh; y: (h.kayikY + 0.00018 * Math.sin(h.zaman * 1.3)) * h.eh
            readonly property real kb: 0.022 * h.eh
            readonly property color gvd: h.carp(h.karis(Qt.rgba(0.50, 0.36, 0.27, 1), Qt.rgba(0.20, 0.15, 0.13, 1), h.gece), h.parlak)
            // kürek: kayıkta kürek çekerken suya dalıp çıkar, değilse kayığın içinde yatar
            Rectangle {
                readonly property real a: h.kayikBinili && h.poz === "kurekCek" ? -150 - 40 * Math.cos(2 * Math.PI * h.kurekFaz) : -96
                x: h.yon * 0.0012 * h.eh; y: -0.0042 * h.eh
                width: Math.max(1, 0.0006 * h.eh); height: 0.0130 * h.eh
                transformOrigin: Item.Top
                rotation: h.yon > 0 ? -a : a
                color: Qt.lighter(h.odunRenk, 1.1)
                Rectangle { x: -width / 2 + parent.width / 2; y: parent.height - height; width: 0.0018 * h.eh; height: 0.0036 * h.eh; radius: width * 0.4; color: parent.color }
            }
            Rectangle { x: -parent.kb / 2; y: -0.0032 * h.eh; width: parent.kb; height: 0.0032 * h.eh; radius: height * 0.5; color: parent.gvd }
            Rectangle { x: -parent.kb / 2; y: -0.0032 * h.eh; width: parent.kb; height: Math.max(1, 0.0008 * h.eh); radius: height / 2; color: Qt.lighter(parent.gvd, 1.25) }
            Rectangle { x: -parent.kb * 0.40; y: -0.0018 * h.eh; width: parent.kb * 0.8; height: Math.max(1, 0.0004 * h.eh); color: Qt.darker(parent.gvd, 1.4) }
            Rectangle { x: -parent.kb / 2 - 0.0008 * h.eh; y: -0.0044 * h.eh; width: 0.0026 * h.eh; height: 0.0016 * h.eh; radius: height / 2; color: parent.gvd; rotation: -25 }   // pruva
            Rectangle { x: parent.kb / 2 - 0.0018 * h.eh; y: -0.0044 * h.eh; width: 0.0026 * h.eh; height: 0.0016 * h.eh; radius: height / 2; color: parent.gvd; rotation: 25 }
        }
        // elindeki fener (geride kalan elde, aşağı sarkar)
        Fener {
            visible: h.fenerElde && h.fenerVar && h.adamOpak > 0.01
            opacity: h.adamOpak
            x: (h.adamX - h.yon * 0.0018) * h.eh; y: (h.adamY - 0.0078) * h.eh
            eh: h.eh; t: h.zaman; parlak: h.parlak
            sallan: h.poz === "yuru" ? Math.sin(2 * Math.PI * h.pozT / 0.9) * 10 : 0
        }

        // ---- uçuşan parçalar: odun yongası, kürekle atılan kar, saçaktan düşen kar ----
        Repeater {
            model: parcaModel
            Rectangle {
                required property int index
                required property string tur
                required property real x0
                required property real y0
                required property real vx
                required property real vy
                required property real b
                required property real t0
                readonly property real yas: Math.max(0, h.zaman - t0)
                x: (x0 + vx * yas) * h.eh - width / 2
                y: (tur === "buhar" ? y0 + vy * yas : Math.min(h.yG + 0.0004, y0 + vy * yas + 0.5 * 0.11 * yas * yas)) * h.eh - height / 2
                width: (tur === "balik" || tur === "sosis" ? b * 1.8 : b) * h.eh * (tur === "buhar" ? 1 + yas : 1); height: b * h.eh * (tur === "buhar" ? 1 + yas : (tur === "balik" || tur === "sosis" ? 0.6 : 1))
                radius: tur === "yonga" ? 0 : height / 2
                rotation: tur === "yonga" ? yas * 400 : (tur === "balik" || tur === "sosis" ? yas * 300 : 0)
                color: tur === "yonga" ? Qt.lighter(h.odunRenk, 1.3) : (tur === "balik" ? "#b8c4d2"
                     : tur === "sosis" ? h.carp(Qt.rgba(0.55, 0.28, 0.20, 1), h.parlak * (1.15 - 0.4 * h.gece))
                     : tur === "yem" ? h.carp(Qt.rgba(0.80, 0.70, 0.45, 1), h.parlak * (1.1 - 0.5 * h.gece))
                     : tur === "yaprak" ? h.carp(index % 2 ? Qt.rgba(0.82, 0.48, 0.20, 1) : Qt.rgba(0.72, 0.30, 0.20, 1), h.parlak * (1.1 - 0.6 * h.gece))
                     : tur === "kabuk" ? h.carp(Qt.rgba(0.50, 0.42, 0.35, 1), h.parlak * (1.1 - 0.5 * h.gece))
                     : tur === "karAt" && h.karK < 0.3 ? Qt.darker(h.zeminRenk, 1.3) : h.karRenk)
                opacity: tur === "buhar" ? 0.35 * Math.max(0, 1 - yas / 2.0) : Math.max(0, 1 - yas / (tur === "balik" || tur === "sosis" ? 2.0 : 1.4))
            }
        }
    }
}
