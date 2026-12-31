#version 440
// Pencerenin camı: dışarısı, ateşin camdaki yansıması, soğuk köşelerde buz çiçekleri, ayının nefesi.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix; float qt_Opacity;
    vec4 yerE; float buz; float bugu; vec2 buguY; float buguR; float ates; float gece; float en; float t;
};
layout(binding = 1) uniform sampler2D dis;
layout(binding = 2) uniform sampler2D on;       // camın hemen dışındakiler (sincap, ayı)
layout(binding = 3) uniform sampler2D delik;
#include "ortak.glsl"
void main() {
    vec2 uv = qt_TexCoord0; float a = texture(delik, uv).r;
    if (a < 0.004) { fragColor = vec4(0.0); return; }
    vec3 c = texture(dis, uv).rgb * mix(1.05, 1.0, gece); vec4 o = texture(on, uv); c = c * (1.0 - o.a) + o.rgb;
    // buğu: burnun çevresinde yuvarlak, kenarı pürüzlü
    vec2 q = (uv - buguY) * vec2(en, 1.0); float n = n2(uv * vec2(en, 1.0) * 26.0) * 0.5 + n2(uv * vec2(en, 1.0) * 70.0) * 0.5;
    float b = bugu * smoothstep(buguR, buguR * 0.35, length(q) + (n - 0.5) * 0.05);
    c = mix(c, mix(vec3(0.80, 0.84, 0.90), vec3(0.34, 0.38, 0.47), gece), b * 0.82);
    // buz çiçekleri: her camın alt köşelerinde
    if (buz > 0.01) {
        vec2 g = vec2(fract(uv.x * 4.0), uv.y < 0.37 ? uv.y / 0.37 : (uv.y - 0.37) / 0.63); float k = min(g.x, 1.0 - g.x) * 1.5 + (1.0 - g.y) * 1.35;
        float f = n2(uv * vec2(en, 1.0) * 34.0) * 0.6 + n2(uv * vec2(en, 1.0) * 95.0) * 0.4; float z = smoothstep(0.52, 0.10, k + f * 0.38) * buz;
        c = mix(c, mix(vec3(0.90, 0.94, 0.99), vec3(0.42, 0.49, 0.62), gece), z * (0.35 + 0.55 * f));
    }
    // içerideki ateşin camdaki soluk yansıması
    vec2 r = (uv - vec2(0.80, 0.80)) * vec2(1.0, 1.3); c += vec3(1.0, 0.48, 0.18) * ates * gece * (0.10 * exp(-dot(r, r) * 26.0) + 0.030 * exp(-dot(r, r) * 5.0));
    fragColor = vec4(c, 1.0) * a * qt_Opacity;
}
