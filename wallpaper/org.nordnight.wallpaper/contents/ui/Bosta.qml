import QtQuick
import org.kde.plasma.plasma5support as P5Support

// Nord Gece v7: bilgisayara ne zamandır dokunulmadı?
// Wayland'de Plasma boşta kalma süresini doğrudan vermiyor (GetSessionIdleTime hata döndürüyor).
// Sırayla şunlara bakar:
//  1) install.sh'nin kurduğu küçük kullanıcı servisi (nord-gece-bosta.service, swayidle ile): 10 dakika
//     dokunulmayınca ~/.cache/nord-gece/bosta dosyasına 10, bir saat olunca 60, dokununca 0 yazar.
//     swayidle KWin'in boşta bildirimini (ext-idle-notify) kullanır; klavye ve fare her yerde sayılır.
//  2) GetSessionIdleTime çalışıyorsa (X11 ya da ileride düzelirse) onu.
//  3) Hiçbiri yoksa yaklaşık bir tahmin: masaüstünün üstünde fare kıpırdadığında, ya da öndeki
//     pencere değiştiğinde "dokunuldu" sayar (başka bir pencerede yazarken bunu göremez).
// Duvar kağıdı çalışırken 20 saniyede bir (boştayken 10 saniyede bir) okur; dururken hiç okumaz.
Item {
    id: bo
    property bool calis: true
    property string test: ""             // önizleme / deneme: "bosta10", "ninni"
    readonly property real dakika: test === "ninni" ? 61 : (test === "bosta10" ? 11 : olcu)
    readonly property bool bosta10: dakika >= 10
    readonly property bool bosta60: dakika >= 60
    property real olcu: 0
    property string kaynak: "tahmin"
    property double sonDokunus: Date.now()
    function dokunuldu() { sonDokunus = Date.now(); if (kaynak === "tahmin") olcu = 0; }

    readonly property string komut: "f=\"$HOME/.cache/nord-gece/bosta\"; echo \"S:$(systemctl --user is-active nord-gece-bosta.service 2>/dev/null)\"; "
        + "echo \"F:$(cat \"$f\" 2>/dev/null)\"; "
        + "echo \"B:$(busctl --user call org.freedesktop.ScreenSaver /ScreenSaver org.freedesktop.ScreenSaver GetSessionIdleTime 2>/dev/null)\""
    property int n: 0
    P5Support.DataSource {
        id: ds
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => { disconnectSource(source); bo.coz(String(data["stdout"] || "")); }
    }
    function coz(out) {
        var S = "", F = "", B = "";
        var l = out.split("\n");
        for (var i = 0; i < l.length; i++) {
            if (l[i].indexOf("S:") === 0) S = l[i].slice(2).trim();
            else if (l[i].indexOf("F:") === 0) F = l[i].slice(2).trim();
            else if (l[i].indexOf("B:") === 0) B = l[i].slice(2).trim();
        }
        var eski = kaynak;
        if (S === "active" && F !== "" && !isNaN(parseFloat(F))) { kaynak = "swayidle"; olcu = parseFloat(F); }
        else {
            var m = B.match(/^u\s+(\d+)/);
            var ms = m ? parseInt(m[1]) : 0;
            if (m && ms > 0) { kaynak = "ScreenSaver"; olcu = ms / 60000; }
            else { kaynak = "tahmin"; olcu = (Date.now() - sonDokunus) / 60000; }
        }
        if (eski !== kaynak) console.warn("NordGece: boşta kalma süresi şuradan okunuyor: " + kaynak);
    }
    Timer {
        interval: bo.bosta10 ? 10000 : 20000
        running: bo.calis
        repeat: true
        triggeredOnStart: true
        onTriggered: ds.connectSource(bo.komut + " #B" + (bo.n = bo.n % 20 + 1))
    }
    onCalisChanged: if (calis) dokunuldu()      // masaüstü yeniden görününce: biri bir şeyle uğraşıyordu
}
