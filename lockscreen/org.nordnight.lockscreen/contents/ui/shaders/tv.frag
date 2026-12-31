#version 440
// Tüplü televizyonun camı: yayın (320x240) ekranın odadaki dört köşesine perspektifle oturur; bombeli cam,
// tarama çizgileri, karlanma, açılırken ortadan yayılan çizgi, kapanırken küçülen nokta.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 k01; vec4 k23;     // köşeler, kutunun içinde 0..1: sol üst, sağ üst / sağ alt, sol alt
    float ac;               // 0 kapalı .. 1 açık
    float kar;              // karlanma 0..1
    float t;
    float boy;              // ekranın piksel yüksekliği (tarama çizgisi ona göre kaybolur)
    float guc;
};
layout(binding = 1) uniform sampler2D yayin;
#include "ortak.glsl"
// birim kare -> dörtgen dönüşümünün tersi
vec2 geri(vec2 p) {
    vec2 a = k01.xy, b = k01.zw, c = k23.xy, d = k23.zw;
    vec2 s = a - b + c - d, d1 = b - c, d2 = d - c; float D = d1.x * d2.y - d2.x * d1.y;
    float g = (s.x * d2.y - d2.x * s.y) / D, h = (d1.x * s.y - s.x * d1.y) / D;
    mat3 M = mat3(b.x - a.x + g * b.x, b.y - a.y + g * b.y, g, d.x - a.x + h * d.x, d.y - a.y + h * d.y, h, a.x, a.y, 1.0);
    vec3 q = inverse(M) * vec3(p, 1.0); return q.xy / q.z;
}
void main() {
    vec2 q = geri(qt_TexCoord0), c = q * 2.0 - 1.0;
    // yuvarlak köşeli ekran (cam yastığının biçimi)
    vec2 e = pow(abs(c), vec2(7.0)); float s = pow(e.x + e.y, 1.0 / 7.0), pk = fwidth(s) + 1e-5;
    float m = 1.0 - smoothstep(0.985 - pk, 0.985 + pk, s);
    if (m < 0.002) { fragColor = vec4(0.0); return; }
    vec2 b = c * (1.0 + 0.055 * vec2(c.y * c.y, c.x * c.x));        // tüpün bombesi
    // açılış: önce yatay ince çizgi, sonra dikey açılır
    float dy = smoothstep(0.30, 0.95, ac), dx = smoothstep(0.0, 0.35, ac);
    vec2 z = vec2(b.x / max(dx, 0.02), b.y / max(dy, 0.012));
    float ic = step(abs(z.x), 1.0) * smoothstep(1.02, 0.98, abs(z.y));
    float sat = floor((z.y * 0.5 + 0.5) * 240.0), kn = floor(t * 24.0);
    float ky = (h2(vec2(sat, kn)) - 0.5) * 0.035 * kar + 0.02 * kar * sin(z.y * 7.0 + t * 9.0);
    vec2 u = vec2(z.x * 0.5 + 0.5 + ky, z.y * 0.5 + 0.5);
    vec3 r = dogrusal(vec3(texture(yayin, u + vec2(0.0022, 0.0)).r, texture(yayin, u).g, texture(yayin, u - vec2(0.0022, 0.0)).b));
    float gr = h2(vec2(floor(u.x * 200.0) + kn * 17.0, sat + kn * 5.0)); r = mix(r, vec3(gr * gr * 0.75), smoothstep(0.0, 0.85, kar) * 0.93);
    r += (gr - 0.5) * 0.030;
    float tar = 1.0 - 0.22 * smoothstep(300.0, 620.0, boy) * (0.5 + 0.5 * cos((z.y * 0.5 + 0.5) * 240.0 * 6.28318));
    float serit = 1.0 + 0.05 * smoothstep(0.35, 0.0, abs(fract(z.y * 0.5 - t * 0.11) - 0.5));
    float v = 1.0 - 0.42 * dot(c, c) * 0.5;
    r *= tar * serit * v * mix(3.2, 1.0, dy);
    vec3 o = r * ic * smoothstep(0.0, 0.06, ac) * guc * 1.25;
    o += vec3(0.010, 0.013, 0.016) * ac;                                // camın kendi parıltısı
    vec3 y = tonla(o); float a = m * clamp(max(ic * smoothstep(0.0, 0.06, ac), 0.35 * ac), 0.0, 1.0);
    fragColor = vec4(y * a, a) * qt_Opacity;
}
