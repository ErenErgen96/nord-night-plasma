#version 440
// Şömine kanalının çizgi film alevi
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float t; };
#include "ortak.glsl"
void main() {
    vec2 p = vec2(qt_TexCoord0.x * 2.0 - 1.0, 1.0 - qt_TexCoord0.y);
    float n = n2(vec2(p.x * 3.2 + 9.0, p.y * 3.0 - t * 2.4)) * 0.65 + n2(vec2(p.x * 7.0, p.y * 6.0 - t * 4.1)) * 0.35;
    float w = p.x + (n - 0.5) * 0.55 * p.y + 0.10 * sin(t * 2.3 + p.y * 4.0) * p.y;
    float boy = (0.62 + 0.30 * cos(w * 2.6) + 0.16 * sin(w * 9.0 + t * 3.0)) * (1.0 - 0.55 * w * w) * (0.72 + 0.55 * n);
    float f = boy - p.y; f *= smoothstep(1.0, 0.72, abs(p.x)) ;
    float a = smoothstep(0.0, 0.05, f);
    vec3 c = mix(vec3(0.86, 0.20, 0.06), vec3(1.0, 0.52, 0.12), smoothstep(0.08, 0.20, f)); c = mix(c, vec3(1.0, 0.82, 0.32), smoothstep(0.26, 0.38, f)); c = mix(c, vec3(1.0, 0.96, 0.76), smoothstep(0.50, 0.62, f));
    fragColor = vec4(c * a, a) * qt_Opacity;
}
