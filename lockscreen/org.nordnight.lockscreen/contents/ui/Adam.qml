import QtQuick

// Kulübenin sahibi, içeride: kırmızı bere, sakal, hardal atkı, örgü kazak, yün çorap. Kesme kukla:
// elin ve ayağın yeri verilir, dirsek ve diz kendiliğinden bulunur. Poz değişince hedefler değişir,
// gövde onlara yumuşakça gider. Birim metre; (0,0) ayaklarının arası, x öne.
Karakter {
    id: a
    property string poz: "dur"
    property real pt: 0                   // pozun başından beri (sn)
    property real t: 0
    property string alet: ""              // yakın elindeki: fincan, kitap, kepce, odun, kibrit, cira, findik
    property real aletAci: 0
    property bool gitar: false
    property string gitarHal: "cal"       // duvar (duvardaki yerinde), tasi, cal
    property var hedef: [0, 1, 7]         // "ulas" pozu: yakın elin değeceği yer (dünya: x, y, d)
    property var hedefU: null             // istenirse uzak elin de
    property string tutulan: ""           // uzanınca eline alacağı ya da bırakacağı eşya: eli ona göre durur
    property real oturT: 0                // "oturus" pozu: 0 ayakta .. oturS koltukta
    readonly property real oturS: 2.35
    property string yuz: ""               // "" yandan, "B" bize, "A" öteye bakar
    property bool uyku: false
    property real nabiz: 0                // müzik
    property bool yuruyor: false
    property real adim: 0                 // yürüyüş evresi
    property bool nefesAc: true
    pay: poz === "oturus" ? 0.16 - 0.14 * sm(oturT / 1.2) : poz === "uzat" || poz === "ufle" || oturur ? 0.02 : 0.16;
    readonly property bool oturur: any > 0.3 || poz !== "oturus" && kal < 0.5 && afy > 0.3; solM: 0.95; sagM: 0.95; ustM: 1.95; altM: 0.10

    // ---- şimdiki değerler (yumuşakça hedefe gider) ----
    property real kal: 0.60
    property real eg: 2
    property real bas: 0
    property real enx: 0.08; property real eny: 0.62
    property real efx: 0.10; property real efy: 0.64
    property real anx: -0.02; property real any: 0.065; property real anr: 0
    property real afx: 0.07; property real afy: 0.065; property real afr: 0
    property real goz: 1                  // 0 kapalı
    property real kirpT: 3
    property real sert: 9
    property var hv: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]     // hızlar

    function sm(x) { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x); }
    function pozH(p, u) { var h = pozH0(p, u); if (h[8] > 0.3) { h[4] -= 0.11; h[6] -= 0.11; } return h; }   // koltuğa gömülü otururken eller de alçalır
    readonly property var tutY: ({ fincan: [0.045, -0.035], kitap: [0.03, -0.07], kitapk: [0.05, -0.02], kepce: [0.02, 0.03], odun: [0.05, 0.03], kibrit: [0.03, 0.07], cira: [0.02, 0.05], findik: [0.03, 0.03], kumanda: [0.025, 0.015], misir: [0.10, 0.0], patlak: [0.015, 0.02] })
    // ağzın yeri (yandan bakışta), kafa ve gövde eğimine göre
    function agiz(kl, e_, b_) {
        var e1 = e_ / 57.29578, e2 = (e_ + b_) / 57.29578, bx = 0.012 * Math.cos(e1) + 0.55 * Math.sin(e1), by = kl + 0.55 * Math.cos(e1) - 0.012 * Math.sin(e1) + 0.004;
        return [bx + 0.133 * Math.cos(e2) + 0.134 * Math.sin(e2), by + 0.134 * Math.cos(e2) - 0.133 * Math.sin(e2)];
    }
    // dünyadaki bir nokta, adamın durduğu derinlikte nereye düşer (kendi yerel ölçüsüyle)
    function yerel(h) { var r = d / h[2]; return [(h[0] * r - kx) * yon, 1.55 + (h[1] - 1.55) * r]; }
    function ulasH() {
        var o = tutY[tutulan] || [0, 0], q = yerel(hedef), x = q[0] - o[0], yy = q[1] - o[1], c = sm((0.82 - yy) / 0.68), uz = Math.max(0, x - 0.40);
        var k_ = 0.60 - 0.31 * c + (yy > 1.25 ? 0.012 : 0), e_ = 5 + 45 * c + 60 * uz, fx = 0.14 + 0.16 * c, fy = 0.63 - 0.25 * c;
        if (hedefU) { var w = yerel(hedefU); fx = w[0]; fy = w[1]; }
        return [k_, e_, yy > 1.2 ? -13 : 10 - 6 * c, x, yy, fx, fy, -0.07 - 0.08 * c, 0.065 + 0.02 * c, 26 * c, 0.11 + 0.06 * c, 0.065, 0];
    }
    // oturuş: anahtar kareler. Ayaklar yere basılı kalır, önce eller kolçağa iner, kalça geri gider, sonra
    // ayaklar teker teker pufa çıkar. Kalkış aynı yolun tersidir. [T, kx, d, kal, eg, bas, enx, eny, efx, efy, anx, any, anr, afx, afy, afr] (x'ler dünya)
    readonly property var otK: [
        [0.00, 1.06, 6.86, 0.600, 2, 0, 1.14, 0.63, 1.16, 0.65, 1.01, 0.065, 0, 1.14, 0.065, 0],
        [0.24, 1.05, 6.86, 0.592, 9, 7, 1.08, 0.66, 1.12, 0.68, 1.01, 0.065, 0, 1.11, 0.105, 6],
        [0.48, 1.01, 6.85, 0.560, 21, 6, 0.95, 0.71, 1.01, 0.73, 1.00, 0.065, 0, 1.07, 0.065, 0],
        [0.95, 0.83, 6.70, 0.470, 31, -4, 0.92, 0.715, 0.97, 0.73, 0.97, 0.065, 0, 1.07, 0.065, 0],
        [1.25, 0.70, 6.57, 0.425, 21, -6, 0.92, 0.715, 0.95, 0.73, 0.97, 0.065, 0, 1.07, 0.065, 0],
        [1.52, 0.66, 6.52, 0.445, -4, 1, 0.92, 0.70, 0.94, 0.72, 0.97, 0.065, 0, 1.09, 0.26, -24],
        [1.78, 0.66, 6.52, 0.450, -13, 4, 0.91, 0.67, 0.93, 0.69, 0.98, 0.090, 6, 1.11, 0.455, -54],
        [2.03, 0.66, 6.52, 0.450, -14, 4, 0.90, 0.64, 0.93, 0.66, 1.08, 0.33, -32, 1.11, 0.435, -58],
        [2.35, 0.66, 6.52, 0.450, -13, 3, 0.90, 0.63, 0.93, 0.65, 1.15, 0.43, -62, 1.11, 0.435, -58]]
    function ara(K, T, c) {                // anahtar kareler arasında taşmayan yumuşak eğri
        var n = K.length, i = 0; if (T <= K[0][0]) return K[0][c]; if (T >= K[n - 1][0]) return K[n - 1][c];
        while (T > K[i + 1][0]) i++;
        function eg_(j) { if (j <= 0 || j >= n - 1) return 0; var a_ = (K[j][c] - K[j - 1][c]) / (K[j][0] - K[j - 1][0]), b_ = (K[j + 1][c] - K[j][c]) / (K[j + 1][0] - K[j][0]); return a_ * b_ <= 0 ? 0 : 2 * a_ * b_ / (a_ + b_); }
        var h = K[i + 1][0] - K[i][0], q = (T - K[i][0]) / h, q2 = q * q, q3 = q2 * q;
        return (2 * q3 - 3 * q2 + 1) * K[i][c] + (q3 - 2 * q2 + q) * h * eg_(i) + (-2 * q3 + 3 * q2) * K[i + 1][c] + (q3 - q2) * h * eg_(i + 1);
    }
    function oturusH() {
        var h = [], i; for (i = 3; i < 16; i++) h.push(ara(otK, oturT, i));
        h[3] -= kx; h[5] -= kx; h[7] -= kx; h[10] -= kx;
        if (gitar) h[1] *= h[1] > 0 ? 0.55 : 1;
        if (alet !== "") { h[3] = 0.27; h[4] = h[0] + 0.25; if (alet === "misir") { h[5] = 0.31; h[6] = h[0] + 0.24; } }
        return h;
    }
    // gitar: gövdesinin ortası (gx, gy), sapın yönü gr derece (0 yukarı, + öne)
    property real gx: 0.12; property real gy: 0.7; property real gr: 54; property real gs: 1
    property real gkay: 0                  // sapa basan elin sap üstündeki yeri (metre)
    property int akor: 0
    function gn(u, z) { var r = gr / 57.29578; return [gx + (u * Math.cos(r) + z * Math.sin(r)) * gs, gy + (-u * Math.sin(r) + z * Math.cos(r)) * gs]; }
    readonly property var gDuvar: [-3.56, 1.50, 8.53]
    function gitarH() {
        if (gitarHal === "duvar") { var q = yerel(gDuvar); return [q[0], q[1], 9 * yon, d / gDuvar[2]]; }
        if (gitarHal === "tasi") { var p = gv(0.215, 0.125 + 0.04 * sm((kal - 0.45) / 0.12)); return [p.x, p.y, 20 + eg * 0.4, 1]; }
        return [0.12, kal + 0.245, 54, 1];
    }
    function gitarYerles() { var g = gitarH(); gx = g[0]; gy = g[1]; gr = g[2]; gs = g[3]; }
    property real kx0: 0; property real ky0: 0; property real kaseT: 1       // kâse elinden kucağına iner
    function kaseAl() { kase = true; kx0 = avx + tutY.misir[0]; ky0 = avy; kaseT = 0; }
    function pozH0(p, u) {
        // [kal, eg, bas, enx, eny, efx, efy, anx, any, anr, afx, afy, afr]
        var s = Math.sin(u * 1.5), k, h_, ag;
        switch (p) {
        case "otur": return [0.45, -13, 3, 0.24, 0.74, 0.27, 0.76, 0.49, 0.43, -62, 0.45, 0.435, -58];
        case "oku": return [0.45, -13, 17 + s, 0.33, 0.90, 0.36, 0.89, 0.49, 0.43, -62, 0.45, 0.435, -58];
        case "uyukla": k = Math.sin(u * 0.9); return [0.45, -16, 30 + 5 * k, 0.24, 0.74, 0.28, 0.72, 0.49, 0.43, -62, 0.45, 0.435, -58];
        case "ulas": h_ = ulasH(); return h_;
        case "cay": case "patlak": k = p === "cay" ? sm((u % 9 - 2.0) / 0.9) * (1 - sm((u % 9 - 4.4) / 1.0)) : sm((u % 3.4 - 0.5) / 0.55) * (1 - sm((u % 3.4 - 1.35) / 0.55)); icK = k; ag = agiz(0.45, -13, 2 - 9 * k);
            if (p === "patlak") return [0.45, -13, 3 - 6 * k, 0.24 * (1 - k) + (ag[0] + 0.005) * k, 0.79 * (1 - k) + (ag[1] + 0.068) * k, 0.30, 0.68, 0.49, 0.43, -62, 0.45, 0.435, -58];
            return [0.45, -13, 2 - 9 * k, 0.29 * (1 - k) + (ag[0] + 0.012) * k, 0.80 * (1 - k) + (ag[1] + 0.012) * k, 0.27, 0.74, 0.49, 0.43, -62, 0.45, 0.435, -58];
        case "gitar": k = Math.sin(u * 7.5) * (u % 11 > 9.6 ? 0.15 : 1); h_ = gn(0.034 * k, 0.045); ag = gn(0, 0.385 + gkay); return [0.45, -7, 14 + 3 * Math.sin(u * 1.9), h_[0] - 0.01, h_[1] + 0.11 + 0.02, ag[0], ag[1] + 0.11, 0.49, 0.43, -62, 0.45, 0.435, -58 + 9 * Math.max(0, Math.sin(u * 3.75))];
        case "sev": k = Math.sin(u * 2.1); return [0.45, -10, 20, 0.30 + 0.07 * k, 0.86 + 0.012 * Math.cos(u * 2.1), 0.27, 0.72, 0.49, 0.43, -62, 0.45, 0.435, -58];
        case "corba": k = u * 2.6; icK = Math.cos(k + 0.5); return [0.575, 13, 16, 0.322 + 0.030 * Math.cos(k), 1.03 + 0.010 * Math.sin(k), 0.14, 0.60, -0.10, 0.065, 0, 0.13, 0.065, 0];
        case "tat":   // kepçe tencereden dik çıkar, sonra ağzına döner; tadar, başını sallar, geri bırakır
            var kc = sm(u / 0.7) * (1 - sm((u - 4.4) / 0.6)), kd_ = sm((u - 0.65) / 0.75) * (1 - sm((u - 3.6) / 0.8)); icK = kd_; ag = agiz(0.585, 13 - 13 * kc, 12 - 14 * kd_); k = u > 2.7 && u < 3.6 ? 5 * Math.sin((u - 2.7) * 14) : 0;
            return [0.585, 13 - 13 * kc, 12 - 14 * kd_ + k, (0.322 + 0.05 * kc) * (1 - kd_) + (ag[0] + 0.275) * kd_, (1.03 + 0.30 * kc) * (1 - kd_) + (ag[1] - 0.195) * kd_, 0.14, 0.60, -0.10, 0.065, 0, 0.13, 0.065, 0];
        case "comel": return [0.33, 24, 6 + 2 * s, 0.40, 0.44, 0.34, 0.40, -0.12, 0.085, 28, 0.17, 0.065, 0];
        case "cak": k = u % 0.7; k = k < 0.22 ? sm(k / 0.22) : 1 - sm((k - 0.22) / 0.4); return [0.33, 24, 10, 0.34 + 0.13 * k, 0.46 + 0.05 * k, 0.36, 0.43, -0.12, 0.085, 28, 0.17, 0.065, 0];
        case "uzat": return [0.33, 30, 0, 0.60, 0.44, 0.34, 0.42, -0.12, 0.085, 28, 0.17, 0.065, 0];
        case "ufle": k = Math.max(0, Math.sin(u * 2.6)); return [0.31, 40 + 6 * k, -14, 0.46, 0.30, 0.44, 0.30, -0.14, 0.085, 28, 0.17, 0.065, 0];
        case "al": return [0.36, 38, 8, 0.42, 0.24, 0.40, 0.24, -0.10, 0.075, 18, 0.16, 0.065, 0];
        case "tasi": return [0.60, -3, 0, 0.27, 0.86, 0.30, 0.84, -0.05, 0.065, 0, 0.09, 0.065, 0];
        case "at": k = sm(u / 0.35); return [0.46, -4 + 30 * k, 0, 0.20 + 0.42 * k, 0.72 - 0.12 * k, 0.18 + 0.40 * k, 0.70 - 0.12 * k, -0.12, 0.075, 16, 0.17, 0.065, 0];
        case "uzan": return [0.60, 6, -4, 0.42, 1.12, 0.10, 0.62, -0.05, 0.065, 0, 0.10, 0.065, 0];
        case "uzanmasa": return [0.59, 15, 14, 0.45, 0.90, 0.12, 0.62, -0.08, 0.065, 0, 0.12, 0.065, 0];
        case "perde": return [0.61, 2, -10, 0.36 + 0.03 * s, 1.36, 0.30, 1.28, -0.05, 0.065, 0, 0.08, 0.065, 0];
        case "bak": return [0.60, 5, -4 + 2 * s, 0.20, 0.72, 0.18, 0.72, -0.06, 0.065, 0, 0.08, 0.065, 0];
        case "don": k = Math.sin(u * 26) * 0.004; return [0.585, -8, -6, 0.17 + k, 0.98, 0.21 - k, 1.00, -0.08, 0.065, 0, 0.08, 0.065, 0];
        case "it": k = Math.sin(u * 9) * 0.008; h_ = yerel(hedef); return [0.53, 27, -16, h_[0] + k, h_[1], h_[0] - 0.02 + k, h_[1] + 0.13, -0.30, 0.085, 26, 0.04, 0.065, 0];
        case "kumanda": return [0.45, -10, 1, 0.42, 0.95, 0.28, 0.73, 0.49, 0.43, -62, 0.45, 0.435, -58];
        case "izle": return [0.45, -14, 1 + 1.2 * s, 0.25, 0.75, 0.29, 0.72, 0.49, 0.43, -62, 0.45, 0.435, -58];
        case "gul":   // kahkaha: geriye yaslanır, omuzları sarsılır, gözü kapanır, dizine vurur, sonra iç çeker
            var gz = sm(u / 0.3) * (1 - sm((u - 2.3) / 0.6)), sr = 0.5 + 0.5 * Math.sin(u * 13), dz = Math.max(0, Math.sin(u * 6.5)) * gz;
            return [0.45 + 0.022 * sr * gz, -13 - 4 * gz + 9 * sr * gz, 3 - 20 * gz + 13 * sr * gz, 0.25 + 0.05 * gz, 0.75 + 0.16 * dz, 0.29 - 0.08 * gz, 0.72 + (0.06 + 0.04 * sr) * gz, 0.49, 0.43 + 0.03 * dz, -62, 0.45, 0.435 + 0.03 * sr * gz, -58 + 10 * sr * gz];
        case "kolca": h_ = ulasH(); return [0.45, -9, 12, h_[3], h_[4] + 0.11, 0.28, 0.73, 0.49, 0.43, -62, 0.45, 0.435, -58];
        case "silk": k = Math.sin(u * 15); return [0.60, 4 * k, 3 * k, 0.14 + 0.05 * k, 0.90, 0.15 - 0.05 * k, 0.92, -0.05, 0.065, 0, 0.08, 0.065, 0];
        case "gerin": k = Math.sin(Math.PI * Math.min(1, u / 2.6)); return [0.60 + 0.015 * k, -9 * k, -18 * k, 0.08 + 0.10 * k, 0.64 + 0.93 * k, 0.10 - 0.02 * k, 0.64 + 0.95 * k, -0.05, 0.065, 0, 0.08, 0.065, 0];
        case "kadeh": return [0.45, -10, 0, 0.36, 1.10, 0.27, 0.74, 0.49, 0.43, -62, 0.45, 0.435, -58];
        }
        return [0.60, 2, 1.5 * s, 0.08, 0.63 + 0.004 * s, 0.10, 0.65, -0.05, 0.065, 0, 0.08, 0.065, 0];
    }
    function ilerle(dt) {
        t += dt; pt += dt;
        var k = 1 - Math.exp(-dt * sert), an = kal;
        yonG += Math.max(-dt * 15, Math.min(dt * 15, yon - yonG)); if (Math.abs(yonG) < 0.35) yonG = 0.35 * yon;
        if (gitar) {
            var g = gitarH(), kg = 1 - Math.exp(-dt * (gitarHal === "duvar" ? 6 : 5)); gx += (g[0] - gx) * kg; gy += (g[1] - gy) * kg; gr += (g[2] - gr) * kg; gs += (g[3] - gs) * kg;
            if (poz === "gitar") { akor = [0, 2, 1, 3, 0, 1][Math.floor(pt / 2.3) % 6]; gkay += ([-0.045, 0.02, -0.01, 0.055][akor] - gkay) * Math.min(1, dt * 11); }
        }
        icK = 0; if (kaseT < 1) kaseT = Math.min(1, kaseT + dt / 0.4);
        var h = poz === "oturus" ? oturusH() : pozH(poz, pt);
        if (gitar && poz !== "gitar") { var g1 = gn(-0.02, 0.16), g2 = gn(-0.05, -0.17); h[3] = g1[0]; h[4] = g1[1]; h[5] = g2[0]; h[6] = g2[1]; }
        // elindeki eşyanın duruşu
        var ah = 0;
        if (alet === "fincan") ah = poz === "cay" ? -30 * icK : 0;
        else if (alet === "kepce") ah = poz === "corba" ? 7 * icK : poz === "tat" ? 124 * icK : aletIlk;
        else if (alet === "kibrit" || alet === "cira") ah = aletHedef;
        else if (alet === "kumanda") ah = poz === "kumanda" ? -8 : 20;
        else if (alet === "odun") ah = 0;
        aletAci += (ah - aletAci) * (1 - Math.exp(-dt * (alet === "kepce" ? 22 : 12)));
        if (yuruyor && (poz === "it" || poz === "ulas")) {   // iterken adım atar, elleri kapıda kalır
            var f2 = 2 * Math.PI * adim, s2 = Math.sin(f2), c2 = Math.cos(f2);
            h[7] = -0.12 + 0.13 * s2; h[8] = 0.065 + 0.05 * Math.max(0, c2); h[9] = 10 * (1 - s2); h[10] = -0.06 - 0.13 * s2; h[11] = 0.065 + 0.05 * Math.max(0, -c2); h[12] = 10 * (1 + s2); k = 1 - Math.exp(-dt * 16);
        } else if (yuruyor) {
            var f = 2 * Math.PI * adim, s1 = Math.sin(f), c1 = Math.cos(f), tk = poz === "tasi" || alet !== "", tu = alet === "odun" || alet === "misir", he = h;
            var ada = 0.17;
            h = [0.595 - 0.020 * Math.abs(s1), 5, -2 + 1.5 * Math.cos(2 * f),
                 tk ? 0.28 : 0.09 - 0.17 * s1, tk ? 0.86 : 0.66 + 0.05 * Math.abs(s1), tu ? 0.31 : 0.11 + 0.17 * s1, tu ? 0.84 : 0.67 + 0.05 * Math.abs(s1),
                 ada * s1, 0.065 + 0.070 * Math.max(0, c1), c1 > 0 ? -14 * s1 + 16 * (1 - s1) * 0.7 * c1 : 0,
                 -ada * s1, 0.065 + 0.070 * Math.max(0, -c1), c1 < 0 ? 14 * s1 + 16 * (1 + s1) * 0.7 * -c1 : 0];
            if (gitar) { h[3] = he[3]; h[4] = he[4]; h[5] = he[5]; h[6] = he[6]; }
            k = 1 - Math.exp(-dt * 16);
        } else if (poz === "oturus") k = Math.min(1, pt / 0.25);
        else if (gitar) k = 1 - Math.exp(-dt * 14);
        var nf = Math.sin(t * 1.7) * 0.0035;
        h[2] += 7 * nabiz; h[4] += nf; h[6] += nf;
        var dg = [kal, eg, bas, enx, eny, efx, efy, anx, any, anr, afx, afy, afr], q;
        if (k < 0.45 && !yuruyor && poz !== "oturus" && !gitar) {   // yumuşak kalkış, yumuşak varış: hız da süreklidir (kritik sönümlü yay)
            var w = 13.5, ex = Math.exp(-w * dt), c;
            for (q = 0; q < 13; q++) { c = (hv[q] + w * (dg[q] - h[q])) * dt; dg[q] = h[q] + (dg[q] - h[q] + c) * ex; hv[q] = (hv[q] - w * c) * ex; }
        } else for (q = 0; q < 13; q++) { c = dg[q]; dg[q] += (h[q] - c) * k; hv[q] = Math.max(-400, Math.min(400, (dg[q] - c) / Math.max(0.001, dt))) * 0.6; }
        kal = dg[0]; eg = dg[1]; bas = dg[2]; enx = dg[3]; eny = dg[4]; efx = dg[5]; efy = dg[6]; anx = dg[7]; any = dg[8]; anr = dg[9]; afx = dg[10]; afy = dg[11]; afr = dg[12];
        kirpT -= dt; if (kirpT < -0.13) kirpT = 1.6 + Math.random() * 4.5;
        goz = uyku || kirpT < 0 || poz === "gul" && pt > 0.15 && pt < 2.5 ? 0 : 1;
    }
    property bool kase: false              // mısır kucağında
    readonly property real tencereY: 1.55 - 0.83 * d / 7.16
    property real icK: 0                   // hareketin içindeki an: ağza götürme, karıştırma
    property real aletHedef: 0; property real aletIlk: 0
    function otur0() { hv = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]; var h = pozH(poz, 0); kal = h[0]; eg = h[1]; bas = h[2]; enx = h[3]; eny = h[4]; efx = h[5]; efy = h[6]; anx = h[7]; any = h[8]; anr = h[9]; afx = h[10]; afy = h[11]; afr = h[12]; }

    // iki kemik: kökten hedefe; döner [üst açı, alt açı] (derece; 0 aşağı, + öne)
    function ik(x0, y0, x1, y1, l1, l2, yn) {
        var dx = x1 - x0, dy = y0 - y1, D = Math.max(0.03, Math.min(l1 + l2 - 0.002, Math.sqrt(dx * dx + dy * dy)));
        var th = Math.atan2(dx, dy), al = Math.acos(Math.max(-1, Math.min(1, (l1 * l1 + D * D - l2 * l2) / (2 * l1 * D)))), be = Math.acos(Math.max(-1, Math.min(1, (l2 * l2 + D * D - l1 * l1) / (2 * l2 * D))));
        return [(th + yn * al) * 57.29578, (th - yn * be) * 57.29578];
    }
    readonly property real er: eg / 57.29578
    function gv(x, y) { return Qt.point(x * Math.cos(er) + (y + 0.075) * Math.sin(er), kal + (y + 0.075) * Math.cos(er) - x * Math.sin(er)); }   // gövde noktası -> yer
    readonly property point omuz: gv(0.0, 0.395)
    readonly property point boyun: gv(0.012, 0.475)
    readonly property var kn: ik(omuz.x, omuz.y, enx, eny, 0.215, 0.29, -1)
    readonly property var kf: ik(omuz.x + 0.035, omuz.y + 0.01, efx, efy, 0.215, 0.29, -1)
    readonly property var bn: ik(0, kal, anx, any, 0.285, 0.245, 1)
    readonly property var bf: ik(0.03, kal + 0.01, afx, afy, 0.285, 0.245, 1)
    readonly property string basAd: yuz === "A" ? "a_basA" : ("a_bas" + yuz + (goz < 0.5 ? "K" : ""))

    component Kol: Item {
        id: kl
        property var aci: [0, 0]; property string el: "a_onG"; property real sn: 1
        Parca { ad: "a_ust"; kr: a; rs: a.oda.resimler; rotation: -kl.aci[0]; sol: kl.sn }
        Item { x: 0.215 * a.m * Math.sin(kl.aci[0] / 57.29578); y: 0.215 * a.m * Math.cos(kl.aci[0] / 57.29578); Parca { ad: kl.el; kr: a; rs: a.oda.resimler; rotation: -kl.aci[1]; sol: kl.sn } }
    }
    component Bacak: Item {
        id: bc
        property var aci: [0, 0]; property real ayak: 0; property real sn: 1
        readonly property real x1: 0.285 * a.m * Math.sin(aci[0] / 57.29578); readonly property real y1: 0.285 * a.m * Math.cos(aci[0] / 57.29578)
        Item { x: bc.x1 + 0.245 * a.m * Math.sin(bc.aci[1] / 57.29578); y: bc.y1 + 0.245 * a.m * Math.cos(bc.aci[1] / 57.29578); Parca { ad: "a_ayak"; kr: a; rs: a.oda.resimler; rotation: bc.ayak; sol: bc.sn } }
        Item { x: bc.x1; y: bc.y1; Parca { ad: "a_baldir"; kr: a; rs: a.oda.resimler; rotation: -bc.aci[1]; sol: bc.sn } }
        Parca { ad: "a_uyluk"; kr: a; rs: a.oda.resimler; rotation: -bc.aci[0]; sol: bc.sn }
    }
    // uzak kol ve bacak
    Kol { x: (a.omuz.x + 0.035) * a.m; y: -(a.omuz.y + 0.01) * a.m; aci: a.kf; sn: 0.62; el: a.gitar ? "a_onY" : a.poz === "perde" || a.poz === "it" || a.poz === "ulas" && a.hedefU ? "a_onA" : "a_onG" }
    Bacak { x: 0.03 * a.m; y: -(a.kal + 0.01) * a.m; aci: a.bf; ayak: a.afr; sn: 0.68 }
    Bacak { y: -a.kal * a.m; aci: a.bn; ayak: a.anr }
    Item { y: -a.kal * a.m; rotation: a.eg; Parca { y: -0.075 * a.m; ad: "a_govde"; kr: a; rs: a.oda.resimler } }
    Item {
        x: a.boyun.x * a.m; y: -a.boyun.y * a.m
        Item { rotation: a.eg * 0.7; Parca { ad: "a_atki"; kr: a; rs: a.oda.resimler } }
        Item { rotation: a.eg + a.bas; y: -0.004 * a.m; Parca { ad: a.basAd; kr: a; rs: a.oda.resimler } }
    }
    // atkının sarkan ucu
    Item { readonly property point p: a.gv(0.090, 0.45); visible: a.yuz !== "A" && opacity > 0.01; opacity: 1 - a.sm((a.afy - 0.10) / 0.16); x: p.x * a.m; y: -p.y * a.m; scale: 0.86; rotation: (a.yuruyor ? 9 + 7 * Math.sin(a.t * 13) : 1.6 * Math.sin(a.t * 1.3)) + (a.eg < 0 ? a.eg * 1.25 : a.eg * 0.25); Parca { ad: "a_uc"; kr: a; rs: a.oda.resimler } }
    Item {   // gitar
        visible: a.gitar
        x: a.gx * a.m; y: -a.gy * a.m; rotation: a.gr; scale: a.gs; transformOrigin: Item.TopLeft
        Parca { ad: "e_gitar"; kr: a; rs: a.oda.resimler }
        Parca {   // sapı saran parmaklar: uzak elin ucu sapın neresindeyse orada
            readonly property real z_: { var r = a.gr / 57.29578; return (a.efx - a.gx) * Math.sin(r) + (a.efy - a.gy) * Math.cos(r); }
            readonly property real uz: { var r = a.gr / 57.29578; return Math.abs((a.efx - a.gx) * Math.cos(r) - (a.efy - a.gy) * Math.sin(r)); }
            visible: a.poz === "gitar" && uz < 0.05 && z_ > 0.2; y: -z_ * a.m; ad: a.akor % 2 ? "a_parmak1" : "a_parmak0"; kr: a; rs: a.oda.resimler; sol: 0.8
        }
    }
    // elindeki eşya ve yakın kol
    readonly property real avx: omuz.x + 0.215 * Math.sin(kn[0] / 57.29578) + 0.285 * Math.sin(kn[1] / 57.29578)
    readonly property real avy: omuz.y - 0.215 * Math.cos(kn[0] / 57.29578) - 0.285 * Math.cos(kn[1] / 57.29578)
    Parca {   // kucağındaki mısır kâsesi
        readonly property real q: a.sm(a.kaseT)
        visible: a.kase; x: (a.kx0 + (0.235 - a.kx0) * q) * a.m; y: -(a.ky0 + (a.kal + 0.140 - a.ky0) * q) * a.m; ad: "e_misir"; kr: a; rs: a.oda.resimler
    }
    Item {   // kepçe tencerenin ön kenarının altında görünmez
        id: aletK
        readonly property real alt_: a.alet === "kepce" ? a.tencereY : -0.3
        x: -2 * a.m; width: 4 * a.m; y: -2.4 * a.m; height: (2.4 - alt_) * a.m; clip: a.alet === "kepce"
        visible: a.alet !== ""
        Item {
            x: (2 + a.avx) * a.m; y: (2.4 - a.avy) * a.m; rotation: a.aletAci
            Parca {
                readonly property var yr: a.tutY[a.alet] || [0, 0]
                x: yr[0] * a.m; y: -yr[1] * a.m
                ad: a.alet !== "" ? "e_" + a.alet : ""; kr: a; rs: a.oda.resimler
            }
        }
    }
    Parca { visible: a.poz === "patlak" && a.pt % 3.4 > 0.42 && a.pt % 3.4 < 1.22; x: (a.avx + 0.005) * a.m; y: -(a.avy - 0.012) * a.m; ad: "e_patlak"; kr: a; rs: a.oda.resimler }
    Kol { x: a.omuz.x * a.m; y: -a.omuz.y * a.m; aci: a.kn; el: a.alet !== "" && a.alet !== "kitap" || a.gitar ? "a_onY" : (a.poz === "uzan" || a.poz === "perde" || a.poz === "ulas" || a.poz === "it" ? "a_onA" : "a_onG") }
}
