#version 440
// Nord Gece v7.2: trenin göldeki yansıması, yalnızca trenin görünen kısmını yansıtsın. Trenin önüne
// çizilen orman/kulübe katmanının (maske) aynadaki karşılığı kapalıysa yansıma da görünmez.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float yM;       // kıyı çizgisi (ekran yüksekliği cinsinden)
    float bY0;      // maske katmanının ekrandaki üst ve alt kenarı
    float bY1;
    float kY0;      // bu öğenin ekrandaki üst ve alt kenarı
    float kY1;
};
layout(binding = 1) uniform sampler2D source;
layout(binding = 2) uniform sampler2D maske;

void main() {
    vec2 uv = qt_TexCoord0;
    vec4 c = texture(source, uv);
    float ey = kY0 + uv.y * (kY1 - kY0);          // ekranda bu noktanın yüksekliği
    float sy = yM - (ey - yM) * 1.25;             // aynadaki asıl nokta (yansıma 1/1,25 basık)
    float my = (sy - bY0) / max(1e-5, bY1 - bY0);
    float a = 0.0;
    if (my >= 0.0 && my <= 1.0) a = texture(maske, vec2(uv.x, my)).a;
    fragColor = c * (1.0 - a) * qt_Opacity;
}
