import QtQuick

// Odada duran, adamın alıp bırakabildiği küçük eşya (fincan, kitap, kumanda, mısır kâsesi).
// "yerinde" ya da "elde"; bırakılınca elinden durduğu yere yumuşakça oturur.
Karakter {
    id: e
    property string durum: "yerinde"
    property string ad: ""
    property var ev: [0, 0, 7]             // durduğu yer
    property var k0: [0, 0, 7]; property real kt: 1
    solM: 0.22; sagM: 0.22; ustM: 0.30; altM: 0.12; pay: 0.03
    gor: durum === "elde" ? 0 : 1
    function yerles(y) { ev = y; kx = y[0]; ky = y[1]; d = y[2]; kt = 1; durum = "yerinde"; }
    function al() { durum = "elde"; }
    // adamın elindeki yerden y noktasına
    function koy(adam, y) {
        var o = adam.tutY[adam.alet] || [0, 0];
        k0 = [adam.kx + adam.yon * (adam.avx + o[0]), adam.avy + o[1], adam.d - 0.03]; ev = y; kx = k0[0]; ky = k0[1]; d = k0[2]; kt = 0; durum = "yerinde";
    }
    function ilerle(dt) {
        if (kt >= 1 || durum !== "yerinde") return;
        kt = Math.min(1, kt + dt / 0.28); var q = kt * kt * (3 - 2 * kt);
        kx = k0[0] + (ev[0] - k0[0]) * q; ky = k0[1] + (ev[1] - k0[1]) * q + 0.05 * Math.sin(Math.PI * kt) * Math.min(1, Math.abs(ev[0] - k0[0]) * 6); d = k0[2] + (ev[2] - k0[2]) * q;
    }
    Parca { ad: e.ad; kr: e; rs: e.oda.resimler }
}
