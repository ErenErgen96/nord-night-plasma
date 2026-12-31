#version 440
// Gündüz pencereden giren ışık hüzmeleri: pencerenin gözlerinden yere inen soluk, tozlu şeritler.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float guc; float t; };
#include "ortak.glsl"
void main() {
    vec2 uv = qt_TexCoord0; float d = uv.y;                                 // 0 pencere .. 1 yer
    float sol = mix(0.30, 0.02, d), en = mix(0.44, 0.74, d); float x = (uv.x - sol) / en;
    float a = smoothstep(0.0, 0.05, x) * smoothstep(1.0, 0.95, x); float g = abs(fract(x * 4.0) - 0.5);
    a *= 0.55 + 0.45 * smoothstep(0.48, 0.38, g); a *= smoothstep(0.0, 0.10, d) * smoothstep(1.0, 0.45, d);
    a *= 0.80 + 0.35 * (n2(vec2(x * 5.0 + t * 0.05, d * 3.0 - t * 0.03)) - 0.5);
    vec3 c = vec3(1.0, 0.88, 0.66) * a * guc * 0.17; c += (h2(uv * 900.0) - 0.5) / 255.0 * a;
    fragColor = vec4(c, 0.0) * qt_Opacity;
}
