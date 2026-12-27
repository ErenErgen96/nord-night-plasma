import QtQuick
import "Lyrics.js" as L

// Nord Gece v4: şarkının sözleri gölün yüzeyinde.
// Her satır, söyleneceği anda suyun altından bir yansıma gibi yavaşça netleşerek belirir; suya yatık
// durur (perspektifle basık: yakın kenarı geniş, uzak kenarı dar), ay ışığının suda yaptığı parıltı gibi
// yumuşak kenarlı ve hafif ışıltılıdır, harfleri su gibi dalgalanır. Söylenen kısım daha parlaktır.
// Satır bitince dalgayla dağılır. Ekranda gidip gelen şerit ya da çizgi yok; yalnızca yazı değişir.
// Zamanlar şarkının kendi saatinden hesaplanır: sarınca, durunca, geri alınca kendiliğinden uyar.
Item {
    id: sz

    // ---- girişler ----
    property var lines: []
    property real ms: 0                  // şarkının konumu (ms, kaydırma eklenmiş)
    property bool calar: false           // müzik çalıyor mu (çalmıyorsa hiç söz yok)
    property bool senkron: false         // zamanlı söz var mı
    property real hedefX: width * 0.535  // satırın ortası (piksel)
    property real hedefY: height * 0.752
    property real nabiz: 0
    property real t: 0                   // sahnenin saati (su kıpırtısı için)

    readonly property real eh: height
    readonly property real px: eh * 0.026            // yazı boyu (v3'ün yaklaşık üçte ikisi)
    readonly property int ci: senkron ? L.indexAt(lines, ms) : -2

    opacity: calar ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 1400; easing.type: Easing.InOutQuad } }
    visible: opacity > 0.01

    function sm(x) { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x); }

    component SozSatiri: Item {
        id: ss
        required property int index
        anchors.fill: parent

        // bu yuva hangi satırı gösteriyor: (ci-1, ci, ci+1) içinden 3'e bölümünden kalanı index olan
        readonly property int j: {
            if (!sz.senkron) return -1;
            for (var q = sz.ci - 1; q <= sz.ci + 1; q++)
                if (((q % 3) + 3) % 3 === index) return q;
            return -1;
        }
        readonly property var ln: (j >= 0 && j < sz.lines.length) ? sz.lines[j] : null
        readonly property string yazi: ln ? ln.text : ""
        readonly property real t0: ln ? ln.t : 0
        readonly property real tSon: {
            if (!ln) return 0;
            var sonraki = j + 1 < sz.lines.length ? sz.lines[j + 1].t : t0 + 7000;
            return Math.min(sonraki, t0 + Math.max(4500, yazi.length * 150 + 3000));
        }
        // suyun altından netleşerek belirir; sonraki satır gelirken dalgayla dağılır
        readonly property real belir: sz.sm((sz.ms - (t0 - 450)) / 750)
        readonly property real dagil: Math.max(0, Math.min(1, (sz.ms - (tSon - 450)) / 1100))
        readonly property bool aktif: yazi !== "" && belir > 0.001 && dagil < 1
        readonly property real dolum: j < sz.ci ? 1 : (j === sz.ci ? L.fillAt(sz.lines, j, sz.ms) : 0)
        visible: aktif

        // yazının kendisi (ekranda görünmez, yalnızca suya çizilecek dokuyu verir)
        Item {
            id: metinKutu
            width: Math.round(sz.width * 0.56)
            height: Math.round(metin.height)
            Text {
                id: metin
                width: parent.width
                text: ss.yazi
                horizontalAlignment: Text.AlignHCenter
                font.family: "Noto Serif"
                font.italic: true
                font.pixelSize: Math.round(sz.px)
                font.letterSpacing: sz.px * 0.04
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: Math.round(sz.px * 0.6)
                color: "#b9c6d8"                       // ay ışığı gümüşü
            }
            Item {   // söylenen kısım: daha parlak, hafif sıcak beyaz
                clip: true
                width: (parent.width - metin.contentWidth) / 2 + metin.contentWidth * ss.dolum
                height: parent.height
                visible: ss.dolum > 0.001
                Text {
                    width: metinKutu.width
                    text: metin.text
                    horizontalAlignment: Text.AlignHCenter
                    font: metin.font
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: metin.minimumPixelSize
                    color: "#fff4dc"
                }
            }
        }
        ShaderEffectSource {
            id: kaynak
            sourceItem: metinKutu
            hideSource: true
            live: ss.aktif
        }
        // suyun yüzeyine yatık, dalgalanan, parıldayan satır
        ShaderEffect {
            width: metinKutu.width
            height: metinKutu.height * 0.86
            x: sz.hedefX - width / 2
            y: sz.hedefY - height / 2
            property var source: kaynak
            property real time: sz.t
            property real belir: ss.belir
            property real dagil: ss.dagil
            property real nabiz: sz.nabiz
            property size boyut: Qt.size(metinKutu.width, metinKutu.height)
            fragmentShader: Qt.resolvedUrl("shaders/soz_su.frag.qsb")
        }
    }

    Repeater {
        model: 3
        SozSatiri {}
    }
}
