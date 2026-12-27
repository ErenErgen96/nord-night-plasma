.pragma library
// v23: dock'un dili. Ayar "dil": 0 sistemin dili (Türkçeyse Türkçe, değilse İngilizce), 1 Türkçe, 2 English.
// Her QML dosyası kendi "ing" özelliğini şu satırla kurar:
//   readonly property bool ing: Dil.ingMi(Plasmoid.configuration.dil)
// ve yazıları dl("Türkçe", "English") ile verir. Ayar değişince bağlar kendiliğinden yenilenir.

function ingMi(secim) {
    var s = Number(secim);
    if (s === 2)
        return true;
    if (s === 1)
        return false;
    return String(Qt.locale().name).indexOf("tr") !== 0;
}

// Betiklere (code/*.sh) verilecek ön ek: "DOCK_DIL=en " ya da "DOCK_DIL=tr ".
function env(ing) {
    return "DOCK_DIL=" + (ing ? "en" : "tr") + " ";
}
