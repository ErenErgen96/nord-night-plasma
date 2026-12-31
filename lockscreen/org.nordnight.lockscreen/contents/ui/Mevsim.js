.pragma library
// Nord Gece v8: mevsimler. Tarihe göre (kuzey iklimi, İskandinavya gibi: kış aralıktan marta, yaz
// hazirandan ağustosa) ya da ayarlarda seçilen mevsime göre sahnenin durumunu verir. Geçişler bir
// günde olmaz: mart boyunca kar yamalar hâlinde erir, nisanda göldeki buz parçalanır, ağaçlar
// tomurcuklanır; eylülden itibaren yapraklar yavaş yavaş sararır, ekimde dökülür, kasımda ilk kar
// yamaları düşer, aralığın başında her yer yeniden beyazdır.
//
// Değerler (hepsi 0..1):
//   kar     yerdeki karın örtüsü (1 her yer kar, 0,4 yamalar, 0 hiç)
//   agacKar ağaçların, çatının ve tabelanın üstündeki kar
//   yesil   çimenin canlılığı (0 kuru, sararmış; 1 gür yeşil)
//   yaprak  yaprak döken ağaçların (huş) yaprak yoğunluğu
//   sari    yaprakların sonbahar rengi (0 yeşil, 1 turuncu-kızıl)
//   camur   çamurlu yollar (karın erimesi, sonbahar yağmurları)
//   parca   gölde yüzen buz parçaları (bahar çözülmesi)
//   buz     kıyıdaki buz (buzda balık deliği); 0,5'in altında iskele ve kayık görünür
//   aurora  kuzey ışığının mevsimlik çarpanı (yazın kısa ve aydınlık gecelerde nadir)
// ad: baskın mevsim ("kis", "ilk", "yaz", "son"); hayvanların ve adamın davranışı buna göre seçilir.

// [yılın günü, kar, agacKar, yesil, yaprak, sari, camur, parca, buz]
var DUGUM = [
    [1,   1.00, 1.00, 0.00, 0.00, 0.00, 0.00, 0.00, 1.00],
    [59,  1.00, 1.00, 0.00, 0.00, 0.00, 0.00, 0.00, 1.00],
    [69,  0.85, 0.55, 0.00, 0.00, 0.00, 0.15, 0.00, 0.95],
    [90,  0.38, 0.12, 0.12, 0.00, 0.00, 0.60, 0.55, 0.55],
    [105, 0.06, 0.00, 0.32, 0.10, 0.00, 0.70, 0.45, 0.15],
    [121, 0.00, 0.00, 0.62, 0.35, 0.00, 0.40, 0.08, 0.00],
    [140, 0.00, 0.00, 0.88, 0.80, 0.00, 0.12, 0.00, 0.00],
    [156, 0.00, 0.00, 1.00, 1.00, 0.00, 0.00, 0.00, 0.00],
    [232, 0.00, 0.00, 0.92, 1.00, 0.04, 0.00, 0.00, 0.00],
    [253, 0.00, 0.00, 0.72, 1.00, 0.35, 0.05, 0.00, 0.00],
    [274, 0.00, 0.00, 0.50, 0.90, 0.80, 0.15, 0.00, 0.00],
    [293, 0.00, 0.00, 0.36, 0.50, 1.00, 0.25, 0.00, 0.00],
    [309, 0.15, 0.10, 0.22, 0.10, 1.00, 0.25, 0.00, 0.10],
    [324, 0.55, 0.50, 0.10, 0.00, 1.00, 0.12, 0.00, 0.45],
    [339, 1.00, 1.00, 0.00, 0.00, 1.00, 0.00, 0.00, 0.90],
    [366, 1.00, 1.00, 0.00, 0.00, 1.00, 0.00, 0.00, 1.00]
];
// elle seçilen mevsimlerin günü (mevsimin tam ortası, en belirgin hâli)
var ELLE = { kis: 20, ilk: 116, yaz: 196, son: 283 };

function yilinGunu(t) {
    var d = new Date(t);
    var bas = new Date(d.getFullYear(), 0, 1);
    return Math.floor((d - bas) / 86400000) + 1 + (d.getHours() + d.getMinutes() / 60) / 24;
}
function yumusak(k) { k = Math.max(0, Math.min(1, k)); return k * k * (3 - 2 * k); }

function gundenHesapla(g) {
    var a = DUGUM[0], b = DUGUM[DUGUM.length - 1];
    for (var i = 0; i < DUGUM.length - 1; i++) {
        if (g >= DUGUM[i][0] && g <= DUGUM[i + 1][0]) { a = DUGUM[i]; b = DUGUM[i + 1]; break; }
    }
    var k = yumusak((g - a[0]) / Math.max(1, b[0] - a[0]));
    function L(j) { return a[j] + (b[j] - a[j]) * k; }
    var s = { gun: g, kar: L(1), agacKar: L(2), yesil: L(3), yaprak: L(4), sari: L(5), camur: L(6), parca: L(7), buz: L(8) };
    // aralıktaki dökülmüş yapraklar kışın görünmez; sarı yalnızca yaprak varken anlam taşır
    if (s.yaprak < 0.02 && s.kar > 0.9) s.sari = 0;
    var ay = new Date(2026, 0, Math.floor(g)).getMonth();   // 0 ocak
    s.ad = s.kar >= 0.5 ? "kis" : (ay >= 2 && ay <= 4 ? "ilk" : (ay >= 5 && ay <= 7 ? "yaz" : (ay >= 8 && ay <= 10 ? "son" : "kis")));
    // sonbaharın sonunda (ekimin son haftasından) geceleri ilk kar taneleri düşebilir
    s.ilkKar = g >= 298 && g < 339;
    s.yazK = yumusak((s.yesil - 0.70) / 0.30) * (1 - s.sari);        // yazın tam ortası 1
    s.aurora = 1.0 - 0.95 * s.yazK;
    return s;
}
// secim: 0 Otomatik (tarihe göre), 1 Kış, 2 İlkbahar, 3 Yaz, 4 Sonbahar
function hesapla(simdi, secim) {
    var g;
    if (secim === 1) g = ELLE.kis;
    else if (secim === 2) g = ELLE.ilk;
    else if (secim === 3) g = ELLE.yaz;
    else if (secim === 4) g = ELLE.son;
    else g = yilinGunu(simdi);
    var s = gundenHesapla(g);
    if (secim === 4) s.ilkKar = true;      // elle sonbahar: arada bir gece ilk kar taneleri
    if (secim >= 1) {                      // elle seçilince adı kesin olsun
        s.ad = ["", "kis", "ilk", "yaz", "son"][secim];
    }
    s.elle = secim >= 1;
    return s;
}
// yaz gecelerinde kuzey ışığı ara sıra (altı geceden birinde) görünür; tarihten tohumlu
function auroraGecesi(simdi) {
    var d = new Date(simdi);
    if (d.getHours() < 12) d = new Date(d.getTime() - 86400000);   // gece yarısından sonra hâlâ dünkü gece
    var n = d.getFullYear() * 400 + d.getMonth() * 32 + d.getDate();
    var x = Math.sin(n * 12.9898) * 43758.5453;
    return (x - Math.floor(x)) < 0.18;
}
