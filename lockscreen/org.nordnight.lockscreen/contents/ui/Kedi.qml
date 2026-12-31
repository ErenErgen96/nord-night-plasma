import QtQuick

// Kara kedi, içeride. Pozlar tüylü resimlerden; yürüyüş sekiz kare. (0,0) patilerinin altı.
Karakter {
    id: k
    property string poz: "uyku"           // uyku, otur, bak, yuru, yan, pati, zipla, gerin
    property real t: 0
    property real pt: 0
    property real adim: 0
    property real kirpT: 3
    property real kuyrukT: 0
    property real patiK: 0                // 0..3
    property real egim: 0
    pay: 0.22; solM: 0.60; sagM: 0.60; ustM: 0.62; altM: 0.10
    readonly property bool oturuyor: poz === "otur" || poz === "bak" || poz === "pati" || poz === "mahmur"
    readonly property string kare_: poz === "uyku" ? "k_uyku" : poz === "yuru" ? "k_yuru" + (Math.floor(adim * 8) % 8)
        : poz === "yan" ? (Math.sin(t * 0.7) + Math.sin(t * 0.23) > 1.1 ? "k_yan2" : "k_yan") : poz === "zipla" ? "k_zipla" : poz === "gerin" ? "k_gerin"
        : poz === "pati" ? "k_pati" + Math.max(1, Math.min(3, Math.round(patiK))) : poz === "bak" ? "k_oturB" : (poz === "mahmur" || kirpT < 0 ? "k_oturK" : "k_otur")
    // çizili gözlerin ortası (metre, patilerin altından): [x, y, gözbebeği kayması]; kapalıyken boş
    readonly property var gozler: kare_ === "k_oturB" && kirpT >= 0 ? [[0.0134, 0.3363, 0.10], [0.0752, 0.3352, -0.02]] : kare_ === "k_otur" ? [[0.0744, 0.3300, 0.10]] : []
    function ilerle(dt) { t += dt; pt += dt; kirpT -= dt; if (kirpT < -0.18) kirpT = 2 + Math.random() * 5; kuyrukT += dt; if (gec < 1) gec = Math.min(1, gec + dt / 0.17); }
    readonly property real nf: poz === "uyku" || poz === "yan" ? 1 + 0.018 * Math.sin(t * 1.5) : 1 + 0.004 * Math.sin(t * 2.4)
    // poz değişince eski resim kısa bir an altta kalır: sert kesme olmasın (yürüyüş kareleri hariç)
    property string eski: ""; property string simdi: ""; property real gec: 1
    onKare_Changed: { var yu = kare_.indexOf("k_yuru") === 0 && simdi.indexOf("k_yuru") === 0, kr_ = (kare_ === "k_oturK") !== (simdi === "k_oturK") && poz !== "mahmur", pt_ = kare_.indexOf("k_pati") === 0 && simdi.indexOf("k_pati") === 0; eski = simdi; gec = yu || kr_ || pt_ || simdi === "" ? 1 : 0; simdi = kare_; }
    Item {
        rotation: k.egim
        Parca {   // sallanan kuyruk
            readonly property var dizi: [0, 0, 1, 2, 3, 3, 2, 1]
            visible: k.oturuyor
            ad: "k_kuy" + dizi[Math.floor(k.kuyrukT * 2.6) % 8]; kr: k; rs: k.oda.resimler
        }
        Parca { visible: k.gec < 1; opacity: Math.min(1, 2 - 2 * k.gec); ad: k.gec < 1 ? k.eski : ""; kr: k; rs: k.oda.resimler }
        Parca { opacity: Math.min(1, 0.15 + 1.7 * k.gec); ad: k.kare_; kr: k; rs: k.oda.resimler; transform: Scale { yScale: k.nf } }
    }
}
