// Ortak: ışık resimleri e = sqrt(x / (1 + x)) olarak saklanır (karanlıkta bantlanmasın); burada doğrusal ışığa döner.
vec3 coz(vec3 e) { e = min(e * e, vec3(0.965)); return e / (1.0 - e); }
vec3 dogrusal(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
// doğrusal ışıktan ekrana: parlak yerler yumuşakça doyar, karanlık yerler olduğu gibi
vec3 tonla(vec3 x) {
    x = max(x, vec3(0.0)); vec3 y = x * (1.0 + x * 0.10) / (1.0 + x * 0.62);
    float L = max(max(x.r, x.g), x.b), l = L * (1.0 + L * 0.10) / (1.0 + L * 0.62);
    y = mix(y, x * (l / max(L, 1e-4)), 0.55);          // parlak yer rengini kaybetmesin (ateş ışığı beyaza kaçmasın)
    return pow(clamp(y, 0.0, 1.0), vec3(1.0 / 2.2));
}
float perm(float x) { return mod((x * 34.0 + 1.0) * x, 289.0); }
float h2(vec2 p) { p = mod(floor(p), 289.0); return perm(mod(perm(mod(perm(p.x) + p.y, 289.0)) + 13.0, 289.0)) / 289.0; }
float n2(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
// oda kamerası: ekran (0..1) + derinlik (kameradan metre) -> dünya (x sağ, y yukarı, z derinlik)
const float KG = 9.8 / 8.6;          // birim derinlikte ekranın gördüğü genişlik
const float KY = 9.8 / 8.6 * 9.0 / 16.0;
const float UF = 0.455;              // ufkun ekrandaki yeri
const float GOZ = 1.55;              // kameranın yüksekliği
vec3 dunya(vec2 uv, float d) { return vec3((uv.x - 0.5) * KG * d, GOZ + (UF - uv.y) * KY * d, d); }
vec2 ekran(vec3 p) { return vec2(p.x / (KG * p.z) + 0.5, UF - (p.y - GOZ) / (KY * p.z)); }
float derinCoz(vec4 t) { return (t.r * 255.0 * 256.0 + t.g * 255.0) / 65535.0 * 12.0; }
