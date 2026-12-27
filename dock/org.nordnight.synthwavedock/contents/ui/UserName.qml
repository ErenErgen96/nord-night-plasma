import QtQuick
import org.kde.coreaddons as KCoreAddons

// Kullanıcının adı (menüdeki selam için). Yüklenemezse selam adsız olur.
Item {
    KCoreAddons.KUser { id: user }
    readonly property string firstName: {
        var n = String(user.fullName || "").trim();
        if (n === "")
            n = String(user.loginName || "");
        n = n.split(" ")[0];
        return n.length > 0 ? n.charAt(0).toLocaleUpperCase("tr-TR") + n.slice(1) : "";
    }
}
