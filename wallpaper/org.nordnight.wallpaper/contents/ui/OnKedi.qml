import QtQuick

// Nord Gece v7: on dakikadır bilgisayara dokunulmayınca kulübenin kedisi kapıdan çıkıp soldaki tepenin
// ardına yürür, az sonra ön planda soldan gelir, tabelanın tahtasına sıçrar ve üstünde top gibi kıvrılıp
// uyur (nefes alıp verir). Sen dönünce uyanır, gerinir, atlayıp gider ve kulübeye döner.
// Ayı tabelaya gelirse uyanıp kabarır ve kaçar.
Item {
    id: ok

    property Item hayat: null
    property Item tabela: null
    property bool tabelaVar: true
    property bool bosta: false
    property real gece: 1
    property real parlak: 1

    readonly property real ww: width
    readonly property real hh: height
    readonly property real b: hh * 0.034
    readonly property bool hareketli: mod !== "" && mod !== "uyu"
    readonly property bool uyuyor: mod === "uyu"

    property string mod: ""              // "", bekle, gel, cik, yuru, uyu, uyan, in, git, kac
    property real kx: -0.05
    property real ky: 0
    property int yon: 1
    property string poz: "yuru"
    property real st: 0
    property real zaman: 0
    property var bas0: ({ x: 0, y: 0 })

    function yer(x) { return hh * (0.951 + 0.003 * Math.sin(x / Math.max(1, ww) * 11.0)); }
    function tahta(f) { return tabela ? tabela.nokta("tahta", f, ok) : { x: ww * 0.15, y: hh * 0.80 }; }
    function dip() { return tabela ? tabela.nokta("dip", 0, ok) : { x: ww * 0.25, y: hh * 0.95 }; }
    function korkut() { if (mod !== "" && mod !== "bekle" && mod !== "git" && mod !== "kac") { mod = "kac"; st = 0; } }

    function ilerle(dt) {
        zaman += dt;
        if (mod === "") {
            if (bosta && tabelaVar && tabela && hayat && hayat.kediTabelayaGitsin()) { mod = "bekle"; st = 0; }
            return;
        }
        st += dt;
        if (mod === "bekle") {
            if (!bosta) { mod = ""; hayat.kediDondu(); return; }
            if (st > 8) { mod = "gel"; st = 0; kx = -b * 1.5; ky = yer(kx); yon = 1; }
            return;
        }
        if (mod === "gel") {
            var hedef = dip().x + hh * 0.015;
            poz = "yuru"; yon = 1;
            kx += Math.min(hedef - kx, hh * 0.045 * dt); ky = yer(kx);
            if (hedef - kx < 0.5) { mod = "cik"; st = 0; bas0 = { x: kx, y: ky }; }
        } else if (mod === "cik" || mod === "in") {
            var q = mod === "cik" ? tahta(0.90) : { x: tahta(0.04).x - hh * 0.03, y: yer(tahta(0.04).x - hh * 0.03) };
            var T = 0.7, k = Math.min(1, st / T);
            poz = "zipla"; yon = q.x > bas0.x ? 1 : -1;
            kx = bas0.x + (q.x - bas0.x) * k;
            ky = bas0.y + (q.y - bas0.y) * k - hh * 0.035 * 4 * k * (1 - k);
            if (k >= 1) {
                if (mod === "cik") { mod = "yuru"; st = 0; }
                else { mod = "git"; st = 0; }
            }
        } else if (mod === "yuru") {
            var p = tahta(0.25);
            poz = "yuru"; yon = -1;
            kx -= Math.min(kx - p.x, hh * 0.030 * dt); ky = tahta(Math.max(0.05, Math.min(0.95, 0.25 + (kx - p.x) / Math.max(1, tahta(1).x - tahta(0).x)))).y;
            if (kx - p.x < 0.5) { mod = "uyu"; st = 0; poz = "otur"; }
        } else if (mod === "uyu") {
            poz = st < 2.5 ? "otur" : "uyku";
            var pt = tahta(0.25); kx = pt.x; ky = pt.y;
            if (!bosta && st > 3) { mod = "uyan"; st = 0; }
        } else if (mod === "uyan") {
            poz = st < 1.8 ? "otur" : "karsila";
            if (st > 3.0) { mod = "in"; st = 0; bas0 = { x: kx, y: ky }; }
        } else if (mod === "git" || mod === "kac") {
            if (mod === "kac" && st < 1.1) { poz = "kabar"; return; }
            if (mod === "kac" && ky < yer(kx) - 2) { ky = Math.min(yer(kx), ky + hh * 0.25 * dt); }
            poz = mod === "kac" ? "kos" : "yuru"; yon = -1;
            kx -= hh * (mod === "kac" ? 0.16 : 0.045) * dt;
            if (mod === "git" || ky >= yer(kx) - 2) ky = yer(kx);
            if (kx < -b * 2) { mod = ""; if (hayat) hayat.kediDondu(); }
        }
    }

    Kedi {
        visible: ok.mod !== "" && ok.mod !== "bekle"
        x: ok.kx; y: ok.ky
        b: ok.b
        yon: ok.yon; poz: ok.poz; t: ok.zaman
        renk: Qt.rgba(Math.min(1, (0.22 - 0.15 * ok.gece) * ok.parlak), Math.min(1, (0.22 - 0.145 * ok.gece) * ok.parlak), Math.min(1, (0.25 - 0.16 * ok.gece) * ok.parlak), 1)
        gozIsik: 0.3
    }
}
