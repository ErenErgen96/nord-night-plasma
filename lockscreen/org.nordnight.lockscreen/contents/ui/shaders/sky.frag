#version 440
// Nord Gece v3: gökyüzü. v7: Samanyolu (açık gecelerde soluk, çapraz bir kuşak; toz bantlarıyla) ve
// kuzey ışıklarının kendi saati (ninni modunda yavaşlar).
// Nord Gece v3: Saate göre renk geçişi, bulutlar, yıldızlar ve kuzey ışıkları.
// Kuzey ışıkları: kumaş gibi katlanan perdeler. Alt kenar kıvrımlı bir şerittir, ışınlar o kıvrımı
// izler, üstte düzensiz boylarla söner. Perdeler yana kayar, kümeler bir yerde söner başka yerde doğar.
// Müzik: her vuruşta perdenin bir noktasından iki yana yayılan bir parlama dalgası; müziğin genel
// enerjisi perdeleri biraz daha parlak ve hızlı yapar.
// Bu katman yarım çözünürlükte çizilir ve büyütülür (yumuşak bir katman, fark edilmez).
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;      // saniye (hız ayarıyla ölçeklenmiş)
    float enerji;    // 0..1, müziğin yavaş değişen genel enerjisi
    float nabiz;     // 0..1, son vuruştan beri sönen darbe
    float nabizX;    // darbe dalgasının başladığı yer (genişlik birimi, 0..aspect)
    float nabizYas;  // son vuruştan beri geçen süre (sn)
    float aspect;    // genişlik / yükseklik
    float gece;      // 0 gündüz .. 1 gece
    float bulut;     // 0..1
    float aurora;    // kuzey ışığı parlaklığı
    float stars;     // yıldız miktarı 0..1
    float parlak;    // genel parlaklık
    float aurT;      // v7: kuzey ışıklarının saati (ninni modunda yavaş akar)
    float yazK;      // v8: yaz: gündüz gökyüzü biraz daha mavi
    vec4 kay;        // kilit ekranı zoom'u: ekrandaki kayma (x, y) ve büyütme; durağan: (0, 0, 1, 1)
};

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
float fbm(vec2 p) {
    float s = 0.0, a = 0.5;
    for (int i = 0; i < 5; i++) { s += a * n2(p); p = p * 2.03 + vec2(1.7, 9.2); a *= 0.5; }
    return s;
}

vec3 gokRengi(float y) {
    vec3 nTop = vec3(0.118, 0.133, 0.169);
    vec3 nHor = vec3(0.231, 0.259, 0.322);
    vec3 dTop = mix(vec3(0.369, 0.506, 0.675), vec3(0.33, 0.53, 0.76), yazK);
    vec3 dHor = mix(vec3(0.847, 0.871, 0.914), vec3(0.80, 0.87, 0.93), yazK);
    float k = smoothstep(0.0, 0.66, y);
    vec3 night = mix(nTop, nHor, k * k);
    vec3 day = mix(dTop, dHor, k * k);
    vec3 c = mix(day, night, gece);
    float tw = clamp(1.0 - abs(gece * 2.0 - 1.0), 0.0, 1.0);
    vec3 warm = mix(vec3(0.706, 0.557, 0.678), vec3(0.922, 0.796, 0.545), smoothstep(0.40, 0.66, y));
    c = mix(c, warm, tw * 0.55 * smoothstep(0.22, 0.66, y));
    vec3 gri = mix(vec3(0.70, 0.73, 0.78), vec3(0.20, 0.22, 0.27), gece);
    return mix(c, gri, bulut * 0.40);
}

