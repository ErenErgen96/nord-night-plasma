#version 440
// Nord Gece v7: göl, iki parça hâlinde.
// - TABAN (tanımsız UST): gölün tamamı; gökyüzünü ve karayı ters çevirip yansıtır. Kulübenin hayatını
//   ve ışık şeritlerini içermez, bu yüzden önbelleğe alınabilir: yalnızca sahnenin yavaş saati
//   ilerleyince (müzik yokken saniyede 8 kez) yeniden çizilir.
// - UST tanımlıysa: kulübenin önündeki küçük dikdörtgen. Kulübedeki hayatın (adam, pencereler, duman,
//   kedi) yansımasını, pencere ışığının ve ateşin suda bıraktığı şeritleri çizer. Her karede çizilir
//   ama ekranın küçük bir parçasıdır. Tabanla aynı dalga ve aynı saatle hesaplanır; kenarlarda iz kalmaz.
// BASIT tanımlıysa textureLod kullanılmaz (desteklemeyen kartlar için bulanıksız yedek).
// Yansıma kıyıdan uzaklaştıkça bulanıklaşır ve yatay şeritlere kırılır. Müzikte her vuruşta su
// biraz daha kıpırdar.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float enerji;   // 0..1, müziğin yavaş değişen enerjisi
    float nabiz;    // 0..1, son vuruştan beri sönen darbe
    float aspect;   // ekranın genişlik / yüksekliği
    vec4 alan;      // bu öğenin ekrandaki dikdörtgeni (x, y, gen, yük; 0..1)
    float yM;       // ayna çizgisi (kıyı)
    float gece;
    float parlak;
    float parca;    // v8: baharda gölde yüzen buz parçaları (0..1)
    float yazK;     // v8: yaz (su biraz daha mavi-yeşil, berrak)
#ifdef UST
    float glow;     // pencere ışığı 0..1
    vec2 win;       // pencerenin ekran konumu (0..1)
    vec4 hayatR;    // hayat katmanlarının ekrandaki dikdörtgeni (x, y, gen, yük; 0..1)
    vec2 ates;      // ateş çukurunun ekran konumu (0..1)
    float atesIsik; // ateşin (mangal, kamp ateşi) suya düşen parıltısı 0..1
#endif
};
layout(binding = 1) uniform sampler2D gokTex;
layout(binding = 2) uniform sampler2D karaTex;
#ifdef UST
layout(binding = 3) uniform sampler2D hayatTex;      // önde duranlar (adam, kedi, eşyalar)
layout(binding = 4) uniform sampler2D hayatArkaTex;  // kulübenin duvarındakiler (pencereler, kapı, duman)
#endif

// Rastgelelik: tamsayı permütasyonu (yalnız tam sayılarla, kesin işlem); her kartta aynı sonuç.
float perm(float x) { return mod((x * 34.0 + 1.0) * x, 289.0); }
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

#ifdef BASIT
#define AL(t, p, l) texture(t, p)
#else
#define AL(t, p, l) textureLod(t, p, l)
#endif

// Yansıyan renk (hayatsız). "bul": bulanıklık (mipmap düzeyi). Gökyüzü yarım çözünürlükte, bir düzey az.
vec3 yansitTaban(vec2 r, float bul) {
    r.y = clamp(r.y, 0.0, 1.0);
    vec3 gok = AL(gokTex, r, max(0.0, bul - 1.0)).rgb;
    vec4 kara = AL(karaTex, r, bul);
    return kara.rgb + gok * (1.0 - kara.a);
}
#ifdef UST
// hayatın iki katmanı (arkadaki duvar, öndekiler) aynı dikdörtgende; a: toplam örtü
vec4 hayatAl(vec2 r, float bul) {
    vec2 hp = (r - hayatR.xy) / hayatR.zw;
    if (hp.x <= 0.0 || hp.x >= 1.0 || hp.y <= 0.0 || hp.y >= 1.0) return vec4(0.0);
    vec4 a = AL(hayatArkaTex, hp, bul);
    vec4 o = AL(hayatTex, hp, bul);
    return o + a * (1.0 - o.a);
}
#endif

