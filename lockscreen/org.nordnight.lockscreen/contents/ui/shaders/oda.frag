#version 440
// Kulübenin içi. Altı ayrı ışığın önceden hesaplanmış resmi (ateş sol, ateş sağ, gaz lambası, ay, gün,
// güneş) burada canlı karışır: ateş titreyince ağırlık iki alev arasında kayar, gölgeler oynar.
// Adamın ve kedinin gölgesi derinlik haritasıyla gerçekten düşer: her noktadan ateşe bakılır, arada
// siluet varsa o nokta ateşten ışık almaz.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float iA; float iB; float iL; float iAy; float iGun; float iGunes;   // ışık şiddetleri
    float yay;        // açılış: ateşin ışığı odaya yayılırken ulaştığı uzaklık (metre); 99: her yer
    float perde;      // 0 kapalı .. 1 açık (gün ışığını ve güneşi kısar)
    float t;
    vec4 kibrit;      // kibritin/elde gezen küçük ışığın yeri (x, y, derinlik) ve şiddeti
    vec4 kibritR;     // rengi
    vec4 s1;          // adamın silueti: sol, üst (metre), genişlik, yükseklik
    vec4 s2;          // kedinin silueti
    vec4 sd;          // siluet derinlikleri (adam, kedi), görünürlük (adam, kedi)
    vec4 y1; vec4 y2; // yerdeki yumuşak temas gölgesi: x, derinlik, yarı en, koyuluk
    float karartma;   // genel (1 normal)
    vec4 karY;        // fırtınada kapıdan giren kar: miktar, kar mı (1) su mu (0)
    vec4 tvR;         // televizyonun odaya vuran ışığı: renk, şiddet
};
layout(binding = 1) uniform sampler2D tA;
layout(binding = 2) uniform sampler2D tB;
layout(binding = 3) uniform sampler2D tL;
layout(binding = 4) uniform sampler2D tAy;
layout(binding = 5) uniform sampler2D tGun;
layout(binding = 6) uniform sampler2D tGunes;
layout(binding = 7) uniform sampler2D derin;
layout(binding = 8) uniform sampler2D siluet1;
layout(binding = 9) uniform sampler2D siluet2;
layout(binding = 10) uniform sampler2D tTv;
#include "ortak.glsl"
const vec3 LA = vec3(2.341, 0.52, 7.215);   // iki alev noktası (isiklar.py ile aynı)
const vec3 LB = vec3(2.600, 0.74, 6.961);
const vec3 LT = vec3(2.32, 1.92, 7.04);     // televizyonun ekranı
const vec3 LL = vec3(-1.67, 0.93, 6.58);    // gaz lambası

