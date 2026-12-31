#version 440
// Kulübenin yakın çekim cephesi: karsız ve karlı resim arasında mevsime göre geçiş, pencere camları delik.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float gece; float kar; float bulut; vec4 isi; vec2 penM; float penG; };
layout(binding = 1) uniform sampler2D tGece;
layout(binding = 2) uniform sampler2D tGun;
layout(binding = 3) uniform sampler2D maske;
void main() {
    vec2 uv = qt_TexCoord0; vec3 c = vec3(0.0);
    if (gece > 0.01) c += texture(tGece, uv).rgb * gece;
    if (gece < 0.99) c += texture(tGun, uv).rgb * (1.0 - gece) * mix(1.0, 0.92, bulut);
    vec2 d = (uv - penM) * isi.xy; float u = length(d);        // pencereden dışarı sızan sıcak ışık
    c += c * vec3(1.0, 0.72, 0.38) * penG * 1.2 * exp(-u * u * isi.z);
    float a = texture(maske, uv).r;
    if (isi.w > 0.5) {     // duvar dibindeki kar, çevredeki yere karışsın
        float yb = (1.0 - uv.y) * isi.y - 0.0075, xb = abs(uv.x - 0.5) * isi.x;
        a *= mix(smoothstep(-0.0065, -0.0012, yb) * smoothstep(0.057, 0.040, xb), 1.0, smoothstep(0.0, 0.0035, yb));
    }
    fragColor = vec4(c, 1.0) * a * qt_Opacity;
}
