#version 440
// Nord Gece v3: tebeşir dokusu. Yazının içini yer yer seyreltir, kenarlarını tozlu gösterir.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 boyut;      // dokunun piksel boyu
};
layout(binding = 1) uniform sampler2D source;

float perm(float x) { return mod((x * 34.0 + 1.0) * x, 289.0); }
float h2(vec2 p) {
    p = mod(floor(p), 289.0);
    return perm(mod(perm(mod(perm(p.x) + p.y, 289.0)) + 13.0, 289.0)) / 289.0;
}

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 p = uv * boyut;
    vec4 c = texture(source, uv);
    float ince = h2(p);                                     // piksel tanesi
    float iri = h2(floor(p / 3.0) + 101.0);                 // iri tane (tebeşirin atlaması)
    float doku = 0.55 + 0.45 * ince;
    doku *= 0.70 + 0.30 * step(0.18, iri);
    fragColor = c * doku * qt_Opacity;
}