float al1(vec2 q) { return (q.x < 0.0 || q.x > 1.0 || q.y < 0.0 || q.y > 1.0) ? 0.0 : texture(siluet1, q).a; }
float al2(vec2 q) { return (q.x < 0.0 || q.x > 1.0 || q.y < 0.0 || q.y > 1.0) ? 0.0 : texture(siluet2, q).a; }
float golge(vec3 P, vec3 L) {
    float g = 0.0;
    if (sd.z > 0.01) {
        float k = (sd.x - P.z) / (L.z - P.z);
        if (k > 0.015 && k < 0.97) {
            vec3 Q = P + (L - P) * k; vec2 q = vec2((Q.x - s1.x) / s1.z, (s1.y - Q.y) / s1.w);
            float r = 0.010 + 0.10 * k; vec2 e = r / s1.zw;
            g = max(g, sd.z * (al1(q) * 0.28 + (al1(q + vec2(e.x, 0.0)) + al1(q - vec2(e.x, 0.0)) + al1(q + vec2(0.0, e.y)) + al1(q - vec2(0.0, e.y))) * 0.12 + (al1(q + e * 0.7) + al1(q - e * 0.7) + al1(q + vec2(e.x, -e.y) * 0.7) + al1(q + vec2(-e.x, e.y) * 0.7)) * 0.06));
        }
    }
    if (sd.w > 0.01) {
        float k = (sd.y - P.z) / (L.z - P.z);
        if (k > 0.015 && k < 0.97) {
            vec3 Q = P + (L - P) * k; vec2 q = vec2((Q.x - s2.x) / s2.z, (s2.y - Q.y) / s2.w);
            vec2 e = (0.008 + 0.07 * k) / s2.zw;
            g = max(g, sd.w * (al2(q) * 0.36 + (al2(q + vec2(e.x, 0.0)) + al2(q - vec2(e.x, 0.0)) + al2(q + vec2(0.0, e.y)) + al2(q - vec2(0.0, e.y))) * 0.16));
        }
    }
    return 1.0 - g * 0.80;
}
void main() {
    vec2 uv = qt_TexCoord0;
    float d = derinCoz(texture(derin, uv));
    vec3 P = dunya(uv, d);
    vec3 c = vec3(0.0);
    if (iA + iB > 0.001) {
        float r = distance(P, vec3(2.50, 0.50, 7.2));
        float ac = yay > 50.0 ? 1.0 : smoothstep(yay, yay * 0.45, r);
        if (ac > 0.001) {
            vec3 a = coz(texture(tA, uv).rgb) * iA * golge(P, LA) + coz(texture(tB, uv).rgb) * iB * golge(P, LB);
            c += a * ac * vec3(1.05, 0.80, 0.56);
        }
    }
    if (iL > 0.001) c += coz(texture(tL, uv).rgb) * iL * golge(P, LL);
    if (tvR.a > 0.001) c += coz(texture(tTv, uv).rgb) * tvR.rgb * tvR.a * golge(P, LT);
    if (iAy > 0.001) c += coz(texture(tAy, uv).rgb) * iAy;
    float pg = 0.10 + 0.90 * perde;
    if (iGun > 0.001) c += coz(texture(tGun, uv).rgb) * iGun * pg * vec3(1.06, 1.0, 0.90);
    if (iGunes > 0.001) c += coz(texture(tGunes, uv).rgb) * iGunes * smoothstep(0.0, 1.0, perde) * vec3(1.05, 0.94, 0.76);
    // elde gezen küçük ışık: malzeme rengi olarak ateş resimlerinin rengi yerine sıcak bir tahmin
    if (kibrit.w > 0.001) {
        vec3 fark = kibrit.xyz - P; float u2 = dot(fark, fark);
        vec3 alb = coz(texture(tA, uv).rgb) * 0.5 + coz(texture(tB, uv).rgb) * 0.5 + coz(texture(tAy, uv).rgb) * vec3(1.5, 1.1, 0.8); float m = max(max(alb.r, alb.g), alb.b); alb = alb / (sqrt(max(m, 0.0004)) + 0.02) * 0.55;
        c += alb * kibritR.rgb * kibrit.w / (0.03 + u2 * 6.0) * exp(-u2 * 0.9);
    }
    if (karY.x > 0.003 && P.y < 0.05 && P.z > 5.6) {      // kapının önünde yelpaze gibi yayılan kar; erirken yama yama çekilir
        vec2 k = vec2(P.x - 1.50, 8.55 - P.z); float ac = atan(k.x + 0.35 * k.y, k.y), r = length(k * vec2(0.85, 1.0));
        float n = n2(P.xz * vec2(5.0, 7.0)) * 0.55 + n2(P.xz * 17.0) * 0.30 + n2(P.xz * 47.0) * 0.15;
        float m = smoothstep(0.0, 0.16, karY.x * 1.75 - r * 0.62 - abs(ac) * 0.42 - (n - 0.35) * 0.85);
        float L = dot(c, vec3(0.45, 0.4, 0.15)); vec3 kr = mix(c, vec3(L) * vec3(1.05, 1.02, 1.08), 0.65) * (5.2 + 1.2 * n);
        c = mix(c, mix(c * 0.45, kr, karY.y), m * mix(0.8, 0.94, karY.y));
    }
    // temas gölgeleri
    if (P.y < 0.07 + 0.70 * step(0.5, y2.w - 1.0)) {
        vec2 a = vec2((P.x - y1.x) / y1.z, (P.z - y1.y) / (y1.z * 0.55)); if (P.y < 0.07) c *= 1.0 - y1.w * exp(-dot(a, a) * 1.6);
        float gu = fract(y2.w); vec2 b = vec2((P.x - y2.x) / y2.z, (P.z - y2.y) / (y2.z * 0.6)); c *= 1.0 - gu * exp(-dot(b, b) * 1.6);
    }
    c *= karartma;
    vec3 o = tonla(c);
    o += (h2(uv * vec2(3840.0, 2160.0) + floor(t * 12.0)) - 0.5) / 255.0;
    fragColor = vec4(o, 1.0) * qt_Opacity;
}
