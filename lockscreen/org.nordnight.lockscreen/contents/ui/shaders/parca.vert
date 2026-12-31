#version 440
// Kukla parçası: parçanın o anki dönüşünü ve aynalanışını matristen okur, böylece yüzey yönleri
// (normaller) parçayla birlikte döner ve ateş hep gerçek yönünden vurur.
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec2 uv;
layout(location = 1) out vec2 yer;      // karakter katmanının içindeki yer (0..1, y aşağı)
layout(location = 2) out vec4 dnm;      // yerel x ve y eksenlerinin ekrandaki yönü (y yukarı)
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 kare;      // katman: sol, üst (metre), genişlik, yükseklik
    float derinlik; float ters; float parlakE; float aynali;
    vec4 is1; vec4 rn1; vec4 is2; vec4 rn2; vec4 is3; vec4 rn3;
    vec4 ort; vec4 arka; vec4 ust;
};
void main() {
    uv = qt_MultiTexCoord0;
    gl_Position = qt_Matrix * qt_Vertex;
    vec2 n = gl_Position.xy / gl_Position.w;
    // ekranda y'nin yönü (arka uca göre değişir): aynalı değilken determinantın işareti verir
    vec2 ax = qt_Matrix[0].xy * vec2(kare.z, kare.w), ay = qt_Matrix[1].xy * vec2(kare.z, kare.w);
    float det = ax.x * ay.y - ax.y * ay.x;
    float s = det * aynali < 0.0 ? 1.0 : -1.0;      // s = 1: clip y yukarı
    yer = vec2(n.x * 0.5 + 0.5, 0.5 - 0.5 * n.y * s);
    ax.y *= s; ay.y *= s;
    dnm = vec4(normalize(ax), normalize(ay));
}