// Tek bir perde. x: genişlik birimi, y: yukarı pozitif (0 alt, 1 üst). k: perde sırası (0 en önde).
// v3: perdenin alt kenarı ekran boyunca büyük bir S çizer (yılan gibi kıvrılan bir kurdele), ışınlar o
// kenardan yükselir ve ekranın üstüne varmadan yumuşakça söner; hiçbir yerde kesik görünmez.
float perde(float x, float y, float k, float T, out float yuk) {
    // katlanma: perdenin kendi koordinatı s, ekran x'ine göre sıkışıp açılır (kumaş kıvrımı)
    float a1 = 1.9 + k * 0.35, a2 = 4.6 - k * 0.6;
    float f1 = x * a1 + T * (0.13 + 0.03 * k) + k * 4.0;
    float f2 = x * a2 - T * (0.19 - 0.03 * k) + k * 1.7;
    float s = x + 0.55 * sin(f1) / a1 + 0.30 * sin(f2) / a2 + T * (0.010 + 0.005 * k);
    float dsdx = 1.0 + 0.55 * cos(f1) + 0.30 * cos(f2);
    float kivrim = clamp(abs(dsdx), 0.25, 2.0);

    // büyük kıvrımlı alt kenar
    float taban = 0.565 + k * 0.055
        + (0.095 - 0.015 * k) * sin(s * 2.35 + T * 0.035 + k * 2.1)
        + 0.040 * sin(s * 5.1 - T * 0.06 + k * 1.3)
        + 0.012 * sin(s * 12.0 + T * 0.18 + k)
        + 0.050 * (vnoise(s * 1.4 + k * 9.0 + T * 0.02) - 0.5)
        - 0.060 * exp(-pow((x / aspect - 0.56) / 0.22, 2.0));     // ortadaki vadiye doğru sarkar

    // vuruş dalgası: başladığı noktadan iki yana yayılır
    float dalga = nabiz * exp(-pow((abs(x - nabizX) - nabizYas * 0.75) / 0.18, 2.0));
    taban -= 0.016 * dalga;

    float d = y - taban;
    // ışınlar: perdeyle birlikte katlanır, hafifçe eğik, yumuşak (keskin çubuk değil)
    float sr = s + d * 0.08 + 0.006 * sin(y * 22.0 + T * 0.9 + k * 3.0);
    float r = vnoise(sr * 17.0 + k * 7.0 + T * 0.12) * 0.6 + vnoise(sr * 43.0 - T * 0.2 + k * 3.0) * 0.4;
    float isin = 0.40 + 0.95 * r * r;

    float boy = (0.13 + 0.035 * k) * (0.60 + 0.80 * vnoise(sr * 6.0 + k * 3.0 + T * 0.04)) * (1.0 + 0.30 * nabiz + 0.15 * enerji);
    float alt = smoothstep(-0.026, 0.006, d);
    float gov = exp(-max(d, 0.0) / boy) + 0.15 * exp(-max(d, 0.0) / (boy * 2.4));
    float etek = 0.60 * (1.0 - 0.30 * k) * exp(-abs(d - 0.005) / 0.012);   // alttaki parlak şerit
    float c = alt * (gov * isin + etek * (0.55 + 0.45 * r));

    // kümeler: perdenin parçaları yavaşça söner, başka yerde doğar (hiçbir zaman tamamen kaybolmaz)
    float kume = n2(vec2(s * 0.85 + k * 5.0, T * 0.014 + k * 3.7));
    c *= 0.22 + 0.78 * smoothstep(0.28, 0.72, kume);
    c *= 0.60 + 0.40 * kivrim;
    c *= 1.0 + 1.0 * dalga + 0.25 * nabiz + 0.25 * enerji;
    // ekranın üst kenarına varmadan söner
    c *= smoothstep(1.0, 0.80, y);

    yuk = clamp(d / (boy * 1.8), 0.0, 1.0);
    return c;
}

