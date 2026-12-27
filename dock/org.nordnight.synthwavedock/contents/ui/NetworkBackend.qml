import QtQuick
import org.kde.plasma.networkmanagement as PlasmaNM

// plasma-nm üzerinden ağ durumu. Yüklenemezse main.qml bunu yok sayar.
Item {
    PlasmaNM.NetworkStatus { id: status }
    PlasmaNM.ConnectionIcon { id: icon }
    PlasmaNM.EnabledConnections { id: enabled }
    PlasmaNM.Handler { id: handler }

    readonly property string iconName: icon.connectionIcon || ""
    readonly property string activeText: status.activeConnections || ""
    readonly property bool wifiOn: enabled.wirelessEnabled
    readonly property bool connecting: icon.connecting === true

    function setWifi(on) {
        handler.enableWireless(on);
    }
}
