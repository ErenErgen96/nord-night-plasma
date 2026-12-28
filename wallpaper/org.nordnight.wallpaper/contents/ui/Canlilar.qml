import QtQuick
import QtQuick.LocalStorage

// Nord Gece v4: uzaktaki canlılar. Ara ara ve teker teker (aynı anda kalabalık olmasın diye):
// - dağ eteğinden geçen, pencereleri ışıl ışıl küçük bir gece treni (ışıkları gölde yansır)
// - kıyı boyunca gelip geçen tilki: koklar, oturur, karda fare avlar gibi dalış yapar
//   (adam dışarıdaysa onu görünce kaçar)
// - kıyıya inip su içen ren geyiği (bazen yanında yavrusu)
// v6: tilki ve geyik ekranın dışından gelip dışına gider, her seferinde güzergâhı ve yaptıkları
//   farklıdır, seyrek gelir (aynı hayvan en erken 8 dakika sonra). v5'teki hata düzeldi: durunca
//   olay başa sarıyor, tilki ve geyik aynı yerde doğup kaybolarak sonsuz döngüye giriyordu.
// - geceleri nadiren gökyüzünü çizen kayan yıldız
// v7: kar tavşanı, su samuru, kayıp penguen, vaşak (gece ağaçların arasında iki parlak göz), dolunay
//   gecelerinde uzak sırtta uluyan kurtlar, ayının kulübeye uğradığı kısım (AyiOlayi.qml) ve trenle gelen
//   güncelleme paketleri. Her hayvanın kendi bekleme süresi var; süreler yalnızca masaüstü görünürken
//   akar ve diskte saklanır (Plasma yeniden başlasa da sayaç kaldığı yerden devam eder). İki olay
//   arasında daha uzun boşluk bırakılır, sahne kalabalık görünmez. Hayvanlar karda iz bırakır; izler
//   15 dakika kadar kalır, sen bakmazken birinin gelip gittiğini anlarsın.
// Hepsi sahnenin kare saatiyle ilerler (ilerle(dt)); duvar kağıdı dururken onlar da durur.
// Gölde yansıyanlar için aynı şekil, kıyı çizgisine göre ters çevrilip soluk çizilir.
Item {
    id: c

    property real gece: 1
    property real parlak: 1
    property bool adamDisarida: false
    property real yH: 0.665
    property real yM: 0.669
    property string test: ""             // önizleme: bu canlıyı hemen başlat
    property bool elle: false            // v7.1 vitrin: kendi kendine olay seçmez, sayaçlara dokunmaz
    property real kulubeX: 0             // kulübenin ekrandaki ortası ve yarı genişliği (tren arkasından geçer)
    property real kulubeYari: 0

    readonly property real ww: width
    readonly property real hh: height
    readonly property bool hareketli: olay !== "" || kutuModel.count > 0

    property string olay: ""             // tren, tilki, geyik, yildiz; v7: tavsan, samur, penguen, vasak, kurt, ayi
    property real olayT: 0
    property real sonraki: 70 + Math.random() * 70
    property real zaman: 0

    // ---- v7: girişler ----
    property real seyrek: 1              // ninni modunda 2: olaylar seyrekleşir
    property bool ayDolunay: false       // dolunaya yakın (kurtlar)
    property bool ayYukarda: false       // ay gökyüzünde
    property point ayNokta: Qt.point(0.5, 0.2)   // ayın ekrandaki yeri (0..1)
    property real bulut: 0
    property int paketBekleyen: 0        // trenin bırakacağı paket sayısı (main.qml)
    signal paketDustu()                  // bir paket kulübenin yanına düştü
    property var ayi: null               // AyiOlayi (main.qml)
    // ---- v8: mevsim (main.qml) ----
    property string mev: "kis"
    property real karK: 1
    property real camurK: 0
    property color zeminRenk: "#5a6050"
    property real agacKar: 1
    property alias kulubeYeri: kulubeYuvasi

    // gölde yansıyan yer: kıyıya uzaklığın 1/1,25'i kadar aşağıda (göl gölgelendiricisiyle aynı)
    function yansiY(y) { return yM * hh + (yM * hh - y) / 1.25; }

    // v6: her olay kendi başlangıcını burada kurar (v5'te "olayT < dt" kontrolü ara sıfırlamalarda
    // olayı başa sarıyordu)
    function basla(ad) {
        olay = ad; olayT = 0;
        if (ad === "tren") { trenX = 1.06; trenDur = 0; trenDurdu = false; }
        else if (ad === "tilkiYavru") { olay = "tilki"; tilkiKur(true); }
        else if (ad === "tilki") tilkiKur(c.mev === "ilk" && Math.random() < 0.55);
        else if (ad === "mus") musKur();
        else if (ad === "kunduz") kunduzKur();
        else if (ad === "dalgic") dalgicKur();
        else if (ad === "kazYuz") kazYuzKur();
        else if (ad === "geyik") geyikKur();
        else if (ad === "tavsan") tavsanKur();
        else if (ad === "samur") samurKur();
        else if (ad === "penguen") penguenKur();
        else if (ad === "vasak") vasakKur();
        else if (ad === "kurt") kurtKur();
        else if (ad === "ayi") { if (!ayi || !ayi.basla()) { olay = ""; sonraki = 5; return; } }
        if (ad === "tilki" || ad === "geyik" || ad === "tilkiYavru") sonGelis[ad === "tilkiYavru" ? "tilki" : ad] = zaman;
        if (ad === "mus" || ad === "kunduz" || ad === "dalgic" || ad === "kazYuz") sonGelis[ad] = zaman;
        if (kalan[ad] !== undefined && !elle) kalan[ad] = sureSec(ad);
    }
    property var sonGelis: ({ tilki: -9999, geyik: -9999, mus: -9999, kunduz: -9999, dalgic: -9999, kazYuz: -9999 })
    function bekledi(ad, sn) { return test === ad || zaman - sonGelis[ad] > (sn || 480); }
    // v7: seyrek hayvanların bekleme süreleri (sn, yalnızca masaüstü görünürken akar)
    readonly property var araliklar: ({ tavsan: [600, 1200], samur: [600, 1200], ayi: [3600, 7200],
                                        vasak: [3600, 7200], penguen: [7200, 10800], kurt: [1500, 2700] })
    // v8: baharda aç ayı daha sık gelir; yazın ve sonbaharda arada
    function sureSec(ad) { var r = araliklar[ad]; var k = ad === "ayi" ? ({ kis: 1, ilk: 0.45, yaz: 0.7, son: 0.7 })[c.mev] || 1 : 1; return rnd(r[0], r[1]) * k; }
    property var kalan: ({ tavsan: 0, samur: 0, ayi: 0, vasak: 0, penguen: 0, kurt: 0 })
    function kosulTamam(ad) {
        if (test === ad) return true;
        if (ad === "vasak") return c.gece > 0.65;
        if (ad === "kurt") return c.gece > 0.7 && c.ayDolunay && c.ayYukarda && c.bulut < 0.7;
        if (ad === "ayi") return c.ayi !== null && c.ayi.hazir;
        return true;
    }
    function sec() {
        // önce sırası gelmiş seyrek konuklar (ayı, penguen, vaşak, kurtlar)
        var nadir = ["ayi", "penguen", "vasak", "kurt"];
        for (var n = 0; n < nadir.length; n++)
            if (kalan[nadir[n]] <= 0 && kosulTamam(nadir[n])) return nadir[n];
        var l = [["tren", c.paketBekleyen > 0 ? 6 : 2], ["tilki", bekledi("tilki") ? 1.2 : 0], ["geyik", bekledi("geyik") ? 1.2 : 0],
                 ["tavsan", kalan.tavsan <= 0 ? 1.6 : 0], ["samur", kalan.samur <= 0 ? 1.6 : 0],
                 ["yildiz", c.gece > 0.6 ? 2.5 : 0],
                 // v8: mevsime özel konuklar
                 ["mus", c.mev === "son" && bekledi("mus", 1500) ? 1.6 : 0],
                 ["kunduz", c.mev === "yaz" && bekledi("kunduz", 1200) ? (kunduzBugun() ? 0.8 : 2.4) : 0],
                 ["dalgic", c.mev === "yaz" && bekledi("dalgic", 900) ? 1.6 : 0],
                 ["kazYuz", c.mev === "yaz" && c.gece < 0.8 && bekledi("kazYuz", 1500) ? 1.4 : 0]];
        var top = 0, i;
        for (i = 0; i < l.length; i++) top += l[i][1];
        var r = Math.random() * top;
        for (i = 0; i < l.length; i++) { r -= l[i][1]; if (r <= 0) return l[i][0]; }
        return "tren";
    }
    // sayaçlar diskte (LocalStorage, kulübeyle aynı veritabanı)
    property var db: null
    function vt() {
        if (db) return db;
        try {
            db = LocalStorage.openDatabaseSync("NordGece", "", "Nord Gece duvar kağıdı", 100000);
            db.transaction(function (tx) { tx.executeSql("CREATE TABLE IF NOT EXISTS kv(k TEXT PRIMARY KEY, v TEXT)"); });
        } catch (e) { db = null; }
        return db;
    }
    function sayacOku() {
        var k = {};
        for (var ad in araliklar) k[ad] = rnd(araliklar[ad][0] * 0.25, araliklar[ad][1] * 0.8);   // ilk açılışta biraz daha erken
        var d = vt();
        if (d) {
            try {
                d.readTransaction(function (tx) {
                    var r = tx.executeSql("SELECT v FROM kv WHERE k = 'canliSayac'");
                    if (r.rows.length > 0) {
                        var o = JSON.parse(r.rows.item(0).v);
                        for (var a in o) if (k[a] !== undefined) k[a] = Math.max(0, Math.min(araliklar[a][1], Number(o[a])));
                    }
                });
            } catch (e) {}
        }
        kalan = k;
    }
    function sayacYaz() {
        var d = vt(); if (!d) return;
        var v = JSON.stringify(kalan);
        try { d.transaction(function (tx) { tx.executeSql("INSERT OR REPLACE INTO kv(k, v) VALUES('canliSayac', ?)", [v]); }); } catch (e) {}
    }
    Component.onCompleted: { if (!elle) sayacOku(); kunduzOku(); }
    // v7.1 vitrin: ayı kulübeyi atlayıp doğrudan ön planda geçer
    function vitrinAyi() {
        if (olay !== "" || !ayi) return false;
        olay = "ayi"; olayT = 0;
        if (!ayi.vitrinBasla()) { olay = ""; return false; }
        return true;
    }
    property real yazSay: 0
    function rnd(a, b) { return a + Math.random() * (b - a); }
    // kıyıda durulacak rastgele yerler: kulübenin önü ve sağdaki büyük çamlar hariç
    function durakSec(n, yon) {
        var xs = [];
        for (var i = 0; i < 40 && xs.length < n; i++) {
            var x = rnd(0.27, 0.79);
            var uzak = true;
            for (var j = 0; j < xs.length; j++) if (Math.abs(xs[j] - x) < 0.07) uzak = false;
            if (uzak) xs.push(x);
        }
        xs.sort(function (a, b) { return yon > 0 ? a - b : b - a; });
        return xs;
    }
    function ilerle(dt) {
        zaman += dt;
        if (!elle) {
            for (var ad in kalan) if (kalan[ad] > 0) kalan[ad] -= dt;
            yazSay += dt;
            if (yazSay > 120) { yazSay = 0; sayacYaz(); }
        }
        izIlerle(dt);
        kutuIlerle(dt);
        if (olay === "") {
            if (elle) return;
            if (test !== "") { basla(test); return; }
            sonraki -= dt;
            if (sonraki <= 0) basla(sec());
            return;
        }
        olayT += dt;
        if (olay === "tren") trenIlerle(dt);
        else if (olay === "tilki") tilkiIlerle(dt);
        else if (olay === "geyik") geyikIlerle(dt);
        else if (olay === "yildiz") { if (olayT > 1.1) bitir(); }
        else if (olay === "tavsan") tavsanIlerle(dt);
        else if (olay === "samur") samurIlerle(dt);
        else if (olay === "penguen") penguenIlerle(dt);
        else if (olay === "vasak") vasakIlerle(dt);
        else if (olay === "kurt") kurtIlerle(dt);
        else if (olay === "ayi") { if (!ayi || !ayi.ilerle(dt)) bitir(); }
        else if (olay === "mus") musIlerle(dt);
        else if (olay === "kunduz") kunduzIlerle(dt);
        else if (olay === "dalgic") dalgicIlerle(dt);
        else if (olay === "kazYuz") kazYuzIlerle(dt);
    }
    function bitir() {
        olay = "";
        sonraki = test !== "" ? 2 : (100 + Math.random() * 140) * seyrek;
        if (!elle) sayacYaz();
    }

    function karis(c1, c2, k) { return Qt.rgba(c1.r + (c2.r - c1.r) * k, c1.g + (c2.g - c1.g) * k, c1.b + (c2.b - c1.b) * k, 1); }
    function carp(cc, k) { return Qt.rgba(Math.min(1, cc.r * k), Math.min(1, cc.g * k), Math.min(1, cc.b * k), 1); }
    readonly property real kararma: parlak * (1.0 - 0.55 * gece)

    // =============================== tren ===============================
    property real trenX: 1.06
    readonly property real trenY: (yH - 0.022) * hh
    // v7: bırakılacak paket varsa tren kulübenin sağındaki açıklıkta yavaşlayıp durur, üçüncü vagondan
    // paketler birer birer kulübenin yanına yuvarlanır, sonra yoluna devam eder
    property real trenDur: 0
    property bool trenDurdu: false
    property int trenBirakti: 0
    readonly property real trenDurX: c.ww > 0 ? (c.kulubeX + c.hh * 0.085 - c.hh * 0.001 * (12 + 2 * 16 + 7.5)) / c.ww : 0.3
    function trenIlerle(dt) {
        var hiz = 1 / 55;                        // ekranı yaklaşık 55 saniyede geçer
        if (c.paketBekleyen > 0 && !trenDurdu && trenX > trenDurX) {
            var k = (trenX - trenDurX) / 0.05;
            hiz *= Math.max(0.06, Math.min(1, k));
            if (trenX - hiz * dt <= trenDurX) { trenX = trenDurX; trenDurdu = true; trenDur = 0; trenBirakti = 0; return; }
        }
        if (trenDurdu && trenDur >= 0) {
            trenDur += dt;
            if (c.paketBekleyen > 0 && trenDur > 1.6 + trenBirakti * 1.5) {
                kutuAt(); trenBirakti++;
                c.paketBekleyen--;
            }
            if (c.paketBekleyen <= 0 && trenDur > 2.5 + trenBirakti * 1.5) trenDur = -1;   // kalkış
            return;
        }
        if (trenDurdu) hiz *= Math.min(1, 0.06 + (trenDurX - trenX) / 0.05);   // yavaşça hızlanır
        trenX -= hiz * dt;
        if (trenX < -0.12) bitir();
    }
    // düşen paketler: vagondan kulübenin yanındaki yığına
    ListModel { id: kutuModel }
    function kutuAt() {
        var vx = c.trenX * c.ww + c.hh * 0.001 * (12 + 2 * 16 + 7.5);
        kutuModel.append({ x0: vx, y0: c.trenY - c.hh * 0.002, x1: c.kulubeX + c.hh * (0.0555 + (Math.random() - 0.5) * 0.006),
                           y1: (c.yM - 0.0015) * c.hh, t: 0 });
    }
    function kutuIlerle(dt) {
        for (var i = kutuModel.count - 1; i >= 0; i--) {
            var t = kutuModel.get(i).t + dt;
            if (t > 1.3) { kutuModel.remove(i); c.paketDustu(); }
            else kutuModel.setProperty(i, "t", t);
        }
    }
    Repeater {
        model: kutuModel
        Rectangle {
            required property real x0
            required property real y0
            required property real x1
            required property real y1
            required property real t
            readonly property real k: Math.min(1, t / 1.1)
            readonly property real b: c.hh * 0.0042
            x: x0 + (x1 - x0) * k - b / 2
            y: y0 + (y1 - y0) * k * k - c.hh * 0.010 * Math.sin(Math.PI * k) - b
            width: b; height: b * 0.92; radius: b * 0.08
            rotation: k * 220
            opacity: t > 1.1 ? Math.max(0, 1 - (t - 1.1) / 0.2) : 1
            color: c.carp(c.karis(Qt.rgba(0.62, 0.50, 0.38, 1), Qt.rgba(0.30, 0.25, 0.21, 1), c.gece), c.parlak)
        }
    }
    component Tren: Item {
        id: tr
        property bool yansima: false
        readonly property real u: c.hh * 0.001
        visible: c.olay === "tren"
        x: c.trenX * c.ww
        y: yansima ? c.yansiY(c.trenY) : c.trenY
        opacity: yansima ? 0.35 : 1
        transform: Scale { yScale: tr.yansima ? -0.8 : 1 }
        // lokomotif ve farı (kulübenin arkasından geçerken görünmez)
        Item {
        visible: Math.abs(c.trenX * c.ww - c.kulubeX) > c.kulubeYari
        Rectangle { x: -tr.u * 3; y: -tr.u * 5; width: tr.u * 14; height: tr.u * 5; radius: tr.u * 1.2; color: c.carp(Qt.rgba(0.20, 0.22, 0.26, 1), c.parlak) }
        Rectangle { x: -tr.u * 3.5; y: -tr.u * 3.8; width: tr.u * 1.6; height: tr.u * 1.2; radius: tr.u * 0.6; color: "#fff1c8" }
        Rectangle { x: -tr.u * 26; y: -tr.u * 4.6; width: tr.u * 22; height: tr.u * 2.6; radius: height / 2; color: "#fff1c8"; opacity: 0.12 * c.gece
                    transform: Translate { x: 0 } }
        }
        Repeater {   // vagonlar ve ışıklı pencereleri
            model: 5
            Item {
                required property int index
                x: tr.u * (12 + index * 16)
                visible: Math.abs(c.trenX * c.ww + x + tr.u * 7.5 - c.kulubeX) > c.kulubeYari
                Rectangle { y: -tr.u * 4.6; width: tr.u * 15; height: tr.u * 4.6; radius: tr.u * 0.8; color: c.carp(Qt.rgba(0.24, 0.20, 0.22, 1), c.parlak) }
                Repeater {
                    model: 4
                    Rectangle {
                        required property int index
                        x: tr.u * (1.8 + index * 3.3); y: -tr.u * 3.6
                        width: tr.u * 2.0; height: tr.u * 1.5
                        color: "#f2d08a"; opacity: 0.35 + 0.65 * c.gece
                    }
                }
            }
        }
    }
    Tren {}
    // v7.2: trenin yansıması önündeki orman ve kulübe maskesiyle kesilir (ağaçların ve kulübenin
    // arkasındayken gölde de görünmez)
    property var ormanMaske: null        // main.qml: trenin önüne çizilen orman katmanı
    property real maskeY0: 0             // o katmanın ekrandaki bandı (ekran yüksekliği cinsinden)
    property real maskeY1: 0
    Item {
        id: trenYansimaKap
        x: 0; y: c.yM * c.hh
        width: c.ww; height: c.hh * 0.085
        visible: c.olay === "tren"
        layer.enabled: visible && c.ormanMaske !== null
        layer.effect: ShaderEffect {
            property var maske: c.ormanMaske
            property real yM: c.yM
            property real bY0: c.maskeY0
            property real bY1: c.maskeY1
            property real kY0: c.yM
            property real kY1: c.yM + 0.085
            fragmentShader: Qt.resolvedUrl("shaders/yansima_maske.frag.qsb")
        }
        Item {
            y: -trenYansimaKap.y
            width: c.ww; height: c.hh
            Tren { yansima: true }
        }
    }

    // v5: trenin önüne çizilecek orman/kulübe katmanı buraya yerleşir (main.qml'den)
    property alias ormanYeri: ormanYuvasi
    Item { id: ormanYuvasi; anchors.fill: parent }
    // v7: kulübenin duvarındakiler (pencereler, kapı, duman) ormanın önüne, hayvanların arkasına
    Item { id: kulubeYuvasi; anchors.fill: parent }

    // =============================== tilki ===============================
    property real tilkiX: -0.05
    property int tilkiYon: 1
    property string tilkiHal: "yuru"      // yuru, kokla, bak, otur, cok (avlanmaya çömelir), atla, dal, kac
    property real tilkiOpak: 1
    property real tilkiZip: 0             // zıplarken yerden yükseklik (ekran yüksekliği cinsinden)
    property real tilkiEgim: 0            // dalışta gövdenin eğimi (derece)
    property real tilkiHiz: 0.011
    property var tilkiYol: []
    property int tilkiI: 0
    property real tilkiT: 0
    property real tilkiBasX: 0
    // v8: baharda tilki bazen yavrularıyla gelir: yavrular annenin peşinden yuvarlana yuvarlana koşar
    property int tilkiYavruSay: 0
    property var yavrular: []            // [{x, rot, hop, t, sonraki}]
    property int yavruRev: 0
    function tilkiKur(yavrulu) {
        var soldan = Math.random() < 0.5;
        var bas = soldan ? -0.05 : 1.05, yon = soldan ? 1 : -1;
        var geri = Math.random() < 0.3;                      // bir yere kadar gelip geri dönsün
        var xs = durakSec(geri ? 1 : 1 + Math.floor(Math.random() * 3), yon);
        var yol = [];
        var hiz = rnd(0.008, 0.014);
        var isler = yavrulu ? ["kokla", "otur", "otur", "bak", "oyna"] : ["kokla", "kokla", "bak", "otur", "avla", "avla"];
        for (var i = 0; i < xs.length; i++) {
            yol.push({ git: xs[i], hiz: hiz });
            var is = isler[Math.floor(Math.random() * isler.length)];
            if (is === "avla") {
                yol.push({ hal: "cok", sure: rnd(1.2, 2.5) }, { hal: "atla", sure: 0.75 }, { hal: "dal", sure: rnd(1.0, 2.2) });
                if (Math.random() < 0.4) yol.push({ hal: "cok", sure: rnd(0.8, 1.5) }, { hal: "atla", sure: 0.75 }, { hal: "dal", sure: rnd(0.8, 1.6) });
            } else if (is === "otur") yol.push({ hal: "otur", sure: rnd(4, 9) });
            else if (is === "oyna") yol.push({ hal: "otur", sure: rnd(9, 14), oyna: true });
            else if (is === "bak") yol.push({ hal: "bak", sure: rnd(2, 4) });
            else yol.push({ hal: "kokla", sure: rnd(2.5, 5) });
            if (Math.random() < 0.3) yol.push({ hal: "bak", sure: rnd(1.2, 2.5) });
        }
        yol.push({ git: geri ? bas : (soldan ? 1.05 : -0.05), hiz: rnd(0.010, 0.017) });
        tilkiX = bas; tilkiYon = yon; tilkiHal = "yuru"; tilkiOpak = 1; tilkiZip = 0; tilkiEgim = 0;
        tilkiYol = yol; tilkiI = 0; tilkiT = 0; tilkiBasX = bas;
        tilkiYavruSay = yavrulu ? 2 + Math.floor(Math.random() * 2) : 0;
        var l = [];
        for (var j = 0; j < tilkiYavruSay; j++) l.push({ x: bas - yon * (0.012 + j * 0.010), rot: 0, hop: 0, t: -1, sonraki: rnd(1.5, 5), yon: yon });
        yavrular = l;
    }
    function yavruIlerle(dt) {
        if (tilkiYavruSay === 0) return;
        var s = tilkiYol[tilkiI];
        var oyun = s && s.oyna;
        for (var j = 0; j < yavrular.length; j++) {
            var y = yavrular[j];
            var hedef = c.tilkiX - c.tilkiYon * (0.010 + j * 0.009) + (oyun ? 0.012 * Math.sin(zaman * 0.9 + j * 2.1) : 0);
            if (c.tilkiHal === "kac") hedef = c.tilkiX - c.tilkiYon * (0.008 + j * 0.006);
            var f = hedef - y.x;
            var hiz = c.tilkiHal === "kac" ? 0.045 : (oyun ? 0.016 : 0.022);
            if (Math.abs(f) > 0.002) { y.yon = f > 0 ? 1 : -1; y.x += y.yon * Math.min(Math.abs(f), hiz * dt); y.yuru = true; }
            else y.yuru = false;
            // takla: arada bir öne yuvarlanır, birbirine çarpıp düşer
            y.sonraki -= dt * (oyun ? 2.2 : 1);
            if (y.t < 0 && y.sonraki <= 0) { y.t = 0; y.sonraki = rnd(2.5, 6); }
            if (y.t >= 0) {
                y.t += dt;
                var k = Math.min(1, y.t / 0.75);
                y.rot = 360 * k * y.yon; y.hop = 0.004 * Math.sin(Math.PI * k);
                if (k >= 1) { y.t = -1; y.rot = 0; y.hop = 0; }
            }
        }
        yavruRev++;
    }
    function tilkiIlerle(dt) {
        yavruIlerle(dt);
        if (tilkiHal === "kac") {
            tilkiX += tilkiYon * 0.040 * dt;
            tilkiZip = 0; tilkiEgim = 0;
            var yavruIcerde = false;
            for (var j = 0; j < yavrular.length; j++) if (yavrular[j].x > -0.05 && yavrular[j].x < 1.05) yavruIcerde = true;
            if ((tilkiX < -0.06 || tilkiX > 1.06) && !yavruIcerde) bitir();
            return;
        }
        // adam dışarıdaysa ve tilki bir yerde durmuşsa: görüp en yakın kenara kaçar
        if (c.adamDisarida && tilkiHal !== "yuru" && tilkiHal !== "atla" && tilkiX > 0 && tilkiX < 1) {
            tilkiHal = "kac"; tilkiYon = tilkiX < 0.5 ? -1 : 1; return;
        }
        var s = tilkiYol[tilkiI];
        if (!s) {
            // yavrular da çıkınca biter
            var ic = false;
            for (var jj = 0; jj < yavrular.length; jj++) if (yavrular[jj].x > -0.05 && yavrular[jj].x < 1.05) ic = true;
            if (!ic || tilkiYavruSay === 0) bitir();
            return;
        }
        tilkiT += dt;
        if (s.git !== undefined) {
            tilkiHal = "yuru"; tilkiZip = 0; tilkiEgim = 0;
            var kalan = s.git - tilkiX;
            tilkiYon = kalan > 0 ? 1 : -1;
            tilkiX += tilkiYon * Math.min(Math.abs(kalan), s.hiz * dt);
            if (Math.abs(s.git - tilkiX) < 0.0005) { tilkiX = s.git; sonrakiTilki(); }
            return;
        }
        tilkiHal = s.hal;
        var k = Math.min(1, tilkiT / s.sure);
        if (s.hal === "atla") {
            // fare avlar gibi: yukarı sıçrar, burnu önde karın içine dalar
            if (tilkiT <= dt + 1e-6) tilkiBasX = tilkiX;
            tilkiZip = 0.011 * Math.sin(Math.PI * k);
            tilkiEgim = -25 + 95 * k;
            tilkiX = tilkiBasX + tilkiYon * 0.006 * k;
        } else if (s.hal === "dal") {
            tilkiZip = 0; tilkiEgim = 70 - 70 * Math.max(0, (k - 0.75) / 0.25);
        } else { tilkiZip = 0; tilkiEgim = 0; }
        if (tilkiT >= s.sure) sonrakiTilki();
    }
    function sonrakiTilki() { tilkiI++; tilkiT = 0; }
    // v8.1: ince uzun burunlu, kara çoraplı, beyaz gerdanlı bir tilki; bacakları eklemli, kuyruğu gür
    component TkBacak: Bacak {
        visible: arka || sahip.hal !== "dal"      // dalışta ön ayaklar karın içinde
        property Item sahip
        property bool arka: false
        property real kay: 0
        u: sahip.u; l1: arka ? 2.8 : 2.6; l2: arka ? 2.9 : 2.7; w0: arka ? 2.6 : 1.7; w1: 0.95; w2: 0.66; pl: 1.3; ph: 0.6
        x: sahip.u * ((arka ? -3.5 : 3.1) + kay); y: -sahip.u * 5.3
        renkAlt: sahip.ayak
        yuruyor: sahip.yuruyor
        acik: sahip.kosuyor ? 38 : 21; diz: sahip.kosuyor ? 70 : 42
        a1: sahip.hal === "atla" ? (arka ? 48 : -58) : (sahip.hal === "dal" ? (arka ? 30 : -70) : (sahip.cokuk ? (arka ? -34 : -30) : (arka ? -10 : 3)))
        a2: sahip.hal === "atla" ? (arka ? 12 : 30) : (sahip.hal === "dal" ? 10 : (sahip.cokuk ? (arka ? 72 : 62) : (arka ? 18 : -3)))
    }
    component Tilki: Item {
        id: tk
        property bool yansima: false
        readonly property real u: c.hh * 0.00108
        readonly property string hal: c.tilkiHal
        readonly property bool kosuyor: hal === "kac"
        readonly property bool yuruyor: hal === "yuru" || kosuyor
        readonly property bool oturuyor: hal === "otur"
        readonly property bool cokuk: hal === "cok"
        readonly property real faz: c.zaman * (kosuyor ? 22 : 11)
        readonly property color renk: c.carp(Qt.rgba(0.72, 0.40, 0.21, 1), c.kararma * 1.1)
        readonly property color koyu: Qt.darker(renk, 1.28)
        readonly property color ayak: c.carp(Qt.rgba(0.17, 0.12, 0.11, 1), c.parlak)
        readonly property color beyaz: c.carp(Qt.rgba(0.93, 0.91, 0.88, 1), c.kararma)
        visible: c.olay === "tilki" && c.tilkiOpak > 0.01
        opacity: c.tilkiOpak * (yansima ? 0.35 : 1)
        x: c.tilkiX * c.ww
        y: yansima ? c.yansiY(c.yM * c.hh - c.hh * 0.0004) : c.yM * c.hh - c.hh * 0.0004
        transform: [Scale { xScale: c.tilkiYon; yScale: tk.yansima ? -0.8 : 1 }]
        Item {
            y: -c.tilkiZip * c.hh - (tk.hal === "dal" ? tk.u * 2.4 * Math.min(1, c.tilkiEgim / 60) : 0)      // dalışta yalnızca başı karın içinde
            transform: Rotation { origin.x: tk.u * 1; origin.y: -tk.u * 4; angle: c.tilkiEgim }
            // ---- kuyruk: yürürken hafif sarkar, koşarken düz uzanır, çömelince kalkıp titrer, otururken yere serilir ----
            Item {
                x: tk.oturuyor ? -tk.u * 2.6 : -tk.u * 4.7; y: tk.oturuyor ? -tk.u * 1.0 : -tk.u * (6.3 - (tk.cokuk ? 1.6 : 0))
                rotation: tk.oturuyor ? -3 : (tk.cokuk ? 24 + 9 * Math.sin(c.zaman * 7) : (tk.kosuyor ? 6 + 5 * Math.sin(tk.faz) : (tk.yuruyor ? -20 + 4 * Math.sin(tk.faz * 0.5) : -34 + 5 * Math.sin(c.zaman * 1.6))))
                Sekil { u: tk.u; renk: tk.renk; d: "M.6 -.7C-1.2 -1.5 -3.4 -2 -5.4 -1.6C-6.9 -1.3 -7.9 -.6 -8.7 .5C-7 1.2 -5 1.5 -3.2 1.3C-1.6 1.1 -.4 .8 .5 .6Z" }
                Sekil { u: tk.u; renk: tk.beyaz; d: "M-6.2 -1.45C-7.3 -1 -8 -.4 -8.7 .5C-7.7 .95 -6.7 1.2 -5.7 1.35C-6.2 .9 -6 .5 -6.4 .1C-6 -.3 -6.4 -.9 -6.2 -1.45Z" }
            }
            // ---- ayakta: gövde ve bacaklar ----
            Item {
                visible: !tk.oturuyor
                y: tk.cokuk ? tk.u * 1.7 : (tk.kosuyor ? -tk.u * 0.5 * Math.abs(Math.sin(tk.faz)) : 0)
                rotation: tk.cokuk ? -6 : (tk.kosuyor ? 3 * Math.sin(tk.faz) : 0)
                TkBacak { sahip: tk; arka: true; kay: 0.7; renk: tk.koyu; faz: tk.faz + (tk.kosuyor ? 0.5 : Math.PI) }
                TkBacak { sahip: tk; kay: 0.6; renk: tk.koyu; faz: tk.faz + (tk.kosuyor ? 3.6 : Math.PI * 1.5) }
                Sekil { u: tk.u; renk: tk.renk; d: "M-5.3 -6.2C-5 -7.4 -3.8 -7.8 -2.4 -7.6C-.6 -7.3 1 -7.4 2.6 -7.9C3.6 -8.3 4.6 -8.9 5.2 -8.8C5.9 -8.3 5.7 -6.6 5 -5.4C4.4 -4.4 3.4 -4 2.4 -4C1.2 -4 .2 -4.6 -1.2 -4.8C-2.2 -4.9 -3 -4.3 -4 -4.2C-5 -4.2 -5.6 -5.1 -5.3 -6.2Z" }
                Sekil { u: tk.u; visible: tk.hal !== "kokla" && !tk.cokuk; renk: tk.beyaz; d: "M5.6 -8C5.9 -7 5.6 -6.2 5 -5.4C4.4 -4.4 3.4 -4 2.5 -4C3.4 -4.8 4.2 -5.9 4.5 -7.2Z" }     // gerdan
                TkBacak { sahip: tk; arka: true; renk: tk.renk; faz: tk.faz }
                TkBacak { sahip: tk; renk: tk.renk; faz: tk.faz + (tk.kosuyor ? 3.1 : Math.PI * 0.5) }
            }
            // ---- otururken: sırtı dik, ön ayakları önünde ----
            Item {
                visible: tk.oturuyor
                Sekil { u: tk.u; renk: tk.ayak; d: "M1.9 -4L2.3 -.5L3.2 -.4C3.5 -.2 3.4 0 3.2 0L1.4 0L1.1 -3.4Z" }
                Sekil { u: tk.u; renk: tk.renk; d: "M-3 -.1C-4.4 -.6 -4.5 -2.6 -3.5 -4.1C-2.5 -5.5 -1.2 -6.6 -.4 -8.3C-.1 -9 .3 -9.6 .9 -9.8L3 -9.4C3.7 -7.6 3.5 -5.7 2.8 -4.1C2.4 -3.2 2 -2.6 1.5 -2.4C1.2 -1.6 .6 -.4 .2 -.1Z" }
                Sekil { u: tk.u; renk: tk.koyu; d: "M-2.9 -.1C-3.4 -1.9 -2.1 -3.6 -.4 -3.3C1 -3 1.2 -1.4 .4 -.6L1.4 -.5C1.6 -.2 1.5 0 1.2 0L-2.4 0Z"; opacity: 0.55 }
                Sekil { u: tk.u; renk: tk.beyaz; d: "M3 -9.2C3.7 -7.6 3.5 -5.7 2.8 -4.1C2.5 -3.5 2.2 -3.1 1.9 -2.8C1.3 -4.6 1.4 -6.9 1.9 -8.8Z" }
                Sekil { u: tk.u; renk: tk.ayak; d: "M.9 -3L1.1 -.4L2 -.4C2.4 -.2 2.3 0 2 0L.1 0L-.1 -2.2Z" }
            }
            // ---- baş: koklarken yere iner, bakınca bize döner, çömelince öne uzanır ----
            Item {
                x: tk.oturuyor ? tk.u * 2.3 : tk.u * (tk.hal === "kokla" ? 6.4 : (tk.cokuk ? 6.4 : 5.4))
                y: tk.hal === "kokla" ? -tk.u * 3.6 : (tk.oturuyor ? -tk.u * 10.2 : (tk.cokuk ? -tk.u * 6.2 : (tk.hal === "bak" ? -tk.u * 9.4 : -tk.u * (8.8 - (tk.kosuyor ? 1.0 : 0)))))
                rotation: tk.hal === "kokla" ? 46 + 6 * Math.sin(c.zaman * 6) : (tk.cokuk ? 14 : (tk.yuruyor ? 8 : 0))
                Item {   // boyun: kokluyorken gövdeyle başın arası
                    visible: tk.hal === "kokla"
                    rotation: -46 - 6 * Math.sin(c.zaman * 6)
                    Sekil { u: tk.u; renk: tk.renk; d: "M-3 -4.2C-1.4 -4 .6 -2.6 1.2 -.8C.9 .8 -.6 1.2 -1.6 .4C-2.6 -.6 -3.6 -1.4 -4 -2.4Z" }
                }
                Item {   // yandan
                    visible: tk.hal !== "bak"
                    Sekil { u: tk.u; renk: tk.ayak; d: "M.1 -1.4C.1 -2.6 .5 -3.8 1 -4.5C1.6 -3.8 1.8 -2.6 1.7 -1.4Z" }
                    Sekil { u: tk.u; renk: tk.renk; d: "M-2 .7C-2.3 -.8 -1.4 -2.1 .2 -2.1C1.4 -2.1 2.2 -1.5 2.9 -.9L4.9 .1C5.2 .35 5 .75 4.6 .8C3.4 1.1 2.4 1.7 1 1.8C-.6 1.9 -1.7 1.7 -2 .7Z" }
                    Sekil { u: tk.u; renk: tk.beyaz; d: "M4.7 .78C3.4 1.1 2.4 1.7 1 1.8C-.2 1.9 -1.2 1.8 -1.7 1.3C-.6 1.2 .3 .3 1.5 .2C2.6 .1 3.6 .5 4.7 .78Z" }
                    Sekil { u: tk.u; renk: tk.renk; d: "M-1.7 -1C-1.6 -2.6 -1.1 -3.9 -.5 -4.8C.3 -4 .7 -2.7 .6 -1.3Z" }
                    Sekil { u: tk.u; renk: tk.ayak; d: "M-1 -3.8C-.9 -4.2 -.7 -4.6 -.5 -4.8C-.1 -4.4 .1 -3.9 .3 -3.4Z" }
                    Sekil { u: tk.u; renk: tk.ayak; d: "M4.6 -.05A.42 .42 0 1 1 4.59 -.05ZM1.5 -.85A.34 .34 0 1 1 1.49 -.85Z" }
                }
                Item {   // bize bakarken
                    visible: tk.hal === "bak"
                    Sekil { u: tk.u; renk: tk.renk; d: "M-2.5 -.9L-2.5 -3.9C-1.7 -3.5 -.9 -2.8 -.4 -2.1L.4 -2.1C.9 -2.8 1.7 -3.5 2.5 -3.9L2.5 -.9C2.6 .4 1.3 1.3 .6 2.1C.3 2.5 -.3 2.5 -.6 2.1C-1.3 1.3 -2.6 .4 -2.5 -.9Z" }
                    Sekil { u: tk.u; renk: tk.beyaz; d: "M-2.4 -.2C-1.6 -.3 -.9 .2 -.4 1L.4 1C.9 .2 1.6 -.3 2.4 -.2C2 .8 1.1 1.5 .6 2.1C.3 2.5 -.3 2.5 -.6 2.1C-1.1 1.5 -2 .8 -2.4 -.2Z" }
                    Sekil { u: tk.u; renk: tk.ayak; d: "M-.4 1.6A.4 .34 0 1 1 .4 1.6A.4 .34 0 1 1 -.4 1.6ZM-1.35 -.5A.3 .34 0 1 1 -.75 -.5A.3 .34 0 1 1 -1.35 -.5ZM.75 -.5A.3 .34 0 1 1 1.35 -.5A.3 .34 0 1 1 .75 -.5ZM-2.5 -3.9L-2.4 -2.7L-1.7 -3.3ZM2.5 -3.9L2.4 -2.7L1.7 -3.3Z" }
                }
            }
        }
        // dalışta burnunun girdiği yerde kar kabarır
        Sekil {
            visible: tk.hal === "dal"
            u: tk.u
            x: tk.u * 0.6
            d: "M2.4 .3C2.2 -1 3.2 -1.4 3.8 -1.2C4.2 -2.3 5.6 -2.6 6.3 -1.7C7.2 -2.2 8.2 -1.6 8.2 -.8C9 -.7 9.3 0 9.1 .3Z"
            renk: c.karK >= 0.4 ? c.carp(Qt.rgba(0.92, 0.93, 0.95, 1), c.kararma * 1.05) : Qt.darker(c.zeminRenk, 1.1)
        }
    }
    Tilki {}
    Tilki { yansima: true }
    // v8: tilki yavruları
    component TilkiYavru: Item {
        id: ty
        required property int index
        property bool yansima: false
        readonly property var q: { c.yavruRev; var o = c.yavrular[index]; return o ? Object.assign({}, o) : { x: -1, rot: 0, hop: 0, yon: 1 }; }
        readonly property real u: c.hh * 0.00056
        readonly property color renk: c.carp(Qt.rgba(0.76, 0.48, 0.28, 1), c.kararma * 1.1)
        readonly property color koyu: c.carp(Qt.rgba(0.20, 0.13, 0.10, 1), c.parlak)
        readonly property color beyaz: c.carp(Qt.rgba(0.93, 0.91, 0.88, 1), c.kararma)
        visible: c.olay === "tilki" && index < c.tilkiYavruSay
        opacity: yansima ? 0.33 : 1
        x: q.x * c.ww
        y: (yansima ? c.yansiY(c.yM * c.hh - c.hh * 0.0004) : c.yM * c.hh - c.hh * 0.0004) + (yansima ? 1 : -1) * q.hop * c.hh
        transform: [Scale { xScale: ty.q.yon; yScale: ty.yansima ? -0.8 : 1 }]
        Item {
            y: -ty.u * 5
            rotation: ty.q.rot
            Item {   // v8.1: iri başlı, koca kulaklı, kısa bacaklı; küçük kuyruğunun ucu beyaz
                y: ty.u * 5
                Item {
                    x: -ty.u * 4.2; y: -ty.u * 5.6
                    rotation: 22 + 14 * Math.sin(c.zaman * 9 + ty.index)
                    Sekil { u: ty.u; renk: ty.renk; d: "M.6 -.9C-1.6 -1.7 -4 -1.4 -5.6 .1C-3.8 1.2 -1.4 1.4 .5 .9Z" }
                    Sekil { u: ty.u; renk: ty.beyaz; d: "M-3.9 -1C-4.6 -.7 -5.1 -.4 -5.6 .1C-5 .5 -4.3 .8 -3.6 .95Z" }
                }
                Repeater {
                    model: 4
                    Bacak {
                        required property int index
                        u: ty.u; l1: 1.9; l2: 1.9; w0: 2.0; w1: 1.3; w2: 1.0; pl: 1.5; ph: 0.7
                        x: ty.u * ((index < 2 ? -3.0 : 2.2) + (index % 2) * 0.9); y: -ty.u * 3.7; z: index % 2 ? -1 : 0
                        renk: index % 2 ? Qt.darker(ty.renk, 1.25) : ty.renk; renkAlt: ty.koyu
                        yuruyor: !!ty.q.yuru; faz: c.zaman * 15 + ty.index + index * 1.7; acik: 26; diz: 45
                    }
                }
                Sekil { u: ty.u; renk: ty.renk; d: "M-4.6 -5.2C-4.4 -7 -2.4 -7.4 -.4 -7.2C1.8 -7.4 3.8 -7.6 4.4 -6C4.7 -4.4 3.6 -2.8 1.8 -2.7C0 -2.6 -1.4 -2.8 -2.8 -2.7C-4.1 -2.8 -4.8 -3.8 -4.6 -5.2Z" }
                Item {
                    x: ty.u * 4.3; y: -ty.u * 8.2
                    rotation: 5 * Math.sin(c.zaman * 2.3 + ty.index * 2)
                    Sekil { u: ty.u; renk: ty.renk; d: "M-2.8 .5C-3.1 -.5 -3 -1.4 -2.5 -2C-2.4 -3.2 -2 -4.4 -1.4 -5.2C-.6 -4.5 -.1 -3.6 .1 -2.7L.7 -2.7C.9 -3.6 1.3 -4.4 1.9 -4.9C2.4 -4 2.5 -3 2.3 -2C2.9 -1.4 3.2 -.8 3.6 -.4L5 .4C5.3 .8 5 1.3 4.5 1.4C3.4 1.7 2.4 2.4 .8 2.5C-1.2 2.6 -2.5 1.8 -2.8 .5Z" }
                    Sekil { u: ty.u; renk: ty.beyaz; d: "M4.7 1.35C3.4 1.7 2.4 2.4 .8 2.5C-.4 2.55 -1.4 2.3 -2 1.8C-.8 1.7 .2 .8 1.6 .6C2.8 .5 3.8 .9 4.7 1.35Z" }
                    Sekil { u: ty.u; renk: ty.koyu; d: "M4.8 .2A.5 .5 0 1 1 4.79 .2ZM1.6 -.9A.5 .5 0 1 1 1.59 -.9Z" }
                }
            }
        }
    }
    Repeater { model: 3; TilkiYavru {} }
    Repeater { model: 3; TilkiYavru { yansima: true } }


    // =============================== ren geyiği ===============================
    property real geyikX: 1.05
    property int geyikYon: -1
    property string geyikHal: "yuru"      // yuru, ic, bak
    property real geyikOpak: 1
    property bool geyikYavru: false       // bazen yanında küçük bir yavru
    property real yavruX: 1.08
    property var geyikYol: []
    property int geyikI: 0
    property real geyikT: 0
    function geyikKur() {
        var soldan = Math.random() < 0.5;
        var bas = soldan ? -0.06 : 1.06, yon = soldan ? 1 : -1;
        var geri = Math.random() < 0.35;
        var xs = durakSec(Math.random() < 0.35 ? 2 : 1, yon);
        var yol = [];
        var hiz = rnd(0.0045, 0.0070);
        for (var i = 0; i < xs.length; i++) {
            yol.push({ git: xs[i], hiz: hiz });
            var n = 1 + Math.floor(Math.random() * 3);
            for (var j = 0; j < n; j++) {
                yol.push({ hal: "ic", sure: rnd(5, 11) });
                if (j < n - 1 || Math.random() < 0.5) yol.push({ hal: "bak", sure: rnd(1.5, 3.5) });
            }
        }
        yol.push({ git: geri ? bas : (soldan ? 1.06 : -0.06), hiz: hiz * rnd(1.0, 1.3) });
        geyikX = bas; geyikYon = yon; geyikHal = "yuru"; geyikOpak = 1;
        geyikYavru = Math.random() < 0.35;
        yavruX = bas - yon * 0.03;
        geyikYol = yol; geyikI = 0; geyikT = 0;
    }
    function geyikIlerle(dt) {
        var s = geyikYol[geyikI];
        // yavru annesinin biraz arkasından gelir; dururken yanına sokulur
        var yHedef = geyikX - geyikYon * (geyikHal === "yuru" ? 0.024 : 0.016);
        yavruX += (yHedef - yavruX) * Math.min(1, dt * 0.9);
        if (!s) { bitir(); return; }
        geyikT += dt;
        if (s.git !== undefined) {
            geyikHal = "yuru";
            var kalan = s.git - geyikX;
            geyikYon = kalan > 0 ? 1 : -1;
            geyikX += geyikYon * Math.min(Math.abs(kalan), s.hiz * dt);
            if (Math.abs(s.git - geyikX) < 0.0005) {
                geyikX = s.git;
                if (s.git < 0 || s.git > 1) {     // ekrandan çıktı; yavru da çıkınca biter
                    if (!geyikYavru || yavruX < -0.03 || yavruX > 1.03) bitir();
                    return;
                }
                geyikI++; geyikT = 0;
            }
            return;
        }
        geyikHal = s.hal;
        if (geyikT >= s.sure) { geyikI++; geyikT = 0; }
    }
    // v8.1: derin göğüslü, açık yeleli, dal dal boynuzlu; bacakları eklemli, su içerken başı suya değer
    component GyBacak: Bacak {
        property Item sahip
        property bool arka: false
        property real kay: 0
        u: sahip.u; l1: arka ? 4.4 : 4.0; l2: arka ? 4.7 : 4.9; w0: arka ? 3.4 : 2.2; w1: 1.15; w2: 0.75; pl: 1.15; ph: 0.7
        x: sahip.u * ((arka ? -5.0 : 4.4) + kay); y: -sahip.u * 8.8
        a1: arka ? -10 : 2; a2: arka ? 19 : -2
        yuruyor: sahip.yuruyor; acik: 15; diz: 38
        renkAlt: arka ? Qt.tint(renk, Qt.rgba(sahip.ayak.r, sahip.ayak.g, sahip.ayak.b, 0.6)) : renkAlt0
        property color renkAlt0: Qt.tint(renk, Qt.rgba(sahip.ayak.r, sahip.ayak.g, sahip.ayak.b, 0.6))
        renkPati: sahip.ayak
    }
    component Geyik: Item {
        id: gy
        property bool yansima: false
        property bool yavru: false
        readonly property real u: c.hh * 0.00108 * (yavru ? 0.60 : 1)
        readonly property bool yuruyor: c.geyikHal === "yuru" || (yavru && Math.abs(c.yavruX - (c.geyikX - c.geyikYon * 0.016)) > 0.002)
        readonly property real faz: c.zaman * (yavru ? 8 : 6)
        readonly property color renk: c.carp(Qt.rgba(0.47, 0.39, 0.33, 1), c.kararma * 1.1)
        readonly property color koyu: Qt.darker(renk, 1.30)
        readonly property color ayak: c.carp(Qt.rgba(0.24, 0.20, 0.18, 1), c.parlak)
        readonly property color acik: c.carp(Qt.rgba(0.82, 0.79, 0.74, 1), c.kararma)
        readonly property color boynuz: c.carp(Qt.rgba(0.74, 0.66, 0.56, 1), c.kararma)
        visible: c.olay === "geyik" && c.geyikOpak > 0.01 && (!yavru || c.geyikYavru)
        opacity: c.geyikOpak * (yansima ? 0.35 : 1)
        x: (yavru ? c.yavruX : c.geyikX) * c.ww
        y: yansima ? c.yansiY(c.yM * c.hh - c.hh * 0.0004) : c.yM * c.hh - c.hh * 0.0004
        transform: [Scale { xScale: c.geyikYon; yScale: gy.yansima ? -0.8 : 1 }]
        // boynun ve başın gideceği açılar; yumuşakça değişir
        property real boyunK: c.geyikHal === "ic" ? 142 : (c.geyikHal === "bak" ? 24 : 44)
        property real basK: c.geyikHal === "ic" ? 62 : (c.geyikHal === "bak" ? 4 : 16)
        Behavior on boyunK { NumberAnimation { duration: 1500; easing.type: Easing.InOutQuad } }
        Behavior on basK { NumberAnimation { duration: 1500; easing.type: Easing.InOutQuad } }
        GyBacak { sahip: gy; arka: true; kay: 1.2; renk: gy.koyu; faz: gy.faz + Math.PI }
        GyBacak { sahip: gy; kay: 1.1; renk: gy.koyu; faz: gy.faz + Math.PI * 1.5 }
        // kuyruk ve gövde: sırtı düz, göğsü derin, karnı hafif çekik
        Sekil { u: gy.u; renk: gy.acik; d: "M-6.8 -12.2C-7.9 -12 -8.4 -11 -8.2 -9.8C-7.4 -9.6 -6.6 -10 -6.2 -10.8Z" }
        Sekil { u: gy.u; renk: gy.renk; d: "M-7 -10.6C-7.2 -12.4 -5.8 -13.3 -4 -13.2C-1.6 -13 .8 -12.9 3 -13.5C5 -14 6.6 -13.6 7 -12C7.4 -10.2 6.6 -8.2 5 -7.2C3.4 -6.4 1.6 -7 -.4 -7.4C-2 -7.7 -3 -7.2 -4.4 -7.2C-6 -7.3 -6.8 -8.8 -7 -10.6Z" }
        Sekil { u: gy.u; renk: gy.acik; opacity: 0.55; d: "M5 -7.2C3.4 -6.4 1.6 -7 -.4 -7.4C-2 -7.7 -3 -7.2 -4.4 -7.2C-3 -8 -1.4 -8.4 .6 -8.2C2.4 -8 4 -8 5.6 -7.7Z" }
        Sekil { visible: gy.yavru; u: gy.u; renk: gy.acik; d: "M-4.6 -11.6a.4 .4 0 1 1 -.01 0ZM-2.8 -12a.4 .4 0 1 1 -.01 0ZM-1 -11.4a.4 .4 0 1 1 -.01 0ZM.9 -12a.4 .4 0 1 1 -.01 0ZM-3.7 -10.4a.4 .4 0 1 1 -.01 0ZM-1.8 -10.4a.4 .4 0 1 1 -.01 0Z" }
        GyBacak { sahip: gy; arka: true; renk: gy.renk; faz: gy.faz }
        GyBacak { sahip: gy; renk: gy.renk; faz: gy.faz + Math.PI * 0.5 }
        // boyun ve baş
        Item {
            z: gy.boyunK > 90 ? -1 : 0        // eğilince boyun göğsün arkasından iner
            x: gy.u * 5.4; y: -gy.u * 11.2
            rotation: gy.boyunK + (c.geyikHal === "ic" ? 3 * Math.sin(c.zaman * 1.3 + (gy.yavru ? 1.7 : 0)) : (c.geyikHal === "bak" ? 5 * Math.sin(c.zaman * 0.8) : 2 * Math.sin(gy.faz * 2)))
            Sekil { u: gy.u; renk: gy.renk; d: "M-2.1 .4C-2 -2.4 -1.6 -5 -1.3 -7.4C-.6 -8.2 .8 -8.2 1.3 -7.2C1.6 -5 2.2 -2.2 2.5 .4C1.6 2 -1.2 2.2 -2.1 .4Z" }
            Sekil { u: gy.u; renk: gy.acik; d: "M1.4 -6.6C1.8 -4.4 2.2 -2 2.5 .4C2.2 1.4 1.6 1.7 1 1.5C1.3 .6 .7 .2 1 -.7C.5 -1.4 .9 -2 .8 -2.8C.5 -3.6 .9 -4.4 .8 -5.4Z" }      // yele
            Item {
                y: -gy.u * 7.4
                rotation: -parent.rotation + gy.basK
                // uzaktaki boynuz, kulak
                Sekil { visible: !gy.yavru; u: gy.u; renk: Qt.darker(gy.boynuz, 1.25); cizgi: 0.62; d: "M.4 -1.4C-.2 -3.6 -.4 -5.4 1.2 -7.6M-.05 -3.8C.8 -4.2 1.4 -4.9 1.7 -5.6M.3 -6.2C-.4 -6.9 -.6 -7.6 -.4 -8.4M.5 -1.9C1.4 -2.2 2.4 -2.9 2.8 -3.7" }
                Sekil { u: gy.u; renk: gy.koyu; d: "M-.8 -.9C-1.8 -1.8 -2.8 -2 -3.6 -1.8C-3.2 -.8 -2.2 -.1 -1 0Z" }
                Sekil { u: gy.u; renk: gy.renk; d: "M-1.6 .4C-1.7 -1 -.8 -1.8 .4 -1.7C1.6 -1.6 2.6 -1 4 -.7C5 -.5 5.5 .1 5.3 .8C5.1 1.5 4.3 1.6 3.4 1.5C2 1.4 1.2 1.9 0 1.8C-1 1.7 -1.6 1.3 -1.6 .4Z" }
                Sekil { u: gy.u; renk: gy.acik; d: "M5.36 .5C5.3 1.4 4.4 1.6 3.5 1.5C3.1 1 3.4 .3 4 .1C4.6 -.05 5.1 .1 5.36 .5Z" }      // açık burun
                Sekil { u: gy.u; renk: gy.ayak; d: "M5 -.35A.36 .36 0 1 1 4.99 -.35ZM1.3 -.85A.34 .34 0 1 1 1.29 -.85Z" }
                // yakındaki boynuz: geriye kavislenen ana dal ve çatalları (yavrunun yok)
                Sekil { visible: !gy.yavru; u: gy.u; renk: gy.boynuz; cizgi: 0.72; d: "M-.2 -1.4C-1.4 -3 -2.4 -5.2 -.9 -8.4M-1.75 -4.6C-2.6 -5 -3.2 -5.8 -3.4 -6.8M-1.65 -6.2C-.9 -6.6 -.3 -7.2 0 -8M-1.1 -7.8C-1.7 -8.4 -2 -9.2 -1.9 -10M-.4 -1.9C.6 -2.2 1.6 -3 2 -4" }
            }
        }
    }
    Geyik { yavru: true }
    Geyik { yavru: true; yansima: true }
    Geyik {}
    Geyik { yansima: true }

    // =============================== v7: karda izler ===============================
    // Kıyıdan geçenlerin izleri bir süre kalır (15 dk görünür süre), yavaşça söner.
    ListModel { id: izModel }
    property real izSaat: 0                  // 2 saniyede bir ilerler (izler her karede yeniden hesaplanmasın)
    property real izSay: 0
    function izBirak(tur, x, dy, yon, aci) {
        if (c.karK < 0.3 && (c.camurK < 0.25 || tur === "kayma")) return;     // v8: kuru çimende iz kalmaz
        if (izModel.count >= 180) izModel.remove(0);
        izModel.append({ tur: tur, px: x, dy: dy || 0, yon: yon || 1, aci: aci || 0, t0: zaman });
    }
    function izIlerle(dt) {
        izSay += dt;
        if (izSay < 2) return;
        izSay = 0; izSaat = zaman;
        while (izModel.count > 0 && zaman - izModel.get(0).t0 > 900) izModel.remove(0);
    }
    readonly property color izRenk: c.karK >= 0.3 ? c.karis(Qt.rgba(0.60, 0.66, 0.76, 1), Qt.rgba(0.25, 0.29, 0.36, 1), c.gece)
                                                  : c.karis(Qt.rgba(0.30, 0.25, 0.21, 1), Qt.rgba(0.11, 0.10, 0.09, 1), c.gece)
    Repeater {
        model: izModel
        Rectangle {
            required property string tur
            required property real px
            required property real dy
            required property int yon
            required property real aci
            required property real t0
            readonly property real u: c.hh * 0.001
            readonly property real yas: Math.max(0, c.izSaat - t0)
            readonly property var boy: tur === "ayi" ? [2.6, 1.5] : tur === "tavsanU" ? [1.6, 0.6] : tur === "kayma" ? [7.0, 0.55]
                                      : tur === "penguen" ? [0.9, 0.5] : [0.8, 0.5]
            x: px * c.ww - width / 2
            y: (c.yM - 0.0011) * c.hh + dy * u - height / 2
            width: boy[0] * u; height: Math.max(1, boy[1] * u); radius: height / 2
            rotation: aci
            color: c.izRenk
            opacity: (tur === "kayma" ? 0.35 : 0.55) * Math.max(0, 1 - yas / 900) * Math.min(1, c.parlak)
        }
    }

    // =============================== v7: kar tavşanı ===============================
    // Bembeyaz: karda neredeyse görünmez, yalnızca gözü ve kulak uçları seçilir. Bir yerde belirir,
    // kıpırdamadan oturur, kulağını oynatır, bir şeyler kemirir; sonra zikzak çizerek kaçar.
    property real tavsanX: 0.5
    property real tavsanDy: 0               // derinlik (u): zikzak buradan görünür
    property int tavsanYon: 1
    property string tavsanHal: "otur"       // otur, kemir, zipla
    property real tavsanOpak: 0
    property real tavsanZip: 0
    property var tavsanYol: []
    property int tavsanI: 0
    property real tavsanT: 0
    property real tavsanBasX: 0
    property real tavsanBasDy: 0
    function tavsanKur() {
        var x0 = rnd(0.30, 0.76);
        tavsanX = x0; tavsanDy = 0; tavsanYon = Math.random() < 0.5 ? 1 : -1; tavsanHal = "otur"; tavsanOpak = 0; tavsanZip = 0;
        var yol = [{ hal: "belir", sure: 3.0 }, { hal: "otur", sure: rnd(6, 14) }];
        if (Math.random() < 0.7) yol.push({ hal: "kemir", sure: rnd(4, 9) });
        if (Math.random() < 0.5) yol.push({ hal: "sek", dx: 0.010 * (Math.random() < 0.5 ? 1 : -1), ddy: 0 }, { hal: "otur", sure: rnd(4, 10) });
        yol.push({ hal: "otur", sure: rnd(2, 5) });
        // kaçış: art arda zikzak sıçrayışlar
        var yon = Math.random() < 0.5 ? 1 : -1, z = 1;
        var n = 8 + Math.floor(Math.random() * 5);
        for (var i = 0; i < n; i++) {
            if (Math.random() < 0.22) yon = -yon;
            z = -z;
            yol.push({ hal: "sek", dx: yon * rnd(0.010, 0.016), ddy: z * rnd(1.2, 2.4), kos: true });
        }
        yol.push({ hal: "kaybol", sure: 1.2 });
        tavsanYol = yol; tavsanI = 0; tavsanT = 0;
    }
    function tavsanIlerle(dt) {
        var s = tavsanYol[tavsanI];
        if (!s) { bitir(); return; }
        tavsanT += dt;
        if (s.hal === "belir") { tavsanOpak = Math.min(1, tavsanT / s.sure); tavsanHal = "otur"; }
        else if (s.hal === "kaybol") { tavsanOpak = Math.max(0, 1 - tavsanT / s.sure); }
        else if (s.hal === "sek") {
            var T = s.kos ? 0.32 : 0.45;
            if (tavsanT <= dt + 1e-6) { tavsanBasX = tavsanX; tavsanBasDy = tavsanDy; tavsanYon = s.dx > 0 ? 1 : -1; }
            var k = Math.min(1, tavsanT / T);
            tavsanHal = "zipla";
            tavsanX = tavsanBasX + s.dx * k;
            tavsanDy = tavsanBasDy + (s.ddy - tavsanBasDy * 0.5) * k;
            tavsanZip = (s.kos ? 0.0045 : 0.003) * Math.sin(Math.PI * k);
            if (k >= 1) {
                tavsanZip = 0;
                izBirak("tavsanU", tavsanX - tavsanYon * 0.0012, tavsanDy - 0.5, 1, 0);
                izBirak("tavsanU", tavsanX - tavsanYon * 0.0010, tavsanDy + 0.6, 1, 0);
                izBirak("tavsan", tavsanX - tavsanYon * 0.0030, tavsanDy, 1, 0);
                if (tavsanX < -0.04 || tavsanX > 1.04) { bitir(); return; }
                tavsanI++; tavsanT = 0;
            }
            return;
        } else tavsanHal = s.hal;
        if (tavsanT >= s.sure) { tavsanI++; tavsanT = 0; }
    }
    component Tavsan: Item {
        id: tv
        property bool yansima: false
        readonly property real u: c.hh * 0.001
        // v8: kışın bembeyaz, yazın kahverengi, baharda ve sonbaharda alacalı
        readonly property real beyaz: c.mev === "kis" ? 1 : (c.mev === "yaz" ? 0 : 0.45)
        readonly property color ak: c.carp(c.karis(c.karis(Qt.rgba(0.56, 0.45, 0.34, 1), Qt.rgba(0.95, 0.96, 0.975, 1), beyaz),
                                                   c.karis(Qt.rgba(0.22, 0.18, 0.15, 1), Qt.rgba(0.50, 0.55, 0.64, 1), beyaz), c.gece), c.parlak)
        readonly property color koyu: c.carp(Qt.rgba(0.11, 0.12, 0.14, 1), c.parlak)
        readonly property bool kos: c.tavsanHal === "zipla"
        readonly property real kulak: c.tavsanHal === "otur" && Math.sin(c.zaman * 1.7) > 0.93 ? 14 : 0
        visible: c.olay === "tavsan" && c.tavsanOpak > 0.01
        opacity: c.tavsanOpak * (yansima ? 0.30 : 1)
        x: c.tavsanX * c.ww
        y: (yansima ? c.yansiY(c.yM * c.hh - c.hh * 0.0004) : c.yM * c.hh - c.hh * 0.0004) + c.tavsanDy * u * (yansima ? -1 : 1)
        transform: [Scale { xScale: c.tavsanYon; yScale: tv.yansima ? -0.8 : 1 }]
        // v8.1: yuvarlak sağrı, dolgun yanak, kaşık gibi kulaklar; sıçrarken gövde yay gibi açılıp toplanır
        readonly property color golge: Qt.darker(ak, 1.10)
        readonly property real hava: Math.min(1, c.tavsanZip / 0.0040)       // 0 yerde (toplanmış), 1 havada (açılmış)
        Item {
            y: -c.tavsanZip * c.hh
            rotation: tv.kos ? -8 + 14 * tv.hava : 0
            // kuyruk
            Rectangle { x: -tv.u * (tv.kos ? 4.6 : 3.9); y: -tv.u * 2.6; width: tv.u * 1.5; height: width; radius: width / 2; color: Qt.lighter(tv.ak, 1.05) }
            // arka bacak: koşarken geriye uzanır
            Item {
                visible: tv.kos
                x: -tv.u * 2.4; y: -tv.u * 1.6
                rotation: -70 + 100 * tv.hava
                Sekil { u: tv.u; renk: tv.golge; d: "M-.7 -1C-.9 .6 -.6 2 -.4 3.2C-.3 3.8 .4 3.8 .5 3.2C.8 1.8 1.2 .4 .9 -1Z" }
            }
            Item {   // ön bacaklar
                visible: tv.kos
                x: tv.u * 2.2; y: -tv.u * 1.7
                rotation: 40 - 105 * tv.hava
                Sekil { u: tv.u; renk: tv.golge; d: "M-.55 -.8C-.6 .6 -.5 1.8 -.35 2.6C-.2 3 .3 3 .4 2.6C.55 1.6 .7 .4 .6 -.8Z" }
            }
            Sekil { visible: tv.kos; u: tv.u; renk: tv.ak; d: "M-4.2 -2.4C-4.2 -4 -2.6 -4.7 -.8 -4.5C1 -4.4 2.6 -4.8 3.6 -4C4.4 -3.2 4 -2 2.8 -1.6C1.2 -1.2 -.4 -1.4 -1.8 -1C-3.2 -.8 -4.2 -1.4 -4.2 -2.4Z" }
            // otururken
            Item {
                visible: !tv.kos
                Sekil { u: tv.u; renk: tv.golge; d: "M1.2 -2.2C1.3 -1.2 1.3 -.7 1.4 -.4L2.3 -.3C2.6 -.1 2.5 0 2.2 0L.5 0C.4 -.8 .3 -1.6 .3 -2.2Z" }
                Sekil { u: tv.u; renk: tv.ak; d: "M-3.4 -1.2C-3.9 -3 -2.8 -4.7 -.9 -4.8C.6 -4.8 1.9 -4.5 2.4 -3.4C2.8 -2.3 2.2 -1.2 1.4 -.7C.4 -.1 -2.6 .1 -3.4 -1.2Z" }
                Sekil { u: tv.u; renk: tv.golge; d: "M-2.6 -.1C-3.3 -1.3 -2.6 -2.9 -1.2 -2.9C.2 -2.9 .8 -1.6 .2 -.7L1 -.5C1.4 -.3 1.3 0 1 0L-2.3 0Z" }
            }
            // baş: kemirirken yere iner
            Item {
                x: tv.kos ? tv.u * 3.9 : tv.u * 2.2
                y: c.tavsanHal === "kemir" ? -tv.u * 2.1 : (tv.kos ? -tv.u * 4.4 : -tv.u * 5.1)
                rotation: c.tavsanHal === "kemir" ? 34 + 4 * Math.sin(c.zaman * 9) : (tv.kos ? 8 - 14 * tv.hava : 2 * Math.sin(c.zaman * 1.1))
                Repeater {   // kulaklar: kaşık gibi, siyah uçlu
                    model: 2
                    Item {
                        required property int index
                        x: -tv.u * (0.2 + index * 0.6); y: -tv.u * 0.9
                        z: index === 0 ? -1 : 0
                        rotation: (tv.kos ? -62 : -8) - index * 14 - (index === 0 ? tv.kulak : 0)
                        Sekil { u: tv.u; renk: parent.index === 0 ? tv.golge : tv.ak; d: "M-.42 .3C-.9 -1.4 -.85 -3.1 -.1 -4.2C.65 -3.2 .75 -1.4 .45 .3Z" }
                        Sekil { u: tv.u; renk: tv.koyu; d: "M-.55 -3.35C-.45 -3.7 -.3 -3.95 -.1 -4.2C.15 -3.9 .3 -3.6 .42 -3.25Z" }
                    }
                }
                Sekil { u: tv.u; renk: tv.ak; d: "M-1.5 .1C-1.5 -1 -.6 -1.6 .4 -1.4C1.3 -1.2 2.1 -.6 2.2 .1C2.2 .8 1.5 1.1 .6 1.2C-.5 1.3 -1.4 1 -1.5 .1Z" }
                Sekil { u: tv.u; renk: tv.golge; d: "M2.25 .05A.26 .22 0 1 1 1.75 .05A.26 .22 0 1 1 2.25 .05Z" }
                Rectangle { x: tv.u * 0.55; y: -tv.u * 0.75; width: Math.max(1.3, tv.u * 0.62); height: width; radius: width / 2; color: tv.koyu }   // göz
            }
        }
    }
    Tavsan {}
    Tavsan { yansima: true }

    // =============================== v7: su samuru ===============================
    // Yüzerek gelir (başı ve arkasında V şeklinde iz), dalar, balıkla çıkar, sırtüstü yüzüp balığı
    // yer; kıyıya çıkar, karda göbeğinin üstünde kayar, sonra suya dalıp gider.
    property real samurX: 1.05
    property real samurD: 0.012             // kıyıdan uzaklık (ekran yüksekliği): 0 kıyıda, + suda
    property int samurYon: -1
    property string samurHal: "yuz"         // yuz, dal, sirt, kos, kay, bak
    property real samurOpak: 1
    property bool samurBalik: false
    property var samurYol: []
    property int samurI: 0
    property real samurT: 0
    property real samurBasX: 0
    property real samurBasD: 0
    property real halkaX: -1
    property real halkaD: 0
    property real halkaT: 9
    function samurKur() {
        var sagdan = Math.random() < 0.5;
        var bas = sagdan ? 1.05 : -0.05, yon = sagdan ? -1 : 1;
        var xd = rnd(0.40, 0.72);
        var xk = Math.max(0.30, Math.min(0.78, xd + yon * rnd(0.04, 0.08)));
        var yol = [{ hal: "yuz", x: xd, d: rnd(0.010, 0.018), hiz: 0.022 },
                   { hal: "dal", sure: rnd(3, 6) },
                   { hal: "sirt", sure: rnd(9, 16) },
                   { hal: "yuz", x: xk, d: 0.0015, hiz: 0.016 },
                   { hal: "cik", sure: 0.8 },
                   { hal: "kos", x: xk + yon * 0.020, hiz: 0.030 },
                   { hal: "kay", x: xk + yon * rnd(0.05, 0.08), sure: 1.8 },
                   { hal: "bak", sure: rnd(2, 4) }];
        if (Math.random() < 0.5) yol.push({ hal: "kos", x: xk + yon * 0.004, hiz: 0.032 }, { hal: "kay", x: xk + yon * rnd(0.05, 0.07), sure: 1.6 }, { hal: "bak", sure: 1.5 });
        yol.push({ hal: "gir", sure: 0.8 }, { hal: "yuz", x: sagdan ? -0.05 : 1.05, d: 0.014, hiz: 0.024 });
        samurX = bas; samurD = 0.014; samurYon = yon; samurHal = "yuz"; samurOpak = 1; samurBalik = false;
        samurYol = yol; samurI = 0; samurT = 0;
    }
    function samurIlerle(dt) {
        halkaT += dt;
        var s = samurYol[samurI];
        if (!s) { bitir(); return; }
        samurT += dt;
        if (samurT <= dt + 1e-6) { samurBasX = samurX; samurBasD = samurD; }
        samurHal = s.hal;
        if (s.hal === "yuz" || s.hal === "kos") {
            var f = s.x - samurX;
            samurYon = f > 0 ? 1 : -1;
            samurX += samurYon * Math.min(Math.abs(f), s.hiz * dt);
            if (s.d !== undefined) samurD += (s.d - samurD) * Math.min(1, dt * 0.8);
            if (s.hal === "kos" && Math.floor(samurT / 0.25) !== Math.floor((samurT - dt) / 0.25)) izBirak("tilki", samurX, 0.4, 1, 0);
            if (Math.abs(s.x - samurX) < 0.0005) {
                if (s.x < -0.03 || s.x > 1.03) { bitir(); return; }
                samurI++; samurT = 0;
            }
            return;
        }
        if (s.hal === "dal") {
            if (samurT <= dt + 1e-6) { halkaX = samurX; halkaD = samurD; halkaT = 0; }
            samurOpak = samurT < 0.5 ? 1 - samurT / 0.5 : (samurT > s.sure - 0.5 ? (samurT - (s.sure - 0.5)) / 0.5 : 0);
            if (samurT > s.sure - 0.5 && !samurBalik) { samurBalik = true; samurX += samurYon * 0.012; halkaX = samurX; halkaT = 0; }
        } else if (s.hal === "sirt") {
            samurOpak = 1;
            samurX += samurYon * 0.0012 * dt;
            if (samurT > s.sure * 0.85) samurBalik = false;
        } else if (s.hal === "cik") {
            samurD = samurBasD * (1 - samurT / s.sure);
        } else if (s.hal === "gir") {
            samurD = 0.0005 + 0.008 * Math.min(1, samurT / s.sure);
            if (samurT <= dt + 1e-6) { halkaX = samurX; halkaD = 0.004; halkaT = 0; }
        } else if (s.hal === "kay") {
            var k = Math.min(1, samurT / s.sure), e = 1 - (1 - k) * (1 - k);
            samurX = samurBasX + (s.x - samurBasX) * e;
            samurD = 0;
            if (k >= 1) { izBirak("kayma", (samurBasX + samurX) / 2, 0.2, 1, 0); }
        }
        if (samurT >= s.sure) { samurI++; samurT = 0; }
    }
    readonly property bool samurSuda: samurHal === "yuz" && samurD > 0.003 || samurHal === "dal" || samurHal === "sirt"
    component SmBas: Item {
        property Item sahip
        Sekil { u: sahip.u; renk: sahip.renk; d: "M-1.6 .2C-1.7 -.9 -.8 -1.5 .3 -1.4C1.3 -1.3 2.2 -.9 2.4 -.2C2.5 .5 1.8 .9 .8 1C-.4 1.1 -1.5 1 -1.6 .2Z" }
        Sekil { u: sahip.u; renk: sahip.acik; d: "M2.35 0C2.3 .6 1.7 .9 .8 1C0 1.05 -.8 1 -1.3 .7C-.4 .5 .4 .1 1.2 0C1.7 -.1 2.1 -.1 2.35 0Z" }
        Sekil { u: sahip.u; renk: sahip.koyu; d: "M2.5 -.35A.3 .26 0 1 1 1.9 -.35A.3 .26 0 1 1 2.5 -.35ZM1.05 -.6A.24 .24 0 1 1 .57 -.6A.24 .24 0 1 1 1.05 -.6ZM-.7 -1.15A.36 .32 0 1 1 -1.4 -1.05A.36 .32 0 1 1 -.7 -1.15Z" }
    }
    component SmBacak: Bacak {
        property Item sahip
        property Item kap
        property bool arka: false
        u: sahip.u; l1: 1.2; l2: 1.2; w0: arka ? 1.9 : 1.4; w1: 0.95; w2: 0.75; pl: 1.2; ph: 0.5
        x: sahip.u * (arka ? -2.4 : 2.7); y: -sahip.u * 2.2
        visible: !kap.kay
        a1: kap.kos ? (arka ? 45 - 85 * kap.yay : -45 + 80 * kap.yay) : 0
    }
    component Samur: Item {
        id: sm
        property bool yansima: false
        readonly property real u: c.hh * 0.001
        readonly property color renk: c.carp(Qt.rgba(0.32, 0.24, 0.18, 1), c.kararma * 1.1)
        readonly property color acik: c.carp(Qt.rgba(0.55, 0.45, 0.36, 1), c.kararma * 1.1)
        readonly property bool karada: !c.samurSuda
        visible: c.olay === "samur" && c.samurOpak > 0.01 && (!yansima || karada)
        opacity: c.samurOpak * (yansima ? 0.32 : 1)
        x: c.samurX * c.ww
        y: yansima ? c.yansiY(c.yM * c.hh - c.hh * 0.0004) : (c.yM + c.samurD) * c.hh - c.hh * 0.0004
        transform: [Scale { xScale: c.samurYon; yScale: sm.yansima ? -0.8 : 1 }]
        // v8.1: yassı baş, açık boğaz, kalın köklü sivri kuyruk; karada sırtını yay gibi büküp sekerek koşar
        readonly property color koyu: c.carp(Qt.rgba(0.12, 0.09, 0.08, 1), c.parlak)
        // suda: yalnızca başı ve sırtı görünür, arkasında V şeklinde iz
        Item {
            visible: c.samurHal === "yuz" && !sm.karada
            Sekil { u: sm.u; renk: sm.renk; d: "M-6.6 .5C-6 0 -5.2 -.2 -4.6 .1C-3.6 -1 -1.6 -1.3 .2 -.9C1 -.7 1.6 -.2 1.8 .5Z" }
            SmBas { sahip: sm; x: sm.u * 2.4; y: -sm.u * (0.95 + 0.12 * Math.sin(c.zaman * 2.2)); rotation: -4 }
            Repeater {
                model: 2
                Rectangle {
                    required property int index
                    y: sm.u * 0.2
                    width: sm.u * 14; height: Math.max(1, sm.u * 0.35); radius: height / 2
                    transformOrigin: Item.Right
                    x: -sm.u * 13
                    rotation: index === 0 ? -6 : 6
                    color: Qt.rgba(0.85, 0.90, 0.95, 0.25 * c.parlak)
                }
            }
        }
        // sırtüstü: göbeği yukarıda, balığı patileriyle tutup yer
        Item {
            visible: c.samurHal === "sirt"
            y: -sm.u * 0.2 * Math.sin(c.zaman * 1.3)
            rotation: 1.5 * Math.sin(c.zaman * 0.9)
            Sekil { u: sm.u; renk: sm.renk; d: "M-9 -.9C-7.4 -.9 -6.2 -.6 -5 -.7C-3.4 -1.9 .4 -2.3 2.8 -1.4C3.8 -.9 3.8 .3 3 .6L-4.4 .6C-6 .3 -7.6 -.2 -9 -.9Z" }
            Sekil { u: sm.u; renk: sm.acik; d: "M-4 -1.25C-2 -2.1 .8 -2.1 2.8 -1.4C2.2 -.7 .8 -.5 -.8 -.5C-2.2 -.5 -3.4 -.7 -4 -1.25Z" }
            Sekil { u: sm.u; renk: sm.koyu; cizgi: 0.55; d: "M-4.2 -1.3L-5 -2.2M-3.4 -1.6L-3.9 -2.5" }     // arka ayaklar havada
            Item {   // baş: çenesi göğsünde, balığa bakar
                x: sm.u * 4.0; y: -sm.u * 1.7
                rotation: c.samurBalik ? 5 * Math.sin(c.zaman * 5) : 0
                transform: Scale { xScale: -1 }
                SmBas { sahip: sm; rotation: 14 }
            }
            Sekil {   // ön patiler
                u: sm.u; renk: sm.renk; cizgi: 0.75
                d: "M1.6 -1.6C1.3 -2.2 1.2 -2.6 1.3 -3"
                rotation: c.samurBalik ? 4 * Math.sin(c.zaman * 5) : 10
            }
            Item {   // balık
                visible: c.samurBalik
                x: sm.u * 1.2; y: -sm.u * (3.1 + 0.25 * Math.sin(c.zaman * 5))
                rotation: -18 + 8 * Math.sin(c.zaman * 5)
                Sekil { u: sm.u; renk: c.carp(Qt.rgba(0.72, 0.77, 0.83, 1), c.kararma * 1.2); d: "M1.7 0C1 -.8 -.4 -.8 -1.3 -.1L-2.3 -.8C-2.1 -.2 -2.1 .2 -2.3 .8L-1.3 .1C-.4 .8 1 .8 1.7 0Z" }
                Sekil { u: sm.u; renk: sm.koyu; d: "M1.2 -.15A.16 .16 0 1 1 .88 -.15A.16 .16 0 1 1 1.2 -.15Z" }
            }
        }
        // karada: uzun gövde, kısa bacaklar; kayarken göbeği yerde, bacakları geride
        Item {
            id: smk
            visible: sm.karada
            readonly property bool kay: c.samurHal === "kay"
            readonly property bool kos: c.samurHal === "kos"
            readonly property real faz: c.zaman * 13
            readonly property real yay: kos ? 0.5 + 0.5 * Math.sin(faz) : 0       // 1: sırtı bükülmüş, ayakları altında toplanmış
            y: kay ? sm.u * 1.55 : -sm.u * 0.7 * yay
            Sekil { u: sm.u; renk: sm.renk; y: -sm.u * (smk.kay ? 2.0 : 2.5); x: -sm.u * 3.2; rotation: smk.kay ? 0 : (smk.kos ? 14 - 20 * smk.yay : -12 + 4 * Math.sin(c.zaman * 1.5))
                    d: "M1 -1.1C-1.4 -.9 -4 -.4 -6.2 .7C-4 1.1 -1.2 1.2 1 .9Z" }                                                                 // kuyruk
            SmBacak { sahip: sm; kap: smk; arka: true; x: -sm.u * 1.6; renk: Qt.darker(sm.renk, 1.3) }
            SmBacak { sahip: sm; kap: smk; x: sm.u * 3.4; renk: Qt.darker(sm.renk, 1.3) }
            Item {   // gövde
                transform: Scale { origin.y: -sm.u * 1.6; yScale: 1 + 0.42 * smk.yay; xScale: 1 - 0.13 * smk.yay }
                Sekil { u: sm.u; renk: sm.renk; d: "M-4 -2.2C-3.9 -3.6 -2.4 -4 -.8 -3.9C1.2 -3.8 2.8 -4.2 4 -3.9C4.9 -3.6 4.9 -2.4 4 -1.9C2.6 -1.4 .8 -1.6 -.8 -1.5C-2.4 -1.2 -3.9 -1.2 -4 -2.2Z" }
                Sekil { u: sm.u; renk: sm.acik; opacity: 0.7; d: "M4.6 -2.8C4.6 -2.2 4.2 -1.9 3.8 -1.8C2.6 -1.4 .8 -1.6 -.8 -1.5C.4 -2 2.6 -2 4.6 -2.8Z" }
            }
            SmBacak { sahip: sm; kap: smk; arka: true; renk: sm.renk }
            SmBacak { sahip: sm; kap: smk; renk: sm.renk }
            Item {   // boyun ve baş: durunca başını kaldırıp bakar
                x: sm.u * 3.7; y: -sm.u * 3.0
                property real kalk: c.samurHal === "bak" ? 1 : 0
                Behavior on kalk { NumberAnimation { duration: 450; easing.type: Easing.InOutQuad } }
                Item {
                    rotation: -58 * parent.kalk
                    Sekil { u: sm.u; renk: sm.renk; d: "M-1.2 -1C.2 -1.2 1.6 -1.1 2.6 -.9L2.6 .7C1.6 1 .2 1.2 -1.2 1Z" }
                }
                SmBas { sahip: sm; x: sm.u * (2.9 - 1.0 * parent.kalk); y: -sm.u * (0.3 + 2.4 * parent.kalk); rotation: parent.kalk > 0.5 ? 6 * Math.sin(c.zaman * 1.6) : (smk.kos ? -10 * smk.yay : 0) }
            }
        }
    }
    // dalarken ve suya girerken halka halka yayılan dalga
    Rectangle {
        visible: c.olay === "samur" && c.halkaT < 2.5 && c.halkaX >= 0
        readonly property real k: c.halkaT / 2.5
        width: c.hh * (0.004 + 0.030 * k); height: width * 0.22
        x: c.halkaX * c.ww - width / 2; y: (c.yM + c.halkaD) * c.hh - height / 2
        radius: height / 2
        color: "transparent"
        border.width: Math.max(1, c.hh * 0.0005); border.color: Qt.rgba(0.85, 0.90, 0.95, 0.5 * (1 - k) * c.parlak)
    }
    Samur {}
    Samur { yansima: true }

    // =============================== v7: kayıp penguen ===============================
    // Yanlış yarımküreye düştüğünü fark etmiş gibi kıyıda şaşkın şaşkın yürür: durur, iki yana bakar,
    // kanatçıklarını çırpar, bazen göbeğinin üstünde kayar ve gider. Ayak izi ve kayma izi bırakır.
    property real penguenX: -0.05
    property int penguenYon: 1
    property string penguenHal: "yuru"      // yuru, dur, bak, cirp, kay
    property var penguenYol: []
    property int penguenI: 0
    property real penguenT: 0
    property real penguenBasX: 0
    property real penguenIzSay: 0
    function penguenKur() {
        var soldan = Math.random() < 0.5;
        var bas = soldan ? -0.04 : 1.04, yon = soldan ? 1 : -1;
        var xs = durakSec(2 + Math.floor(Math.random() * 2), yon);
        var yol = [];
        for (var i = 0; i < xs.length; i++) {
            yol.push({ git: xs[i] });
            yol.push({ hal: "dur", sure: rnd(1.0, 2.0) }, { hal: "bak", sure: rnd(3, 6) });
            if (Math.random() < 0.6) yol.push({ hal: "cirp", sure: rnd(1.2, 2.2) });
            if (Math.random() < 0.45) yol.push({ hal: "kay", dx: yon * rnd(0.04, 0.07), sure: 2.2 });
        }
        yol.push({ git: soldan ? 1.04 : -0.04 });
        penguenX = bas; penguenYon = yon; penguenHal = "yuru";
        penguenYol = yol; penguenI = 0; penguenT = 0;
    }
    function penguenIlerle(dt) {
        var s = penguenYol[penguenI];
        if (!s) { bitir(); return; }
        penguenT += dt;
        if (s.git !== undefined) {
            penguenHal = "yuru";
            var f = s.git - penguenX;
            penguenYon = f > 0 ? 1 : -1;
            penguenX += penguenYon * Math.min(Math.abs(f), 0.0055 * dt);
            penguenIzSay += dt;
            if (penguenIzSay > 0.42) { penguenIzSay = 0; izBirak("penguen", penguenX, (Math.floor(penguenT / 0.42) % 2) ? 0.5 : -0.5, 1, 0); }
            if (Math.abs(f) < 0.0005) {
                if (s.git < -0.02 || s.git > 1.02) { bitir(); return; }
                penguenI++; penguenT = 0;
            }
            return;
        }
        penguenHal = s.hal;
        if (s.hal === "bak") penguenYon = Math.sin(penguenT * 1.6) > 0 ? 1 : -1;
        if (s.hal === "kay") {
            if (penguenT <= dt + 1e-6) penguenBasX = penguenX;
            var k = Math.min(1, penguenT / s.sure), e = 1 - (1 - k) * (1 - k);
            penguenYon = s.dx > 0 ? 1 : -1;
            penguenX = penguenBasX + s.dx * e;
            if (k >= 1) izBirak("kayma", penguenBasX + s.dx * 0.5, 0, 1, 0);
        }
        if (penguenT >= s.sure) { penguenI++; penguenT = 0; }
    }
    component Penguen: Item {
        id: pg
        property bool yansima: false
        readonly property real u: c.hh * 0.001
        readonly property bool kay: c.penguenHal === "kay"
        readonly property color siyah: c.carp(Qt.rgba(0.13, 0.14, 0.17, 1), c.parlak)
        readonly property color beyaz: c.carp(c.karis(Qt.rgba(0.93, 0.94, 0.95, 1), Qt.rgba(0.55, 0.58, 0.64, 1), c.gece), c.parlak)
        readonly property color turuncu: c.carp(Qt.rgba(0.90, 0.55, 0.25, 1), c.kararma * 1.2)
        visible: c.olay === "penguen"
        opacity: yansima ? 0.33 : 1
        x: c.penguenX * c.ww
        y: yansima ? c.yansiY(c.yM * c.hh - c.hh * 0.0004) : c.yM * c.hh - c.hh * 0.0004
        transform: [Scale { xScale: c.penguenYon; yScale: pg.yansima ? -0.8 : 1 }]
        // v8.1: imparator penguen: damla gövde, sarı boyun lekesi, sivri kanatçık; kayarken başını kaldırıp bakar
        readonly property color sari: c.carp(Qt.rgba(0.95, 0.74, 0.36, 1), c.kararma * 1.15)
        readonly property real sal: c.penguenHal === "yuru" ? Math.sin(c.zaman * 7) : 0
        // ayaklar: paytak paytak, sırayla kalkar
        Repeater {
            model: pg.kay ? 0 : 2
            Item {
                required property int index
                x: pg.u * (-0.9 + index * 1.5); y: -pg.u * 0.75 * Math.max(0, index ? pg.sal : -pg.sal)
                Sekil { u: pg.u; renk: pg.turuncu; d: "M-.7 -.7L.4 -.75L1.5 -.25L1.1 -.15L1.5 .05L.8 0L.7 .2L.1 0L-.6 0Z" }
            }
        }
        Item {
            rotation: pg.kay ? 82 : 7 * pg.sal
            y: pg.kay ? -pg.u * 1.9 : -pg.u * 0.25 * Math.abs(pg.sal)
            x: pg.kay ? -pg.u * 4 : 0
            Sekil { visible: pg.kay; u: pg.u; renk: pg.turuncu; d: "M-1.4 -.6L-1.9 1.4L-1 1L-.6 1.5L-.2 -.4ZM.4 -.5L.2 1.3L.9 .9L1.4 1.3L1.4 -.6Z" }     // geriye uzanan ayaklar
            Sekil { u: pg.u; renk: pg.siyah; d: "M-1.8 -.2L-3.2 .1C-3 -1 -2.8 -1.6 -2.7 -2.2C-3 -4.6 -2.4 -6.8 -1.2 -8.2L1.3 -8.2C2.5 -6.8 2.9 -4.6 2.5 -2.2C2.3 -1 1.5 -.3 .5 -.3Z" }
            Sekil { u: pg.u; renk: pg.beyaz; d: "M.4 -8C1.9 -7.4 2.8 -4.6 2.45 -2.2C2.2 -1 1.4 -.4 .4 -.4C-.9 -.5 -1.4 -1.8 -1.2 -3.6C-1 -5.4 -.6 -7 .4 -8Z" }
            Sekil { u: pg.u; renk: pg.sari; opacity: 0.8; d: "M.5 -8.1C1.5 -7.7 2 -6.9 2.2 -6.1C1.4 -6.2 .5 -6.5 .1 -7.2Z" }
            // baş: kayarken öne bakmak için kalkar
            Item {
                x: pg.u * 0.1; y: -pg.u * 8.4
                rotation: pg.kay ? -66 : (c.penguenHal === "bak" ? 5 * Math.sin(c.zaman * 1.6) : -pg.sal * 5)
                Sekil { u: pg.u; renk: pg.siyah; d: "M-1.5 .7C-1.9 -.7 -1.5 -2.3 0 -2.5C1.2 -2.6 1.9 -1.9 2 -1.1L2.1 -.2C2 .5 1.6 .9 1.3 1.1Z" }
                Sekil { u: pg.u; renk: pg.siyah; d: "M1.7 -1.5C2.6 -1.4 3.4 -1 3.9 -.4C3.2 -.5 2.6 -.5 1.9 -.4Z" }
                Sekil { u: pg.u; renk: pg.turuncu; d: "M1.9 -.55C2.5 -.6 3 -.55 3.5 -.4C2.9 -.2 2.4 -.15 1.9 -.25Z" }
                Sekil { u: pg.u; renk: pg.sari; d: "M-.6 -.9C.1 -1.1 .5 -.4 .4 .3C.3 .9 0 1.2 -.4 1.1C-.8 .6 -1 -.4 -.6 -.9Z" }
                Rectangle { x: pg.u * 0.85; y: -pg.u * 1.75; width: Math.max(1, pg.u * 0.42); height: width; radius: width / 2; color: pg.beyaz }
                Item {   // v8: yazın küçük hasır şapka
                    visible: c.mev === "yaz"
                    y: -pg.u * 2.1; x: pg.u * 0.1
                    rotation: -8
                    readonly property color hasir: c.carp(Qt.rgba(0.86, 0.74, 0.48, 1), c.kararma * 1.2)
                    Sekil { u: pg.u; renk: parent.hasir; d: "M-2.7 .3C-1.6 -.2 1.6 -.2 2.7 .3C1.4 .7 -1.4 .7 -2.7 .3Z" }
                    Sekil { u: pg.u; renk: Qt.lighter(parent.hasir, 1.06); d: "M-1.4 .1C-1.4 -1.1 -.9 -1.6 0 -1.6C.9 -1.6 1.4 -1.1 1.4 .1Z" }
                    Sekil { u: pg.u; renk: c.carp(Qt.rgba(0.75, 0.38, 0.42, 1), c.kararma * 1.2); d: "M-1.42 -.35C-.6 -.15 .6 -.15 1.42 -.35L1.42 .1C.6 .3 -.6 .3 -1.42 .1Z" }
                }
            }
            Item {   // kanatçık: çırparken kalkar
                x: -pg.u * 0.7; y: -pg.u * 7.3
                rotation: c.penguenHal === "cirp" ? 48 + 34 * Math.sin(c.zaman * 16) : (pg.kay ? 22 : 9 + 6 * pg.sal)
                Sekil { u: pg.u; renk: Qt.lighter(pg.siyah, 1.35); d: "M-.9 0C-1 -.7 .5 -.8 .7 0C.9 1.5 .6 3.1 -.1 4.6C-.4 4.9 -.6 4.7 -.6 4.4C-1 2.9 -1 1.4 -.9 0Z" }
            }
        }
    }
    Penguen {}
    Penguen { yansima: true }

    // =============================== v7: vaşak ===============================
    // Gece ağaçların arasında iki parlak göz: bir süre bakar, kırpar, başını çevirir, kaybolur.
    // Ay ışığında kulak püsküllü başının silueti belli belirsiz seçilir.
    property real vasakX: 0.5
    property real vasakOpak: 0
    property real vasakBak: 0
    property real vasakSure: 20
    function vasakKur() { vasakX = rnd(0.30, 0.76); vasakOpak = 0; vasakBak = 0; vasakSure = rnd(14, 26); }
    function vasakIlerle(dt) {
        vasakOpak = Math.min(1, olayT / 2.0) * Math.max(0, Math.min(1, (vasakSure - olayT) / 1.6));
        vasakBak = Math.sin(olayT * 0.5) * (olayT > vasakSure * 0.4 ? 1 : 0.3);
        if (olayT > vasakSure) bitir();
    }
    component Vasak: Item {
        id: vs
        property bool yansima: false
        readonly property real u: c.hh * 0.001
        readonly property bool kirp: Math.sin(c.olayT * 1.1 + 0.6) > 0.985
        visible: c.olay === "vasak" && c.vasakOpak > 0.01
        opacity: c.vasakOpak * (yansima ? 0.25 : 1)
        x: c.vasakX * c.ww
        y: yansima ? c.yansiY((c.yM - 0.0072) * c.hh) : (c.yM - 0.0072) * c.hh
        Item {   // silüet (soluk; v8'de biraz daha belli ve iri)
            visible: !vs.yansima
            opacity: 0.40 * c.gece
            scale: 1.5
            transformOrigin: Item.Bottom
            // v8.1: püsküllü kulaklar, yanak sakalları, otların arasından seçilen omuzlar
            x: c.vasakBak * vs.u * 0.9
            Sekil { u: vs.u; renk: "#05070a"; d: "M-2.3 -1.6L-2.75 -3.5L-3 -4.9L-2.3 -3.9C-1.8 -3.4 -1.3 -2.9 -1 -2.4C-.4 -2.6 .4 -2.6 1 -2.4C1.3 -2.9 1.8 -3.4 2.3 -3.9L3 -4.9L2.75 -3.5L2.3 -1.6C2.7 -.9 2.8 -.2 2.6 .5L3.3 1.9L2.2 1.5L2 2.6L1.2 1.8C.6 2.2 -.6 2.2 -1.2 1.8L-2 2.6L-2.2 1.5L-3.3 1.9L-2.6 .5C-2.8 -.2 -2.7 -.9 -2.3 -1.6Z" }
            Sekil { u: vs.u; renk: "#05070a"; opacity: 0.8; d: "M-2.2 1.4C-3.6 2 -4.4 3.2 -4.6 4.8L4.6 4.8C4.4 3.2 3.6 2 2.2 1.4Z" }
        }
        Repeater {
            model: 2
            Rectangle {
                required property int index
                // v8: gözler iki buçuk kat iri ve parlak (4K'da v7'de 2 piksel kadardı, görünmüyordu)
                readonly property real ara: vs.u * (3.6 - 0.9 * Math.abs(c.vasakBak))
                x: (index === 0 ? -ara / 2 : ara / 2) + c.vasakBak * vs.u * 1.4 - width / 2
                y: -height / 2
                width: Math.max(3, vs.u * 2.2); height: vs.kirp ? Math.max(1, vs.u * 0.3) : width * 0.85
                radius: width / 2
                color: "#e8f27a"
                Rectangle { anchors.centerIn: parent; width: parent.width * 0.32; height: parent.height * 0.9; radius: width / 2; color: "#2b2a12"; visible: !vs.kirp }
            }
        }
        Rectangle {   // gözlerin hafif ışıması
            visible: !vs.yansima
            x: -width / 2 + c.vasakBak * vs.u * 1.4; y: -height / 2
            width: vs.u * 13; height: vs.u * 6; radius: height / 2
            color: Qt.rgba(0.85, 0.91, 0.42, 0.16)
        }
    }
    Vasak {}
    Vasak { yansima: true }

    // =============================== v7: kurtlar ===============================
    // Yalnızca dolunaya yakın gecelerde: uzaktaki tepenin sırtında birkaç kurt silueti belirir, oturur,
    // başlarını aya kaldırıp sırayla ulur, sonra sırt boyunca yürüyüp kaybolur.
    // Tepenin yüksekliği land.frag'deki hesabın aynısı (tepeH).
    function md(a, m) { return a - m * Math.floor(a / m); }
    function pm(x) { return md((x * 34.0 + 1.0) * x, 289.0); }
    function h1(n) { n = md(Math.floor(n), 289.0); return md(pm(md(pm(n) + 31.0, 289.0)), 289.0) / 289.0; }
    function vn(x) { var i = Math.floor(x), f = x - i; f = f * f * (3 - 2 * f); return h1(i) + (h1(i + 1) - h1(i)) * f; }
    function tepeH(xa, u) {
        var sh = vn(xa * 1.7 + 20.0) * 0.6 + vn((xa * 1.7 + 20.0) * 2.3 + 5.0) * 0.3 + vn((xa * 1.7 + 20.0) * 6.1 + 9.0) * 0.1;
        var mixk = Math.exp(-Math.pow((u - 0.56) / 0.2, 2));
        return (0.022 + 0.06 * sh) * (1.0 + (0.55 - 1.0) * mixk);
    }
    function sirtY(x) { var asp = c.ww / Math.max(1, c.hh); return (c.yH - tepeH(x * asp, x)) * c.hh; }
    property real kurtX: 0.7
    property int kurtYon: -1
    property int kurtSay: 3
    property real kurtSure: 50
    function kurtKur() {
        // sağdaki ya da soldaki tepelerin en yüksek yeri
        var en = 0.7, enH = -1;
        for (var x = 0.26; x < 0.78; x += 0.004) {
            if (Math.abs(x - c.kulubeX / Math.max(1, c.ww)) < 0.06) continue;
            var asp = c.ww / Math.max(1, c.hh), hgt = tepeH(x * asp, x);
            if (hgt > enH) { enH = hgt; en = x; }
        }
        kurtX = en; kurtYon = Math.random() < 0.5 ? 1 : -1;
        kurtSay = 2 + Math.floor(Math.random() * 3);
        kurtSure = rnd(40, 60);
    }
    function kurtIlerle(dt) { if (olayT > kurtSure) bitir(); }
    // kurdun durumu: giriş 0..6 sn, oturur, sırayla ulur, çıkış son 7 sn
    function kurtHal(i) {
        var t = c.olayT - i * 0.9, son = c.kurtSure - 7 + i * 0.5;
        var hedef = c.kurtX + (i - (c.kurtSay - 1) / 2) * 0.012;
        var gir = Math.max(0, Math.min(1, t / 6));
        var cik = Math.max(0, Math.min(1, (c.olayT - son) / 6.5));
        var x = hedef - c.kurtYon * (1 - gir) * 0.05 + c.kurtYon * cik * 0.06;
        var oturuyor = gir >= 1 && cik <= 0;
        var ulu = false;
        if (oturuyor) { var f = ((c.olayT - 6 - i * 3.2) % 13 + 13) % 13; ulu = f < 4.2 && c.olayT > 7; }
        return { x: x, y: sirtY(x), opak: Math.min(gir * 2, 1) * (1 - cik), otur: oturuyor, ulu: ulu, yuru: !oturuyor };
    }
    Repeater {
        model: c.olay === "kurt" ? c.kurtSay : 0
        Item {
            id: kt
            required property int index
            readonly property var q: { c.olayT; return c.kurtHal(index); }
            readonly property real u: c.hh * 0.00075
            readonly property color renk: Qt.rgba(0.07, 0.08, 0.10, 1)
            readonly property real adim: Math.sin(c.zaman * 6 + index)
            x: q.x * c.ww; y: q.y + u * 0.6
            opacity: q.opak
            transform: Scale { xScale: kt.q.yuru ? (kt.index === 0 ? c.kurtYon : c.kurtYon) : (c.ayNokta.x * c.ww < kt.x ? -1 : 1) }
            // v8.1: yeleli, dik kulaklı gerçek kurt silueti; otururken göğsü önde, ulurken boynu geriye yatar
            Repeater {
                model: kt.q.otur ? 0 : 4
                Bacak {
                    required property int index
                    readonly property bool arka: index < 2
                    u: kt.u; l1: arka ? 3.0 : 2.7; l2: arka ? 3.1 : 3.0; w0: arka ? 2.6 : 1.7; w1: 1.0; w2: 0.75; pl: 1.3; ph: 0.6
                    x: kt.u * ((arka ? -4.0 : 3.4) + (index % 2) * 0.7); y: -kt.u * 5.7
                    a1: arka ? -12 : 2; a2: arka ? 22 : -2
                    renk: kt.renk; yuruyor: true; acik: 22; diz: 42
                    faz: c.zaman * 6 + kt.index + (arka ? 0 : Math.PI / 2) + (index % 2) * Math.PI
                }
            }
            Sekil { visible: !kt.q.otur; u: kt.u; renk: kt.renk; d: "M-5.8 -7.2C-5.4 -8.4 -4.2 -8.7 -2.8 -8.5C-.6 -8.2 1.4 -8.6 3 -9.4C4.4 -10 6 -10.2 6.8 -9.6C7 -8.4 6 -6.6 5.2 -5.6C4.4 -4.6 3.4 -4.5 2.4 -4.6C1 -4.9 -.6 -5.4 -2.2 -5.2C-3.4 -4.8 -4.6 -4.8 -5.4 -5.4C-6 -5.9 -6 -6.6 -5.8 -7.2Z" }
            Sekil { visible: !kt.q.otur; u: kt.u; renk: kt.renk; d: "M-5 -8.2C-7 -7.8 -8.4 -6 -9 -3.6C-7.8 -3.4 -6.4 -4.8 -5 -6Z" }
            Sekil { visible: kt.q.otur; u: kt.u; renk: kt.renk; d: "M-2.8 0C-4.2 -.8 -4.3 -2.8 -3.4 -4.4C-2.4 -6 -1.2 -7.2 -.5 -8.8C.2 -10 1.6 -10.4 2.8 -9.8C3.7 -8.6 3.6 -6.8 3 -5.2L2.9 -.4L3.5 0L1.4 0L1.2 -2.2L.2 0Z" }
            Sekil { visible: kt.q.otur; u: kt.u; renk: kt.renk; d: "M-2 -1.7C-5 -1.9 -7 -1.4 -8.6 -.1C-6.8 .3 -4.6 .2 -2 0Z" }
            Item {   // baş: ulurken aya kalkar
                x: kt.q.otur ? kt.u * 1.6 : kt.u * 6.0; y: kt.q.otur ? -kt.u * 9.9 : -kt.u * 9.3
                rotation: kt.q.ulu ? -58 : (kt.q.otur ? -4 : 10)
                Behavior on rotation { NumberAnimation { duration: 700; easing.type: Easing.InOutQuad } }
                Sekil { u: kt.u; renk: kt.renk; d: "M-2 1.4C-2.3 .2 -1.9 -.9 -1.2 -1.6L-1.3 -3.7L-.1 -2.3L.5 -2.2C1.3 -2 1.8 -1.6 2.3 -1.1L4.4 -.5C4.8 -.2 4.7 .3 4.3 .4L2.2 .8C1.4 1.4 .4 1.9 -.6 2.2Z" }
                Sekil { visible: kt.q.ulu; u: kt.u; renk: kt.renk; d: "M1.6 .6L3.6 1.5C3.4 1.9 3 1.9 2.6 1.8L1 1.4Z" }     // açık çene
            }
        }
    }


    // =============================== v8: mus geyiği (sonbahar) ===============================
    // Kocaman, kambur sırtlı, uzun bacaklı, kürek gibi geniş boynuzlu. Kıyıya iner, uzun uzun su içer;
    // boynuzlarından sarkan su yosunu sallanır. Ağır ağır gelir, ağır ağır gider.
    property real musX: 1.06
    property int musYon: -1
    property string musHal: "yuru"
    property var musYol: []
    property int musI: 0
    property real musT: 0
    function musKur() {
        var soldan = Math.random() < 0.5;
        var bas = soldan ? -0.07 : 1.07, yon = soldan ? 1 : -1;
        var xs = durakSec(1, yon);
        var hiz = rnd(0.0035, 0.0050);
        var yol = [{ git: xs[0], hiz: hiz }, { hal: "bak", sure: rnd(2, 4) }, { hal: "ic", sure: rnd(9, 15) },
                   { hal: "bak", sure: rnd(2.5, 4) }, { hal: "ic", sure: rnd(6, 11) }, { hal: "bak", sure: rnd(1.5, 3) },
                   { git: soldan ? 1.07 : -0.07, hiz: hiz * 1.1 }];
        musX = bas; musYon = yon; musHal = "yuru"; musYol = yol; musI = 0; musT = 0;
    }
    function musIlerle(dt) {
        var s = musYol[musI];
        if (!s) { bitir(); return; }
        musT += dt;
        if (s.git !== undefined) {
            musHal = "yuru";
            var f = s.git - musX;
            musYon = f > 0 ? 1 : -1;
            musX += musYon * Math.min(Math.abs(f), s.hiz * dt);
            if (Math.floor(musT / 0.9) !== Math.floor((musT - dt) / 0.9)) izBirak("ayi", musX, (Math.floor(musT / 0.9) % 2) ? 0.5 : -0.5, 1, 0);
            if (Math.abs(f) < 0.0005) { musX = s.git; if (s.git < 0 || s.git > 1) { bitir(); return; } musI++; musT = 0; }
            return;
        }
        musHal = s.hal;
        if (musT >= s.sure) { musI++; musT = 0; }
    }
    component MuBacak: Bacak {
        property Item sahip
        property bool arka: false
        property real kay: 0
        u: sahip.u; l1: arka ? 5.2 : 5.0; l2: arka ? 5.4 : 5.8; w0: arka ? 4.0 : 2.7; w1: 1.35; w2: 0.95; pl: 1.4; ph: 0.9
        x: sahip.u * ((arka ? -5.2 : 4.4) + kay); y: -sahip.u * 10.3
        a1: arka ? -10 : 1; a2: arka ? 19 : -1
        yuruyor: sahip.yuruyor; acik: 13; diz: 34
        renkPati: sahip.koyu
    }
    component Kurek: Item {   // kürek boynuz ve sarkan yosun
        property Item sahip
        property color br: sahip.boynuz
        property int no: 0
        Sekil { u: sahip.u; renk: parent.br; d: "M.4 .3C-.6 .2 -1.6 -.4 -2.2 -1.2C-3.4 -1.2 -5 -1.8 -6 -3C-6.3 -3.8 -6.4 -4.6 -6.2 -5.4C-5.8 -4.8 -5.4 -4.3 -4.9 -4C-5 -4.9 -4.9 -5.8 -4.5 -6.6C-4.2 -5.8 -3.9 -5.1 -3.4 -4.6C-3.3 -5.5 -3 -6.3 -2.5 -7C-2.3 -6 -2 -5.2 -1.6 -4.6C-1.3 -5.3 -.9 -5.9 -.3 -6.4C-.3 -5.2 -.2 -4.2 -.5 -3.3C-.7 -2.6 -.9 -2 -.8 -1.5C-.4 -.9 .2 -.6 .8 -.5ZM0 -.4C.9 -.9 1.6 -1.7 1.9 -2.8C2.5 -1.8 2.1 -.5 1 .2Z" }
        Repeater {
            model: 3
            Item {
                required property int index
                x: sahip.u * (-5.2 + index * 1.7); y: -sahip.u * (2.1 - index * 0.55)
                rotation: 9 * Math.sin(c.zaman * 1.7 + index * 1.3 + parent.no) - parent.parentRot
                Sekil { u: sahip.u; renk: sahip.yosun; cizgi: 0.42; d: parent.index === 1 ? "M0 0C.4 .9 -.3 1.6 .1 2.6" : (parent.index === 0 ? "M0 0C-.4 .7 .3 1.2 0 1.9" : "M0 0C.3 .5 -.2 1 .1 1.5") }
            }
        }
        property real parentRot: 0
    }
    component Mus: Item {
        id: mu
        property bool yansima: false
        readonly property real u: c.hh * 0.00135
        readonly property bool yuruyor: c.musHal === "yuru"
        readonly property bool iciyor: c.musHal === "ic"
        readonly property real faz: c.zaman * 3.2
        readonly property color renk: c.carp(Qt.rgba(0.31, 0.22, 0.16, 1), c.kararma * 1.1)
        readonly property color koyu: c.carp(Qt.rgba(0.21, 0.15, 0.11, 1), c.kararma * 1.1)
        readonly property color bacak: c.carp(Qt.rgba(0.55, 0.49, 0.43, 1), c.kararma)
        readonly property color boynuz: c.carp(Qt.rgba(0.74, 0.65, 0.52, 1), c.kararma * 1.1)
        readonly property color yosun: c.carp(Qt.rgba(0.36, 0.48, 0.26, 1), c.kararma * 1.2)
        visible: c.olay === "mus"
        opacity: yansima ? 0.33 : 1
        x: c.musX * c.ww
        y: yansima ? c.yansiY(c.yM * c.hh - c.hh * 0.0004) : c.yM * c.hh - c.hh * 0.0004
        transform: [Scale { xScale: c.musYon; yScale: mu.yansima ? -0.8 : 1 }]
        // v8.1: kambur omuz, düşük sağrı, uzun sarkık burun, sakal ve kürek gibi iki boynuz
        property real boyunK: iciyor ? 74 : (c.musHal === "bak" ? -14 : 2)      // boynun eğimi (0: hafif aşağı ileri)
        property real basK: iciyor ? 74 : (c.musHal === "bak" ? 8 : 22)
        Behavior on boyunK { NumberAnimation { duration: 2000; easing.type: Easing.InOutQuad } }
        Behavior on basK { NumberAnimation { duration: 2000; easing.type: Easing.InOutQuad } }
        MuBacak { sahip: mu; arka: true; kay: 1.3; renk: Qt.darker(mu.renk, 1.3); renkAlt: Qt.darker(mu.bacak, 1.35); faz: mu.faz + Math.PI }
        MuBacak { sahip: mu; kay: 1.2; renk: Qt.darker(mu.koyu, 1.2); renkAlt: Qt.darker(mu.bacak, 1.35); faz: mu.faz + Math.PI * 1.5 }
        // boyun ve baş (gövdenin arkasında başlar): su içerken suya eğilir
        Item {
            x: mu.u * 6.0; y: -mu.u * (14.2 - 1.3 * Math.max(0, mu.boyunK) / 74)
            rotation: mu.boyunK + (mu.iciyor ? 2 * Math.sin(c.zaman * 1.1) : 2 * Math.sin(c.zaman * 0.6))
            Sekil { u: mu.u; renk: mu.koyu; d: "M-3 0C-2.8 -2 -1.2 -3.1 .8 -3C2.4 -2.9 4 -2.4 5.4 -1.8L5.2 1.6C2.8 2.8 0 4 -2.2 4.2C-2.9 3 -3.1 1.4 -3 0Z" }
            Item {
                x: mu.u * 5.0; y: -mu.u * 0.4
                rotation: -parent.rotation + mu.basK
                Kurek { sahip: mu; x: mu.u * 1.4; y: -mu.u * 1.6; br: Qt.darker(mu.boynuz, 1.3); no: 2; rotation: 26; scale: 0.92; parentRot: rotation }
                Sekil { u: mu.u; renk: mu.koyu; d: "M-.6 -1.2C-1.6 -2 -2.8 -2 -3.6 -1.5C-3 -.6 -1.8 0 -.8 .1Z" }     // kulak
                Sekil { u: mu.u; renk: mu.renk; d: "M-1.4 .6C-1.5 -1 -.4 -2 1 -1.9C2.6 -1.8 4.2 -1.2 5.6 -1.2C7 -1.3 8 -.4 7.9 .9C7.9 2.2 7.2 3 6.4 2.8C5.6 2.6 5 1.9 4 1.9C2.6 1.9 1.4 2.6 .2 2.4C-.8 2.2 -1.4 1.6 -1.4 .6Z" }
                Sekil { u: mu.u; renk: mu.koyu; d: "M.4 2.2C1.2 2.3 1.8 2.2 2.2 2C2.4 3 2.2 4.1 1.6 5C1 4.2 .6 3.2 .4 2.2Z" }     // sakal
                Sekil { u: mu.u; renk: Qt.darker(mu.koyu, 1.5); d: "M7.5 .1A.4 .5 0 1 1 6.7 .1A.4 .5 0 1 1 7.5 .1ZM1.9 -.7A.36 .36 0 1 1 1.18 -.7A.36 .36 0 1 1 1.9 -.7Z" }
                Kurek { sahip: mu; x: mu.u * 0.3; y: -mu.u * 1.4; parentRot: rotation }
            }
        }
        Sekil { u: mu.u; renk: mu.koyu; d: "M-7.4 -13.4C-8.4 -13.2 -8.9 -12.2 -8.8 -11.2C-8.2 -11.1 -7.4 -11.6 -6.9 -12.4Z" }                  // küçük kuyruk
        Sekil { u: mu.u; renk: mu.renk; d: "M-7.6 -11.4C-7.9 -13.4 -6.6 -14.8 -4.6 -14.8C-2.4 -14.8 -.6 -15.2 1 -16.2C2.6 -17.4 4.6 -17.8 6.2 -17C7.8 -16 8.4 -13.8 7.8 -11.8C7.2 -9.8 5.8 -8.6 4 -8.4C2 -8.2 .2 -8.8 -1.8 -9C-3.4 -9.2 -4.4 -8.6 -5.6 -8.8C-7 -9 -7.4 -10.2 -7.6 -11.4Z" }
        Sekil { u: mu.u; renk: mu.koyu; opacity: 0.75; d: "M1 -16.2C2.6 -17.4 4.6 -17.8 6.2 -17C7.8 -16 8.4 -13.8 7.8 -11.8C7.2 -9.8 5.8 -8.6 4 -8.4C2.4 -10 1.4 -13.4 1 -16.2Z" }
        MuBacak { sahip: mu; arka: true; renk: mu.renk; renkAlt: mu.bacak; faz: mu.faz }
        MuBacak { sahip: mu; renk: mu.koyu; renkAlt: mu.bacak; faz: mu.faz + Math.PI * 0.5 }
    }
    Mus {}
    Mus { yansima: true }

    // =============================== v8: kunduz ve barajı (yaz) ===============================
    // Sağdaki kıyıda kunduzun dallardan barajı: her gün (kunduzun geldiği gün) biraz büyür ve diskte
    // saklanır. Kunduz ağzında bir dalla yüzerek gelir, dalı bırakır, kuyruğunu suya şaplatır, dalar,
    // biraz ötede çıkıp gider. Baraj yıl boyu durur; kışın üstünü kar örter.
    property int barajAsama: 0               // 0..9
    property int barajGun: -1
    readonly property real barajX: 0.705
    function gunNo() { return Math.floor((Date.now() + new Date().getTimezoneOffset() * -60000) / 86400000); }
    function kunduzBugun() { return barajGun === gunNo(); }
    function kunduzOku() {
        var d = vt(); if (!d) return;
        try { d.readTransaction(function (tx) { var r = tx.executeSql("SELECT v FROM kv WHERE k = 'kunduz'"); if (r.rows.length > 0) { var o = JSON.parse(r.rows.item(0).v); barajAsama = Math.max(0, Math.min(9, o.a | 0)); barajGun = o.g | 0; } }); } catch (e) {}
    }
    function kunduzYaz() {
        var d = vt(); if (!d) return;
        var v = JSON.stringify({ a: barajAsama, g: barajGun });
        try { d.transaction(function (tx) { tx.executeSql("INSERT OR REPLACE INTO kv(k, v) VALUES('kunduz', ?)", [v]); }); } catch (e) {}
    }
    property real kunduzX: 1.05
    property real kunduzD: 0.010
    property int kunduzYon: -1
    property string kunduzHal: "yuz"         // yuz, birak, sapla, dal
    property bool kunduzDal: true
    property var kunduzYol: []
    property int kunduzI: 0
    property real kunduzT: 0
    property real kunduzOpak: 1
    function kunduzKur() {
        var sagdan = Math.random() < 0.6;
        var bas = sagdan ? 1.05 : -0.05, yon = sagdan ? -1 : 1;
        var bx = barajX + (sagdan ? 0.006 * barajAsama + 0.012 : -0.012);
        var yol = [{ hal: "yuz", x: bx, d: 0.006, hiz: 0.020 }, { hal: "birak", sure: 2.2 }, { hal: "sapla", sure: 1.2 },
                   { hal: "dal", sure: rnd(4, 7), dx: (sagdan ? 1 : -1) * rnd(0.06, 0.10) }, { hal: "bak", sure: rnd(2, 3.5) },
                   { hal: "yuz", x: sagdan ? 1.05 : -0.05, d: 0.012, hiz: 0.022 }];
        kunduzX = bas; kunduzD = 0.012; kunduzYon = yon; kunduzHal = "yuz"; kunduzDal = true; kunduzOpak = 1;
        kunduzYol = yol; kunduzI = 0; kunduzT = 0;
    }
    function kunduzIlerle(dt) {
        halkaT += dt;
        var s = kunduzYol[kunduzI];
        if (!s) { bitir(); return; }
        kunduzT += dt;
        kunduzHal = s.hal;
        if (s.hal === "yuz") {
            var f = s.x - kunduzX;
            kunduzYon = f > 0 ? 1 : -1;
            kunduzX += kunduzYon * Math.min(Math.abs(f), s.hiz * dt);
            kunduzD += (s.d - kunduzD) * Math.min(1, dt * 0.8);
            if (Math.abs(f) < 0.0005) { if (s.x < -0.03 || s.x > 1.03) { bitir(); return; } kunduzI++; kunduzT = 0; }
            return;
        }
        if (s.hal === "birak" && kunduzT > 1.0 && kunduzDal) {
            kunduzDal = false;
            if (!kunduzBugun() && !elle) { barajAsama = Math.min(9, barajAsama + 1); barajGun = gunNo(); kunduzYaz(); }
            else if (elle || test === "kunduz") barajAsama = Math.max(barajAsama, 1);
        }
        if (s.hal === "sapla" && kunduzT <= dt + 1e-6) { halkaX = kunduzX - kunduzYon * 0.006; halkaD = kunduzD; halkaT = 0; }
        if (s.hal === "dal") {
            if (kunduzT <= dt + 1e-6) { halkaX = kunduzX; halkaD = kunduzD; halkaT = 0; kunduzBasX = kunduzX; }
            kunduzOpak = kunduzT < 0.5 ? 1 - kunduzT / 0.5 : (kunduzT > s.sure - 0.5 ? (kunduzT - (s.sure - 0.5)) / 0.5 : 0);
            kunduzX = kunduzBasX + s.dx * Math.min(1, kunduzT / s.sure);
            if (kunduzT >= s.sure) { halkaX = kunduzX; halkaD = kunduzD; halkaT = 0; kunduzOpak = 1; }
        }
        if (kunduzT >= s.sure) { kunduzI++; kunduzT = 0; }
    }
    property real kunduzBasX: 0
    // baraj: suyun kıyısında üst üste dallar; aşamaya göre uzar ve yükselir
    component Baraj: Item {
        id: bj
        property bool yansima: false
        readonly property real u: c.hh * 0.001
        readonly property color dal: c.carp(Qt.rgba(0.42, 0.33, 0.25, 1), c.kararma * 1.1)
        visible: c.barajAsama > 0
        opacity: yansima ? 0.30 : 1
        x: c.barajX * c.ww
        y: yansima ? c.yansiY(c.yM * c.hh + c.hh * 0.0012) : c.yM * c.hh + c.hh * 0.0012
        transform: Scale { yScale: bj.yansima ? -0.8 : 1 }
        Repeater {
            model: c.barajAsama * 4
            Rectangle {
                required property int index
                readonly property real r1: ((index * 7919) % 997) / 997
                readonly property real r2: ((index * 3571) % 983) / 983
                readonly property int kat: Math.floor(index / Math.max(4, c.barajAsama * 2)) 
                x: r1 * c.barajAsama * 6 * bj.u - width / 2
                y: -bj.u * (0.5 + kat * 1.1 + r2 * 0.8) * Math.min(1, 0.4 + c.barajAsama * 0.08)
                width: bj.u * (4 + r2 * 4); height: Math.max(1, bj.u * 0.6); radius: height / 2
                rotation: (r2 - 0.5) * 50
                color: index % 3 ? bj.dal : Qt.darker(bj.dal, 1.3)
            }
        }
        Rectangle {   // kışın üstündeki kar
            visible: c.agacKar > 0.5 && !bj.yansima
            x: -bj.u * 2; y: -bj.u * (1.2 + Math.min(3, c.barajAsama * 0.35)) - height
            width: c.barajAsama * 6 * bj.u + bj.u * 3; height: bj.u * 1.0; radius: height / 2
            color: c.carp(c.karis(Qt.rgba(0.92, 0.93, 0.95, 1), Qt.rgba(0.47, 0.52, 0.61, 1), c.gece), c.parlak)
        }
    }
    Baraj {}
    Baraj { yansima: true }
    component Kunduz: Item {
        id: kd
        readonly property real u: c.hh * 0.00105
        readonly property color renk: c.carp(Qt.rgba(0.36, 0.26, 0.18, 1), c.kararma * 1.1)
        readonly property color kuyruk: c.carp(Qt.rgba(0.20, 0.16, 0.13, 1), c.kararma * 1.1)
        visible: c.olay === "kunduz" && c.kunduzOpak > 0.01
        opacity: c.kunduzOpak
        x: c.kunduzX * c.ww
        y: (c.yM + c.kunduzD) * c.hh - c.hh * 0.0003
        transform: [Scale { xScale: c.kunduzYon }]
        // v8.1: suda tombul sırtı ve küt burunlu başı; yassı, pullu kuyruğu şaplatırken havaya kalkıp suya iner
        readonly property real sap: c.kunduzHal === "sapla" ? Math.sin(Math.PI * Math.min(1, c.kunduzT / 0.6)) : 0
        Item {
            x: -kd.u * 4.4; y: -kd.u * 0.2
            rotation: 4 + 62 * kd.sap
            Sekil { u: kd.u; renk: kd.kuyruk; d: "M.6 -.6C-.6 -.8 -2 -1 -3.4 -.9C-5 -.7 -5.4 .2 -4.4 .6C-3 .9 -.8 .7 .6 .5Z" }
            Sekil { visible: kd.sap > 0.1; u: kd.u; renk: Qt.lighter(kd.kuyruk, 1.4); cizgi: 0.18; d: "M-1.2 -.7L-2 .6M-2.4 -.85L-3.2 .65M-3.6 -.8L-4.2 .5M-1.8 -.75L-1 .6M-3 -.85L-2.2 .65" }
        }
        Sekil { u: kd.u; renk: kd.renk; d: "M-5.4 .7C-5.2 -.8 -3.8 -1.8 -1.9 -1.8C.2 -1.8 1.6 -1.2 2.6 -.4L2.8 .7Z" }
        Item {
            x: kd.u * 2.9; y: -kd.u * 1.1
            rotation: c.kunduzHal === "bak" ? -10 + 6 * Math.sin(c.zaman * 1.8) : 2 * Math.sin(c.zaman * 2.2)
            Sekil { u: kd.u; renk: kd.renk; d: "M-1.9 1.7C-2.2 .2 -1.4 -1.3 .2 -1.4C1.3 -1.4 2.2 -.8 2.8 -.2C3.2 .4 2.9 1.1 2.2 1.4C1 1.8 -.6 1.9 -1.9 1.7Z" }
            Sekil { u: kd.u; renk: Qt.lighter(kd.renk, 1.35); d: "M2.95 .3C2.9 .9 2.6 1.2 2.2 1.4C1.4 1.65 .4 1.8 -.5 1.8C.4 1.4 .9 .7 1.7 .4C2.2 .2 2.6 .15 2.95 .3Z" }
            Sekil { u: kd.u; renk: kd.kuyruk; d: "M3.1 -.1A.4 .34 0 1 1 2.3 -.1A.4 .34 0 1 1 3.1 -.1ZM1.5 -.4A.27 .27 0 1 1 .96 -.4A.27 .27 0 1 1 1.5 -.4ZM-.5 -1A.5 .5 0 1 1 -1.5 -1A.5 .5 0 1 1 -.5 -1Z" }
            Sekil { visible: !c.kunduzDal; u: kd.u; renk: "#e8dcc0"; d: "M2.3 1.2L2.7 1.1L2.65 1.6L2.35 1.6Z" }     // ön dişler
        }
        Item {   // ağzındaki dal ve yaprakları
            visible: c.kunduzDal
            x: kd.u * 5.3; y: -kd.u * 0.3
            rotation: -7 + 2 * Math.sin(c.zaman * 2.2)
            Sekil { u: kd.u; renk: c.carp(Qt.rgba(0.48, 0.38, 0.28, 1), c.kararma * 1.1); cizgi: 0.62; d: "M-5.6 .1C-3 -.3 1 .3 5.4 -.3M-3 -.05L-4.4 -1.5M2.4 0L4 -1.6" }
            Sekil { u: kd.u; renk: c.carp(Qt.rgba(0.36, 0.50, 0.28, 1), c.kararma * 1.2)
                    d: "M-4.3 -1.4C-5.4 -1.5 -6 -2.3 -5.9 -3.2C-4.8 -3 -4.2 -2.4 -4.3 -1.4ZM-4 -1.6C-4 -2.6 -3.4 -3.3 -2.5 -3.3C-2.5 -2.3 -3 -1.6 -4 -1.6ZM3.9 -1.5C3.6 -2.5 4 -3.3 4.8 -3.7C5.2 -2.8 4.8 -1.9 3.9 -1.5ZM4.1 -1.4C4.8 -2.1 5.8 -2.2 6.5 -1.6C5.9 -.9 4.9 -.8 4.1 -1.4ZM5.2 -.3C6 -.9 6.9 -.8 7.4 -.1C6.7 .5 5.8 .4 5.2 -.3Z" }
        }
        Repeater {   // V iz
            model: c.kunduzHal === "yuz" ? 2 : 0
            Rectangle {
                required property int index
                y: kd.u * 0.3; x: -kd.u * 14
                width: kd.u * 14; height: Math.max(1, kd.u * 0.35); radius: height / 2
                transformOrigin: Item.Right; rotation: index === 0 ? -6 : 6
                color: Qt.rgba(0.85, 0.90, 0.95, 0.25 * c.parlak)
            }
        }
    }
    Kunduz {}
    // kunduzun ve dalgıç kuşunun halkaları (samurunkiyle aynı halka)
    Rectangle {
        visible: (c.olay === "kunduz" || c.olay === "dalgic") && c.halkaT < 2.5 && c.halkaX >= 0
        readonly property real k: c.halkaT / 2.5
        readonly property real buyu: 1 + c.halkaD * 25
        width: c.hh * (0.004 + 0.030 * k) * buyu; height: width * 0.22
        x: c.halkaX * c.ww - width / 2; y: (c.yM + c.halkaD) * c.hh - height / 2
        radius: height / 2
        color: "transparent"
        border.width: Math.max(1, c.hh * 0.0005); border.color: Qt.rgba(0.85, 0.90, 0.95, 0.5 * (1 - k) * c.parlak)
    }

    // =============================== v8: dalgıç kuşu (yaz) ===============================
    // Gölün ortalarında süzülür, birden dalar, epey ötede başka bir yerden çıkar; bazen kafasını kaldırıp öter.
    property real dalgicX: 0.5
    property real dalgicD: 0.04
    property int dalgicYon: 1
    property string dalgicHal: "yuz"
    property real dalgicOpak: 0
    property var dalgicYol: []
    property int dalgicI: 0
    property real dalgicT: 0
    property real dalgicBasX: 0
    property real dalgicBasD: 0
    function dalgicKur() {
        var yon = Math.random() < 0.5 ? 1 : -1;
        dalgicX = rnd(0.30, 0.70); dalgicD = rnd(0.035, 0.070); dalgicYon = yon; dalgicHal = "yuz"; dalgicOpak = 0;
        var yol = [{ hal: "belir", sure: 2.0 }, { hal: "yuz", sure: rnd(6, 12) }];
        var n = 2 + Math.floor(Math.random() * 2);
        for (var i = 0; i < n; i++) {
            yol.push({ hal: "dal", sure: rnd(5, 9), dx: (Math.random() < 0.7 ? yon : -yon) * rnd(0.06, 0.14), dd: rnd(-0.015, 0.015) });
            yol.push({ hal: "yuz", sure: rnd(5, 10) });
            if (Math.random() < 0.5) yol.push({ hal: "ot", sure: rnd(2.5, 4) });
        }
        yol.push({ hal: "kaybol", sure: 2.0 });
        dalgicYol = yol; dalgicI = 0; dalgicT = 0;
    }
    function dalgicIlerle(dt) {
        halkaT += dt;
        var s = dalgicYol[dalgicI];
        if (!s) { bitir(); return; }
        dalgicT += dt;
        dalgicHal = s.hal;
        if (s.hal === "belir") dalgicOpak = Math.min(1, dalgicT / s.sure);
        else if (s.hal === "kaybol") dalgicOpak = Math.max(0, 1 - dalgicT / s.sure);
        else if (s.hal === "yuz" || s.hal === "ot") { dalgicOpak = 1; dalgicX += dalgicYon * 0.0015 * dt; }
        else if (s.hal === "dal") {
            if (dalgicT <= dt + 1e-6) { dalgicBasX = dalgicX; dalgicBasD = dalgicD; halkaX = dalgicX; halkaD = dalgicD; halkaT = 0; }
            dalgicOpak = dalgicT < 0.4 ? 1 - dalgicT / 0.4 : (dalgicT > s.sure - 0.4 ? (dalgicT - (s.sure - 0.4)) / 0.4 : 0);
            var k = Math.min(1, dalgicT / s.sure);
            dalgicX = Math.max(0.22, Math.min(0.80, dalgicBasX + s.dx * k));
            dalgicD = Math.max(0.025, Math.min(0.09, dalgicBasD + s.dd * k));
            if (s.dx !== 0) dalgicYon = s.dx > 0 ? 1 : -1;
            if (dalgicT >= s.sure) { halkaX = dalgicX; halkaD = dalgicD; halkaT = 0; }
        }
        if (dalgicT >= s.sure) { dalgicI++; dalgicT = 0; }
    }
    Item {
        id: dalgic
        visible: c.olay === "dalgic" && c.dalgicOpak > 0.01
        opacity: c.dalgicOpak
        readonly property real u: c.hh * 0.0010 * (1 + c.dalgicD * 9)
        readonly property color siyah: c.carp(Qt.rgba(0.10, 0.11, 0.12, 1), c.parlak)
        readonly property color ak: c.carp(Qt.rgba(0.86, 0.88, 0.90, 1), c.kararma)
        x: c.dalgicX * c.ww
        y: (c.yM + c.dalgicD) * c.hh
        transform: Scale { xScale: c.dalgicYon }
        // v8.1: suya gömülü uzun gövde, beyaz göğüs, damalı sırt, kalın boyun, hançer gaga
        Sekil { u: dalgic.u; renk: dalgic.siyah; d: "M-6 -.9C-5 -1.4 -4 -1.9 -2.4 -2C-.4 -2.1 1.6 -1.9 3 -1.6C4.4 -1.4 4.9 -.6 4.6 .5L-4.6 .5C-5.2 .1 -5.7 -.4 -6 -.9Z" }
        Sekil { u: dalgic.u; renk: dalgic.ak; d: "M3.2 -1.6C4.5 -1.4 4.9 -.6 4.6 .5L-3.8 .5C-2.4 0 -.4 .1 1.4 -.1C2.6 -.3 3.2 -.8 3.2 -1.6Z" }
        Sekil { u: dalgic.u; renk: dalgic.ak; cizgi: 0.34; d: "M-3.6 -1.3h.4M-2.5 -1.5h.4M-1.4 -1.55h.4M-.3 -1.55h.4M.8 -1.45h.4M-3 -.75h.4M-1.9 -.9h.4M-.8 -.95h.4M.3 -.9h.4M1.4 -.8h.3" }
        Item {
            x: dalgic.u * 3.3; y: -dalgic.u * 1.1
            rotation: c.dalgicHal === "ot" ? -26 : 0
            Behavior on rotation { NumberAnimation { duration: 500 } }
            Sekil { u: dalgic.u; renk: dalgic.siyah; d: "M-1.5 .3C-.9 -.7 -1.1 -1.9 -.9 -2.9C-.9 -4.1 -.1 -4.7 .9 -4.6C1.7 -4.5 2.2 -4.1 2.4 -3.7L4.6 -3.4L2.4 -2.95C2 -2.6 1.5 -2.5 1.1 -2.3C.8 -1.5 1.2 -.6 1.5 .3Z" }
            Sekil { u: dalgic.u; renk: dalgic.ak; cizgi: 0.24; d: "M-.75 -1.4v.8M-.35 -1.35v.8M.05 -1.35v.8M.45 -1.4v.8" }     // boyun halkası: dikey çizgiler
            Rectangle { x: dalgic.u * 0.95; y: -dalgic.u * 3.95; width: Math.max(1, dalgic.u * 0.5); height: width; radius: width / 2; color: "#b8323c" }   // kızıl göz
        }
    }

    // =============================== v8: gölde yüzen kazlar (yaz) ===============================
    // İki yetişkin ve arkalarında sarı tüylü yavrular, uzak kıyı boyunca sıra hâlinde yüzer.
    property real kazX: 1.05
    property int kazYon: -1
    property int kazYavru: 3
    property real kazD: 0.010
    function kazYuzKur() { var sagdan = Math.random() < 0.5; kazX = sagdan ? 1.06 : -0.06; kazYon = sagdan ? -1 : 1; kazYavru = 2 + Math.floor(Math.random() * 3); kazD = rnd(0.008, 0.016); }
    function kazYuzIlerle(dt) {
        kazX += kazYon * 0.0065 * dt * (0.8 + 0.2 * Math.sin(olayT * 0.4));
        if (kazX < -0.20 || kazX > 1.20) bitir();
    }
    component YuzenKaz: Item {
        id: yk
        required property int index
        property bool yansima: false
        readonly property bool yavru: index >= 2
        readonly property real u: c.hh * 0.00105 * (yavru ? 0.55 : 1)
        readonly property real sira: index < 1 ? 0 : (index === 1 ? 1 : 1 + (index - 1) * 0.7)
        visible: c.olay === "kazYuz" && index < 2 + c.kazYavru
        opacity: yansima ? 0.30 : 1
        x: (c.kazX - c.kazYon * sira * 0.016) * c.ww
        y: (c.yM + c.kazD) * c.hh + (yansima ? u * 0.5 : Math.sin(c.zaman * 1.4 + index) * u * 0.2)      // v8.1: yansıması kendi altında (v8'de kıyıda, üstündeydi)
        transform: Scale { xScale: c.kazYon; yScale: yk.yansima ? -0.8 : 1 }
        readonly property color govde: yavru ? c.carp(Qt.rgba(0.80, 0.72, 0.40, 1), c.kararma * 1.1) : c.carp(Qt.rgba(0.48, 0.44, 0.38, 1), c.kararma * 1.1)
        readonly property color siyah: c.carp(Qt.rgba(0.10, 0.10, 0.11, 1), c.parlak)
        readonly property color ak: c.carp(Qt.rgba(0.90, 0.90, 0.88, 1), c.kararma)
        // v8.1: kalkık kuyruk, kanat telekleri, S boyun, beyaz çene bandı; yavrular ponpon gibi
        Item {
            visible: !yk.yavru
            Sekil { u: yk.u; renk: yk.ak; d: "M-3.4 .3C-4.2 -.2 -4.8 -.9 -5 -1.7L-3 -1.4L-1 .4Z" }
            Sekil { u: yk.u; renk: yk.siyah; d: "M-5.4 -2.2L-3.2 -2L-3.4 -1.2C-4.2 -1.3 -4.9 -1.6 -5.4 -2.2Z" }
            Sekil { u: yk.u; renk: yk.govde; d: "M-4 -1.6C-3 -2.6 -1.2 -3 .6 -2.9C2.6 -2.9 4.2 -2.4 4.3 -1.1C4.4 -.4 4.1 .2 3.6 .5L-2.4 .5C-3.2 0 -3.8 -.8 -4 -1.6Z" }
            Sekil { u: yk.u; renk: Qt.lighter(yk.govde, 1.35); d: "M3.2 -2.6C4 -2.3 4.3 -1.7 4.3 -1.1C4.4 -.4 4.1 .2 3.6 .5L1.6 .5C2.8 -.4 3.2 -1.4 3.2 -2.6Z" }
            Sekil { u: yk.u; renk: Qt.darker(yk.govde, 1.3); d: "M2 -2C1.6 -.9 .2 -.3 -1.6 -.5C-3 -.7 -4.2 -1.3 -5 -2C-3.4 -2.6 -1.4 -2.9 .4 -2.8C1.4 -2.7 2 -2.5 2 -2Z" }
            Sekil { u: yk.u; renk: Qt.lighter(yk.govde, 1.25); cizgi: 0.2; d: "M1 -1.5C-.4 -1 -2 -1.1 -3.4 -1.6M1.4 -2C0 -1.6 -1.6 -1.7 -3 -2.1" }
            Item {
                x: yk.u * 3.2; y: -yk.u * 1.7
                rotation: 3 * Math.sin(c.zaman * 1.1 + yk.index * 2)
                Sekil { u: yk.u; renk: yk.siyah; d: "M-1.1 .6C-.2 -.6 -.7 -2 -.5 -3.4C-.4 -4.6 -.2 -5.6 1 -5.8C1.9 -5.9 2.5 -5.4 2.7 -4.9L4 -4.4C3.6 -4.1 3 -4.05 2.5 -4.1C1.9 -3.9 1.2 -3.8 .9 -3.2C.7 -2 1.3 -.9 1.1 .4C.5 1 -.6 1 -1.1 .6Z" }
                Sekil { u: yk.u; renk: yk.ak; d: "M.5 -5C1.1 -5.1 1.4 -4.6 1.3 -4C.9 -3.5 .4 -3.3 -.1 -3.4C.2 -3.9 .1 -4.6 .5 -5Z" }
            }
        }
        Item {
            visible: yk.yavru
            Sekil { u: yk.u; renk: yk.govde; d: "M-4.2 -1.8C-3.4 -2.4 -2.4 -3.2 -.6 -3.2C.8 -3.2 1.6 -3 2 -3.4C1.4 -4.8 2.2 -6.4 3.8 -6.4C5.2 -6.4 6 -5.3 5.7 -4.1C5.4 -3.2 4.6 -2.7 4.2 -2C4.2 -.8 3.6 .2 2.8 .5L-2.2 .5C-3.4 .1 -4 -.8 -4.2 -1.8Z" }
            Sekil { u: yk.u; renk: Qt.darker(yk.govde, 1.35); d: "M1 -1.9C.4 -1 -1 -.7 -2.4 -1C-3.2 -1.2 -3.8 -1.5 -4.2 -1.8C-3 -2.4 -.2 -3 1 -1.9ZM2.4 -5.5C2.8 -6.2 3.6 -6.5 4.4 -6.3C4.1 -5.7 3.2 -5.2 2.4 -5.5Z" }
            Sekil { u: yk.u; renk: yk.siyah; d: "M5.6 -5L7.2 -4.5L5.7 -4.1ZM4.9 -5.2A.35 .35 0 1 1 4.2 -5.2A.35 .35 0 1 1 4.9 -5.2Z" }
        }
        Repeater {   // arkalarındaki ince iz
            model: yk.yansima ? 0 : 2
            Rectangle { required property int index; y: yk.u * 0.2; x: -yk.u * 10; width: yk.u * 10; height: Math.max(1, yk.u * 0.3); transformOrigin: Item.Right; rotation: index === 0 ? -5 : 5
                        color: Qt.rgba(0.85, 0.90, 0.95, 0.18 * c.parlak) }
        }
    }
    Repeater { model: 6; YuzenKaz {} }
    Repeater { model: 6; YuzenKaz { yansima: true } }

    // =============================== kayan yıldız ===============================
    property real yildizX: 0.5
    property real yildizY: 0.15
    property real yildizAci: 25
    onOlayChanged: if (olay === "yildiz") {
        yildizX = 0.15 + Math.random() * 0.7;
        yildizY = 0.05 + Math.random() * 0.22;
        yildizAci = (Math.random() < 0.5 ? 1 : -1) * (18 + Math.random() * 20);
    }
    Item {
        visible: c.olay === "yildiz"
        readonly property real k: Math.min(1, c.olayT / 0.9)
        x: c.yildizX * c.ww; y: c.yildizY * c.hh
        rotation: c.yildizAci
        opacity: Math.sin(Math.PI * k)
        Rectangle {
            x: (parent.k - 0.4) * c.ww * 0.10 * (c.yildizAci > 0 ? 1 : -1) - width / 2
            width: c.ww * 0.05; height: Math.max(1.5, c.hh * 0.0011); radius: height / 2
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: c.yildizAci > 0 ? "transparent" : "#f4f6fa" }
                GradientStop { position: 1.0; color: c.yildizAci > 0 ? "#f4f6fa" : "transparent" }
            }
        }
    }
}