void main() {
    vec2 uv = qt_TexCoord0;
    float gy = alan.y + uv.y * alan.w;              // ekran koordinatı
    float gx = alan.x + uv.x * alan.z;
    float d = max(gy - yM, 0.0);                    // kıyıdan uzaklık
    float z = 1.0 / (d + 0.018);                    // perspektif: uzakta sık, yakında seyrek dalga

    // dalga: sessizken hafif, vuruşta belirgin ama sakin
    float amp = (0.0010 + 0.0040 * nabiz + 0.0015 * enerji) * (0.35 + d * 4.0);
    float w = sin(z * 1.10 + time * 0.85 + n2(vec2(gx * 6.0, z * 0.2)) * 3.0) * 0.6
            + sin(z * 2.70 - time * 1.20 + gx * aspect * 9.0) * 0.4;
    float satir = n2(vec2(gx * aspect * 1.6 + time * 0.03, z * 0.55)) - 0.5;
    float dx = amp * w + satir * (0.0008 + 0.0030 * d) * (1.0 + 1.5 * nabiz);
    float dy = amp * 0.6 * sin(z * 1.9 + time * 1.0);

    float ry = yM - d * 1.25 + dy;                  // ters çevrilmiş (hafif uzatılmış) yansıma
    float rx = gx + dx / aspect * 2.0;
    float bul = clamp(log2(1.0 + d * 75.0), 0.0, 5.0);
    float yay = (0.0005 + 0.006 * d) / aspect;
    vec2 r0 = vec2(rx, ry), r1 = vec2(rx - yay, ry), r2 = vec2(rx + yay, ry);
    vec3 b0 = yansitTaban(r0, bul), b1 = yansitTaban(r1, bul), b2 = yansitTaban(r2, bul);

    vec3 suG = vec3(0.369, 0.506, 0.675), suN = vec3(0.10, 0.115, 0.145);
    suG = mix(suG, vec3(0.30, 0.52, 0.62), yazK * 0.6);
    suN = mix(suN, vec3(0.085, 0.120, 0.135), yazK * 0.6);
    vec3 su = mix(suG, suN, gece);
    float kuv = mix(0.86, 0.58, smoothstep(0.0, 0.22, d));
    float cizgi = pow(n2(vec2(gx * aspect * 2.5 + time * 0.03, z * 1.6)), 8.0);
    vec3 parilti = vec3(0.85, 0.90, 0.95) * cizgi * mix(0.10, 0.06, gece) * (0.6 + nabiz * 1.2 + enerji * 0.4) * parlak;

    // v8: buz parçaları: gölün düzleminde (perspektifle) yavaşça sürüklenen, yassı beyaz adacıklar
    float buzA = 0.0;
    vec3 buzC = vec3(0.0);
    if (parca > 0.001) {
        float zd = 1.0 / (d + 0.016);
        vec2 dz = vec2((gx - 0.5) * aspect * zd * 0.55 + time * 0.012, zd * 0.36);
        float bn = n2(dz * 1.6) * 0.62 + n2(dz * 4.1 + 3.0) * 0.28 + n2(dz * 11.0 + 9.0) * 0.10;
        float esik = 1.0 - parca * 0.62;
        buzA = smoothstep(esik, esik + 0.03, bn) * smoothstep(0.0, 0.004, d);
        float kenarB = smoothstep(esik + 0.03, esik + 0.06, bn);
        buzC = mix(vec3(0.80, 0.85, 0.90), vec3(0.36, 0.41, 0.49), gece) * (0.86 + 0.14 * kenarB) * parlak;
    }
#ifndef UST
    vec3 refl = b0 * 0.50 + (b1 + b2) * 0.25;
    vec3 col = mix(su * parlak, refl * 0.90, kuv) + parilti;
    col = mix(col, buzC, buzA);
    fragColor = vec4(col, 1.0) * qt_Opacity;
#else
    vec4 h0 = hayatAl(r0, bul), h1 = hayatAl(r1, bul), h2v = hayatAl(r2, bul);
    vec3 reflH = (h0.rgb + b0 * (1.0 - h0.a)) * 0.50 + (h1.rgb + b1 * (1.0 - h1.a) + h2v.rgb + b2 * (1.0 - h2v.a)) * 0.25;
    float ha = h0.a * 0.50 + (h1.a + h2v.a) * 0.25;
    vec3 colH = mix(su * parlak, reflH * 0.90, kuv) + parilti;
    colH = mix(colH, buzC, buzA);
    float A = clamp(ha * 8.0, 0.0, 1.0) * (1.0 - buzA);   // hayat yoksa tabana karışır, iz kalmaz; buzun üstüne yansımaz

    vec3 isik = vec3(0.0);
    // pencere ışığının suda bıraktığı sıcak şerit
    if (glow > 0.001) {
        float wy = 2.0 * yM - win.y;
        float ux = (gx - win.x) * aspect;
        float span = gy - yM;
        float sw = 0.0040 + span * 0.022;
        float kirik = 0.55 + 0.45 * sin(z * 3.1 + time * 1.6 + n2(vec2(z, 2.0)) * 4.0);
        float g = exp(-abs(ux + dx * 3.0) / sw) * exp(-max(gy - wy, 0.0) / 0.05) * smoothstep(yM, yM + 0.01, gy);
        isik += vec3(0.922, 0.796, 0.545) * g * kirik * glow * 0.55 * parlak;
    }
    // ateş çukurunun (mangal, kamp ateşi) suda bıraktığı turuncu, titrek şerit
    if (atesIsik > 0.001) {
        float ay = 2.0 * yM - ates.y;
        float ax = (gx - ates.x) * aspect;
        float span2 = gy - yM;
        float aw = 0.0036 + span2 * 0.022;
        float titre = 0.50 + 0.30 * sin(time * 9.0 + z * 2.3) + 0.20 * sin(time * 15.0 + n2(vec2(z * 1.7, 5.0)) * 5.0);
        float kirik2 = 0.55 + 0.45 * sin(z * 3.4 + time * 2.1 + n2(vec2(z, 7.0)) * 4.0);
        float ga = exp(-abs(ax + dx * 3.0) / aw) * exp(-max(gy - ay, 0.0) / 0.045) * smoothstep(yM, yM + 0.008, gy);
        isik += vec3(1.0, 0.62, 0.28) * ga * kirik2 * titre * atesIsik * 1.05 * parlak;
    }
    // ön-çarpımlı: hayatın örttüğü yerde tabanın yerine geçer, ışıklar tabana eklenir
    fragColor = vec4(colH * A + isik, A) * qt_Opacity;
#endif
}
