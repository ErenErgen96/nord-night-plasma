#version 440
// Nord Gece v4: suyun yüzeyine yatmış şarkı sözü.
// Yazı dokusunu perspektifle basıklaştırır (uzak/üst kenar dar), su gibi dalgalandırır, ay ışığının
// suda yaptığı parıltı gibi yumuşak bir hale ve kayan küçük ışıltılar ekler.
// belir: 0→1 suyun altından netleşerek çıkış, dagil: 0→1 dalgayla dağılış.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;
    float belir;
    float dagil;
    float nabiz;
    vec2 boyut;      // kaynak dokunun piksel boyu
};
layout(binding = 1) uniform sampler2D source;

float perm(float x) { return mod((x * 34.0 + 1.0) * x, 289.0); }
float h2(vec2 p) {
    p = mod(floor(p), 289.0);
    return perm(mod(perm(mod(perm(p.x) + p.y, 289.0)) + 13.0, 289.0)) / 289.0;
}
float n2(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
vec4 al(vec2 s) {
    if (s.x < 0.0 || s.x > 1.0 || s.y < 0.0 || s.y > 1.0) return vec4(0.0);
    return texture(source, s);
}

void main() {
    vec2 uv = qt_TexCoord0;
    float yy = uv.y;
    // perspektif: üst (uzak) kenar dar, alt (yakın) kenar geniş
    float w = mix(0.88, 1.0, yy);
    float a = 0.6 + 6.0 * dagil + 1.0 * nabiz + 2.0 * (1.0 - belir);
    float sx = 0.5 + (uv.x - 0.5) / w
             + 0.0012 * a * sin(yy * 9.0 + time * 1.9 + uv.x * 5.0);
    float sy = yy + 0.018 * a * sin(uv.x * 14.0 - time * 1.5) + 0.03 * dagil * sin(uv.x * 9.0 + time * 3.0);

    vec2 px = 1.0 / boyut;
    vec4 net = al(vec2(sx, sy));
    // bulanık kopya: hem netleşme/dağılma hem de ay ışığı halesi için
    float r = 1.5 + 9.0 * (1.0 - belir) + 12.0 * dagil;
    vec4 bul = vec4(0.0);
    bul += al(vec2(sx + r * px.x, sy)) + al(vec2(sx - r * px.x, sy));
    bul += al(vec2(sx, sy + r * px.y)) + al(vec2(sx, sy - r * px.y));
    bul += al(vec2(sx + 0.7 * r * px.x, sy + 0.7 * r * px.y)) + al(vec2(sx - 0.7 * r * px.x, sy - 0.7 * r * px.y));
    bul += al(vec2(sx + 0.7 * r * px.x, sy - 0.7 * r * px.y)) + al(vec2(sx - 0.7 * r * px.x, sy + 0.7 * r * px.y));
    bul *= 0.125;
    float netlik = clamp(belir * 1.25 - dagil * 1.4, 0.0, 1.0);
    vec4 c = mix(bul, net, netlik);
    c += bul * (0.35 + 0.30 * nabiz);                  // yumuşak parıltı halesi

    // kayan ışıltılar (suda ay parıltısı gibi)
    float sp = n2(vec2(uv.x * boyut.x / 22.0 - time * 1.6, yy * 3.0 + time * 0.5));
    c.rgb *= 0.90 + 0.30 * sp * sp;
    // uzak kenar biraz soluk, yakın kenar biraz parlak
    c *= mix(0.80, 1.05, yy);

    float g = belir * (1.0 - dagil);
    fragColor = c * g * qt_Opacity;
}