void main() {
    vec2 uv = (qt_TexCoord0 - kay.xy) / kay.zw;
    float x = uv.x * aspect;
    float y = 1.0 - uv.y;
    vec3 col = gokRengi(uv.y);

    // ---- yıldızlar ----
    float st = 0.0;
    if (stars > 0.0) {
        vec2 g = vec2(x, uv.y) * 90.0;
        vec2 cell = floor(g);
        float hs = h2(cell);
        if (hs > 0.982) {
            vec2 f = fract(g) - 0.5 - (vec2(h2(cell + 3.1), h2(cell + 7.7)) - 0.5) * 0.6;
            float s = smoothstep(0.20, 0.0, length(f));
            float tw = 0.65 + 0.35 * sin(time * (0.3 + hs * 1.5) + hs * 50.0);
            st += s * tw;
        }
        vec2 g2 = vec2(x, uv.y) * 170.0;
        vec2 c2 = floor(g2);
        float hs2 = h2(c2 + 11.0);
        if (hs2 > 0.988) {
            vec2 f2 = fract(g2) - 0.5;
            st += 0.45 * smoothstep(0.22, 0.0, length(f2));
        }
        st *= stars * smoothstep(0.30, 0.62, y);
    }


    // ---- v7: Samanyolu ----
    // Sol alttan sağ üste uzanan soluk bir kuşak: ortası buz mavisi, kenarları leylak; içinden geçen
    // koyu toz bantları ve kuşağın içinde sık, sönük yıldızlar. Yalnızca gece ve gökyüzü açıkken.
    vec3 mwc = vec3(0.0);
    float mwYildiz = 0.0;
    float mwK = smoothstep(0.55, 0.92, stars) * smoothstep(0.36, 0.62, y);
    if (mwK > 0.001) {
        vec2 p0 = vec2(0.10 * aspect, 0.40);
        vec2 yonu = normalize(vec2(0.78 * aspect, 0.62));
        vec2 nrm = vec2(-yonu.y, yonu.x);
        vec2 q = vec2(x, y) - p0;
        float boy = dot(q, yonu);                         // kuşak boyunca
        float en = dot(q, nrm);                           // kuşağa dik
        en += 0.020 * sin(boy * 3.1 + 1.3) + 0.012 * sin(boy * 7.3);   // hafifçe kıvrılır
        float gen = 0.075 + 0.025 * sin(boy * 2.2 + 0.7);
        float kus = exp(-pow(en / gen, 2.0));
        float bulutlu = fbm(vec2(boy * 6.0, en * 18.0) + 3.0);          // yıldız bulutları
        float toz = fbm(vec2(boy * 9.0 + 11.0, en * 34.0));              // toz bantları
        float rift = exp(-pow((en - 0.010 * sin(boy * 5.0)) / (0.016 + 0.010 * n2(vec2(boy * 4.0, 1.0))), 2.0));
        float koyu = clamp(0.55 * rift * smoothstep(0.35, 0.65, toz) + 0.35 * smoothstep(0.55, 0.80, toz) * kus, 0.0, 0.85);
        float parla = kus * (0.45 + 0.85 * bulutlu * bulutlu) * (1.0 - koyu);
        parla *= smoothstep(-0.05, 0.15, boy) * smoothstep(1.55, 1.05, boy);
        vec3 buz = vec3(0.533, 0.753, 0.816);   // #88c0d0
        vec3 lila = vec3(0.706, 0.557, 0.678);  // #b48ead
        vec3 ak = vec3(0.86, 0.90, 0.95);
        vec3 renk = mix(lila, buz, smoothstep(0.25, 0.85, kus));
        renk = mix(renk, ak, 0.35 * smoothstep(0.75, 1.0, kus) * bulutlu);
        mwc = renk * parla * 0.14 * mwK;
        // kuşağın içinde sık, sönük yıldız tozu
        vec2 g3 = vec2(x, uv.y) * 260.0;
        vec2 c3 = floor(g3);
        float hs3 = h2(c3 + 37.0);
        if (hs3 > 1.0 - 0.050 * kus * (1.0 - koyu)) {
            vec2 f3 = fract(g3) - 0.5;
            mwYildiz = 0.55 * smoothstep(0.30, 0.0, length(f3)) * mwK;
        }
    }

    // ---- kuzey ışıkları ----
    vec3 acol = vec3(0.0);
    float aa = 0.0;
    if (aurora > 0.001) {
        vec3 etekC = vec3(0.78, 0.96, 0.80);      // alt şerit: neredeyse beyaz yeşil
        vec3 yesil = vec3(0.56, 0.86, 0.62);      // gövde
        vec3 turkuaz = vec3(0.533, 0.753, 0.816); // #88c0d0
        vec3 mor = vec3(0.706, 0.557, 0.678);     // #b48ead
        vec3 csum = vec3(0.0);
        float wsum = 0.0;
        for (int i = 0; i < 3; i++) {
            float k = float(i);
            float yuk;
            float c = perde(x, y, k, aurT, yuk);
            vec3 cc = mix(etekC, yesil, smoothstep(0.0, 0.10, yuk));
            cc = mix(cc, turkuaz, smoothstep(0.30, 0.70, yuk));
            cc = mix(cc, mor, smoothstep(0.60, 1.0, yuk) * (0.7 + 0.3 * nabiz));
            float w = c * (1.0 - k * 0.24);
            csum += cc * w;
            wsum += w;
        }
        // ufka yakın hafif genel parıltı
        float sis = 0.05 * exp(-pow((y - 0.52) / 0.12, 2.0)) * (0.6 + 0.4 * n2(vec2(x * 0.8, aurT * 0.02)));
        csum += yesil * sis;
        wsum += sis;
        aa = clamp(wsum * aurora * 0.62, 0.0, 1.0);
        acol = wsum > 0.0001 ? csum / wsum : vec3(0.0);
    }

    // ---- bulutlar ----
    float ca = 0.0;
    vec3 ccol = vec3(0.0);
    if (bulut > 0.03) {
        vec2 q = vec2(x * 1.1 + time * 0.010, uv.y * 3.2);
        float n = fbm(q);
        float esik = 1.0 - bulut * 0.85;
        ca = smoothstep(esik - 0.22, esik + 0.18, n) * smoothstep(0.02, 0.25, uv.y) * 0.92;
        float sh = fbm(q * 1.7 + 4.0);
        vec3 gun = mix(vec3(0.76, 0.80, 0.86), vec3(0.93, 0.94, 0.96), sh);
        vec3 gec = mix(vec3(0.20, 0.22, 0.27), vec3(0.30, 0.34, 0.41), sh);
        ccol = mix(gun, gec, gece);
    }

    col += mwc * (1.0 - aa * 0.75);
    col += vec3(0.93, 0.94, 0.96) * (st + mwYildiz) * (1.0 - aa * 0.6);
    col += acol * aa * 0.95;
    col = mix(col, ccol, ca);
    fragColor = vec4(col * parlak, 1.0) * qt_Opacity;
}
