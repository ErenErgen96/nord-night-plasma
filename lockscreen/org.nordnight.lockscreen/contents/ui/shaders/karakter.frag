#version 440
// Karakterin bitmiş resmini odaya koyar: odanın derinlik haritasında önünde duran eşyanın arkasında kalır.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 yerE;        // öğenin odadaki dikdörtgeni (0..1)
    float derinlik; float pay;
    vec2 px;          // bir oda pikseli
};
layout(binding = 1) uniform sampler2D source;
layout(binding = 2) uniform sampler2D derin;
float derinCoz(vec4 t) { return (t.r * 255.0 * 256.0 + t.g * 255.0) / 65535.0 * 12.0; }
void main() {
    vec4 c = texture(source, qt_TexCoord0);
    if (c.a > 0.003) {
        vec2 p = yerE.xy + qt_TexCoord0 * yerE.zw; float e = derinlik - pay, g = 0.0;
        g += step(e, derinCoz(texture(derin, p + px * vec2(-0.6, -0.3)))); g += step(e, derinCoz(texture(derin, p + px * vec2(0.6, 0.3))));
        g += step(e, derinCoz(texture(derin, p + px * vec2(-0.3, 0.6)))); g += step(e, derinCoz(texture(derin, p + px * vec2(0.3, -0.6))));
        c *= g * 0.25;
    }
    fragColor = c * qt_Opacity;
}
