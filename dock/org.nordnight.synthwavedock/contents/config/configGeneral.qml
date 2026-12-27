import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    property string cfg_dockTheme: "synthwave"
    readonly property var themeIds: ["synthwave", "cam", "mono", "pastel"]
    property alias cfg_showMascot: showMascot.checked
    property alias cfg_showNowPlaying: showNowPlaying.checked
    property alias cfg_showEqualizer: showEqualizer.checked
    property alias cfg_showApps: showApps.checked
    property alias cfg_showVpn: showVpn.checked
    property alias cfg_showClock: showClock.checked
    property alias cfg_showDesktopButton: showDesktopButton.checked
    property alias cfg_showSystem: showSystem.checked
    property alias cfg_showControl: showControl.checked
    property alias cfg_netInDock: netInDock.checked
    property alias cfg_showShot: showShot.checked
    property alias cfg_discoBall: discoBall.checked
    property alias cfg_showClipboard: showClipboard.checked
    property alias cfg_showUpdates: showUpdates.checked
    property alias cfg_updateBadge: updateBadge.checked
    property alias cfg_updateInterval: updateInterval.value
    property alias cfg_showBell: showBell.checked
    property alias cfg_ownMenu: ownMenu.checked
    property alias cfg_onlyCurrentScreen: onlyCurrentScreen.checked
    property alias cfg_onlyCurrentDesktop: onlyCurrentDesktop.checked
    property alias cfg_islandOpacity: islandOpacity.value
    property alias cfg_audioUrl: audioUrl.text
    property alias cfg_dropMoves: dropMoves.checked
    property alias cfg_dropRatio: dropRatio.realValue
    property alias cfg_dropMinBass: dropMinBass.value
    property alias cfg_dropCooldown: dropCooldown.value
    property alias cfg_vpnCommand: vpnCommand.text
    property alias cfg_vpnInterval: vpnInterval.value
    property alias cfg_tailscaleVpn: tailscaleVpn.checked
    property alias cfg_vpnFavorite: vpnFavorite.text
    property alias cfg_vpnLanAccess: vpnLanAccess.checked
    property alias cfg_vpnMullvadVerify: vpnMullvadVerify.checked

    Kirigami.FormLayout {
        QQC2.ComboBox {
            id: themeBox
            Kirigami.FormData.label: "Tema:"
            model: ["Synthwave", "Cam (buzlu, sade)", "Mono (siyah-beyaz)", "Pastel (Nord tonları)"]
            currentIndex: Math.max(0, themeIds.indexOf(cfg_dockTheme))
            onActivated: index => cfg_dockTheme = themeIds[index]
        }
        QQC2.Label {
            text: "Sade temalarda Kroko, neon parlama ve disko topu gizlenir; sağ tık menüsünden de değişir."
            wrapMode: Text.WordWrap
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            opacity: 0.7
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.CheckBox { id: showMascot; Kirigami.FormData.label: "Adacıklar:"; text: "Kroko'nun dans pisti" }
        QQC2.CheckBox { id: showNowPlaying; text: "Şu an çalan" }
        QQC2.CheckBox { id: showEqualizer; text: "Mini ekolayzer (ses servisi gerekir)" }
        QQC2.CheckBox { id: showApps; text: "Uygulamalar" }
        QQC2.CheckBox { id: showVpn; text: "VPN göstergesi" }
        QQC2.CheckBox { id: showClock; text: "Retro saat" }
        QQC2.CheckBox { id: showSystem; text: "Ses, ağ ve Bluetooth" }
        QQC2.CheckBox { id: showControl; text: "Kontrol paneli (sesin yanındaki dişli)"; enabled: showSystem.checked }
        QQC2.CheckBox { id: netInDock; text: "Wi-Fi ve Bluetooth simgeleri dock'ta da dursun"; enabled: showSystem.checked && showControl.checked }
        QQC2.CheckBox { id: showShot; text: "Ekran görüntüsü düğmesi (dişlinin yanında)"; enabled: showSystem.checked }
        QQC2.CheckBox { id: discoBall; text: "Kontrol panelinde disko topu"; enabled: showSystem.checked && showControl.checked }
        QQC2.CheckBox { id: showClipboard; text: "Kontrol panelinde pano geçmişi"; enabled: showSystem.checked && showControl.checked }
        QQC2.CheckBox { id: showUpdates; text: "Kontrol panelinde güncellemeler (yalnız sayar, kurmaz)"; enabled: showSystem.checked && showControl.checked }
        QQC2.CheckBox { id: updateBadge; text: "Güncelleme sayısı dişlinin köşesinde dursun"; enabled: showUpdates.checked && showUpdates.enabled }
        RowLayout {
            enabled: showUpdates.checked && showUpdates.enabled
            QQC2.Label { text: "Kaç dakikada bir sayılsın:" }
            QQC2.SpinBox { id: updateInterval; from: 15; to: 1440; stepSize: 15 }
        }
        QQC2.CheckBox { id: ownMenu; text: "Kroko'nun kendi menüsü (kapalıysa Plasma'nın başlatıcısı açılır)" }
        QQC2.CheckBox { id: showDesktopButton; text: "Masaüstünü göster düğmesi" }
        QQC2.CheckBox { id: showBell; text: "Bildirim zili (Plasma'nın Bildirimler öğesi panelde kalmalı)" }

        Item { Kirigami.FormData.isSection: true }

        QQC2.CheckBox { id: onlyCurrentScreen; Kirigami.FormData.label: "Uygulamalar:"; text: "Sadece bu ekrandaki pencereler" }
        QQC2.CheckBox { id: onlyCurrentDesktop; text: "Sadece bu masaüstündeki pencereler" }

        RowLayout {
            Kirigami.FormData.label: "Adacık opaklığı:"
            QQC2.Slider { id: islandOpacity; from: 30; to: 100; stepSize: 1; Layout.preferredWidth: Kirigami.Units.gridUnit * 10 }
            QQC2.Label { text: islandOpacity.value + "%" }
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.TextField {
            id: audioUrl
            Kirigami.FormData.label: "Ses servisi adresi:"
            Layout.preferredWidth: Kirigami.Units.gridUnit * 18
            placeholderText: "boş bırakırsan ekolayzer kapanır"
        }
        Item { Kirigami.FormData.isSection: true }

        QQC2.CheckBox {
            id: dropMoves
            Kirigami.FormData.label: "Drop anı:"
            text: "Kroko drop'ta bir hareket yapsın (ses servisi gerekir)"
        }
        QQC2.SpinBox {
            id: dropRatio
            Kirigami.FormData.label: "Bas sıçraması (ortalamanın katı):"
            enabled: dropMoves.checked
            from: 110; to: 500; stepSize: 10
            property real realValue: value / 100
            onRealValueChanged: value = Math.round(realValue * 100)
            textFromValue: (v, locale) => (v / 100).toFixed(1) + "x"
            valueFromText: (text, locale) => Math.round(parseFloat(String(text).replace(",", ".")) * 100)
            onValueModified: realValue = value / 100
        }
        QQC2.SpinBox {
            id: dropMinBass
            Kirigami.FormData.label: "En az bas (%):"
            enabled: dropMoves.checked
            from: 0; to: 100
        }
        QQC2.SpinBox {
            id: dropCooldown
            Kirigami.FormData.label: "İki drop arası en az (sn):"
            enabled: dropMoves.checked
            from: 3; to: 300
        }
        QQC2.Label {
            text: "Konfetiyle aynı anda tepki vermesi için hologramdaki değerlerle aynı yap. Çift tık: deneme hareketi, Shift + çift tık: kombo."
            font: Kirigami.Theme.smallFont
            opacity: 0.7
            wrapMode: Text.WordWrap
            Layout.maximumWidth: Kirigami.Units.gridUnit * 24
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.TextField {
            id: vpnCommand
            Kirigami.FormData.label: "VPN kontrol komutu:"
            Layout.preferredWidth: Kirigami.Units.gridUnit * 24
        }
        QQC2.Label {
            text: "Komut \"on\" yazarsa VPN açık, başka bir şey yazarsa kapalı sayılır."
            font: Kirigami.Theme.smallFont
            opacity: 0.7
        }
        QQC2.SpinBox {
            id: vpnInterval
            Kirigami.FormData.label: "VPN kontrol aralığı (sn):"
            from: 3; to: 300
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.CheckBox {
            id: tailscaleVpn
            Kirigami.FormData.label: "Tailscale VPN:"
            text: "VPN yazısı exit node düğmesi olsun (tık: aç/kapat, sağ tık: ülke seç)"
        }
        QQC2.TextField {
            id: vpnFavorite
            Kirigami.FormData.label: "Favori exit node (orta tık, boşsa otomatik):"
            enabled: tailscaleVpn.checked
            Layout.preferredWidth: Kirigami.Units.gridUnit * 18
            placeholderText: "ornek-sunucu.ts.net"
        }
        QQC2.CheckBox {
            id: vpnLanAccess
            enabled: tailscaleVpn.checked
            text: "VPN açıkken yerel ağa (yazıcı, NAS, modem) erişim kalsın"
        }
        QQC2.CheckBox {
            id: vpnMullvadVerify
            enabled: tailscaleVpn.checked
            text: "Mullvad exit node'larında trafiği doğrula (am.i.mullvad.net'e istek atar)"
        }
        QQC2.Label {
            text: "Sudo istemez; bir kez terminalde: sudo tailscale set --operator=$USER"
            font: Kirigami.Theme.smallFont
            opacity: 0.7
        }
    }
}
