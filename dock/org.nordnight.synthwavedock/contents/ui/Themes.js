.pragma library
// v16 tema verisi. Renk adları synthwave'den kaldı (pink, cyan...): sade temalarda bunlar
// "vurgu", "ikinci vurgu", "çizgi" gibi rollere karşılık gelir.
//   neon:   kenar gradyanı, hale, çakma, gölgeli saat
//   motion: süs animasyonları (Kroko dansı, sarsılma, disko topu, güneş nabzı)
//   mascot: Kroko görünür
//   retro:  Audiowide yazı tipi
var ORDER = ["synthwave", "cam", "mono", "pastel"];
var LABELS = { synthwave: "Synthwave", cam: "Cam", mono: "Mono", pastel: "Pastel" };
// v23: İngilizce adlar (cam -> Glass)
var LABELS_EN = { synthwave: "Synthwave", cam: "Glass", mono: "Mono", pastel: "Pastel" };
function labelOf(name, ing) { return (ing ? LABELS_EN : LABELS)[name] || LABELS[name] || String(name); }

var T = {
    synthwave: {
        neon: true, motion: true, mascot: true, retro: true, light: false,
        pink: "#ff2fa8", hotPink: "#ff5fd2", cyan: "#2de2e6", violet: "#a24bff", night: "#14082a",
        sunTop: "#ffe156", sunMid: "#ff8a3d", sunBottom: "#ff2fa8",
        text: "#f8eaff", textDim: "#c49ae8",
        green: "#3dffa0", red: "#ff3b5c", amber: "#ffb347",
        croc: "#2fd98f", crocDark: "#16935f", crocBelly: "#d4ffb8", gold: "#ffd34d",
        islandTop: "#290f4c", islandBottom: "#0d051f",   // = Qt.rgba(0.16,0.06,0.30) / (0.05,0.02,0.12)
        islandMul: 1.0, panelMul: 1.0,
        border: "#a24bff", borderAlpha: 1.0, highlight: "#1fffffff",
        radius: 0.36, deep: "#0d051f", deepAlt: "#140829",
        eq1: "#ff5fd2", eq2: "#a24bff", eq3: "#2de2e6"
    },
    // macOS dock'a yakın: dumanlı buzlu cam. Gerçek bulanıklık panelin kendi ayarına bağlı.
    cam: {
        neon: false, motion: false, mascot: false, retro: false, light: false,
        pink: "#7fb6ff", hotPink: "#a6ccff", cyan: "#82d6ff", violet: "#c9d3e2", night: "#1b1e25",
        sunTop: "#ffffff", sunMid: "#dfe6f0", sunBottom: "#9fb0c8",
        text: "#ffffff", textDim: "#c6cdd8",
        green: "#32d74b", red: "#ff453a", amber: "#ffd60a",
        croc: "#32d74b", crocDark: "#248a3d", crocBelly: "#e8ffe8", gold: "#ffd60a",
        islandTop: "#a65c6170", islandBottom: "#a6262932",
        islandMul: 1.0, panelMul: 1.55,
        border: "#ffffff", borderAlpha: 0.26, highlight: "#55ffffff",
        radius: 0.44, deep: "#15171c", deepAlt: "#1e2128",
        eq1: "#ffffff", eq2: "#dfe8f5", eq3: "#a6ccff"
    },
    // siyah zemin, beyaz ince yazı, parlama yok
    mono: {
        neon: false, motion: false, mascot: false, retro: false, light: true,
        pink: "#ffffff", hotPink: "#ffffff", cyan: "#e8e8e8", violet: "#5e5e5e", night: "#000000",
        sunTop: "#ffffff", sunMid: "#bdbdbd", sunBottom: "#8a8a8a",
        text: "#f2f2f2", textDim: "#8e8e8e",
        green: "#9ad5a6", red: "#ff7b7b", amber: "#e3c68e",
        croc: "#e0e0e0", crocDark: "#8a8a8a", crocBelly: "#ffffff", gold: "#e0e0e0",
        islandTop: "#0c0c0c", islandBottom: "#000000",
        islandMul: 1.15, panelMul: 1.04,
        border: "#ffffff", borderAlpha: 0.16, highlight: "#00ffffff",
        radius: 0.24, deep: "#000000", deepAlt: "#0b0b0b",
        eq1: "#ffffff", eq2: "#ffffff", eq3: "#ffffff"
    },
    // Nord benzeri soluk mavi-gri
    pastel: {
        neon: false, motion: false, mascot: false, retro: false, light: false,
        pink: "#b48ead", hotPink: "#b48ead", cyan: "#88c0d0", violet: "#677691", night: "#2e3440",
        sunTop: "#ebcb8b", sunMid: "#d08770", sunBottom: "#b48ead",
        text: "#eceff4", textDim: "#a3aec2",
        green: "#a3be8c", red: "#bf616a", amber: "#ebcb8b",
        croc: "#a3be8c", crocDark: "#6f8a5c", crocBelly: "#e5f0d8", gold: "#ebcb8b",
        islandTop: "#3b4252", islandBottom: "#2e3440",
        islandMul: 1.12, panelMul: 1.04,
        border: "#4c566a", borderAlpha: 1.0, highlight: "#10ffffff",
        radius: 0.32, deep: "#272c36", deepAlt: "#2e3440",
        eq1: "#88c0d0", eq2: "#81a1c1", eq3: "#b48ead"
    }
};

function get(name) { return T[name] || T.synthwave; }
function valid(name) { return T[name] !== undefined; }
function next(name) { var i = ORDER.indexOf(name); return ORDER[(i + 1) % ORDER.length]; }
