#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; vec4 bolge; vec2 krk; float rA; float rB; float rL; float rAy; float rGun; float rGunes; };
layout(binding = 1) uniform sampler2D tA;
layout(binding = 2) uniform sampler2D tB;
layout(binding = 3) uniform sampler2D tL;
layout(binding = 4) uniform sampler2D tAy;
layout(binding = 5) uniform sampler2D tGun;
layout(binding = 6) uniform sampler2D tGunes;
layout(binding = 7) uniform sampler2D maske;     // R: 1 dolu, 0 delik (açık kapıdan dışarısı)
#include "ortak.glsl"
void main() {
    vec2 q = qt_TexCoord0; vec2 uv = vec2((q.x + krk.x) / krk.y, q.y); vec3 c = vec3(0.0);
    if (rA + rB > 0.001) c += (coz(texture(tA, uv).rgb) * rA + coz(texture(tB, uv).rgb) * rB) * vec3(1.05, 0.80, 0.56);
    if (rL > 0.001) c += coz(texture(tL, uv).rgb) * rL;
    if (rAy > 0.001) c += coz(texture(tAy, uv).rgb) * rAy;
    if (rGun > 0.001) c += coz(texture(tGun, uv).rgb) * rGun * vec3(1.06, 1.0, 0.90);
    if (rGunes > 0.001) c += coz(texture(tGunes, uv).rgb) * rGunes * vec3(1.05, 0.94, 0.76);
    vec2 k = smoothstep(vec2(0.0), vec2(0.05, 0.02), q) * smoothstep(vec2(1.0), vec2(0.95, 0.98), q);
    fragColor = vec4(tonla(c), 1.0) * texture(maske, uv).r * k.x * k.y * qt_Opacity;
}
