import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: String(Qt.locale().name).indexOf("tr") === 0 ? "Genel" : "General"
        icon: "preferences-desktop-theme"
        source: "configGeneral.qml"
    }
}
