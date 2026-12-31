#version 440
// Kilit ekranı için v8.3 land.frag'ın katmanlı hâli: her uzaklık katmanının (ön kıyı, kulübe, arka sıra,
// tepeler, dağlar) kendi yeri ve büyütmesi var; kamera ilerlerken yakındakiler hızlı, dağlar yavaş büyür.
// Hepsi (0,0,1) iken sonuç masaüstündeki v8.3 ile birebir aynıdır.
// Nord Gece v3: kara. Karlı dağlar, tepeler, çam ormanı, kulübe (1,3 kat büyük, çatı penceresi,
// odun yığını, kesme kütüğü), kulübenin önünde göle uzanan karlı bir burun ve öndeki karlı kıyı.
// Pencereler, kapı, duman ve adam bu katmanda değil, üstteki hayat katmanında (Hayat.qml).
// v8: mevsimler. Kar yamalar hâlinde erir (yamalar her katmanda aynı gürültüden, tutarlı), altından
// kuru çimen, çamurlu yollar, yeşil çimen çıkar; sonbaharda çimen sararır, yere yaprak düşer. Ön
// sıradaki ormanın arasında huş ağaçları var: kışın çıplak ve karlı, baharda tomurcuk, yazın yeşil,
// sonbaharda sarı-turuncu-kızıl, sonra yaprakları dökülür. Dağlarda kar çizgisi yazın zirvelere çekilir.
// Bu katman önbelleğe alınır: yalnızca saat/hava/parlaklık değişince (dakikada en çok bir kez)
// yeniden çizilir. Göl alanı saydam kalır. Çıktı ön-çarpımlı renk.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float aspect;
    float gece;
    float bulut;
    float parlak;
    float pxU;      // bir pikselin yükseklik cinsinden boyu (kenar yumuşatma)
    float yH;       // uzak kıyı çizgisi (0 üst, 1 alt)
    float cabX;     // kulübenin yatay konumu (0..1)
    float bandY0;   // v5: bu öğenin ekranda kapladığı yatay bant (0..1); tam ekran için 0 ve 1
    float bandY1;
    float yalnizOrman;  // v5: 1 ise yalnızca orman, kulübe ve ön plan çamları (trenin önüne çizilir); v6: 2 ise yalnızca ön plan çamları
    float bandX0;   // v6: öğenin kapladığı dikey bant (0..1); tam genişlik için 0 ve 1
    float bandX1;
    float yiginDagik;   // v7: 1 ise kulübenin yanındaki odun yığını yok (ayı devirdi; kütükler hayat katmanında dağınık)
    vec4 mevA;          // v8 mevsim: kar (yer), agacKar (ağaç, çatı), yesil (çimen), yaprak (huşların yaprağı)
    vec4 mevB;          // v8 mevsim: sari (sonbahar rengi), camur, parca (göl buzu), buz
    vec4 kY; vec4 kK; vec4 kA; vec4 kT; vec4 kD;   // katmanlar: ekrandaki kayma (x, y), büyütme, görünürlük
    float dolu;         // 1: kıyının altı göl değil kar (kulübenin arka penceresinden bakış)
    float evYok;        // 1: kulübeyi çizme
};
// v8.3: ağaçlar ve kulübe önceden çizilmiş resimlerden (resim/). Resimler renk değil malzeme taşır:
// ağaçta R ışık, G erime/dökülme sırası, B kabuk; kar ayrı karoda. Renkler, mevsim ve gece burada verilir.
layout(binding = 1) uniform sampler2D onCamTex;    // öndeki iki çam: dal, kar, dal, kar
layout(binding = 2) uniform sampler2D ormanTex;    // 16 x 3 karo: 10 çam ve 2 kuru ağaç (dal, kar), 6 huş (dal, yaprak, kar)
layout(binding = 3) uniform sampler2D kulubeTex;   // kulübe, karı; altında odun yığını ve karı

