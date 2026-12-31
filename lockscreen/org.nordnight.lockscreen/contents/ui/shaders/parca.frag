#version 440
layout(location = 0) in vec2 uv;
layout(location = 1) in vec2 yer;
layout(location = 2) in vec4 dnm;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 kare;
    float derinlik; float ters; float parlakE; float aynali;
    vec4 is1; vec4 rn1;      // ateş: yer (x, y, derinlik), şiddet; renk
    vec4 is2; vec4 rn2;      // gaz lambası
    vec4 is3; vec4 rn3;      // kibrit ya da elde gezen ışık
    vec4 ort;              // her yandan gelen loş ışık
    vec4 arka;             // pencereden arkadan gelen ışık (kenar ışığı)
    vec4 ust;              // öne vuran geniş ışık (gündüz)
};
layout(binding = 1) uniform sampler2D alb;
layout(binding = 2) uniform sampler2D nor;
#include "ortak.glsl"
vec3 isik(vec4 L, vec4 R, vec3 P, vec3 n, float tuy) {
    if (L.w < 0.001) return vec3(0.0);
    vec3 l = L.xyz - P; l.z = -l.z;                 // n.z kameraya doğru; derinlik kameradan uzağa
    float u = length(l); l /= max(u, 0.001);
    float dif = max(0.0, (dot(n, l) + 0.28) / 1.28); dif *= dif * 0.35 + 0.65;
    float kenar = pow(1.0 - clamp(n.z, 0.0, 1.0), 2.5) * max(0.0, dot(normalize(vec3(n.xy, 0.0) + 1e-4), normalize(vec3(l.xy, 0.0) + 1e-4)));
    return R.rgb * L.w / (0.35 + u * u) * (dif + kenar * (0.35 + tuy));
}
void main() {
    vec4 a = texture(alb, uv);
    if (a.a < 0.004) { fragColor = vec4(0.0); return; }
    vec3 al = dogrusal(a.rgb / a.a);
    vec4 nt = texture(nor, uv); vec3 n = nt.rgb / max(nt.a, 0.01) * 2.0 - 1.0;
    n = normalize(vec3(dnm.xy * n.x - dnm.zw * n.y, n.z + 0.02));
    vec3 P = vec3(kare.x + yer.x * kare.z, kare.y - yer.y * kare.w, derinlik);
    float koyu = 1.0 - smoothstep(0.02, 0.10, max(al.r, max(al.g, al.b)));     // kara tüy: kenarı ışığı tutar
    vec3 E = isik(is1, rn1, P, n, koyu * 2.0) + isik(is2, rn2, P, n, koyu * 2.0) + isik(is3, rn3, P, n, koyu);
    E += ort.rgb * (0.80 + 0.20 * n.y);
    float k = pow(1.0 - clamp(n.z, 0.0, 1.0), 2.2) * (0.55 + 0.45 * n.y);
    E += arka.rgb * k * (1.0 + koyu * 1.5);
    E += ust.rgb * max(0.0, dot(n, normalize(vec3(0.15, 0.45, 0.85))));
    vec3 c = al * E + E * koyu * k * 0.055;
    fragColor = vec4(tonla(c) * a.a, a.a) * qt_Opacity * parlakE;
}
