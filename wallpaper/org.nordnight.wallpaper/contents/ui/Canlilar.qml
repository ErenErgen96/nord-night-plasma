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
    component Tilki: Item {
        id: tk
        property bool yansima: false
        readonly property real u: c.hh * 0.001
        readonly property string hal: c.tilkiHal
        readonly property bool yuruyor: hal === "yuru" || hal === "kac"
        readonly property bool oturuyor: hal === "otur"
        readonly property real adim: Math.sin(c.zaman * (hal === "kac" ? 22 : 9))
        readonly property color renk: c.carp(Qt.rgba(0.70, 0.40, 0.22, 1), c.kararma * 1.1)
        readonly property color ayak: c.carp(Qt.rgba(0.18, 0.12, 0.10, 1), c.parlak)
        readonly property color beyaz: c.carp(Qt.rgba(0.9, 0.9, 0.9, 1), c.kararma)
        readonly property real cokme: hal === "cok" ? 1.4 : 0
        visible: c.olay === "tilki" && c.tilkiOpak > 0.01
        opacity: c.tilkiOpak * (yansima ? 0.35 : 1)
        x: c.tilkiX * c.ww
        y: yansima ? c.yansiY(c.yM * c.hh - c.hh * 0.0004) : c.yM * c.hh - c.hh * 0.0004
        transform: [Scale { xScale: c.tilkiYon; yScale: tk.yansima ? -0.8 : 1 }]
        Item {
            y: -c.tilkiZip * c.hh
            transform: Rotation { origin.x: tk.u * 1; origin.y: -tk.u * 4; angle: c.tilkiEgim }
            // kuyruk (ucu beyaz): çömelince havaya kalkar, otururken yere kıvrılır
            Item {
                x: -tk.u * 5.5; y: -tk.u * (5.2 - tk.cokme)
                rotation: tk.oturuyor ? -168 : (tk.hal === "cok" ? 150 + 8 * Math.sin(c.zaman * 7) : (tk.yuruyor ? 192 : 200 + 4 * Math.sin(c.zaman * 2)))
                Rectangle { x: 0; y: -tk.u * 1.3; width: tk.u * 7; height: tk.u * 2.6; radius: height / 2; color: tk.renk }
                Rectangle { x: tk.u * 5.2; y: -tk.u * 1.1; width: tk.u * 2.2; height: tk.u * 2.2; radius: width / 2; color: tk.beyaz }
            }
            // bacaklar
            Repeater {
                model: 4
                Rectangle {
                    required property int index
                    readonly property bool arka: index < 2
                    visible: !(tk.oturuyor && arka)
                    x: tk.u * (-5 + (index % 2) * 1.2 + Math.floor(index / 2) * 6.5); y: -tk.u * (3.5 - tk.cokme * 0.6)
                    width: tk.u * 0.9; height: tk.u * (3.6 - tk.cokme * 0.6); color: tk.ayak
                    transformOrigin: Item.Top
                    rotation: tk.yuruyor ? 22 * tk.adim * (index % 2 === 0 ? 1 : -1) : (tk.hal === "atla" ? (arka ? 40 : -40) : 0)
                }
            }
            // gövde: otururken arkası yere iner
            Item {
                x: -tk.u * 4; y: -tk.u * (3.0 - tk.cokme)
                rotation: tk.oturuyor ? -32 : 0
                Rectangle { x: -tk.u * 2; y: -tk.u * 3.5; width: tk.u * 10.5; height: tk.u * 3.6; radius: height / 2; color: tk.renk }
                Rectangle { visible: tk.oturuyor; x: -tk.u * 2.2; y: -tk.u * 1.6; width: tk.u * 4.5; height: tk.u * 2.4; radius: height / 2; color: tk.renk }
                Rectangle { visible: tk.oturuyor; x: tk.u * 5.2; y: -tk.u * 1.4; width: tk.u * 2.2; height: tk.u * 2.0; radius: height / 2; color: tk.beyaz }
            }
            // baş: koklarken yere iner, bakınca bize döner, çömelince öne uzanır
            Item {
                x: tk.oturuyor ? tk.u * 3.0 : tk.u * 4.2
                y: tk.hal === "kokla" ? -tk.u * 2.4 : (tk.oturuyor ? -tk.u * 9.6 : (tk.hal === "bak" ? -tk.u * 7.6 : -tk.u * (6.8 - tk.cokme * 1.6)))
                rotation: tk.hal === "kokla" ? 35 + 6 * Math.sin(c.zaman * 6) : (tk.hal === "cok" ? 22 : (tk.hal === "bak" ? -8 : 0))
                Rectangle { x: -tk.u * 1; y: -tk.u * 1.8; width: tk.u * 4.2; height: tk.u * 2.8; radius: tk.u * 1.2; color: tk.renk }
                Rectangle { visible: tk.hal !== "bak"; x: tk.u * 2.6; y: -tk.u * 0.9; width: tk.u * 2.2; height: tk.u * 1.4; radius: tk.u * 0.6; color: tk.renk }
                Rectangle { visible: tk.hal === "bak"; x: tk.u * 0.3; y: -tk.u * 0.2; width: tk.u * 1.6; height: tk.u * 1.6; radius: tk.u * 0.7; color: tk.beyaz }
                Rectangle { x: -tk.u * 0.4; y: -tk.u * 3.4; width: tk.u * 1.2; height: tk.u * 2.0; color: tk.renk; rotation: -10 }
                Rectangle { x: tk.u * 1.4; y: -tk.u * 3.4; width: tk.u * 1.2; height: tk.u * 2.0; color: tk.renk; rotation: 10 }
            }
        }
        // dalışta burnunun girdiği yerde kar kabarır
        Rectangle {
            visible: tk.hal === "dal"
            x: tk.u * 3.8; y: -tk.u * 2.2
            width: tk.u * 5.5; height: tk.u * 2.6; radius: height / 2
            color: c.karK >= 0.4 ? c.carp(Qt.rgba(0.92, 0.93, 0.95, 1), c.kararma * 1.05) : Qt.darker(c.zeminRenk, 1.1)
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
        readonly property real u: c.hh * 0.00052
        readonly property color renk: c.carp(Qt.rgba(0.76, 0.48, 0.28, 1), c.kararma * 1.1)
        readonly property color beyaz: c.carp(Qt.rgba(0.9, 0.9, 0.9, 1), c.kararma)
        visible: c.olay === "tilki" && index < c.tilkiYavruSay
        opacity: yansima ? 0.33 : 1
        x: q.x * c.ww
        y: (yansima ? c.yansiY(c.yM * c.hh - c.hh * 0.0004) : c.yM * c.hh - c.hh * 0.0004) + (yansima ? 1 : -1) * q.hop * c.hh
        transform: [Scale { xScale: ty.q.yon; yScale: ty.yansima ? -0.8 : 1 }]
        Item {
            y: -ty.u * 5
            rotation: ty.q.rot
            Item {
                y: ty.u * 5
                readonly property real ad: Math.sin(c.zaman * 14 + ty.index) * (ty.q.yuru ? 1 : 0)
                Rectangle { x: -ty.u * 7.5; y: -ty.u * 6.5; width: ty.u * 5; height: ty.u * 2.6; radius: height / 2; color: ty.renk; rotation: -20 }   // kuyruk
                Repeater {
                    model: 2
                    Rectangle { required property int index; x: ty.u * (-3.5 + index * 5.0); y: -ty.u * 3.2; width: ty.u * 1.3; height: ty.u * 3.2; color: c.carp(Qt.rgba(0.20, 0.13, 0.10, 1), c.parlak)
                                transformOrigin: Item.Top; rotation: 25 * parent.ad * (index ? 1 : -1) }
                }
                Rectangle { x: -ty.u * 5; y: -ty.u * 7; width: ty.u * 9.5; height: ty.u * 4.4; radius: height / 2; color: ty.renk }
                Rectangle { x: ty.u * 2.5; y: -ty.u * 10.2; width: ty.u * 5.2; height: ty.u * 4.6; radius: ty.u * 2.2; color: ty.renk }
                Rectangle { x: ty.u * 5.4; y: -ty.u * 7.6; width: ty.u * 2.6; height: ty.u * 1.8; radius: height / 2; color: ty.beyaz }
                Rectangle { x: ty.u * 2.8; y: -ty.u * 12.6; width: ty.u * 1.6; height: ty.u * 3.0; color: ty.renk; rotation: -12 }
                Rectangle { x: ty.u * 5.2; y: -ty.u * 12.4; width: ty.u * 1.6; height: ty.u * 3.0; color: ty.renk; rotation: 12 }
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
    component Geyik: Item {
        id: gy
        property bool yansima: false
        property bool yavru: false
        readonly property real u: c.hh * 0.001 * (yavru ? 0.62 : 1)
        readonly property bool yuruyor: c.geyikHal === "yuru" || (yavru && Math.abs(c.yavruX - (c.geyikX - c.geyikYon * 0.016)) > 0.002)
        readonly property real adim: Math.sin(c.zaman * 6)
        readonly property color renk: c.carp(Qt.rgba(0.46, 0.40, 0.35, 1), c.kararma * 1.1)
        readonly property color acik: c.carp(Qt.rgba(0.80, 0.78, 0.74, 1), c.kararma)
        visible: c.olay === "geyik" && c.geyikOpak > 0.01 && (!yavru || c.geyikYavru)
        opacity: c.geyikOpak * (yansima ? 0.35 : 1)
        x: (yavru ? c.yavruX : c.geyikX) * c.ww
        y: yansima ? c.yansiY(c.yM * c.hh - c.hh * 0.0004) : c.yM * c.hh - c.hh * 0.0004
        transform: [Scale { xScale: c.geyikYon; yScale: gy.yansima ? -0.8 : 1 }]
        Repeater {   // bacaklar
            model: 4
            Rectangle {
                required property int index
                x: gy.u * (-6 + (index % 2) * 1.4 + Math.floor(index / 2) * 9); y: -gy.u * 8
                width: gy.u * 1.1; height: gy.u * 8.2; color: c.carp(Qt.rgba(0.22, 0.19, 0.17, 1), c.parlak)
                transformOrigin: Item.Top
                rotation: gy.yuruyor ? 16 * gy.adim * (index % 2 === 0 ? 1 : -1) : 0
            }
        }
        Rectangle { x: -gy.u * 7.5; y: -gy.u * 12.5; width: gy.u * 15; height: gy.u * 5.5; radius: height / 2; color: gy.renk }
        Rectangle { x: -gy.u * 8.5; y: -gy.u * 12; width: gy.u * 2.5; height: gy.u * 2; radius: width / 2; color: gy.acik }   // kuyruk
        // boyun ve baş: su içerken suya eğilir
        Item {
            x: gy.u * 6; y: -gy.u * 11
            rotation: c.geyikHal === "ic" ? 95 + 4 * Math.sin(c.zaman * 1.3 + (gy.yavru ? 1.7 : 0)) : (c.geyikHal === "bak" ? -12 + 6 * Math.sin(c.zaman * 0.8) : 0)
            Behavior on rotation { NumberAnimation { duration: 1200 } }
            Rectangle { x: -gy.u * 1.2; y: -gy.u * 6; width: gy.u * 3.2; height: gy.u * 7; radius: gy.u * 1.4; color: gy.renk; rotation: 20; transformOrigin: Item.Bottom }
            Item {
                x: gy.u * 2.2; y: -gy.u * 7
                Rectangle { x: -gy.u * 1; y: -gy.u * 1.6; width: gy.u * 5; height: gy.u * 2.6; radius: gy.u * 1.2; color: gy.renk }
                // boynuzlar (yavrunun yok)
                Item {
                visible: !gy.yavru
                Rectangle { x: -gy.u * 0.4; y: -gy.u * 6.5; width: gy.u * 0.7; height: gy.u * 5.5; color: gy.acik; rotation: -18; transformOrigin: Item.Bottom }
                Rectangle { x: gy.u * 1.2; y: -gy.u * 6.0; width: gy.u * 0.7; height: gy.u * 5.0; color: gy.acik; rotation: 14; transformOrigin: Item.Bottom }
                Rectangle { x: -gy.u * 2.6; y: -gy.u * 5.4; width: gy.u * 2.6; height: gy.u * 0.6; color: gy.acik; rotation: -30 }
                Rectangle { x: gy.u * 1.8; y: -gy.u * 5.0; width: gy.u * 2.4; height: gy.u * 0.6; color: gy.acik; rotation: 30 }
                }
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
        Item {
            y: -c.tavsanZip * c.hh
            rotation: tv.kos ? -10 + 20 * (c.tavsanZip / 0.0045) : 0
            // gövde: otururken toparlak, koşarken uzar
            Rectangle { x: tv.kos ? -tv.u * 3.8 : -tv.u * 3.0; y: tv.kos ? -tv.u * 3.4 : -tv.u * 4.0
                        width: tv.kos ? tv.u * 7.0 : tv.u * 5.4; height: tv.kos ? tv.u * 2.8 : tv.u * 3.8; radius: height / 2; color: tv.ak }
            Rectangle { x: -tv.u * 3.6; y: -tv.u * 3.0; width: tv.u * 1.3; height: tv.u * 1.3; radius: width / 2; color: tv.ak }   // kuyruk
            // baş: kemirirken yere iner
            Item {
                x: tv.kos ? tv.u * 3.0 : tv.u * 2.0
                y: c.tavsanHal === "kemir" ? -tv.u * 2.0 : (tv.kos ? -tv.u * 3.6 : -tv.u * 4.4)
                rotation: c.tavsanHal === "kemir" ? 28 + 5 * Math.sin(c.zaman * 9) : 0
                Rectangle { x: -tv.u * 1.2; y: -tv.u * 1.4; width: tv.u * 2.8; height: tv.u * 2.3; radius: tv.u * 1.1; color: tv.ak }
                Rectangle { x: tv.u * 0.6; y: -tv.u * 0.8; width: Math.max(1.2, tv.u * 0.55); height: width; radius: width / 2; color: tv.koyu }   // göz
                Repeater {   // kulaklar: siyah uçlu
                    model: 2
                    Item {
                        required property int index
                        x: -tv.u * (0.3 + index * 0.7); y: -tv.u * 1.1
                        rotation: (tv.kos ? -55 : -12) - index * 8 - (index === 0 ? tv.kulak : 0)
                        transformOrigin: Item.Bottom
                        Rectangle { x: -tv.u * 0.45; y: -tv.u * 3.4; width: tv.u * 0.9; height: tv.u * 3.4; radius: width / 2; color: tv.ak }
                        Rectangle { x: -tv.u * 0.45; y: -tv.u * 3.4; width: tv.u * 0.9; height: tv.u * 0.9; radius: width / 2; color: tv.koyu }
                    }
                }
            }
            // arka bacak (koşarken açılır)
            Rectangle { visible: tv.kos; x: -tv.u * 3.6; y: -tv.u * 1.4; width: tv.u * 3.2; height: tv.u * 0.9; radius: height / 2; color: tv.ak; rotation: 12 }
            Rectangle { visible: tv.kos; x: tv.u * 1.6; y: -tv.u * 1.2; width: tv.u * 2.4; height: tv.u * 0.7; radius: height / 2; color: tv.ak; rotation: -18 }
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
        // suda: yalnızca başı ve sırtı görünür, arkasında V şeklinde iz
        Item {
            visible: c.samurHal === "yuz" && !sm.karada
            Rectangle { x: -sm.u * 5; y: -sm.u * 1.0; width: sm.u * 7; height: sm.u * 1.6; radius: height / 2; color: sm.renk }
            Rectangle { x: sm.u * 1.2; y: -sm.u * 2.0; width: sm.u * 2.6; height: sm.u * 2.0; radius: height / 2; color: sm.renk }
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
            Rectangle { x: -sm.u * 5; y: -sm.u * 1.6; width: sm.u * 9; height: sm.u * 2.2; radius: height / 2; color: sm.renk }
            Rectangle { x: -sm.u * 3; y: -sm.u * 2.0; width: sm.u * 5.5; height: sm.u * 1.2; radius: height / 2; color: sm.acik }
            Rectangle { x: sm.u * 3.4; y: -sm.u * 2.6; width: sm.u * 2.4; height: sm.u * 2.0; radius: height / 2; color: sm.renk }
            Rectangle {   // balık
                visible: c.samurBalik
                x: sm.u * 0.8; y: -sm.u * (3.2 + 0.4 * Math.sin(c.zaman * 5))
                width: sm.u * 3.0; height: sm.u * 1.0; radius: height / 2
                color: c.carp(Qt.rgba(0.72, 0.77, 0.83, 1), c.kararma * 1.2)
                rotation: -15
            }
        }
        // karada: uzun gövde, kısa bacaklar; kayarken göbeği yerde, bacakları geride
        Item {
            visible: sm.karada
            readonly property bool kay: c.samurHal === "kay"
            readonly property real adim: Math.sin(c.zaman * 14)
            Rectangle { x: -sm.u * 6.5; y: parent.kay ? -sm.u * 1.0 : -sm.u * 1.6; width: sm.u * 5; height: sm.u * 1.2; radius: height / 2; color: sm.renk; rotation: parent.kay ? 0 : 6 }   // kuyruk
            Rectangle { x: -sm.u * 3.5; y: parent.kay ? -sm.u * 2.2 : -sm.u * (3.8 + (c.samurHal === "kos" ? 0.5 * Math.abs(parent.adim) : 0))
                        width: sm.u * 8; height: sm.u * 2.4; radius: height / 2; color: sm.renk }
            Rectangle { x: sm.u * 3.6; y: parent.kay ? -sm.u * 2.2 : (c.samurHal === "bak" ? -sm.u * 5.6 : -sm.u * 4.4)
                        width: sm.u * 2.6; height: sm.u * 2.0; radius: height / 2; color: sm.renk }
            Repeater {
                model: parent.kay ? 0 : 2
                Rectangle {
                    required property int index
                    x: sm.u * (-2.5 + index * 5.2); y: -sm.u * 1.8
                    width: sm.u * 0.9; height: sm.u * 1.8; color: sm.renk
                    transformOrigin: Item.Top
                    rotation: c.samurHal === "kos" ? 30 * parent.adim * (index ? 1 : -1) : 0
                }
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
        Item {
            rotation: pg.kay ? 80 : (c.penguenHal === "yuru" ? 7 * Math.sin(c.zaman * 7) : 0)
            transformOrigin: Item.Bottom
            y: pg.kay ? -pg.u * 1.6 : 0
            Rectangle { x: -pg.u * 2.4; y: -pg.u * 8.0; width: pg.u * 4.8; height: pg.u * 7.6; radius: width / 2; color: pg.siyah }
            Rectangle { x: -pg.u * 0.6; y: -pg.u * 6.6; width: pg.u * 3.0; height: pg.u * 6.0; radius: width / 2; color: pg.beyaz }
            Rectangle { x: -pg.u * 1.5; y: -pg.u * 10.2; width: pg.u * 3.6; height: pg.u * 3.4; radius: width / 2; color: pg.siyah }   // baş
            Rectangle { x: pg.u * 0.9; y: -pg.u * 9.2; width: Math.max(1, pg.u * 0.6); height: width; radius: width / 2; color: pg.beyaz }   // göz
            Rectangle { x: pg.u * 1.9; y: -pg.u * 8.6; width: pg.u * 1.5; height: pg.u * 0.6; radius: height / 2; color: pg.turuncu }   // gaga
            Item {   // v8: yazın küçük hasır şapka
                visible: c.mev === "yaz"
                Rectangle { x: -pg.u * 2.4; y: -pg.u * 10.4; width: pg.u * 5.2; height: pg.u * 0.7; radius: height / 2; color: c.carp(Qt.rgba(0.86, 0.74, 0.48, 1), c.kararma * 1.2) }
                Rectangle { x: -pg.u * 1.3; y: -pg.u * 11.8; width: pg.u * 2.8; height: pg.u * 1.6; radius: pg.u * 0.5; color: c.carp(Qt.rgba(0.86, 0.74, 0.48, 1), c.kararma * 1.2) }
                Rectangle { x: -pg.u * 1.3; y: -pg.u * 10.8; width: pg.u * 2.8; height: pg.u * 0.5; color: c.carp(Qt.rgba(0.75, 0.38, 0.42, 1), c.kararma * 1.2) }
            }
            Rectangle {   // kanatçık: çırparken kalkar
                x: -pg.u * 1.6; y: -pg.u * 6.8
                width: pg.u * 1.0; height: pg.u * 4.2; radius: width / 2; color: pg.siyah
                transformOrigin: Item.Top
                rotation: c.penguenHal === "cirp" ? 30 + 30 * Math.sin(c.zaman * 16) : (pg.kay ? 150 : 12)
            }
            Repeater {   // ayaklar
                model: pg.kay ? 0 : 2
                Rectangle {
                    required property int index
                    x: pg.u * (-1.2 + index * 1.6); y: -pg.u * 0.6 - (c.penguenHal === "yuru" && (index === 0) === (Math.sin(c.zaman * 7) > 0) ? pg.u * 0.4 : 0)
                    width: pg.u * 1.6; height: pg.u * 0.6; radius: height / 2; color: pg.turuncu
                }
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
            Rectangle { x: -vs.u * 2.6; y: -vs.u * 2.0; width: vs.u * 5.2; height: vs.u * 4.4; radius: vs.u * 2.0; color: "#05070a" }
            Rectangle { x: -vs.u * 2.4; y: -vs.u * 4.2; width: vs.u * 0.9; height: vs.u * 2.8; color: "#05070a"; rotation: -12 }
            Rectangle { x: vs.u * 1.5; y: -vs.u * 4.2; width: vs.u * 0.9; height: vs.u * 2.8; color: "#05070a"; rotation: 12 }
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
            Repeater {   // bacaklar
                model: kt.q.otur ? 2 : 4
                Rectangle {
                    required property int index
                    x: kt.q.otur ? kt.u * (0.6 + index * 1.1) : kt.u * (-4 + (index % 2) * 1.1 + Math.floor(index / 2) * 7)
                    y: -kt.u * 5; width: kt.u * 1.0; height: kt.u * 5; color: kt.renk
                    transformOrigin: Item.Top
                    rotation: kt.q.yuru ? 20 * kt.adim * (index % 2 ? 1 : -1) : 0
                }
            }
            Rectangle {   // gövde: otururken dikleşir
                x: kt.q.otur ? -kt.u * 2.4 : -kt.u * 5; y: kt.q.otur ? -kt.u * 8.6 : -kt.u * 8.2
                width: kt.q.otur ? kt.u * 5.2 : kt.u * 11; height: kt.q.otur ? kt.u * 8.6 : kt.u * 4.0; radius: kt.q.otur ? kt.u * 2.4 : kt.u * 2.0
                color: kt.renk
            }
            Rectangle {   // kuyruk
                x: kt.q.otur ? -kt.u * 6.5 : -kt.u * 9.5; y: kt.q.otur ? -kt.u * 1.4 : -kt.u * 7.0
                width: kt.u * 5; height: kt.u * 1.4; radius: height / 2; color: kt.renk
                rotation: kt.q.otur ? 0 : 18
            }
            Item {   // baş: ulurken aya kalkar
                x: kt.q.otur ? kt.u * 1.6 : kt.u * 5.6; y: kt.q.otur ? -kt.u * 9.6 : -kt.u * 9.0
                rotation: kt.q.ulu ? -55 : (kt.q.otur ? -5 : 8)
                Behavior on rotation { NumberAnimation { duration: 700; easing.type: Easing.InOutQuad } }
                Rectangle { x: -kt.u * 1.4; y: -kt.u * 1.8; width: kt.u * 3.6; height: kt.u * 3.0; radius: kt.u * 1.2; color: kt.renk }
                Rectangle { x: kt.u * 1.6; y: -kt.u * 0.9; width: kt.u * 2.6; height: kt.u * 1.4; radius: kt.u * 0.6; color: kt.renk }
                Rectangle { x: -kt.u * 0.8; y: -kt.u * 3.4; width: kt.u * 1.1; height: kt.u * 2.0; color: kt.renk; rotation: -8 }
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
    component Mus: Item {
        id: mu
        property bool yansima: false
        readonly property real u: c.hh * 0.00135
        readonly property bool yuruyor: c.musHal === "yuru"
        readonly property real adim: Math.sin(c.zaman * 3.2)
        readonly property color renk: c.carp(Qt.rgba(0.30, 0.22, 0.16, 1), c.kararma * 1.1)
        readonly property color koyu: c.carp(Qt.rgba(0.18, 0.13, 0.10, 1), c.kararma * 1.1)
        readonly property color bacak: c.carp(Qt.rgba(0.52, 0.47, 0.42, 1), c.kararma)
        readonly property color boynuz: c.carp(Qt.rgba(0.72, 0.64, 0.52, 1), c.kararma * 1.1)
        readonly property color yosun: c.carp(Qt.rgba(0.36, 0.48, 0.26, 1), c.kararma * 1.2)
        visible: c.olay === "mus"
        opacity: yansima ? 0.33 : 1
        x: c.musX * c.ww
        y: yansima ? c.yansiY(c.yM * c.hh - c.hh * 0.0004) : c.yM * c.hh - c.hh * 0.0004
        transform: [Scale { xScale: c.musYon; yScale: mu.yansima ? -0.8 : 1 }]
        Repeater {   // uzun bacaklar
            model: 4
            Rectangle {
                required property int index
                x: mu.u * (-6 + (index % 2) * 1.4 + Math.floor(index / 2) * 9.5); y: -mu.u * 10
                width: mu.u * 1.2; height: mu.u * 10.2; color: index % 2 ? mu.bacak : Qt.darker(mu.bacak, 1.2)
                transformOrigin: Item.Top
                rotation: mu.yuruyor ? 14 * mu.adim * (index % 2 === 0 ? 1 : -1) : 0
            }
        }
        Rectangle { x: -mu.u * 7.8; y: -mu.u * 15.2; width: mu.u * 16; height: mu.u * 6.2; radius: height / 2; color: mu.renk }   // gövde
        Rectangle { x: mu.u * 1.6; y: -mu.u * 17.0; width: mu.u * 7.0; height: mu.u * 6.0; radius: mu.u * 3; color: mu.koyu }     // kambur omuz
        // boyun ve baş: su içerken suya eğilir
        Item {
            x: mu.u * 7.5; y: -mu.u * 14.5
            rotation: c.musHal === "ic" ? 88 + 3 * Math.sin(c.zaman * 1.1) : (c.musHal === "bak" ? -6 + 4 * Math.sin(c.zaman * 0.6) : 4)
            Behavior on rotation { NumberAnimation { duration: 1800; easing.type: Easing.InOutQuad } }
            Rectangle { x: -mu.u * 1.4; y: -mu.u * 4.0; width: mu.u * 3.8; height: mu.u * 5.5; radius: mu.u * 1.6; color: mu.koyu; rotation: 25; transformOrigin: Item.Bottom }
            Item {
                x: mu.u * 2.2; y: -mu.u * 4.8
                Rectangle { x: -mu.u * 1.0; y: -mu.u * 1.8; width: mu.u * 6.2; height: mu.u * 3.0; radius: mu.u * 1.3; color: mu.renk }   // uzun yüz
                Rectangle { x: mu.u * 3.8; y: -mu.u * 0.6; width: mu.u * 2.0; height: mu.u * 2.0; radius: mu.u * 1.0; color: mu.renk }    // sarkık burun
                Rectangle { x: mu.u * 0.8; y: mu.u * 0.9; width: mu.u * 1.0; height: mu.u * 2.4; radius: width / 2; color: mu.koyu }      // sakal
                // kürek boynuzlar ve sarkan yosun
                Item {
                    x: -mu.u * 0.2; y: -mu.u * 1.6
                    Repeater {
                        model: 2
                        Item {
                            required property int index
                            rotation: index === 0 ? -18 : 16
                            transformOrigin: Item.Bottom
                            Rectangle { x: -mu.u * 3.5; y: -mu.u * 2.6; width: mu.u * 5.4; height: mu.u * 2.4; radius: mu.u * 0.9; color: mu.boynuz }
                            Repeater {
                                model: 4
                                Rectangle { required property int index; x: -mu.u * 3.4 + index * mu.u * 1.4; y: -mu.u * 3.6; width: mu.u * 0.6; height: mu.u * 1.4; radius: width / 2; color: mu.boynuz }
                            }
                            Repeater {   // yosun
                                model: 3
                                Rectangle {
                                    required property int index
                                    x: -mu.u * 3.0 + index * mu.u * 1.8; y: -mu.u * 0.4
                                    width: Math.max(1, mu.u * 0.4); height: mu.u * (1.6 + index * 0.6)
                                    transformOrigin: Item.Top; rotation: 8 * Math.sin(c.zaman * 1.7 + index * 1.3)
                                    color: mu.yosun
                                }
                            }
                        }
                    }
                }
            }
        }
        Rectangle { x: -mu.u * 8.4; y: -mu.u * 14.6; width: mu.u * 1.8; height: mu.u * 1.6; radius: width / 2; color: mu.koyu }   // küçük kuyruk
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
        // suda sırtı ve başı, arkasında V iz
        Rectangle { x: -kd.u * 5; y: -kd.u * 1.4; width: kd.u * 7.5; height: kd.u * 2.2; radius: height / 2; color: kd.renk }
        Rectangle { x: kd.u * 1.8; y: -kd.u * 2.6; width: kd.u * 3.2; height: kd.u * 2.6; radius: kd.u * 1.2; color: kd.renk }
        Rectangle { x: kd.u * 2.2; y: -kd.u * 3.1; width: kd.u * 0.9; height: kd.u * 0.9; radius: width / 2; color: kd.kuyruk }   // kulak
        Rectangle {   // yassı kuyruk: şaplatırken havaya kalkar
            x: -kd.u * 8.5; y: -kd.u * 0.8
            width: kd.u * 4.2; height: kd.u * 1.3; radius: height / 2; color: kd.kuyruk
            transformOrigin: Item.Right
            rotation: c.kunduzHal === "sapla" ? -60 * Math.sin(Math.PI * Math.min(1, c.kunduzT / 0.6)) : 0
        }
        Item {   // ağzındaki dal
            visible: c.kunduzDal
            x: kd.u * 4.6; y: -kd.u * 1.6
            Rectangle { x: -kd.u * 6; width: kd.u * 12; height: Math.max(1, kd.u * 0.7); radius: height / 2; rotation: -8; color: c.carp(Qt.rgba(0.48, 0.38, 0.28, 1), c.kararma * 1.1) }
            Repeater { model: 3; Rectangle { required property int index; x: -kd.u * 5 + index * kd.u * 3.5; y: -kd.u * 1.6; width: kd.u * 1.8; height: kd.u * 1.2; radius: height / 2
                                             color: c.carp(Qt.rgba(0.36, 0.50, 0.28, 1), c.kararma * 1.2) } }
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
        Rectangle { x: -dalgic.u * 5; y: -dalgic.u * 1.6; width: dalgic.u * 9; height: dalgic.u * 2.2; radius: height / 2; color: dalgic.siyah }
        Repeater {   // sırtındaki beyaz benekler
            model: 5
            Rectangle { required property int index; x: -dalgic.u * 3.6 + index * dalgic.u * 1.4; y: -dalgic.u * 1.2; width: Math.max(1, dalgic.u * 0.5); height: width; radius: width / 2; color: dalgic.ak }
        }
        Item {
            x: dalgic.u * 3.2; y: -dalgic.u * 1.4
            rotation: c.dalgicHal === "ot" ? -40 : 0
            Behavior on rotation { NumberAnimation { duration: 500 } }
            Rectangle { x: -dalgic.u * 0.6; y: -dalgic.u * 3.2; width: dalgic.u * 1.4; height: dalgic.u * 3.4; radius: width / 2; color: dalgic.siyah }   // boyun
            Rectangle { x: -dalgic.u * 0.8; y: -dalgic.u * 4.4; width: dalgic.u * 2.4; height: dalgic.u * 1.8; radius: height / 2; color: dalgic.siyah }  // baş
            Rectangle { x: dalgic.u * 1.4; y: -dalgic.u * 3.8; width: dalgic.u * 1.6; height: Math.max(1, dalgic.u * 0.45); color: dalgic.siyah }       // gaga
            Rectangle { x: -dalgic.u * 0.55; y: -dalgic.u * 2.4; width: dalgic.u * 1.3; height: Math.max(1, dalgic.u * 0.4); color: dalgic.ak }        // boyun halkası
            Rectangle { x: dalgic.u * 0.5; y: -dalgic.u * 3.9; width: Math.max(1, dalgic.u * 0.45); height: width; radius: width / 2; color: "#a8343c" }   // kızıl göz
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
        y: yansima ? c.yansiY((c.yM + c.kazD) * c.hh) : (c.yM + c.kazD) * c.hh + Math.sin(c.zaman * 1.4 + index) * u * 0.2
        transform: Scale { xScale: c.kazYon; yScale: yk.yansima ? -0.8 : 1 }
        readonly property color govde: yavru ? c.carp(Qt.rgba(0.80, 0.72, 0.40, 1), c.kararma * 1.1) : c.carp(Qt.rgba(0.48, 0.44, 0.38, 1), c.kararma * 1.1)
        readonly property color siyah: c.carp(Qt.rgba(0.10, 0.10, 0.11, 1), c.parlak)
        Rectangle { x: -yk.u * 4; y: -yk.u * 2.2; width: yk.u * 7.5; height: yk.u * 2.6; radius: height / 2; color: yk.govde }
        Rectangle { x: yk.u * 2.4; y: -yk.u * (yk.yavru ? 3.6 : 6.4); width: yk.u * 1.3; height: yk.u * (yk.yavru ? 2.2 : 4.6); radius: width / 2; color: yk.yavru ? yk.govde : yk.siyah }
        Rectangle { x: yk.u * 2.2; y: -yk.u * (yk.yavru ? 4.6 : 7.4); width: yk.u * 2.4; height: yk.u * 1.6; radius: height / 2; color: yk.yavru ? yk.govde : yk.siyah }
        Rectangle { visible: !yk.yavru; x: yk.u * 2.6; y: -yk.u * 6.9; width: yk.u * 1.2; height: yk.u * 0.7; radius: height / 2; color: c.carp(Qt.rgba(0.88, 0.88, 0.86, 1), c.kararma) }   // beyaz yanak
        Rectangle { x: yk.u * 4.4; y: -yk.u * (yk.yavru ? 4.1 : 6.9); width: yk.u * 1.1; height: Math.max(1, yk.u * 0.5); color: yk.siyah }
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
