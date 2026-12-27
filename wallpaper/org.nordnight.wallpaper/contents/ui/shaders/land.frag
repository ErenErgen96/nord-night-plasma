#version 440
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
    float px;       // bir pikselin yükseklik cinsinden boyu (kenar yumuşatma)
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
};
const float S = 1.3;    // kulübe ölçeği (Hayat.qml ile aynı)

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

// Bir sıra çam: x = koverage, y = kar. base: ağaçların dibi, w: hücre genişliği.
vec2 camSirasi(vec2 p, float base, float w, float hMin, float hMax, float seed, float bosluk, float cx0, float cxR, float cx2, float cxR2, float husOran) {
    float cell = floor(p.x / w);
    float cov = 0.0, snow = 0.0;
    for (int k = -2; k <= 2; k++) {
        float c = cell + float(k);
        if (h2(vec2(c, seed * 4.0 + 1.0)) < bosluk) continue;
        if (husOran > 0.0 && h2(vec2(c, seed * 4.0 + 7.0)) < husOran) continue;           // v8: bu hücrede huş var
        float cx = (c + 0.5 + (h2(vec2(c, seed * 4.0 + 2.0)) - 0.5) * 0.7) * w;
        if ((cx > cx0 && cx < cxR) || (cx > cx2 && cx < cxR2)) continue;                   // bu aralığa ağaç koyma (kulübe / orta alan)
        float h = mix(hMin, hMax, h2(vec2(c, seed * 4.0 + 3.0))) * (0.72 + 0.56 * vnoise(c * 0.21 + seed * 0.37));
        float t = (base - p.y) / h;                            // 0 dip, 1 tepe
        if (t < -0.02 || t > 1.02) continue;
        float tiers = 5.0 + floor(h2(vec2(c, seed * 4.0 + 5.0)) * 3.0);
        float ft = fract(t * tiers);
        float halfW = h * 0.21 * (1.0 - t) * (0.62 + 0.42 * (1.0 - ft));
        float dx = p.x - cx;
        float body = smoothstep(halfW + px, halfW - px, abs(dx)) * smoothstep(0.04, 0.06, t)
                   * smoothstep(1.01, 0.99, t);
        float trunk = smoothstep(h * 0.03 + px, h * 0.03 - px, abs(dx)) * step(t, 0.07) * step(-0.02, t);
        float cv = max(body, trunk);
        // dalların üstünde kar: her katın üst yüzü, sağ (ay) tarafta biraz daha
        float sn = body * smoothstep(0.20, 0.06, ft) * smoothstep(0.30 * halfW, 0.75 * halfW, abs(dx))
                 * (0.55 + 0.45 * step(0.0, dx)) * step(0.12, t);
        // v8: eriyen kar: dalların karı ağaçtan ağaca, kattan kata yamalı kaybolur
        sn *= smoothstep(-0.10, 0.10, mevA.y * 1.2 - 0.1 - 0.9 * h2(vec2(c * 3.0 + floor(t * tiers), seed)));
        cov = max(cov, cv);
        snow = max(snow * (1.0 - cv), sn);
    }
    return vec2(cov, snow);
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
// Huş ağaçları (ön sıradaki ormanın arasında). Çıktı ön-çarpımsız renk ve örtü.
vec4 husSirasi(vec2 p, float base, float w, float hMin, float hMax, float seed, float bosluk, float oran, float cx0, float cxR) {
    float cell = floor(p.x / w);
    vec4 o = vec4(0.0);
    float yap = mevA.w, sari = mevB.x;
    for (int k = -2; k <= 2; k++) {
        float c = cell + float(k);
        if (h2(vec2(c, seed * 4.0 + 1.0)) < bosluk) continue;
        if (h2(vec2(c, seed * 4.0 + 7.0)) >= oran) continue;
        float cx = (c + 0.5 + (h2(vec2(c, seed * 4.0 + 2.0)) - 0.5) * 0.7) * w;
        if (cx > cx0 && cx < cxR) continue;
        float h = mix(hMin, hMax, h2(vec2(c, seed * 4.0 + 3.0))) * (0.72 + 0.56 * vnoise(c * 0.21 + seed * 0.37)) * 1.05;
        float t = (base - p.y) / h;
        if (t < -0.02 || t > 1.05) continue;
        float dx = p.x - cx;
        float hs = h2(vec2(c, seed * 4.0 + 9.0));
        // gövde: ince, beyaz, koyu lekeli
        float gw = h * 0.022;
        float govde = smoothstep(gw + px, gw - px, abs(dx)) * step(-0.02, t) * step(t, 0.86);
        float lekeG = step(0.72, n2(vec2(c * 7.0, t * 40.0)));
        vec3 govdeC = mix(mix(vec3(0.80, 0.80, 0.78), vec3(0.34, 0.35, 0.37), gece), mix(vec3(0.20, 0.19, 0.19), vec3(0.07, 0.07, 0.08), gece), lekeG);
        // taç: yukarıda dar, ortada geniş, tırtıklı kenarlı damla
        vec2 tq = vec2(dx / (h * 0.25), (t - 0.62) / 0.40);
        float r = length(tq) - (0.82 + 0.25 * (n2(vec2(c * 3.0 + atan(tq.y, tq.x) * 2.0, 1.0)) - 0.5));
        float tac = smoothstep(0.08, -0.08, r) * step(0.20, t);
        // yaprak yoğunluğu: dökülürken / açarken seyrek benekler
        float ben = n2(vec2(p.x / (h * 0.045), p.y / (h * 0.045)) + c);
        float dolu = smoothstep(1.0 - yap * 1.15, 1.06 - yap * 1.15, ben) * tac;
        // çıplak dallar: ince, soluk bir ağ (kışın ve yaprak açmadan)
        float dal = tac * 0.30 * (1.0 - dolu) * smoothstep(0.35, 0.65, n2(vec2(p.x / (h * 0.02), p.y / (h * 0.05)) + c * 5.0));
        // renk: tomurcuk (açık sarı-yeşil), yaz yeşili, sonbahar (ağaca göre sarı, turuncu, kızıl)
        vec3 tom = vec3(0.60, 0.70, 0.40), yaz = vec3(0.30, 0.42, 0.27);
        vec3 son = hs < 0.45 ? vec3(0.86, 0.68, 0.26) : (hs < 0.80 ? vec3(0.84, 0.46, 0.18) : vec3(0.70, 0.25, 0.19));
        vec3 yc = mix(tom, yaz, smoothstep(0.30, 0.85, yap) * (1.0 - sari));
        yc = mix(yc, son, smoothstep(0.05, 0.6, sari));
        yc *= mix(1.0, 0.30, gece) * (0.85 + 0.25 * n2(vec2(p.x / (h * 0.03), p.y / (h * 0.03))));
        vec3 dalC = mix(vec3(0.42, 0.38, 0.36), vec3(0.13, 0.12, 0.13), gece);
        // dallardaki kar (kışın)
        float sk = dal * step(0.55, n2(vec2(p.x / (h * 0.03), p.y / (h * 0.02)))) * mevA.y;
        vec3 karC = mix(vec3(0.92, 0.93, 0.95), vec3(0.47, 0.52, 0.61), gece);
        vec4 kat = vec4(0.0);
        kat.rgb = govdeC; kat.a = govde;
        vec3 tc = mix(dalC, karC, sk / max(dal, 0.001));
        float ta = max(dolu, dal);
        vec3 tcc = dolu > dal ? yc : tc;
        // taç gövdenin önünde
        vec3 cc = mix(kat.rgb, tcc, ta);
        float ca = max(kat.a, ta);
        o.rgb = mix(o.rgb, cc, ca * (1.0 - o.a));
        o.a = max(o.a, ca);
    }
    return o;
}

void over(inout vec4 o, vec3 c, float a) {
    a = clamp(a, 0.0, 1.0);
    o += vec4(c * a, a) * (1.0 - o.a);
}

void main() {
    vec2 uv = vec2(mix(bandX0, bandX1, qt_TexCoord0.x), mix(bandY0, bandY1, qt_TexCoord0.y));
    bool orman = yalnizOrman > 0.5;
    vec2 p = vec2(uv.x * aspect, uv.y);
    float x = p.x;
    float yM = yH + 0.004;                     // kıyı çizgisi (göl buradan başlar)
    vec3 ufuk = ufukRengi();

    // renk paletleri (gündüz / gece)
    vec3 kayaG = vec3(0.42, 0.48, 0.58), kayaN = vec3(0.20, 0.23, 0.29);
    vec3 karG = vec3(0.925, 0.937, 0.957), karN = vec3(0.47, 0.52, 0.61);
    vec3 camG = vec3(0.18, 0.21, 0.26), camN = vec3(0.085, 0.10, 0.125);
    vec3 kaya = mix(kayaG, kayaN, gece);
    vec3 kar = mix(karG, karN, gece) * mix(1.0, 0.92, bulut);
    vec3 cam = mix(camG, camN, gece);
    // v8: yazın çamlar biraz daha yeşil
    cam = mix(cam, mix(vec3(0.17, 0.24, 0.22), vec3(0.075, 0.105, 0.10), gece), mevA.z * 0.45);
    float agacKar = mevA.y;

    vec4 outc = vec4(0.0);
    // önden arkaya: ilk opak olan kazanır; "over" ile birleştiriyoruz

    // ---------- 1) ön plan çamları (sağ ve sol kenar) ----------
    if (uv.x > 0.82 || uv.x < 0.09) {
        vec2 t = camSirasi(p, 1.06, 0.075, 0.36, 0.58, 41.0, 0.12, 0.035 * aspect, 0.885 * aspect, -99.0, -98.0, 0.0);
        // v8: karsız mevsimde düz siluet kalmasın: hafif iğne dokusu ve aşağı doğru koyulaşma
        float dok = n2(vec2(p.x * 70.0, uv.y * 150.0)) * 0.6 + n2(vec2(p.x * 18.0, uv.y * 40.0)) * 0.4;
        vec3 ci = cam * 0.8 * mix(1.0, (0.80 + 0.42 * dok) * (1.12 - 0.22 * uv.y), 1.0 - agacKar);
        vec3 c = mix(ci, kar * 0.95, t.y * 0.8);
        over(outc, c, t.x);
    }

    // v6: 2 ise yalnızca sağdaki ön plan çamları (kıyıdan geçen tilki, geyik ve kar motosikletinin önüne)
    if (yalnizOrman > 1.5) {
        outc.rgb *= parlak;
        fragColor = outc * qt_Opacity;
        return;
    }

    // ---------- 2) yakın kıyı (karlı kenar) ----------
    float yS = 0.895 + 0.018 * (vnoise(x * 2.6 + 5.0) - 0.5) + 0.008 * (vnoise(x * 9.0) - 0.5);
    if (!orman && uv.y > yS - 0.01) {
        float a = smoothstep(yS - px, yS + px, uv.y);
        float d = uv.y - yS;
        float sh = 0.78 + 0.22 * n2(vec2(x * 9.0, uv.y * 30.0)) - 0.10 * smoothstep(0.0, 0.10, d);
        vec3 c = kar * sh * mix(1.0, 1.08, smoothstep(0.02, 0.0, d));
        c = yerRengi(vec2(x, uv.y), c, 1.0);                         // v8: kar erir, çimen çıkar
        c = mix(c, c * 0.55, smoothstep(0.004, 0.0, d) * 0.6);       // kıyıdaki ıslak koyu çizgi
        over(outc, c, a);
    }

    // ---------- 3) kulübe ve çevresi ----------
    float cx = cabX * aspect;
    float yB = yH + 0.003;                     // kulübenin tabanı
    float yG = yB + 0.0045;                    // önündeki zemin (adamın yürüdüğü çizgi)
    {
        float dx = x - cx;
        vec3 ahsap = mix(vec3(0.33, 0.31, 0.33), vec3(0.16, 0.15, 0.17), gece);
        vec3 cam = mix(vec3(0.30, 0.34, 0.42), vec3(0.07, 0.08, 0.10), gece);   // sönük pencere camı
        // kesme kütüğü (adam üstünde odun yarar)
        float ku = step(abs(x - (cx - 0.075)), 0.0052) * step(yG - 0.0062, uv.y) * step(uv.y, yG + 0.0004);
        float kuUst = step(abs(x - (cx - 0.075)), 0.0052) * step(yG - 0.0066, uv.y) * step(uv.y, yG - 0.0058);
        over(outc, kar * 0.95, kuUst * smoothstep(0.3, 0.7, agacKar));
        over(outc, ahsap * 1.45, kuUst * (1.0 - smoothstep(0.3, 0.7, agacKar)));
        over(outc, ahsap * 1.15, ku);
        // odun yığını: sol duvarın dibinde, saçağın altında, kesik uçları görünen kütükler
        {
            vec2 q = vec2(x - (cx - 0.0455), yB - uv.y);         // q.y yukarı pozitif
            float yigin = step(abs(q.x), 0.0068) * step(0.0, q.y) * step(q.y, 0.0125 - 0.25 * abs(q.x));
            vec2 g = vec2(q.x / 0.0034, q.y / 0.0031);
            vec2 gc = vec2(fract(g.x + 0.5 * mod(floor(g.y), 2.0)), fract(g.y)) - 0.5;
            float uc = smoothstep(0.50, 0.38, length(gc));
            vec3 odun = mix(ahsap * 1.5, mix(vec3(0.62, 0.52, 0.42), vec3(0.28, 0.24, 0.21), gece), uc);
            yigin *= 1.0 - yiginDagik;
            over(outc, odun, yigin);
            float yiginKar = step(abs(q.x), 0.0062) * step(0.0125 - 0.25 * abs(q.x), q.y) * step(q.y, 0.0142 - 0.25 * abs(q.x));
            over(outc, kar, yiginKar * (1.0 - yiginDagik) * smoothstep(0.3, 0.7, agacKar));
        }
        // baca
        float baca = step(cx + 0.011 * S, x) * step(x, cx + 0.018 * S) * step(yB - 0.060 * S, uv.y) * step(uv.y, yB - 0.040 * S);
        float bacaKar = step(cx + 0.010 * S, x) * step(x, cx + 0.019 * S) * step(yB - 0.063 * S, uv.y) * step(uv.y, yB - 0.059 * S);
        // çatı: üçgen alınlık (ahşap) ve iki eğim boyunca kalın kar
        float ty = (yB - 0.029 * S - uv.y) / (0.026 * S);
        float catiW = 0.039 * S * (1.0 - ty);
        float ucgen = smoothstep(catiW + px, catiW - px, abs(dx)) * step(0.0, ty) * step(ty, 1.0);
        float karCati = ucgen * step(catiW - abs(dx), 0.0100 * S);
        float sacak = step(abs(dx), 0.039 * S) * step(yB - 0.032 * S, uv.y) * step(uv.y, yB - 0.028 * S);
        // çatı penceresi (yatak odası) alınlıkta
        vec2 lw = abs(vec2(x, uv.y) - vec2(cx, yB - 0.038 * S));
        float catiPen = step(lw.x, 0.0040 * S) * step(lw.y, 0.0045 * S);
        // gövde, pencere, kapı
        float govde = step(abs(dx), 0.030 * S) * step(yB - 0.030 * S, uv.y) * step(uv.y, yB);
        vec2 wd = abs(vec2(x, uv.y) - vec2(cx - 0.012 * S, yB - 0.016 * S));
        float pen = step(wd.x, 0.0065 * S) * step(wd.y, 0.0075 * S);
        float pc = step(wd.x, 0.0075 * S) * step(wd.y, 0.0085 * S);                    // pencere çerçevesi
        float kapi = step(cx + 0.008 * S, x) * step(x, cx + 0.018 * S) * step(yB - 0.021 * S, uv.y) * step(uv.y, yB);
        float kutuk = 0.82 + 0.18 * step(0.5, fract((yB - uv.y) / (0.005 * S)));

        // v8: çatının karı yamalı erir; altında koyu kiremit tahtalar
        float catiKarM = smoothstep(-0.08, 0.08, agacKar * 1.25 - 0.12 - n2(vec2(x * 160.0, uv.y * 300.0)));
        vec3 kiremit = mix(vec3(0.30, 0.24, 0.23), vec3(0.12, 0.10, 0.10), gece) * (0.85 + 0.15 * step(0.5, fract((yB - uv.y) / (0.0035 * S))));
        over(outc, mix(ahsap * 0.85, kar * 1.02, smoothstep(0.3, 0.7, agacKar)), bacaKar);
        over(outc, ahsap * 0.85, baca);
        over(outc, mix(kiremit, kar * mix(0.93, 1.05, step(0.0, dx)), catiKarM), karCati);
        if (ucgen > 0.5) {
            vec3 c = ahsap * (0.80 + 0.12 * step(0.5, fract(x / (0.004 * S))));        // dikey tahtalar
            c = mix(c, ahsap * 0.40, step(lw.x, 0.0050 * S) * step(lw.y, 0.0055 * S));
            c = mix(c, cam, catiPen);
            over(outc, c, 1.0);
        }
        over(outc, mix(ahsap * 0.60, kar * 0.98, smoothstep(0.3, 0.7, agacKar)), sacak * step(yB - 0.032 * S, uv.y) * step(uv.y, yB - 0.0305 * S));
        over(outc, ahsap * 0.45, sacak);
        if (govde > 0.5) {
            vec3 c = ahsap * kutuk;
            c = mix(c, ahsap * 0.40, pc);
            c = mix(c, cam, pen);
            c = mix(c, ahsap * 0.30, kapi);
            over(outc, c, 1.0);
        }
    }

    // ---------- 3b) kulübenin önünde göle uzanan karlı burun ----------
    {
        float bx = (x - cx - 0.012) / 0.115;
        float yBurun = yM + 0.0095 * exp(-bx * bx * bx * bx) + 0.0012 * (vnoise(x * 60.0) - 0.5);
        if (!orman && uv.y < yBurun + px && uv.y > yM - 0.002) {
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

    // ---------- 4) uzak kıyıdaki orman (iki sıra) ----------
    if (uv.y < yM + 0.002) {
        // v8: ön sıradaki ağaçların yaklaşık dörtte biri huş
        vec4 hus = husSirasi(p, yH + 0.004, 0.0105, 0.022, 0.052, 7.0, 0.18, 0.26, cx - 0.098, cx + 0.115);
        vec2 on = camSirasi(p, yH + 0.004, 0.0105, 0.022, 0.052, 7.0, 0.18, cx - 0.098, cx + 0.115, -99.0, -98.0, 0.26);
        over(outc, mix(cam, kar * 0.9, on.y * 0.7), on.x);
        over(outc, hus.rgb, hus.a);
        vec2 ark = camSirasi(p, yH - 0.006, 0.0085, 0.018, 0.042, 19.0, 0.10, cx + 0.06, cx + 0.105, cx - 0.100, cx - 0.052, 0.0);
        vec3 arkC = mix(mix(cam, kar * 0.85, ark.y * 0.5), ufuk, 0.18);
        over(outc, arkC, ark.x);
    }

    // ---------- 5) kıyıdaki kar şeridi ----------
    if (!orman && uv.y < yM && uv.y > yH - 0.012) {
        float a = smoothstep(yM + px, yM - px, uv.y);
        over(outc, yerRengi(vec2(x, uv.y), kar * (0.85 + 0.15 * n2(vec2(x * 40.0, 3.0))), 0.3), a);
    }

    // ---------- 6) tepeler ----------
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
