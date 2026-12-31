#version 440
// Ateş: yükselen gürültüyle eğilen birkaç alev dili, dipte korlar. guc 0..1 (0,15 altında köz).
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 yerE; vec2 px; float t; float guc; float kor; float derinlik; float ruzgar; float en;
};
layout(binding = 1) uniform sampler2D derin;
#include "ortak.glsl"
float fbm(vec2 p) { return n2(p) * 0.55 + n2(p * 2.1 + 7.0) * 0.28 + n2(p * 4.3 + 3.0) * 0.17; }
float dil(vec2 p, float x0, float gen, float boy, float faz) {
    float y = p.y / boy; if (y < -0.1 || y > 1.35) return 0.0;
    float egil = (fbm(vec2(faz * 7.0 + p.y * 2.6, t * 0.9 + faz)) - 0.5) * 0.60 * y + ruzgar * y * y * 0.4;
    float yk = clamp(y, 0.0, 1.0);
    float w = max(0.006, gen * (1.0 - pow(yk, 1.35)) * (0.50 + 0.80 * sqrt(clamp(y * 3.0 + 0.10, 0.0, 1.0))));
    float n = fbm(vec2(p.x * 6.5 + faz * 3.0, p.y * 3.6 - t * 2.3)) - 0.5;
    float d = abs(p.x - x0 - egil * boy) + n * 0.13 * (0.30 + y * 1.5);
    return smoothstep(w, w * 0.05, d) * smoothstep(1.20, 0.35, y + n * 1.0);
}
void main() {
    vec2 uv = qt_TexCoord0; vec2 p = vec2((uv.x - 0.5) * en, 1.0 - uv.y - 0.05);      // y: 0 dip, 1 üst
    float f = 0.0;
    if (guc > 0.004) {
        float b = 0.20 + 0.70 * guc;
        f = max(f, dil(p, -0.02, 0.30 * (0.35 + 0.65 * guc), b * (0.92 + 0.12 * sin(t * 2.3)), 1.0));
        if (guc > 0.25) { float k = smoothstep(0.25, 0.6, guc); f = max(f, k * dil(p, -0.25, 0.20, b * 0.66 * (0.9 + 0.2 * sin(t * 3.1 + 1.0)), 2.3)); f = max(f, k * dil(p, 0.23, 0.22, b * 0.74 * (0.9 + 0.2 * sin(t * 2.7 + 4.0)), 3.7)); f = max(f, k * 0.85 * dil(p, 0.40, 0.11, b * 0.42, 5.1)); f = max(f, k * 0.85 * dil(p, -0.42, 0.10, b * 0.38, 6.4)); }
    }
    // renk: içi sarı, orta turuncu, uç kızıl; dipte kütükler görünsün diye saydamlaşır
    float ic = clamp(f * 1.15 - p.y * 0.38 - 0.06, 0.0, 1.0);
    vec3 c = mix(vec3(0.72, 0.09, 0.02), vec3(1.0, 0.34, 0.05), smoothstep(0.02, 0.32, ic)); c = mix(c, vec3(1.0, 0.66, 0.20), smoothstep(0.30, 0.66, ic)); c = mix(c, vec3(1.0, 0.90, 0.60), smoothstep(0.68, 1.0, ic));
    float a = smoothstep(0.02, 0.42, f) * clamp(guc * 5.0, 0.0, 1.0) * (0.45 + 0.55 * smoothstep(0.02, 0.22, p.y));
    vec4 o = vec4(c * a, a * 0.80);
    // korlar: kütüklerin üstünde nefes alan kızıl çatlaklar
    float kr = pow(fbm(vec2(p.x * 15.0, p.y * 24.0)), 2.2) * 3.4 * (0.55 + 0.45 * fbm(vec2(p.x * 4.0 + 9.0, t * 0.35))) * smoothstep(0.34, 0.05, p.y) * smoothstep(0.62, 0.35, abs(p.x)) * kor;
    o.rgb += vec3(1.0, 0.27, 0.05) * clamp(kr, 0.0, 1.2);
    // hale
    o.rgb += vec3(1.0, 0.42, 0.13) * 0.26 * guc * exp(-dot(vec2(p.x, (p.y - 0.30)) * 2.1, vec2(p.x, (p.y - 0.30)) * 2.1));
    vec2 q = yerE.xy + uv * yerE.zw; float g = 0.0;
    g += step(derinlik, derinCoz(texture(derin, q + px * vec2(-0.6, -0.3)))); g += step(derinlik, derinCoz(texture(derin, q + px * vec2(0.6, 0.3)))); g += step(derinlik, derinCoz(texture(derin, q + px * vec2(-0.3, 0.6)))); g += step(derinlik, derinCoz(texture(derin, q + px * vec2(0.3, -0.6))));
    vec2 kn = smoothstep(vec2(0.0), vec2(0.05), uv) * smoothstep(vec2(1.0), vec2(0.95), uv);
    fragColor = o * g * 0.25 * kn.x * kn.y * qt_Opacity;
}
