import QtQuick

// v8.3: baykuşun ayıyı izlemesi. Ayı sahnedeyken konmuş baykuş başını yavaşça ondan yana çevirir ve
// geçerken takip eder. Ayı durup ona bakınca çabucak önüne döner, birkaç kez gözünü kırpar, hiçbir şey
// olmamış gibi yapar; ayı yoluna devam edince biraz bekleyip yine izler. Ayı yokken etkisi sıfırdır:
// başın her zamanki dönüşü Kuslar.qml ve Hayat.qml'de. Biri kar baykuşu, biri kuru ağaçtaki için (main.qml).
QtObject {
    id: b
    property var ayi: null               // AyiOlayi
    property bool oturuyor: false
    property real px: 0                  // baykuşun ekrandaki yeri (piksel)
    property real menzil: 300            // başın yana dayanması için gereken uzaklık (piksel)
    property real bakmaYeri: 100         // ayının durup ona baktığı uzaklık (piksel)
    property int yon: 1                  // baykuşun aynası
    property bool bakildi: false         // bu gelişte ayı bir kez durup baktı
    property real agirlik: 0             // 0 her zamanki dönüş, 1 ayıya bakış
    property real don: 0
    property real masum: 0               // önüne dönüp masum durma süresi (sn)
    property real sure: 0
    readonly property bool kirp: masum > 0 && agirlik > 0.5 && (sure % 0.85) < 0.17
    function karistir(d) { return d * (1 - agirlik) + don * agirlik; }
    function ilerle(dt) {
        var v = oturuyor && ayi !== null && ayi.sahnede;
        if (!v) { bakildi = false; masum = 0; if (agirlik === 0) return; }
        agirlik = Math.max(0, Math.min(1, agirlik + (v ? dt * 0.8 : -dt * 0.6)));
        if (!v) return;
        if (ayi.bakiyor(b)) { if (masum <= 0) sure = 0.55; masum = 1.4; }
        else masum = Math.max(0, masum - dt);
        sure += dt;
        var hedef = masum > 0 ? 0 : yon * Math.max(-1.12, Math.min(1.12, (ayi.basPx - px) / Math.max(1, menzil)));
        don += (hedef - don) * (1 - Math.exp(-dt * (masum > 0 ? 9 : 1.5)));
    }
}
