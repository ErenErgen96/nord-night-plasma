#version 440
// Perde: iki kanat, açılınca kıvrımları sıkışarak yana toplanır. acik 0 kapalı, 1 açık.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix; float qt_Opacity;
    float acik; float t; float en; float ates; float gun; float ay; float lamba; float golgeK; vec2 golgeY; float titre;
};
#include "ortak.glsl"
void main() {
    vec2 uv = qt_TexCoord0; float sag = step(0.5, uv.x); float x = sag > 0.5 ? 1.0 - uv.x : uv.x;     // 0 dış kenar .. 0,5 orta
    float y = uv.y; float w = mix(0.503, 0.135 + 0.020 * sin(y * 2.6 + 0.4), acik);                     // kanadın eni
    w += 0.004 * sin(y * 9.0 + sag * 3.0) * acik + titre * 0.012 * sin(y * 7.0 - t * 9.0);
    float px = fwidth(uv.x) * 1.2, py = fwidth(uv.y) * 1.2;
    float s0 = clamp(x / w, 0.0, 1.0), fz = s0 * 5.0 * 6.2832 + sag * 1.7;
    float dk = 0.006 + 0.004 * sin(y * 5.0 + sag * 2.0) + 0.003 * sin(y * 13.0 + 1.0);                  // dış kenar düz bir çizgi değil
    float alt = 0.982 + 0.007 * sin(fz), ust = 0.012 + 0.006 * sin(fz * 1.0 + 1.2);                      // etek ve büzgü başı kıvrımla dalgalanır
    float a = smoothstep(w + px, w - px, x) * smoothstep(dk - px, dk + px, x) * smoothstep(alt + py, alt - py, y) * smoothstep(ust - py, ust + py, y);
    if (a < 0.004) { fragColor = vec4(0.0); return; }
    float s = clamp(x / w, 0.0, 1.0); float kat = 5.0;                                                    // kıvrım
    float f = s * kat * 6.2832 + sag * 1.7 + 0.5 * sin(y * 3.0 + s * 6.0) * (0.3 + y); float der = mix(0.42, 1.0, acik);
    float h = sin(f), nx = cos(f) * der * (sag > 0.5 ? -1.0 : 1.0); vec3 n = normalize(vec3(nx, 0.0, 0.75));
    // kumaş: krem keten, etekte iki kırmızı şerit ve küçük baklava motifleri
    vec3 k = vec3(0.70, 0.60, 0.46); float et = (y - 0.90) * 1.0; float u = fract(s * kat * 1.5);
    k = mix(k, vec3(0.46, 0.085, 0.075), smoothstep(0.004, 0.0, abs(y - 0.875) - 0.007)); k = mix(k, vec3(0.46, 0.085, 0.075), smoothstep(0.004, 0.0, abs(y - 0.945) - 0.007));
    k = mix(k, vec3(0.46, 0.085, 0.075), smoothstep(0.02, 0.0, abs(u - 0.5) * 0.5 + abs(y - 0.910) * 7.0 - 0.115));
    k *= 0.93 + 0.07 * sin(uv.x * en * 900.0) * sin(uv.y * 900.0);
    float ao = 0.36 + 0.64 * smoothstep(-1.0, 0.75, h); ao *= mix(1.0, 0.55, smoothstep(0.10, 0.0, y)) * mix(1.0, 0.72, smoothstep(0.75, 1.0, s) + smoothstep(0.18, 0.0, s)); ao *= 0.86 + 0.14 * smoothstep(0.02, 0.05, abs(y - 0.045));
    vec3 E = vec3(1.0, 0.56, 0.26) * ates * (0.55 + 0.45 * sag) * (1.0 + 0.5 * y) * (0.12 + 0.88 * max(0.0, dot(n, normalize(vec3(0.80, -0.25, 0.40))))) + vec3(1.0, 0.66, 0.34) * lamba * max(0.0, dot(n, normalize(vec3(-0.75, -0.1, 0.5)))) + vec3(0.42, 0.55, 0.85) * ay * 0.10;
    E += vec3(1.0, 0.95, 0.86) * gun * (0.20 + 0.18 * acik);
    // arkadan sızan ışık (kumaş ince): gündüz parlak, gece ay mavisi; arkada duran bir şeyin gölgesi
    float pen = smoothstep(0.045, 0.150, uv.x) * smoothstep(0.955, 0.850, uv.x) * smoothstep(0.045, 0.14, y) * smoothstep(0.90, 0.78, y);
    vec2 q = (uv - golgeY) * vec2(en, 1.0); float g1 = smoothstep(0.30, 0.22, length(q * vec2(1.0, 0.95))); g1 = max(g1, smoothstep(0.085, 0.06, length(q - vec2(-0.20, -0.22)))); g1 = max(g1, smoothstep(0.085, 0.06, length(q - vec2(0.20, -0.22)))); 
    vec3 T = (vec3(1.0, 0.93, 0.80) * gun * 1.5 + vec3(0.42, 0.55, 0.85) * ay * 0.22) * pen * (0.55 + 0.45 * smoothstep(0.8, -0.8, h)) * (1.0 - golgeK * g1 * 0.85);
    vec3 c = k * (E * ao + T);
    fragColor = vec4(tonla(c), 1.0) * a * qt_Opacity;
}
