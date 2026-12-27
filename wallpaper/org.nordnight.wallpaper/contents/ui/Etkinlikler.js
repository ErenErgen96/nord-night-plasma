.pragma library
// Kulübedeki adamın dışarıda yaptığı işler. Birkaç dakikada bir kapı açılır, adam çıkar ve bu
// listeden ağırlığına göre rastgele bir iş seçer. Yeni bir iş eklemek için listeye bir öğe ekle.
//
// Konumlar kulübenin ortasına göre, ekran yüksekliği biriminde (0,01 ≈ 4K ekranda 22 piksel).
var KAPI = 0.0169;      // kapının ortası
var KUTUK = -0.075;     // kesme kütüğü
var GOL = 0.090;        // göl kıyısında gökyüzüne baktığı yer
var SAG = 0.047;        // kulübenin sağ yanı, saçağın altı
// v4
var SANDALYE = 0.031;   // verandadaki sandalye (kapının sağı)
var ATES = 0.064;       // ateş çukuru
var ATES_KUTUK = 0.077; // ateşin başındaki oturma kütüğü
var BUZ = 0.094;        // buzda balık tutarken oturduğu kova
var BUZ_DELIK = 0.118;  // buzdaki delik
var KARDAN = -0.091;    // kardan adam
var TEPE = -0.150;      // kızak tepesinin doruğu
var KIZAK_SON = -0.108; // kızağın durduğu yer (tepenin eteği)
var AGAC = -0.168;      // baykuşun kuru ağacı
var MOTOR = 0.155;      // kar motosikletinin park yeri
var ATES_SOL = 0.051;   // v5: ateşin sol yanındaki ikinci kütük (ziyarette)
var PAKET = 0.0555;     // v7: güncelleme paketlerinin yığıldığı yer (kulübenin sağ duvarının dibi)
var YEM = 0.040;        // v7: kuşlara yem serptiği yer
var YIGIN = -0.0455;    // v7: odun yığını (sol duvarın dibi)
// v8
var ISKELE_BAS = 0.104; // iskelenin kıyıdaki ucu (kışın buzla kaplıyken görünmez)
var ISKELE_UC = 0.150;  // iskelenin göldeki ucu
var ISKELE_Y = 0.0050;  // iskelenin tahtası (tabana göre)
var KAYIK_X = 0.124;    // iskeleye bağlı kayık
var KAYIK_Y = 0.0105;
var KAYIK_UZAK_X = 0.176; // balık tutarken açıldığı yer
var KAYIK_UZAK_Y = 0.0150;
var CALI = -0.108;      // böğürtlen çalısı (yazın sonu, sonbahar; ayı yemeye gelir)
var YAPRAK = -0.004;    // sonbaharda tırmıkla toplanan yaprak yığını
// Adamın boyu yaklaşık 0,0235 birim.
//
// Adımlar:
//  {k:"cik"}                 kapıyı açar, dışarı çıkar (gece ise elinde fenerle)
//  {k:"gir"}                 kapıyı açar, içeri girer (önce kapıya yürümüş olmalı)
//  {k:"yuru", x:..}          x'e yürür (karda ayak izi bırakır)
//  {k:"poz", p:"..", n:3}    bir hareketi 3 kez yapar; ya da {k:"poz", p:"..", sure:10} 10 saniye
//        hareketler: dur, balta, egil, bak, gerin, kurek, supur, nefes (Adam.qml)
//        müzik çalarken balta, kürek ve süpürgenin darbeleri vuruşa denk gelir (n = darbe sayısı)
//        dx: (isteğe bağlı) hareket boyunca baktığı yöne bu kadar ilerler
//  {k:"don", yon:1}          yüzünü döner (1 sağ, -1 sol)
//  {k:"alet", a:"kurek"}     eline alet alır: "balta", "kurek", "supurge"; "" bırakır
//  {k:"tasi", v:true}        kucağında odun var / yok
//  {k:"fener", yer:"yer"}    feneri olduğu yere bırakır; "el": geri alır (gündüz bir şey yapmaz)
//  {k:"olay", ad:".."}       kutukKoy, kutukYar, kutukAl, baltaAl, baltaBirak,
//                            atesYak, teleskopKur, teleskopTopla, kardanAdam, balik
//  {k:"poz", p:"cay", oturma:0.23, sure:40}  oturarak yapılanlar: otur, olta, cay, gitar, isin, surus
//        (oturma: oturağın yüksekliği, adamın boyu biriminde)
//  {k:"tasi", v:true, tur:"kutu"}   kucağında kutu
//  {k:"kedi", v:".."}        takip (peşinden gelir), oyna, karsila (kapıda bekler), gir
//  {k:"motor", v:".."}       bin, in, donus (yükle geri gelir), bosalt, kizakCoz
//  {k:"sur", x:.., hiz:..}   kar motosikletiyle x'e gider (0,2'yi geçince ormanda kaybolur)
//  {k:"uzak", sure:..}       uzakta (görünmez) bekler;  {k:"bekle", sure:..} içeride bekler
//  {k:"kiz", v:".."}         misafir arkadaş: gel (x), git (x), otur (x, oturma, yon), ye, kalk, saril (yon), dur, salla
//  {k:"kizBekle"}            misafir arkadaş gideceği yere varana kadar bekler
//  {k:"kizak", v:".."}       bin, in, cek (arkasından çeker), birak;  {k:"kay", x:.., sure:..} kızakla kayar
//  v7: {k:"olay", ad:"yemSerp" | "kuslarGelsin" | "kuslarGitsin" | "paketAl" | "yiginTopla"}
//  v8: {k:"kayik", v:"bin" | "in"}  iskeleden kayığa iner, kayıktan iskeleye çıkar
//      {k:"kur", x:.., y:.., sure:..}  kayığı küreklerle oraya götürür
//      {k:"olay", ad:"yaprakTopla" | "halka" | "balikKayik"}
//      hareketler: sark (iskelenin ucunda oturup ayaklarını suya sallar), tirmikla, kurekCek
//      aletler: tirmik
// v8 mevsim: d.mev ("kis", "ilk", "yaz", "son"), d.kar (yerdeki kar 0..1), d.buz (göl kıyısının buzu 0..1)
//      {k:"ninniCal"}        ninni modu sürdükçe ateşin başında yavaşça gitar çalar
//      hareketler: at (bir şey atar), serp (yem serper), don (donup kalır)
//
// Durum (d): d.gece 0..1, d.kar (kar yağıyor mu), d.saat 0..24, d.r() 0..1 rastgele sayı.