float px;   // o anki katmanda bir pikselin boyu
// Rastgelelik: tamsayı permütasyonu (yalnız tam sayılarla, kesin işlem). v2'deki sin() tabanlı
// karıştırıcı NVIDIA kartlarda komşu hücrelerde farklı yuvarlanıp kopukluk yapıyordu: dağlarda
// dikey kesikler, gölde dikdörtgen bloklar, kuzey ışıklarında sabit dikey çubuklar. Bu sürüm her
// kartta aynı sonucu verir.
float perm(float x) { return mod((x * 34.0 + 1.0) * x, 289.0); }
float h1(float n) { n = mod(floor(n), 289.0); return perm(mod(perm(n) + 31.0, 289.0)) / 289.0; }
float vnoise(float x) {
    float i = floor(x), f = fract(x);
    f = f * f * (3.0 - 2.0 * f);
    return mix(h1(i), h1(i + 1.0), f);
}
float h2(vec2 p) {
    p = mod(floor(p), 289.0);
    return perm(mod(perm(mod(perm(p.x) + p.y, 289.0)) + 13.0, 289.0)) / 289.0;
}
float n2(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = h2(i), b = h2(i + vec2(1.0, 0.0)), c = h2(i + vec2(0.0, 1.0)), d = h2(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
float ridge(float x, int oct) {
    float s = 0.0, a = 0.5, f = 1.0;
    for (int i = 0; i < 6; i++) {
        if (i >= oct) break;
        float n = vnoise(x * f + float(i) * 13.7);
        n = 1.0 - abs(2.0 * n - 1.0);
        s += a * n * n;
        f *= 2.13; a *= 0.5;
    }
    return s;
}
float smoothHill(float x) {
    return vnoise(x) * 0.6 + vnoise(x * 2.3 + 5.0) * 0.3 + vnoise(x * 6.1 + 9.0) * 0.1;
}

// Ortada (göle yansıyan yerde) alçalan dağ zarfı
float zarf(float u) { return mix(1.0, 0.22, exp(-pow((u - 0.56) / 0.16, 2.0))); }

// Uzak dağların yüksekliği (yükseklik cinsinden)
float dagH(float x, float u) { return (0.07 + 0.25 * ridge(x * 1.05 + 3.0, 6)) * zarf(u); }
float dagKaba(float x, float u, int oct) { return (0.07 + 0.25 * ridge(x * 1.05 + 3.0, oct)) * zarf(u); }
float tepeH(float x, float u) { return (0.022 + 0.06 * smoothHill(x * 1.7 + 20.0)) * mix(1.0, 0.55, exp(-pow((u - 0.56) / 0.2, 2.0))); }

vec3 ufukRengi() {
    vec3 n = vec3(0.231, 0.259, 0.322);
    vec3 d = vec3(0.847, 0.871, 0.914);
    vec3 c = mix(d, n, gece);
    float tw = clamp(1.0 - abs(gece * 2.0 - 1.0), 0.0, 1.0);
    c = mix(c, vec3(0.82, 0.68, 0.62), tw * 0.35);
    return mix(c, mix(vec3(0.70, 0.73, 0.78), vec3(0.20, 0.22, 0.27), gece), bulut * 0.55);
}


// ön-çarpımlı doku örneğini ayırır: rgb kanallar, a örtü
vec4 ayir(vec4 c) { return vec4(c.rgb / max(c.a, 0.004), c.a); }
void over(inout vec4 o, vec3 c, float a) {
    a = clamp(a, 0.0, 1.0);
    o += vec4(c * a, a) * (1.0 - o.a);
}
// kar karosunun örtüsü: eşiği düşük yamalar önce erir
float karOrtu(vec4 k, float miktar) { return k.a * smoothstep(k.g - 0.07, k.g + 0.07, miktar * 1.16 - 0.08); }
vec3 karTon(float isik) {
    vec3 c = mix(vec3(0.925, 0.937, 0.957), vec3(0.47, 0.52, 0.61), gece) * mix(1.0, 0.92, bulut);
    return c * mix(mix(vec3(0.60, 0.66, 0.76), vec3(0.48, 0.52, 0.60), gece), vec3(1.03), isik);
}
// iğne ve kabuk rengi (ışığa göre); yakin: ön plan ağacı biraz daha koyu ve doygun
vec3 camTon(vec3 k, float yakin) {
    vec3 ku = mix(vec3(0.085, 0.115, 0.135), vec3(0.036, 0.046, 0.062), gece);
    vec3 ac = mix(vec3(0.33, 0.41, 0.41), vec3(0.135, 0.170, 0.205), gece);
    ku = mix(ku, mix(vec3(0.075, 0.120, 0.115), vec3(0.034, 0.050, 0.056), gece), mevA.z);
    ac = mix(ac, mix(vec3(0.35, 0.47, 0.37), vec3(0.135, 0.185, 0.185), gece), mevA.z);
    vec3 ig = mix(ku, ac, pow(clamp(k.r, 0.0, 1.0), 1.25) * mix(0.85, 1.0, yakin)) * (0.93 + 0.14 * k.g);
    vec3 kb = mix(mix(vec3(0.11, 0.09, 0.09), vec3(0.040, 0.038, 0.047), gece), mix(vec3(0.50, 0.41, 0.36), vec3(0.200, 0.185, 0.205), gece), k.r);
    return mix(ig, kb, k.b);
}
// ormandan bir karo: q.x -1..1 yarım genişlik, q.y 0 dip 1 tepe
vec4 karo(float no, vec2 q, float lod) {
    vec2 t = vec2(clamp(q.x * 0.5 + 0.5, 0.02, 0.98), clamp(1.0 - q.y, 0.01, 0.995));
    return ayir(textureLod(ormanTex, (vec2(mod(no, 16.0), floor(no / 16.0)) + t) / vec2(16.0, 3.0), lod));
}
// Bir sıra ağaç, ön-çarpımlı renk. Yerleri ve boyları v8'deki hesapla aynı (AyiOlayi.uzakCam aynısını
// yapar); her ağaç 12 çam/kuru ve 6 huş çiziminden birini alır, yarısı aynadan.
vec4 agacSirasi(vec2 p, float base, float w, float hMin, float hMax, float seed, float bosluk, float cx0, float cxR, float cx2, float cxR2, float husOran, float karK) {
    float cell = floor(p.x / w);
    vec4 o = vec4(0.0);
    float yap = mevA.w, sari = mevB.x;
    for (int k = 0; k < 7; k++) {
        float c = cell + (k == 0 ? 0.0 : (k == 1 ? 1.0 : (k == 2 ? -1.0 : (k == 3 ? 2.0 : (k == 4 ? -2.0 : (k == 5 ? 3.0 : -3.0))))));
        if (h2(vec2(c, seed * 4.0 + 1.0)) < bosluk) continue;
        bool hus = husOran > 0.0 && h2(vec2(c, seed * 4.0 + 7.0)) < husOran;
        float cx = (c + 0.5 + (h2(vec2(c, seed * 4.0 + 2.0)) - 0.5) * 0.7) * w;
        if ((cx > cx0 && cx < cxR) || (cx > cx2 && cx < cxR2)) continue;                   // bu aralığa ağaç koyma (kulübe / orta alan)
        float h = mix(hMin, hMax, h2(vec2(c, seed * 4.0 + 3.0))) * (0.72 + 0.56 * vnoise(c * 0.21 + seed * 0.37));
        float hs = h2(vec2(c, seed * 4.0 + 5.0)), ay = h2(vec2(c, seed * 4.0 + 6.0)) < 0.5 ? -1.0 : 1.0;
        if (hus) h *= 1.12;
        float t = (base - p.y) / h;                            // 0 dip, 1 tepe
        float dx = (p.x - cx) / (h * 0.25) * ay * mix(0.92, 1.12, h2(vec2(c, seed * 4.0 + 8.0)));
        if (t < 0.0 || t > 0.995 || abs(dx) > 0.98) continue;
        float lod = max(0.0, log2(256.0 * px / h) - 0.35);
        if (!hus) {
            // on iki çizimden biri; kuru ağaçlar seyrek
            float v = hs < 0.045 ? 10.0 : (hs < 0.08 ? 11.0 : floor((hs - 0.08) / 0.92 * 9.999));
            vec4 b = karo(v * 2.0, vec2(dx, t), lod), kr = karo(v * 2.0 + 1.0, vec2(dx, t), lod);
            over(o, karTon(kr.r), karOrtu(kr, karK));
            over(o, camTon(b.rgb, 0.0) * (0.88 + 0.24 * h2(vec2(c, seed * 4.0 + 9.0))), b.a);
        } else {
            float v = 24.0 + 3.0 * floor(hs * 5.999), ht = h2(vec2(c, seed * 4.0 + 9.0));
            vec4 b = karo(v, vec2(dx, t), lod), y = karo(v + 1.0, vec2(dx, t), lod), kr = karo(v + 2.0, vec2(dx, t), lod);
            // yaprak: açarken ve dökülürken sırası gelen kümeler; tomurcuk, yaz yeşili, sarı / turuncu / kızıl
            vec3 tom = vec3(0.60, 0.70, 0.36), yaz = vec3(0.33, 0.46, 0.27);
            vec3 son = ht < 0.45 ? vec3(0.86, 0.64, 0.22) : (ht < 0.80 ? vec3(0.82, 0.44, 0.17) : vec3(0.69, 0.26, 0.18));
            vec3 yc = mix(mix(tom, yaz, smoothstep(0.30, 0.85, yap) * (1.0 - sari)), son, smoothstep(0.05, 0.6, sari));
            yc = mix(yc, yc * vec3(1.10, 0.94, 0.85), y.b * sari);
            float ya = y.a * smoothstep(y.g - 0.08, y.g + 0.08, yap * 1.18 - 0.09);
            over(o, yc * (0.45 + 0.85 * y.r) * mix(vec3(1.0), vec3(0.29, 0.31, 0.36), gece), ya);
            over(o, karTon(0.9), kr.a * smoothstep(kr.g - 0.07, kr.g + 0.07, mevA.y * 1.16 - 0.08) * 0.85);
            vec3 beyaz = mix(vec3(0.12, 0.11, 0.11), vec3(0.92, 0.92, 0.89), b.r) * mix(vec3(1.0), vec3(0.40, 0.42, 0.47), gece);
            vec3 dal = mix(vec3(0.22, 0.18, 0.17), vec3(0.45, 0.38, 0.35), b.r) * mix(vec3(1.0), vec3(0.36, 0.37, 0.42), gece);
            over(o, mix(dal, beyaz, b.b), b.a);
        }
        if (o.a > 0.995) break;
    }
    return o;
}
// öndeki çamlar. tur 0: sincabın çamı, 1: arkasındaki; ay -1 aynadan
void onCam(inout vec4 o, vec2 p, float cx, float base, float h, float tur, float ay) {
    vec2 q = vec2((p.x - cx) * ay / h * (1536.0 / 832.0) + 0.5, 1.0 - (base - p.y) / h);
    if (q.x < 0.002 || q.x > 0.998 || q.y < 0.0 || q.y > 1.0) return;
    float lod = max(0.0, log2(1536.0 * px / h) - 0.3);
    vec4 b = ayir(textureLod(onCamTex, vec2((q.x + tur * 2.0) * 0.25, q.y), lod));
    vec4 k = ayir(textureLod(onCamTex, vec2((q.x + tur * 2.0 + 1.0) * 0.25, q.y), lod));
    over(o, karTon(k.r) * 0.96, karOrtu(k, mevA.y));
    over(o, camTon(b.rgb, 1.0) * mix(1.0, 0.86, tur), b.a);
}

// ---------------- v8: mevsim yardımcıları ----------------
// Kar örtüsü maskesi: yerin bir noktası karla örtülü mü (1) değil mi (0). Kar azaldıkça yamalar
// büyür; gürültü dünya koordinatından, bu yüzden kara katmanının bütün parçalarında aynı yamalar.
float karMaske(vec2 q, float kar) {
    if (kar >= 0.999) return 1.0;
    if (kar <= 0.001) return 0.0;
    float n = 0.55 * n2(q * vec2(9.0, 60.0)) + 0.30 * n2(q * vec2(23.0, 150.0) + 7.0) + 0.15 * n2(q * vec2(61.0, 380.0) + 3.0);
    float e = kar * 1.25 - 0.12;
    return smoothstep(n - 0.05, n + 0.05, e);
}
// karsız yerin rengi: kuru çimen, gür yeşil, sonbahar sarısı, çamur ve düşen yapraklar
vec3 zeminRengi(vec2 q, float yakin) {
    float yes = mevA.z, sari = mevB.x, camur = mevB.y;
    vec3 kuruG = vec3(0.50, 0.47, 0.38), kuruN = vec3(0.17, 0.16, 0.14);
    vec3 yesG = vec3(0.37, 0.50, 0.35), yesN = vec3(0.11, 0.155, 0.13);
    vec3 sonG = vec3(0.60, 0.50, 0.31), sonN = vec3(0.20, 0.17, 0.12);
    vec3 camG = vec3(0.43, 0.37, 0.31), camN = vec3(0.14, 0.12, 0.11);
    vec3 c = mix(mix(kuruG, kuruN, gece), mix(yesG, yesN, gece), yes);
    c = mix(c, mix(sonG, sonN, gece), sari * (1.0 - 0.4 * yes));
    // çimen dokusu: ince dikey lekeler
    float ot = n2(q * vec2(300.0, 160.0) * (0.6 + 0.8 * yakin)) * 0.55 + n2(q * vec2(60.0, 45.0)) * 0.45;
    c *= 0.90 + 0.16 * ot;
    // çamur yamaları
    float cm = smoothstep(0.60, 0.78, n2(q * vec2(24.0, 130.0) + 31.0)) * camur * 0.8;
    c = mix(c, mix(camG, camN, gece) * (0.9 + 0.2 * ot), cm);
    // düşen yapraklar: sonbaharda (yapraklar dökülürken ve dökülünce) turuncu-kızıl benekler
    float dusen = sari * (1.0 - mevA.w * 0.6) * (1.0 - mevA.x);
    if (dusen > 0.01) {
        vec2 g = q * vec2(620.0, 900.0) * (0.5 + 0.7 * yakin);
        float hs = h2(floor(g));
        // hücrenin içinde rastgele yerde küçük, yuvarlağa yakın bir yaprak (dikdörtgen çizgi gibi durmasın)
        vec2 ic = fract(g) - 0.5 - 0.25 * (vec2(h2(floor(g) + 2.0), h2(floor(g) + 3.0)) - 0.5);
        float lek = step(1.0 - 0.22 * dusen, hs) * smoothstep(0.34, 0.22, length(ic * vec2(1.0, 1.3)));
        vec3 yr = mix(vec3(0.80, 0.46, 0.20), vec3(0.70, 0.27, 0.20), h2(floor(g) + 5.0));
        c = mix(c, yr * mix(1.0, 0.36, gece), lek * 0.85);
    }
    return c;
}
// yerin son rengi: kar mı, çimen mi (karRengi: o yerin karlı hâlinin rengi, gölgesiyle)
vec3 yerRengi(vec2 q, vec3 karRengi, float yakin) {
    float m = karMaske(q, mevA.x);
    if (m >= 0.999) return karRengi;
    vec3 z = zeminRengi(q, yakin);
    // karın kenarında ıslak, koyu bir halka
    float kenar = m * (1.0 - m) * 4.0;
    return mix(z * (1.0 - 0.18 * kenar), karRengi, m);
}

void main() {
    vec2 uv0 = vec2(mix(bandX0, bandX1, qt_TexCoord0.x), mix(bandY0, bandY1, qt_TexCoord0.y));
    vec2 uv = (uv0 - kY.xy) / kY.z; px = pxU / kY.z;
    bool orman = yalnizOrman > 0.5;
    vec2 p = vec2(uv.x * aspect, uv.y);
    float x = p.x;
    float yM = yH + 0.004;                     // kıyı çizgisi (göl buradan başlar)
    vec3 ufuk = ufukRengi();

    // renk paletleri (gündüz / gece)
    vec3 kayaG = vec3(0.42, 0.48, 0.58), kayaN = vec3(0.20, 0.23, 0.29);
    vec3 karG = vec3(0.925, 0.937, 0.957), karN = vec3(0.47, 0.52, 0.61);
    vec3 kaya = mix(kayaG, kayaN, gece);
    vec3 kar = mix(karG, karN, gece) * mix(1.0, 0.92, bulut);
    float agacKar = mevA.y;

    vec4 outc = vec4(0.0);
    // önden arkaya: ilk opak olan kazanır; "over" ile birleştiriyoruz

    // ---------- 1) ön plan çamları (sağda iki büyük, sol kenarda küçük bir tane) ----------
    // yerleri SincapOlayi.buyukCam ile aynı
    if (kY.w < 0.5) {} else if (uv.x > 0.80) {
        onCam(outc, p, 0.9055 * aspect, 1.06, 0.507, 0.0, 1.0);
        onCam(outc, p, 0.9620 * aspect, 1.06, 0.440, 1.0, 1.0);
    } else if (uv.x < 0.06 && !(yalnizOrman > 1.5)) onCam(outc, p, -0.006 * aspect, 1.06, 0.215, 1.0, -1.0);

    // v6: 2 ise yalnızca sağdaki ön plan çamları (kıyıdan geçen tilki, geyik ve kar motosikletinin önüne)
    if (yalnizOrman > 1.5) {
        outc.rgb *= parlak;
        fragColor = outc * qt_Opacity;
        return;
    }

    // ---------- 2) yakın kıyı (karlı kenar) ----------
    float yS = 0.895 + 0.018 * (vnoise(x * 2.6 + 5.0) - 0.5) + 0.008 * (vnoise(x * 9.0) - 0.5);
    if (kY.w > 0.5 && !orman && uv.y > yS - 0.01) {
        float a = smoothstep(yS - px, yS + px, uv.y);
        float d = uv.y - yS;
        float sh = 0.78 + 0.22 * n2(vec2(x * 9.0, uv.y * 30.0)) - 0.10 * smoothstep(0.0, 0.10, d);
        vec3 c = kar * sh * mix(1.0, 1.08, smoothstep(0.02, 0.0, d));
        c = yerRengi(vec2(x, uv.y), c, 1.0);                         // v8: kar erir, çimen çıkar
        c = mix(c, c * 0.55, smoothstep(0.004, 0.0, d) * 0.6);       // kıyıdaki ıslak koyu çizgi
        over(outc, c, a);
    }

    // ---------- 3) kulübe ve çevresi ----------
    uv = (uv0 - kK.xy) / kK.z; p = vec2(uv.x * aspect, uv.y); x = p.x; px = pxU / kK.z;
    float cx = cabX * aspect;
    float yB = yH + 0.003;                     // kulübenin tabanı
        {
        // v8.3: kulübe, kesme kütüğü ve odun yığını resimden; kar ayrı karoda, mevsimle erir
        vec2 q = vec2(x - cx + 0.088, uv.y - (yB - 0.090)) * 6400.0;
        if (evYok < 0.5 && q.x > 1.0 && q.x < 1021.0 && q.y > 1.0 && q.y < 626.0) {
            const vec2 boy = vec2(2046.0, 787.0);
            float lod = max(0.0, log2(6400.0 * px) - 0.4);
            vec3 isik = mix(vec3(1.0), vec3(0.40, 0.41, 0.47), gece) * mix(1.0, 0.94, bulut);
            vec4 k = ayir(textureLod(kulubeTex, (q + vec2(1023.0, 0.0)) / boy, lod));
            over(outc, karTon(k.r), karOrtu(k, agacKar));
            vec4 b = ayir(textureLod(kulubeTex, q / boy, lod));
            over(outc, b.rgb * isik, b.a);
            if (yiginDagik < 0.5 && q.x > 211.0 && q.x < 320.0 && q.y > 447.0 && q.y < 588.0) {
                vec2 y = q - vec2(211.0, 447.0) + vec2(8.0, 635.0);
                k = ayir(textureLod(kulubeTex, (y + vec2(128.0, 0.0)) / boy, lod));
                over(outc, karTon(k.r), karOrtu(k, agacKar));
                b = ayir(textureLod(kulubeTex, y / boy, lod));
                over(outc, b.rgb * isik, b.a);
            }
        }
    }

    // ---------- 3b) kulübenin önünde göle uzanan karlı burun ----------
    {
        float bx = (x - cx - 0.012) / 0.115;
        float yBurun = yM + 0.0095 * exp(-bx * bx * bx * bx) + 0.0012 * (vnoise(x * 60.0) - 0.5);
        if (evYok < 0.5 && !orman && uv.y < yBurun + px && uv.y > yM - 0.002) {
            float a = smoothstep(yBurun + px, yBurun - px, uv.y);
            float dd = yBurun - uv.y;
            vec3 c = kar * (0.88 + 0.10 * n2(vec2(x * 50.0, uv.y * 200.0)));
            c = yerRengi(vec2(x, uv.y), c, 0.6);
            // v8: kapıdan göle inen patika (karsızken çamurlu toprak)
            float pat = smoothstep(0.012, 0.004, abs(x - cx - 0.040 - 0.25 * (uv.y - yM))) * (1.0 - karMaske(vec2(x, uv.y), mevA.x));
            c = mix(c, mix(vec3(0.40, 0.34, 0.28), vec3(0.14, 0.12, 0.11), gece), pat * (0.35 + 0.5 * mevB.y));
            c = mix(c, c * 0.62, smoothstep(0.0015, 0.0, dd) * 0.7);                 // ıslak kıyı çizgisi
            over(outc, c, a);
        }
    }

    // arka pencereden bakış: ağaç dipleri kar yığınına (yazın çimene) gömülür
    if (dolu > 0.5 && evYok > 0.5) {
        float yg = yH + 0.0022 - 0.0016 * vnoise(x * 120.0) - 0.0011 * vnoise(x * 330.0 + 3.0) * mix(1.0, 0.5, mevA.x), dd = uv.y - yg;
        if (dd > -px * 2.0) {
            vec3 c = kar * (0.84 + 0.14 * n2(vec2(x * 70.0, uv.y * 420.0)) + 0.08 * n2(vec2(x * 18.0, uv.y * 120.0))) * mix(1.06, 0.94, smoothstep(0.0, 0.012, dd));
            over(outc, yerRengi(vec2(x, uv.y), c, 0.5), smoothstep(-px * 1.5, px * 1.5, dd));
        }
    }

    // ---------- 4) uzak kıyıdaki orman (iki sıra) ----------
    if (uv.y < yM + 0.002) {
        // v8: ön sıradaki ağaçların yaklaşık dörtte biri huş
        vec4 on = agacSirasi(p, yH + 0.004, 0.0105, 0.022, 0.052, 7.0, 0.18, cx - 0.098, cx + 0.115, -99.0, -98.0, 0.26, agacKar);
        outc += on * (1.0 - outc.a);
    uv = (uv0 - kA.xy) / kA.z; p = vec2(uv.x * aspect, uv.y); x = p.x; px = pxU / kA.z;
        if (outc.a < 0.995 && uv.y < yM + 0.002) {
            vec4 ark = agacSirasi(p, yH - 0.006, 0.0085, 0.018, 0.042, 19.0, 0.10, cx + 0.06, cx + 0.105, cx - 0.100, cx - 0.052, 0.0, agacKar);
            ark.rgb = mix(ark.rgb, ufuk * ark.a, 0.24);
            outc += ark * (1.0 - outc.a);
        }
    }

    // ---------- 5) kıyıdaki kar şeridi ----------
    uv = (uv0 - kK.xy) / kK.z; p = vec2(uv.x * aspect, uv.y); x = p.x; px = pxU / kK.z;
    if (dolu > 0.5 && uv.y > yH - 0.004) {
        float dd = uv.y - yH + 0.004;
        vec3 c = kar * (0.80 + 0.16 * n2(vec2(x * 90.0, uv.y * 500.0)) + 0.10 * n2(vec2(x * 22.0, uv.y * 140.0)));
        over(outc, yerRengi(vec2(x, uv.y), c, 0.5), smoothstep(-px, px, dd - 0.0016 * vnoise(x * 70.0)));
    }
    if (!orman && uv.y < yM && uv.y > yH - 0.012) {
        float a = smoothstep(yM + px, yM - px, uv.y);
        over(outc, yerRengi(vec2(x, uv.y), kar * (0.85 + 0.15 * n2(vec2(x * 40.0, 3.0))), 0.3), a);
    }

    // ---------- 6) tepeler ----------
    uv = (uv0 - kT.xy) / kT.z; p = vec2(uv.x * aspect, uv.y); x = p.x; px = pxU / kT.z;
    {
        float th = tepeH(x, uv.x);
        float top = yH - th;
        float a = smoothstep(top - px, top + px, uv.y) * step(uv.y, yM) * (orman ? 0.0 : 1.0);
        if (a > 0.0) {
            float s = (tepeH(x + 0.004, uv.x) - tepeH(x - 0.004, uv.x)) / 0.008;
            float lit = clamp(0.55 - s * 2.0, 0.15, 1.0);
            float rel = (uv.y - top) / max(th, 0.001);
            vec3 c = kar * (0.62 + 0.38 * lit) * mix(1.0, 0.85, rel);
            // v8: tepelerde kar biraz daha geç erir (yukarısı soğuk)
            float tk = karMaske(vec2(x, uv.y * 0.5), min(1.0, mevA.x * 1.25 + 0.05 * (1.0 - rel)));
            vec3 zc = zeminRengi(vec2(x, uv.y), 0.2) * (0.70 + 0.30 * lit) * mix(1.0, 0.85, rel);
            c = mix(zc, c, tk);
            c = mix(c, ufuk, 0.12);
            over(outc, c, a);
        }
    }

    // ---------- 7) uzak dağlar (düz, iki tonlu yüzeyler; ay ışığı sağdan) ----------
    uv = (uv0 - kD.xy) / kD.z; p = vec2(uv.x * aspect, uv.y); x = p.x; px = pxU / kD.z;
    {
        float dh = dagH(x, uv.x);
        float top = yH - 0.012 - dh;
        float a = smoothstep(top - px * 1.2, top + px * 1.2, uv.y) * step(uv.y, yM) * (orman ? 0.0 : 1.0);
        if (a > 0.0) {
            float dd = uv.y - top;                                    // zirve çizgisinden derinlik
            float rel = dd / max(dh + 0.012, 0.001);                   // 0 zirve, 1 dip
            // büyük yüzeyler: kaba profilin eğimi, derine indikçe sırt çizgisi yana kayar
            float xs = x + dd * 0.55;
            float e = 0.012;
            float s1 = (dagKaba(xs + e, uv.x, 2) - dagKaba(xs - e, uv.x, 2)) / (2.0 * e);
            float xs2 = x - dd * 0.35;
            float s2 = (dagKaba(xs2 + 0.005, uv.x, 4) - dagKaba(xs2 - 0.005, uv.x, 4)) / 0.010;
            float lit = mix(0.48, 1.0, smoothstep(0.30, -0.30, s1));
            lit *= mix(0.86, 1.0, smoothstep(0.35, -0.35, s2));
            // kar örtüsü: zirveden aşağı, alt kenarı tırtıklı; aydınlık yüzlerde daha aşağı iner
            float litY = mix(0.42, 1.0, smoothstep(0.35, -0.35, (dagKaba(x + 0.03, uv.x, 2) - dagKaba(x - 0.03, uv.x, 2)) / 0.06));
            // v8: kar çizgisi yazın zirvelere çekilir, kışın aşağı iner
            float dagK = mix(0.26, 1.0, clamp(mevA.x * 0.85 + mevA.y * 0.15, 0.0, 1.0));
            float sl = top + (dh + 0.012) * (0.30 + 0.22 * vnoise(x * 34.0) + 0.12 * vnoise(x * 9.0) + 0.14 * (litY - 0.6)) * dagK;
            float karMik = smoothstep(sl + px * 1.5, sl - px * 1.5, uv.y);
            // yazın kar yalnızca yüksek zirvelerde, yamalar hâlinde kalır
            float yuksek = smoothstep(0.11, 0.24, dh) * smoothstep(0.30, 0.55, vnoise(x * 11.0 + 4.0) + 0.6 * smoothstep(0.12, 0.30, dh));
            karMik *= mix(yuksek, 1.0, clamp(mevA.x * 1.4 + mevA.y * 0.3, 0.0, 1.0));
            vec3 kayaC = kaya * (0.75 + 0.35 * lit);
            // alçak yamaçlarda yazın yeşilimsi çayırlar, sonbaharda kızıla çalan fundalık
            float cayir = smoothstep(0.45, 0.85, rel) * (1.0 - mevA.x) * mevA.z;
            kayaC = mix(kayaC, mix(vec3(0.33, 0.40, 0.33), vec3(0.11, 0.13, 0.12), gece) * (0.75 + 0.35 * lit), cayir * 0.7);
            kayaC = mix(kayaC, mix(vec3(0.50, 0.38, 0.30), vec3(0.17, 0.13, 0.11), gece) * (0.75 + 0.35 * lit), smoothstep(0.40, 0.85, rel) * mevB.x * (1.0 - mevA.x) * 0.5);
            vec3 karC = kar * (0.60 + 0.42 * lit);
            vec3 c = mix(kayaC, karC, karMik);
            // mesafe pusu: dağın dibinde ufkun rengine karışır
            c = mix(c, ufuk, 0.20 + 0.50 * smoothstep(0.50, 1.0, rel));
            over(outc, c, a);
        }
    }

    outc.rgb *= parlak;
    fragColor = outc * qt_Opacity;
}
