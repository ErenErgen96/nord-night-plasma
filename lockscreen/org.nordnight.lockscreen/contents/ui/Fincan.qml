import QtQuick

// Masadaki kırmızı fincan: kedi iter, düşer, seker, yuvarlanır.
Karakter {
    id: f
    property string durum: "masada"       // masada, elde, dusuyor, yerde
    property var ev: [-0.93, 0.704, 6.42]; property var k0: [0, 0, 7]; property real kt: 1; readonly property var masaY: [-0.93, 0.704, 6.42]
    property real aci: 0; property real vx: 0; property real vy: 0; property real va: 0; property real hx: -0.93
    kx: -0.93; ky: 0.704; d: 6.42; gor: durum === "elde" ? 0 : 1
    solM: 0.2; sagM: 0.2; ustM: 0.25; altM: 0.15
    function sifirla() { hx = -0.93; kx = -0.93; ky = 0.704; d = 6.42; aci = 0; }
    // adamın elinden y noktasına: masa ya da kolçak ("kolda")
    function koy(adam, y, dr) { var o = adam.tutY.fincan; k0 = [adam.kx + adam.yon * (adam.avx + o[0]), adam.avy + o[1], adam.d - 0.03]; ev = y; kx = k0[0]; ky = k0[1]; d = k0[2]; hx = y[0]; aci = 0; kt = 0; durum = dr || "masada"; }
    function durt() { hx = kx + 0.030; }
    function dusur() { durum = "dusuyor"; vx = 0.42; vy = 0.25; va = 260; }
    function ilerle(dt) {
        if (kt < 1 && (durum === "masada" || durum === "kolda")) { kt = Math.min(1, kt + dt / 0.28); var q = kt * kt * (3 - 2 * kt); kx = k0[0] + (ev[0] - k0[0]) * q; ky = k0[1] + (ev[1] - k0[1]) * q + 0.05 * Math.sin(Math.PI * kt) * Math.min(1, Math.abs(ev[0] - k0[0]) * 6); d = k0[2] + (ev[2] - k0[2]) * q; return; }
        if (durum === "kolda") return;
        if (durum === "masada") { kx += (hx - kx) * Math.min(1, dt * 14); return; }
        if (durum !== "dusuyor" && durum !== "yerde") return;
        if (durum === "dusuyor") {
            vy -= 9.8 * dt * 0.75; kx += vx * dt; ky += vy * dt; aci += va * dt; d += (6.22 - d) * Math.min(1, dt * 2);
            if (ky < 0.045) { ky = 0.045; if (vy < -0.8) { vy = -vy * 0.32; va = 160; } else { durum = "yerde"; ky = 0.0; aci = 92; va = 0; } }
        } else { ky = 0.040; if (kx > -0.10) vx = 0; kx += vx * dt; aci = 92 + 4 * Math.sin(kx * 40); vx *= Math.exp(-dt * 2.2); }
    }
    Item { readonly property bool dik: f.durum === "masada" || f.durum === "kolda"; y: dik ? 0 : -0.045 * f.m; rotation: f.aci; Parca { y: parent.dik ? 0 : 0.045 * f.m; ad: "e_fincan"; kr: f; rs: f.oda.resimler } }
}
