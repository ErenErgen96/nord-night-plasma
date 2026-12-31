import QtQuick
import org.kde.plasma.plasma5support as P5Support

// Kilit ekranının dışarıdan öğrendiği iki şey, ikisi de bu bilgisayardan (ağ yok):
//  - Müzik çalıyor mu (MPRIS, 6 saniyede bir): çalıyorsa gramofonun plağı döner.
//  - ~/.cache/nord-gece/duvar.json varsa (isteğe bağlı duvar kağıdı v8.4 yazar): hava ve kuzey ışığının anı.
Item {
    id: k
    property var s: null
    property int n: 0
    readonly property string muzikCmd: "for p in $(busctl --user list --acquired --no-legend 2>/dev/null | awk '/org.mpris.MediaPlayer2./{print $1}'); do busctl --user --timeout=1 get-property \"$p\" /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2.Player PlaybackStatus 2>/dev/null; done | grep -q Playing && echo CALIYOR || echo DURUYOR"
    P5Support.DataSource {
        id: src
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            disconnectSource(source);
            if (!k.s) return;
            var o = String(data["stdout"] || "");
            if (source.indexOf(" #M") !== -1) k.s.muzik = o.indexOf("CALIYOR") >= 0;
            else if (source.indexOf(" #H") !== -1) k.hava(o);
        }
    }
    function hava(o) {
        try {
            var j = JSON.parse(o), yas = Date.now() / 1000 - Number(j.an);
            if (!(yas >= 0 && yas < 10800)) return;
            k.s.havaBulut = Math.max(0, Math.min(1, Number(j.bulut) || 0)); k.s.havaYagis = j.yagis === "kar" || j.yagis === "yagmur" ? j.yagis : ""; k.s.havaVar = true;
            if (yas < 90 && k.s.gt < 1.5) { if (j.t >= 0) k.s.t = (Number(j.t) + yas) % 20000; if (j.aurT >= 0) k.s.aurT = (Number(j.aurT) + yas) % 20000; }
        } catch (e) {}
    }
    onSChanged: if (s) { src.connectSource("cat \"$HOME/.cache/nord-gece/duvar.json\" 2>/dev/null #H1"); }
    Timer { interval: 6000; repeat: true; triggeredOnStart: true; running: k.s !== null && !k.s.duraklat; onTriggered: { k.n = k.n % 20 + 1; src.connectSource(k.muzikCmd + " #M" + k.n); } }
}
