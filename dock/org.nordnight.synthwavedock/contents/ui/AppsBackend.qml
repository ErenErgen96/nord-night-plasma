import QtQuick
import org.kde.plasma.plasma5support as P5Support
import org.kde.plasma.plasmoid
import "AppList.js" as AppList
import "Dil.js" as Dil

// Uygulama listesi: .desktop dosyalarını küçük bir betikle (../code/apps.sh) okur.
// Plasma'nın iç modüllerine bağlı değil; kategori bilgisi de buradan gelir.
Item {
    id: be

    // v23: dil. apps.sh uygulama adlarını bu dile göre seçer; dil değişince liste tazelenir.
    readonly property bool ing: Dil.ingMi(Plasmoid.configuration ? Plasmoid.configuration.dil : 0)
    onIngChanged: refresh()

    property var apps: []          // [{ name, icon, key, cat, extra, path }]
    property bool ready: false
    property bool failed: false
    property double loadedAt: 0

    readonly property string script: {
        var u = Qt.resolvedUrl("../code/apps.sh").toString();
        return decodeURIComponent(u.replace(/^file:\/\//, ""));
    }

    function q(s) {
        return "'" + String(s).replace(/'/g, "'\\''") + "'";
    }

    property int n: 0
    function refresh() {
        src.connectSource(Dil.env(be.ing) + "sh " + q(be.script) + " #" + (be.n = be.n % 20 + 1));
    }
    // menü her açıldığında çağrılır; bir dakikadan eskiyse listeyi tazeler
    function refreshIfOld() {
        if (Date.now() - loadedAt > 60000)
            refresh();
    }

    function launch(app) {
        if (!app || !app.path)
            return;
        var id = String(app.key).replace(/\.desktop$/, "");
        src.connectSource("kioclient exec " + q(app.path) + " || gtk-launch " + q(id) + " #L" + (be.n = be.n % 20 + 1));
    }

    P5Support.DataSource {
        id: src
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            disconnectSource(source);
            if (source.indexOf(" #L") !== -1)
                return;
            var out = String(data["stdout"] || "");
            var list = AppList.parseDesktopList(out);
            if (list.length > 0) {
                be.apps = list;
                be.ready = true;
                be.failed = false;
            } else if (!be.ready) {
                be.failed = true;
            }
            be.loadedAt = Date.now();
        }
    }

    Component.onCompleted: refresh()
}
