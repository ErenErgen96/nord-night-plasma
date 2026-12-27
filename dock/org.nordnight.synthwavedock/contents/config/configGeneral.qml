import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: page
    // v23: dil. 0 sistemin dili (Türkçeyse Türkçe, değilse İngilizce), 1 Türkçe, 2 English
    property alias cfg_dil: dilBox.currentIndex
    readonly property bool ing: dilBox.currentIndex === 2
                                || (dilBox.currentIndex === 0 && String(Qt.locale().name).indexOf("tr") !== 0)
    function cv(tr, en) { return ing ? en : tr; }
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
            id: dilBox
            Kirigami.FormData.label: "Dil / Language:"
            model: ["Sistemin dili / System language", "Türkçe", "English"]
        }
        QQC2.ComboBox {
            id: themeBox
            Kirigami.FormData.label: page.cv("Tema:", "Theme:")
            model: page.ing ? ["Synthwave", "Glass (frosted, plain)", "Mono (black and white)", "Pastel (Nord tones)"]
                           : ["Synthwave", "Cam (buzlu, sade)", "Mono (siyah-beyaz)", "Pastel (Nord tonları)"]
            onModelChanged: currentIndex = Math.max(0, themeIds.indexOf(cfg_dockTheme))
            currentIndex: Math.max(0, themeIds.indexOf(cfg_dockTheme))
            onActivated: index => cfg_dockTheme = themeIds[index]
        }
        QQC2.Label {
            text: page.cv("Sade temalarda Kroko, neon parlama ve disko topu gizlenir; sağ tık menüsünden de değişir.", "Plain themes hide Kroko, the neon glow and the disco ball; you can also switch from the right-click menu.")
            wrapMode: Text.WordWrap
            Layout.maximumWidth: Kirigami.Units.gridUnit * 22
            opacity: 0.7
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.CheckBox { id: showMascot; Kirigami.FormData.label: page.cv("Adacıklar:", "Islands:"); text: page.cv("Kroko'nun dans pisti", "Kroko's dance floor") }
        QQC2.CheckBox { id: showNowPlaying; text: page.cv("Şu an çalan", "Now playing") }
        QQC2.CheckBox { id: showEqualizer; text: page.cv("Mini ekolayzer (ses servisi gerekir)", "Mini equalizer (needs the audio service)") }
        QQC2.CheckBox { id: showApps; text: page.cv("Uygulamalar", "Apps") }
        QQC2.CheckBox { id: showVpn; text: page.cv("VPN göstergesi", "VPN indicator") }
        QQC2.CheckBox { id: showClock; text: page.cv("Retro saat", "Retro clock") }
        QQC2.CheckBox { id: showSystem; text: page.cv("Ses, ağ ve Bluetooth", "Sound, network and Bluetooth") }
        QQC2.CheckBox { id: showControl; text: page.cv("Kontrol paneli (sesin yanındaki dişli)", "Control panel (gear next to sound)"); enabled: showSystem.checked }
        QQC2.CheckBox { id: netInDock; text: page.cv("Wi-Fi ve Bluetooth simgeleri dock'ta da dursun", "Also show Wi-Fi and Bluetooth icons in the dock"); enabled: showSystem.checked && showControl.checked }
        QQC2.CheckBox { id: showShot; text: page.cv("Ekran görüntüsü düğmesi (dişlinin yanında)", "Screenshot button (next to the gear)"); enabled: showSystem.checked }
        QQC2.CheckBox { id: discoBall; text: page.cv("Kontrol panelinde disko topu", "Disco ball in the control panel"); enabled: showSystem.checked && showControl.checked }
        QQC2.CheckBox { id: showClipboard; text: page.cv("Kontrol panelinde pano geçmişi", "Clipboard history in the control panel"); enabled: showSystem.checked && showControl.checked }
        QQC2.CheckBox { id: showUpdates; text: page.cv("Kontrol panelinde güncellemeler (yalnız sayar, kurmaz)", "Updates in the control panel (counts only, never installs)"); enabled: showSystem.checked && showControl.checked }
        QQC2.CheckBox { id: updateBadge; text: page.cv("Güncelleme sayısı dişlinin köşesinde dursun", "Show the update count on the gear"); enabled: showUpdates.checked && showUpdates.enabled }
        RowLayout {
            enabled: showUpdates.checked && showUpdates.enabled
            QQC2.Label { text: page.cv("Kaç dakikada bir sayılsın:", "Check every (minutes):") }
            QQC2.SpinBox { id: updateInterval; from: 15; to: 1440; stepSize: 15 }
        }
        QQC2.CheckBox { id: ownMenu; text: page.cv("Kroko'nun kendi menüsü (kapalıysa Plasma'nın başlatıcısı açılır)", "Kroko's own menu (off: Plasma's launcher opens)") }
        QQC2.CheckBox { id: showDesktopButton; text: page.cv("Masaüstünü göster düğmesi", "Show Desktop button") }
        QQC2.CheckBox { id: showBell; text: page.cv("Bildirim zili (Plasma'nın Bildirimler öğesi panelde kalmalı)", "Notification bell (keep Plasma's Notifications item in the panel)") }

        Item { Kirigami.FormData.isSection: true }

        QQC2.CheckBox { id: onlyCurrentScreen; Kirigami.FormData.label: page.cv("Uygulamalar:", "Apps:"); text: page.cv("Sadece bu ekrandaki pencereler", "Only windows on this screen") }
        QQC2.CheckBox { id: onlyCurrentDesktop; text: page.cv("Sadece bu masaüstündeki pencereler", "Only windows on this desktop") }

        RowLayout {
            Kirigami.FormData.label: page.cv("Adacık opaklığı:", "Island opacity:")
            QQC2.Slider { id: islandOpacity; from: 30; to: 100; stepSize: 1; Layout.preferredWidth: Kirigami.Units.gridUnit * 10 }
            QQC2.Label { text: islandOpacity.value + "%" }
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.TextField {
            id: audioUrl
            Kirigami.FormData.label: page.cv("Ses servisi adresi:", "Audio service address:")
            Layout.preferredWidth: Kirigami.Units.gridUnit * 18
            placeholderText: page.cv("boş bırakırsan ekolayzer kapanır", "leave empty to turn off the equalizer")
        }
        Item { Kirigami.FormData.isSection: true }

        QQC2.CheckBox {
            id: dropMoves
            Kirigami.FormData.label: page.cv("Drop anı:", "Drop moment:")
            text: page.cv("Kroko drop'ta bir hareket yapsın (ses servisi gerekir)", "Kroko does a move on the drop (needs the audio service)")
        }
        QQC2.SpinBox {
            id: dropRatio
            Kirigami.FormData.label: page.cv("Bas sıçraması (ortalamanın katı):", "Bass jump (times the average):")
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
            Kirigami.FormData.label: page.cv("En az bas (%):", "Minimum bass (%):")
            enabled: dropMoves.checked
            from: 0; to: 100
        }
        QQC2.SpinBox {
            id: dropCooldown
            Kirigami.FormData.label: page.cv("İki drop arası en az (sn):", "Minimum gap between drops (s):")
            enabled: dropMoves.checked
            from: 3; to: 300
        }
        QQC2.Label {
            text: page.cv("Konfetiyle aynı anda tepki vermesi için hologramdaki değerlerle aynı yap. Çift tık: deneme hareketi, Shift + çift tık: kombo.", "Use the same values as the hologram so it reacts together with the confetti. Double-click: test move, Shift + double-click: combo.")
            font: Kirigami.Theme.smallFont
            opacity: 0.7
            wrapMode: Text.WordWrap
            Layout.maximumWidth: Kirigami.Units.gridUnit * 24
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.TextField {
            id: vpnCommand
            Kirigami.FormData.label: page.cv("VPN kontrol komutu:", "VPN check command:")
            Layout.preferredWidth: Kirigami.Units.gridUnit * 24
        }
        QQC2.Label {
            text: page.cv("Komut \"on\" yazarsa VPN açık, başka bir şey yazarsa kapalı sayılır.", "If the command prints \"on\", VPN counts as on; anything else counts as off.")
            font: Kirigami.Theme.smallFont
            opacity: 0.7
        }
        QQC2.SpinBox {
            id: vpnInterval
            Kirigami.FormData.label: page.cv("VPN kontrol aralığı (sn):", "VPN check interval (s):")
            from: 3; to: 300
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.CheckBox {
            id: tailscaleVpn
            Kirigami.FormData.label: "Tailscale VPN:"
            text: page.cv("VPN yazısı exit node düğmesi olsun (tık: aç/kapat, sağ tık: ülke seç)", "VPN label works as an exit node button (click: on/off, right-click: pick country)")
        }
        QQC2.TextField {
            id: vpnFavorite
            Kirigami.FormData.label: page.cv("Favori exit node (orta tık, boşsa otomatik):", "Favorite exit node (middle-click, empty = auto):")
            enabled: tailscaleVpn.checked
            Layout.preferredWidth: Kirigami.Units.gridUnit * 18
            placeholderText: "ornek-sunucu.ts.net"
        }
        QQC2.CheckBox {
            id: vpnLanAccess
            enabled: tailscaleVpn.checked
            text: page.cv("VPN açıkken yerel ağa (yazıcı, NAS, modem) erişim kalsın", "Keep local network access (printer, NAS, router) while VPN is on")
        }
        QQC2.CheckBox {
            id: vpnMullvadVerify
            enabled: tailscaleVpn.checked
            text: "Mullvad exit node'larında trafiği doğrula (am.i.mullvad.net'e istek atar)"
        }
        QQC2.Label {
            text: page.cv("Sudo istemez; bir kez terminalde: sudo tailscale set --operator=$USER", "No sudo needed later; once in a terminal: sudo tailscale set --operator=$USER")
            font: Kirigami.Theme.smallFont
            opacity: 0.7
        }
    }
}