var liste = [
    {
        ad: "odun",       // kütükte odun yarar, kucağına alıp içeri taşır
        agirlik: function (d) { return 3; },
        adimlar: function (d) {
            var a = [{ k: "cik" }, { k: "yuru", x: KUTUK + 0.013 }, { k: "don", yon: -1 },
                     { k: "fener", yer: "yer" }, { k: "olay", ad: "baltaAl" }];
            var kac = 1 + Math.floor(d.r() * 2);
            for (var i = 0; i < kac; i++) {
                a.push({ k: "olay", ad: "kutukKoy" });
                a.push({ k: "poz", p: "balta", n: 2 + Math.floor(d.r() * 3) });
                a.push({ k: "olay", ad: "kutukYar" });
                a.push({ k: "poz", p: "dur", sure: 0.8 });
            }
            a.push({ k: "olay", ad: "baltaBirak" }, { k: "poz", p: "egil", n: 1 }, { k: "olay", ad: "kutukAl" },
                   { k: "tasi", v: true }, { k: "poz", p: "dur", sure: 0.5 }, { k: "fener", yer: "el" },
                   { k: "yuru", x: KAPI }, { k: "gir" }, { k: "tasi", v: false });
            return a;
        }
    },
    {
        ad: "gol",        // göl kıyısına yürür, bir süre gökyüzüne bakar, gerinir
        agirlik: function (d) { return d.gece > 0.5 ? 3 : 1.5; },
        adimlar: function (d) {
            return [{ k: "cik" }, { k: "yuru", x: GOL }, { k: "don", yon: d.r() < 0.5 ? 1 : -1 },
                    { k: "poz", p: "bak", sure: 12 + d.r() * 12 }, { k: "poz", p: "gerin", n: 1 },
                    { k: "poz", p: "bak", sure: 5 + d.r() * 6 }, { k: "yuru", x: KAPI }, { k: "gir" }];
        }
    },
    {
        ad: "kurek",      // kapının önündeki patikanın karını kürekler
        agirlik: function (d) { return d.karK < 0.4 ? 0 : (d.kar ? 3 : 1.5); },
        adimlar: function (d) {
            return [{ k: "alet", a: "kurek" }, { k: "cik" }, { k: "yuru", x: 0.032 }, { k: "don", yon: 1 },
                    { k: "fener", yer: "yer" },
                    { k: "poz", p: "kurek", n: 5 + Math.floor(d.r() * 3), dx: 0.007 },
                    { k: "poz", p: "nefes", n: 1 }, { k: "yuru", x: 0.034 }, { k: "fener", yer: "el" },
                    { k: "yuru", x: KAPI }, { k: "gir" }, { k: "alet", a: "" }];
        }
    },
    {
        ad: "cati",       // çatının saçağındaki karı süpürgeyle silkeler (kar yağarken sık)
        agirlik: function (d) { return d.agacKar < 0.5 ? 0 : (d.kar ? 4 : 0.6); },
        adimlar: function (d) {
            return [{ k: "alet", a: "supurge" }, { k: "cik" }, { k: "yuru", x: SAG }, { k: "don", yon: -1 },
                    { k: "fener", yer: "yer" }, { k: "poz", p: "supur", n: 4 + Math.floor(d.r() * 3) },
                    { k: "poz", p: "dur", sure: 1.2 }, { k: "fener", yer: "el" },
                    { k: "yuru", x: KAPI }, { k: "gir" }, { k: "alet", a: "" }];
        }
    }
    ,
    {
        ad: "devriye",    // gece bekçisi: fenerle kıyıyı dolaşır, iki yana bakar, içeri döner
        agirlik: function (d) { return d.gece > 0.5 ? 2 : 0.3; },
        adimlar: function (d) {
            return [{ k: "cik" }, { k: "yuru", x: GOL + 0.022 }, { k: "don", yon: 1 },
                    { k: "poz", p: "bak", sure: 5 + d.r() * 5 }, { k: "don", yon: -1 },
                    { k: "yuru", x: KUTUK - 0.012 }, { k: "don", yon: -1 },
                    { k: "poz", p: "bak", sure: 4 + d.r() * 4 }, { k: "don", yon: 1 },
                    { k: "yuru", x: KAPI }, { k: "gir" }];
        }
    }
    ,
    {
        ad: "olta",       // buzdaki delikte balık tutar; bazen tutar, bazen tutamaz
        agirlik: function (d) { return d.buz >= 0.5 ? 2 : 0; },
        adimlar: function (d) {
            var a = [{ k: "alet", a: "olta" }, { k: "cik" }, { k: "yuru", x: BUZ }, { k: "don", yon: 1 },
                     { k: "fener", yer: "yer" }, { k: "poz", p: "olta", oturma: 0.17, sure: 25 + d.r() * 30 }];
            if (d.r() < 0.5) a.push({ k: "olay", ad: "balik" }, { k: "poz", p: "otur", oturma: 0.17, sure: 2.5 });
            a.push({ k: "fener", yer: "el" }, { k: "yuru", x: KAPI }, { k: "gir" }, { k: "alet", a: "" });
            return a;
        }
    },
    {
        ad: "kardanadam", // her gece biraz daha yapar, birkaç gecede tamamlanır
        agirlik: function (d) { return d.karK < 0.6 ? 0 : (d.kardan < 4 ? (d.gece > 0.5 ? 2.5 : 1) : 0); },
        adimlar: function (d) {
            var a = [{ k: "cik" }, { k: "yuru", x: KARDAN + 0.012 }, { k: "don", yon: -1 }, { k: "fener", yer: "yer" },
                     { k: "poz", p: "egil", n: 2 }, { k: "olay", ad: "kardanAdam" }, { k: "poz", p: "egil", n: 1 },
                     { k: "poz", p: "dur", sure: 2 }];
            if (d.kardan >= 3) a.push({ k: "poz", p: "gerin", n: 1 });
            a.push({ k: "fener", yer: "el" }, { k: "yuru", x: KAPI }, { k: "gir" });
            return a;
        }
    },
    {
        ad: "ates",       // ateş çukurunu yakar, başında oturup ısınır
        agirlik: function (d) { return d.gece > 0.5 ? 2 : 0.6; },
        adimlar: function (d) {
            return [{ k: "tasi", v: true, tur: "odun" }, { k: "cik" }, { k: "yuru", x: ATES - 0.008 }, { k: "don", yon: 1 },
                    { k: "poz", p: "egil", n: 1 }, { k: "tasi", v: false }, { k: "olay", ad: "atesYak" },
                    { k: "poz", p: "egil", n: 1 }, { k: "yuru", x: ATES_KUTUK }, { k: "don", yon: -1 },
                    { k: "poz", p: "isin", oturma: 0.15, sure: 40 + d.r() * 40 },
                    { k: "yuru", x: KAPI }, { k: "gir" }];
        }
    },
    {
        ad: "cay",        // verandadaki sandalyede çay içer
        agirlik: function (d) { return 1.8; },
        adimlar: function (d) {
            return [{ k: "alet", a: "fincan" }, { k: "cik" }, { k: "yuru", x: SANDALYE }, { k: "don", yon: 1 },
                    { k: "poz", p: "cay", oturma: 0.24, sure: 35 + d.r() * 35 },
                    { k: "yuru", x: KAPI }, { k: "gir" }, { k: "alet", a: "" }];
        }
    },
    {
        ad: "teleskop",   // göl kıyısına teleskop kurup gökyüzüne bakar
        agirlik: function (d) { return d.gece > 0.6 ? 1.6 : 0; },
        adimlar: function (d) {
            return [{ k: "cik" }, { k: "yuru", x: GOL }, { k: "don", yon: 1 }, { k: "fener", yer: "yer" },
                    { k: "olay", ad: "teleskopKur" }, { k: "poz", p: "teleskop", sure: 18 + d.r() * 18 },
                    { k: "poz", p: "bak", sure: 5 }, { k: "poz", p: "teleskop", sure: 8 + d.r() * 8 },
                    { k: "olay", ad: "teleskopTopla" }, { k: "fener", yer: "el" }, { k: "yuru", x: KAPI }, { k: "gir" }];
        }
    },
    {
        ad: "gitar",      // sandalyede gitar çalar (müzik çalıyorsa tellere vuruşla vurur)
        agirlik: function (d) { return d.muzik ? 2.5 : 1; },
        adimlar: function (d) {
            return [{ k: "alet", a: "gitar" }, { k: "cik" }, { k: "yuru", x: SANDALYE }, { k: "don", yon: 1 },
                    { k: "poz", p: "gitar", oturma: 0.24, sure: 30 + d.r() * 30 },
                    { k: "yuru", x: KAPI }, { k: "gir" }, { k: "alet", a: "" }];
        }
    },
    {
        ad: "kizak",      // soldaki küçük tepeden kızakla kayar, iki kez
        agirlik: function (d) { return d.karK < 0.6 ? 0 : 1.4; },
        adimlar: function (d) {
            var a = [{ k: "cik" }, { k: "fener", yer: "yer" }];
            for (var i = 0; i < 2; i++) {
                a.push({ k: "yuru", x: KIZAK_SON + 0.008 }, { k: "don", yon: -1 }, { k: "poz", p: "egil", n: 1 },
                       { k: "kizak", v: "cek" }, { k: "yuru", x: TEPE }, { k: "kizak", v: "birak" }, { k: "don", yon: 1 },
                       { k: "kizak", v: "bin" }, { k: "poz", p: "otur", oturma: 0.09, sure: 1.2 },
                       { k: "kay", x: KIZAK_SON, sure: 2.4 }, { k: "poz", p: "otur", oturma: 0.09, sure: 1.0 },
                       { k: "kizak", v: "in" });
            }
            a.push({ k: "fener", yer: "el" }, { k: "yuru", x: KAPI }, { k: "gir" });
            return a;
        }
    },
    {
        ad: "kedi",       // kediyle dışarı çıkar, çömelip onunla oynar
        agirlik: function (d) { return 1.6; },
        adimlar: function (d) {
            return [{ k: "kedi", v: "takip" }, { k: "cik" }, { k: "yuru", x: 0.052 }, { k: "don", yon: 1 },
                    { k: "kedi", v: "oyna" }, { k: "poz", p: "comel", sure: 9 + d.r() * 8 }, { k: "kedi", v: "takip" },
                    { k: "poz", p: "dur", sure: 1.5 }, { k: "yuru", x: KAPI }, { k: "kedi", v: "gir" }, { k: "gir" }];
        }
    },
    {
        ad: "motor",      // kar motosikletine binip ekranın sağından çıkar, 3-5 dakika sonra arkasında yükle oradan döner, içeri taşır
        agirlik: function (d) { return d.karK < 0.6 ? 0 : 1.2; },
        adimlar: function (d) {
            var a = [{ k: "cik" }, { k: "yuru", x: MOTOR - 0.010 }, { k: "don", yon: 1 }, { k: "motor", v: "bin" },
                     { k: "poz", p: "surus", oturma: 0.25, sure: 2.0 }, { k: "sur", x: d.sag || 0.235, hiz: 0.085 },
                     { k: "uzak", sure: d.deneme ? 15 : 180 + d.r() * 120 }, { k: "motor", v: "donus" },
                     { k: "sur", x: MOTOR, hiz: 0.075 }, { k: "kedi", v: "karsila" },
                     { k: "poz", p: "surus", oturma: 0.25, sure: 1.2 }, { k: "motor", v: "in" }];
            for (var i = 0; i < 2; i++) {
                a.push({ k: "yuru", x: MOTOR + 0.026 }, { k: "don", yon: -1 }, { k: "poz", p: "egil", n: 1 });
                if (i === 1) a.push({ k: "motor", v: "bosalt" });
                a.push({ k: "tasi", v: true, tur: "kutu" }, { k: "yuru", x: KAPI }, { k: "gir" },
                       { k: "tasi", v: false }, { k: "bekle", sure: 2.5 });
                if (i === 0) a.push({ k: "cik" });
            }
            a.push({ k: "motor", v: "kizakCoz" }, { k: "kedi", v: "gir" });
            return a;
        }
    }
    ,
    {
        ad: "ziyaret",    // misafir arkadaş gelir; dışarıda mangal yapıp birlikte yerler, sonra o gider
        agirlik: function (d) { return d.deneme ? 1 : 0.6; },
        adimlar: function (d) {
            return [{ k: "kiz", v: "gel", x: 0.062 }, { k: "kizBekle" },
                    { k: "cik" }, { k: "yuru", x: 0.046 }, { k: "don", yon: 1 },
                    { k: "kiz", v: "saril", yon: -1 }, { k: "poz", p: "saril", sure: 3 }, { k: "kiz", v: "dur" },
                    { k: "poz", p: "dur", sure: 1 },
                    // odun al, ateşi yak, ızgarayı kur
                    { k: "yuru", x: -0.040 }, { k: "don", yon: -1 }, { k: "poz", p: "egil", n: 1 }, { k: "tasi", v: true, tur: "odun" },
                    { k: "kiz", v: "otur", x: ATES_KUTUK, oturma: 0.15, yon: -1 },
                    { k: "yuru", x: ATES - 0.009 }, { k: "don", yon: 1 }, { k: "poz", p: "egil", n: 1 }, { k: "tasi", v: false },
                    { k: "olay", ad: "atesYak" }, { k: "olay", ad: "mangalKur" }, { k: "alet", a: "masa" },
                    { k: "poz", p: "cevir", sure: 22 + d.r() * 10 },
                    // birlikte yerler
                    { k: "alet", a: "tabak" }, { k: "yuru", x: ATES_SOL }, { k: "don", yon: 1 }, { k: "kiz", v: "ye" },
                    { k: "poz", p: "ye", oturma: 0.15, sure: 40 + d.r() * 25 },
                    { k: "alet", a: "" }, { k: "kiz", v: "kalk" }, { k: "poz", p: "dur", sure: 1.5 },
                    // vedalaşma
                    { k: "kiz", v: "git", x: ATES_KUTUK + 0.004 }, { k: "yuru", x: ATES_KUTUK - 0.010 }, { k: "don", yon: 1 },
                    { k: "kiz", v: "saril", yon: -1 }, { k: "poz", p: "saril", sure: 3 }, { k: "kiz", v: "git", x: 0.24 },
                    { k: "poz", p: "salla", sure: 4 }, { k: "poz", p: "dur", sure: 4 },
                    { k: "olay", ad: "mangalTopla" }, { k: "yuru", x: KAPI }, { k: "gir" }];
        }
    }
    ,
    // ---------------- v7 ----------------
    {
        ad: "yem",        // kapının önüne kuşlara yem serper; birkaç serçe gelip gagalar, hep birlikte uçup gider
        agirlik: function (d) { return d.ninni ? 0 : (d.gun ? 1.6 : 0.5); },
        adimlar: function (d) {
            return [{ k: "cik" }, { k: "yuru", x: YEM - 0.014 }, { k: "don", yon: 1 }, { k: "fener", yer: "yer" },
                    { k: "poz", p: "serp", n: 3 }, { k: "olay", ad: "yemSerp" }, { k: "poz", p: "serp", n: 2 },
                    { k: "olay", ad: "kuslarGelsin" }, { k: "yuru", x: SANDALYE - 0.006 }, { k: "don", yon: 1 },
                    { k: "poz", p: "bak", sure: 3.5 }, { k: "poz", p: "dur", sure: 16 + d.r() * 14 },
                    { k: "olay", ad: "kuslarGitsin" }, { k: "poz", p: "dur", sure: 2.5 }, { k: "fener", yer: "el" },
                    { k: "yuru", x: KAPI }, { k: "gir" }];
        }
    },
    {
        ad: "paket",      // güncelledin: trenin bıraktığı paketleri birer birer içeri taşır
        agirlik: function (d) { return d.paketFazla > 0 && !d.ninni ? 40 : 0; },
        adimlar: function (d) {
            var a = [];
            var n = Math.max(1, Math.min(8, d.paketFazla || 1));
            for (var i = 0; i < n; i++) {
                a.push({ k: "cik" }, { k: "yuru", x: PAKET - 0.009 }, { k: "don", yon: 1 }, { k: "poz", p: "egil", n: 1 },
                       { k: "olay", ad: "paketAl" }, { k: "tasi", v: true, tur: "kutu" }, { k: "yuru", x: KAPI }, { k: "gir" },
                       { k: "tasi", v: false }, { k: "bekle", sure: 1.5 + d.r() * 1.5 });
            }
            return a;
        }
    },
    {
        ad: "yigin",      // ayının devirdiği odunları yeniden yığar
        agirlik: function (d) { return d.yiginDagik && !d.ninni ? 30 : 0; },
        adimlar: function (d) {
            return [{ k: "cik" }, { k: "yuru", x: YIGIN + 0.016 }, { k: "don", yon: -1 }, { k: "fener", yer: "yer" },
                    { k: "poz", p: "bak", sure: 2.5 }, { k: "poz", p: "nefes", n: 1 },
                    { k: "poz", p: "egil", n: 2 }, { k: "yuru", x: YIGIN + 0.006 }, { k: "poz", p: "egil", n: 2 },
                    { k: "olay", ad: "yiginTopla" }, { k: "poz", p: "gerin", n: 1 }, { k: "fener", yer: "el" },
                    { k: "yuru", x: KAPI }, { k: "gir" }];
        }
    },
    {
        ad: "ninni",      // bir saattir kimse dokunmadı: ateşi yakar, başında yavaşça gitar çalar (hiç uyumaz)
        agirlik: function (d) { return d.ninni ? 1000 : 0; },
        adimlar: function (d) {
            return [{ k: "alet", a: "gitar" }, { k: "tasi", v: true, tur: "odun" }, { k: "cik" }, { k: "yuru", x: ATES - 0.008 },
                    { k: "don", yon: 1 }, { k: "poz", p: "egil", n: 1 }, { k: "tasi", v: false }, { k: "olay", ad: "atesYak" },
                    { k: "yuru", x: ATES_KUTUK }, { k: "don", yon: -1 }, { k: "ninniCal" },
                    { k: "poz", p: "dur", sure: 1.5 }, { k: "yuru", x: KAPI }, { k: "gir" }, { k: "alet", a: "" }];
        }
    }
    ,
    // ---------------- v8: mevsimlik işler ----------------
    {
        ad: "kayik",      // buz yokken: iskeleden kayığa iner, küreklerle biraz açılır, balık tutar, döner
        agirlik: function (d) { return d.buz < 0.5 ? (d.mev === "yaz" ? 2.2 : 1.8) : 0; },
        adimlar: function (d) {
            var a = [{ k: "cik" }, { k: "yuru", x: KAYIK_X + 0.004 }, { k: "don", yon: 1 }, { k: "fener", yer: "yer" },
                     { k: "poz", p: "egil", n: 1 }, { k: "kayik", v: "bin" }, { k: "poz", p: "otur", oturma: 0.09, sure: 1.2 },
                     { k: "kur", x: KAYIK_UZAK_X, y: KAYIK_UZAK_Y, sure: 9 + d.r() * 3 }, { k: "don", yon: 1 },
                     { k: "alet", a: "olta" }, { k: "poz", p: "olta", oturma: 0.09, sure: 25 + d.r() * 30 }];
            if (d.r() < 0.55) a.push({ k: "olay", ad: "balikKayik" }, { k: "poz", p: "otur", oturma: 0.09, sure: 2.5 });
            a.push({ k: "alet", a: "" }, { k: "kur", x: KAYIK_X, y: KAYIK_Y, sure: 9 + d.r() * 3 }, { k: "don", yon: -1 },
                   { k: "kayik", v: "in" }, { k: "poz", p: "dur", sure: 0.6 }, { k: "fener", yer: "el" },
                   { k: "yuru", x: KAPI }, { k: "gir" });
            return a;
        }
    },
    {
        ad: "iskele",     // yazın: iskelenin ucuna oturur, ayaklarını suya sokup sallar
        agirlik: function (d) { return d.mev === "yaz" && d.buz < 0.5 ? (d.gece > 0.7 ? 1.2 : 2.4) : 0; },
        adimlar: function (d) {
            return [{ k: "cik" }, { k: "yuru", x: ISKELE_UC - 0.003 }, { k: "don", yon: 1 }, { k: "fener", yer: "yer" },
                    { k: "poz", p: "egil", n: 1 }, { k: "poz", p: "sark", sure: 35 + d.r() * 40 },
                    { k: "poz", p: "gerin", n: 1 }, { k: "fener", yer: "el" }, { k: "yuru", x: KAPI }, { k: "gir" }];
        }
    },
    {
        ad: "tirmik",     // sonbaharda: tırmıkla kulübenin önündeki yaprakları toplar, yığın büyür
        agirlik: function (d) { return d.mev === "son" && d.karK < 0.4 ? 2.4 : 0; },
        adimlar: function (d) {
            var a = [{ k: "alet", a: "tirmik" }, { k: "cik" }, { k: "fener", yer: "yer" }];
            var n = 1 + Math.floor(d.r() * 2);
            for (var i = 0; i < n; i++) {
                var x0 = YAPRAK + 0.030 + d.r() * 0.020;
                a.push({ k: "yuru", x: x0 }, { k: "don", yon: -1 },
                       { k: "poz", p: "tirmikla", sure: 6 + d.r() * 4, dx: 0.0012 }, { k: "olay", ad: "yaprakTopla" },
                       { k: "poz", p: "dur", sure: 0.8 });
            }
            a.push({ k: "poz", p: "nefes", n: 1 }, { k: "fener", yer: "el" }, { k: "yuru", x: KAPI }, { k: "gir" }, { k: "alet", a: "" });
            return a;
        }
    },
    {
        ad: "odunStok",   // sonbaharda kış için odun stoklar: kütüğün yanındakileri kucak kucak yığına taşır
        agirlik: function (d) { return d.mev === "son" ? 2.0 : 0; },
        adimlar: function (d) {
            var a = [{ k: "cik" }, { k: "fener", yer: "yer" }];
            for (var i = 0; i < 3; i++) {
                a.push({ k: "yuru", x: KUTUK + 0.013 }, { k: "don", yon: -1 }, { k: "poz", p: "egil", n: 1 },
                       { k: "tasi", v: true, tur: "odun" }, { k: "yuru", x: YIGIN - 0.012 }, { k: "don", yon: 1 },
                       { k: "poz", p: "egil", n: 1 }, { k: "tasi", v: false });
            }
            a.push({ k: "poz", p: "gerin", n: 1 }, { k: "fener", yer: "el" }, { k: "yuru", x: KAPI }, { k: "gir" });
            return a;
        }
    }

];

function sec(d) {
    var top = 0, i, w = [];
    for (i = 0; i < liste.length; i++) {
        var a = Math.max(0, liste[i].agirlik(d));
        if (d.ninni && liste[i].ad !== "ninni") a = 0;                         // v7: ninni modunda yalnızca gitar
        if (!d.kediEvde && liste[i].ad === "kedi") a = 0;                     // v7: kedi evde değilse onunla oynayamaz
        w.push(a); top += a;
    }
    var r = d.r() * top;
    for (i = 0; i < liste.length; i++) { r -= w[i]; if (r <= 0) return liste[i]; }
    return liste[0];
}
function bul(ad) {
    for (var i = 0; i < liste.length; i++) if (liste[i].ad === ad) return liste[i];
    return null;
}
