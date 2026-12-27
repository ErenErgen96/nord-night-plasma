import QtQuick
import QtQuick.Shapes
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import "Dil.js" as Dil

// VPN göstergesi ve retro saat.
Island {
    id: st

    readonly property bool ing: Dil.ingMi(Plasmoid.configuration ? Plasmoid.configuration.dil : 0)
    function dl(tr, en) { return ing ? en : tr; }

    property bool showVpn: true
    property bool showClock: true
    property int vpnState: -1          // -1 bilinmiyor, 0 kapalı, 1 açık
    property string clockFont: ""
    property date now: new Date()

    readonly property real h: height
    readonly property real sp: Math.round(h * 0.2)
    readonly property real vpnW: showVpn ? vpnRow.width : 0
    readonly property real clockW: showClock ? clockCol.width : 0
    contentWidth: vpnW + clockW + (showVpn && showClock ? sp * 2 + 1 : 0)

    SynthColors { id: pal }

    readonly property var days: ["PAZAR", "PAZARTESİ", "SALI", "ÇARŞAMBA", "PERŞEMBE", "CUMA", "CUMARTESİ"]
    readonly property var months: ["OCAK", "ŞUBAT", "MART", "NİSAN", "MAYIS", "HAZİRAN", "TEMMUZ", "AĞUSTOS", "EYLÜL", "EKİM", "KASIM", "ARALIK"]
    readonly property string hhmm: Qt.formatTime(now, "HH:mm")
    readonly property var daysEn: ["SUNDAY", "MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY"]
    readonly property var monthsEn: ["JANUARY", "FEBRUARY", "MARCH", "APRIL", "MAY", "JUNE", "JULY", "AUGUST", "SEPTEMBER", "OCTOBER", "NOVEMBER", "DECEMBER"]
    readonly property string dateLine: (ing ? daysEn : days)[now.getDay()] + " · " + now.getDate() + " " + (ing ? monthsEn : months)[now.getMonth()].substring(0, 3)
    // ---------- Tailscale exit node ----------
    // tsMode: "" bilinmiyor, yok, hata, giris, durgun, kapali, acik, cevrimdisi
    property string tsMode: ""
    property string tsBusy: ""          // "", connect, disconnect
    property string tsTarget: ""        // bağlanılan yer (okunur)
    property string tsCity: ""
    property string tsCountry: ""
    property string tsError: ""
    property string tsVerify: ""        // v16: "", checking, ok, fail (am.i.mullvad.net)
    property string tsVerifyCity: ""
    property string favoriteName: ""
    signal vpnClicked()
    signal vpnFavorite()
    signal vpnMenu(Item item)

    readonly property bool useTs: tsMode !== "" && tsMode !== "yok"
    function trUpper(s) { return ing ? String(s).toUpperCase() : String(s).replace(/i/g, "İ").replace(/ı/g, "I").toUpperCase(); }
    // ekranda gösterilecek tek durum: on, off, busy, warn, unknown
    readonly property bool verifying: tsMode === "acik" && tsVerify === "checking"
    readonly property string look: tsBusy !== "" || verifying ? "busy"
        : tsMode === "acik" && tsVerify === "fail" ? "warn"
        : tsMode === "acik" || vpnState === 1 ? "on"
        : tsMode === "cevrimdisi" || tsMode === "giris" || tsMode === "hata" ? "warn"
        : tsMode === "kapali" || tsMode === "durgun" || vpnState === 0 ? "off" : "unknown"
    readonly property color vpnColor: look === "on" ? pal.green : look === "off" ? pal.red
        : look === "busy" ? pal.cyan : look === "warn" ? pal.amber : pal.textDim
    readonly property string vpnLine: {
        if (tsBusy === "connect") return dl("BAĞLANIYOR", "CONNECTING");
        if (tsBusy === "disconnect") return dl("KAPATILIYOR", "TURNING OFF");
        if (verifying) return dl("DOĞRULANIYOR", "VERIFYING");
        if (tsMode === "acik" && tsVerify === "fail") return dl("DOĞRULANAMADI", "UNVERIFIED");
        if (tsMode === "acik") { var c = tsCity || tsVerifyCity; return c ? trUpper(c.replace(/,.*$/, "")) : dl("AÇIK", "ON"); }
        if (vpnState === 1) return dl("AÇIK", "ON");
        if (tsMode === "cevrimdisi") return dl("ÇEVRİMDIŞI", "OFFLINE");
        if (tsMode === "giris") return dl("GİRİŞ", "LOGIN");
        if (tsMode === "hata") return dl("HATA", "ERROR");
        if (look === "off") return dl("KAPALI", "OFF");
        return "…";
    }
    readonly property string tipMain: {
        if (tsBusy === "connect") return dl("Bağlanıyor", "Connecting") + (tsTarget ? ": " + tsTarget : "") + "…";
        if (tsBusy === "disconnect") return dl("VPN kapatılıyor…", "Turning off VPN…");
        if (verifying) return dl("Bağlandı, Mullvad doğrulanıyor…", "Connected, verifying Mullvad…");
        if (tsMode === "acik" && tsVerify === "fail") return dl("Mullvad testi geçmedi", "Mullvad check failed") + (tsCity ? " · " + tsCity : "");
        if (tsMode === "acik") return dl("VPN açık", "VPN on") + (tsCity ? " · " + tsCity + (tsCountry ? ", " + tsCountry : "") : "");
        if (vpnState === 1) return dl("VPN açık", "VPN on");
        if (tsMode === "cevrimdisi") return dl("Seçili sunucu çevrimdışı", "Selected server is offline") + (tsCity ? " (" + tsCity + ")" : "");
        if (tsMode === "giris") return dl("Tailscale'e giriş gerekiyor", "Tailscale needs a login");
        if (tsMode === "hata") return dl("Tailscale servisine ulaşılamadı", "Can't reach the Tailscale service");
        if (look === "off") return dl("VPN kapalı", "VPN off");
        return dl("VPN durumu bilinmiyor", "VPN status unknown");
    }
    readonly property string tipSub: {
        var lines = [];
        if (tsError) lines.push(tsError);
        if (verifying) lines.push(dl("am.i.mullvad.net'e soruluyor; geçince şehir görünür.", "Asking am.i.mullvad.net; the city shows once it passes."));
        else if (tsMode === "acik" && tsVerify === "fail") lines.push(dl("Tailscale bağlı diyor ama Mullvad trafiği görmüyor. Birkaç saniye bekle ya da başka sunucu seç.", "Tailscale says connected, but Mullvad doesn't see the traffic. Wait a few seconds or pick another server."));
        else if (tsMode === "acik" && tsVerify === "ok") lines.push(dl("Doğrulandı: trafik Mullvad üzerinden çıkıyor", "Verified: traffic exits through Mullvad") + (tsVerifyCity ? " (" + tsVerifyCity + ")" : "") + ".");
        else if (tsMode === "acik") lines.push(dl("Trafik Mullvad üzerinden çıkıyor.", "Traffic exits through Mullvad."));
        else if (tsMode === "cevrimdisi") lines.push(dl("İnternet bu sunucuya takılmış olabilir. Tıkla: başka sunucuya geç.", "Internet may be stuck on this server. Click: switch to another server."));
        else if (tsMode === "giris") lines.push(dl("Terminalde bir kez: ", "Run once in a terminal: ") + "tailscale up");
        else if (tsMode === "hata") lines.push("sudo systemctl enable --now tailscaled");
        else if (look === "off") lines.push(dl("Trafik gerçek IP'nden çıkıyor.", "Traffic uses your real IP."));
        if (useTs)
            lines.push((tsMode === "acik" ? dl("Tıkla: kapat", "Click: turn off") : dl("Tıkla: otomatik bağlan", "Click: auto connect"))
                + dl(" · Sağ tık: ülke seç", " · Right-click: pick country") + (favoriteName !== "" ? dl(" · Orta tık: ", " · Middle-click: ") + favoriteName : ""));
        return lines.join("\n");
    }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: st.sp

        PlasmaCore.ToolTipArea {
            id: vpnTip
            visible: st.showVpn
            width: vpnRow.width
            height: st.h
            mainText: st.tipMain
            subText: st.tipSub

            MouseArea {
                id: vpnMouse
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                cursorShape: st.useTs ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: mouse => {
                    if (mouse.button === Qt.RightButton) st.vpnMenu(vpnTip);
                    else if (mouse.button === Qt.MiddleButton) st.vpnFavorite();
                    else st.vpnClicked();
                }
            }

            Row {
                id: vpnRow
                anchors.verticalCenter: parent.verticalCenter
                spacing: Math.round(st.h * 0.1)
                scale: vpnMouse.pressed && st.useTs ? 0.94 : 1
                Behavior on scale { NumberAnimation { duration: 90 } }

                Item {
                    width: Math.round(st.h * 0.3)
                    height: width
                    anchors.verticalCenter: parent.verticalCenter
                    Rectangle {
                        id: halo
                        anchors.centerIn: parent
                        width: parent.width; height: width
                        radius: width / 2
                        color: st.vpnColor
                        opacity: 0.25
                    }
                    Rectangle {
                        id: core
                        anchors.centerIn: parent
                        width: Math.round(parent.width * 0.55); height: width
                        radius: width / 2
                        color: st.vpnColor
                    }
                    // bağlanırken nabız: yalnız işlem sürerken çalışır
                    SequentialAnimation {
                        running: st.tsBusy !== "" || st.verifying
                        loops: Animation.Infinite
                        onRunningChanged: if (!running) { halo.scale = 1; halo.opacity = 0.25; core.opacity = 1; }
                        ParallelAnimation {
                            NumberAnimation { target: halo; property: "scale"; from: 0.7; to: 1.5; duration: 650; easing.type: Easing.OutQuad }
                            NumberAnimation { target: halo; property: "opacity"; from: 0.6; to: 0; duration: 650 }
                            NumberAnimation { target: core; property: "opacity"; from: 1; to: 0.45; duration: 650 }
                        }
                        NumberAnimation { target: core; property: "opacity"; to: 1; duration: 200 }
                    }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        text: "VPN"
                        color: st.vpnColor
                        font.family: st.clockFont
                        font.weight: pal.weight
                        font.pixelSize: Math.round(st.h * 0.26)
                        font.letterSpacing: 1
                    }
                    Text {
                        text: st.vpnLine
                        color: st.vpnColor
                        opacity: 0.8
                        width: Math.min(implicitWidth, Math.round(st.h * 2.4))
                        elide: Text.ElideRight
                        font.family: st.clockFont
                        font.weight: pal.weight
                        font.pixelSize: Math.round(st.h * 0.18)
                        font.letterSpacing: 1
                    }
                }
            }
        }

        Rectangle {
            visible: st.showVpn && st.showClock
            width: 1
            height: Math.round(st.h * 0.5)
            anchors.verticalCenter: parent.verticalCenter
            gradient: Gradient {
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 0.5; color: pal.violet }
                GradientStop { position: 1; color: "transparent" }
            }
        }

        PlasmaCore.ToolTipArea {
            visible: st.showClock
            width: clockCol.width
            height: st.h
            mainText: st.hhmm
            subText: Qt.formatDate(st.now, Qt.locale(ing ? "en_US" : "tr_TR"), "d MMMM yyyy, dddd")

            Column {
                id: clockCol
                anchors.verticalCenter: parent.verticalCenter
                spacing: 0

                Item {   // pembe-camgöbeği geçişli saat
                    width: Math.ceil(metrics.advanceWidth) + 2
                    height: Math.round(st.h * 0.42)
                    anchors.horizontalCenter: parent.horizontalCenter

                    TextMetrics {
                        id: metrics
                        font.family: st.clockFont
                        font.weight: pal.weight
                        font.pixelSize: Math.round(st.h * 0.4)
                        text: st.hhmm
                    }
                    Text {   // hafif neon gölge
                        visible: pal.neon
                        x: 1.5; y: 1.5
                        text: st.hhmm
                        font: metrics.font
                        color: pal.night
                        opacity: 0.8
                    }
                    Text {   // sade temalar: düz saat
                        visible: !pal.neon
                        text: st.hhmm
                        font: metrics.font
                        color: pal.text
                    }
                    Shape {
                        visible: pal.neon
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            strokeWidth: -1
                            strokeColor: "transparent"
                            fillGradient: LinearGradient {
                                x1: 0; y1: 0
                                x2: 0; y2: st.h * 0.42
                                GradientStop { position: 0.15; color: pal.hotPink }
                                GradientStop { position: 0.55; color: "#ff9ee6" }
                                GradientStop { position: 0.6; color: pal.cyan }
                                GradientStop { position: 1.0; color: "#1fb5d8" }
                            }
                            PathText {
                                x: 0; y: 0
                                font: metrics.font
                                text: st.hhmm
                            }
                        }
                    }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: st.dateLine
                    color: pal.textDim
                    font.family: st.clockFont
                    font.weight: pal.weight
                    font.pixelSize: Math.round(st.h * 0.17)
                    font.letterSpacing: 0.8
                }
            }
        }
    }

    // Dakika dönünce bir kez güncellenir; arada hiçbir şey çizilmez.
    Timer {
        id: tick
        running: st.showClock
        repeat: false
        interval: 1000
        onTriggered: {
            st.now = new Date();
            interval = (60 - st.now.getSeconds()) * 1000 - st.now.getMilliseconds() + 50;
            start();
        }
        Component.onCompleted: {
            interval = (60 - st.now.getSeconds()) * 1000 + 50;
        }
    }
}
