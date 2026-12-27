import QtQuick

// Adacıkları yan yana dizen gövde. Plasma'ya bağlı hiçbir şey yok; main.qml besler.
// v17: her adacığın objectName'i var; KonumYazici bunları adıyla duvar kağıdına bildirir.
// v18: sistem adacığında ekran görüntüsü düğmesi (showShot).
Row {
    id: dock

    property real fillOpacity: 0.78
    property string clockFont: ""

    property bool showMascot: true
    property bool showNowPlaying: true
    property bool showEqualizer: true
    property bool showApps: true
    property bool showVpn: true
    property bool showClock: true
    property bool showDesktopButton: true
    property bool showSystem: true
    property bool showBell: false
    property int bellUnread: 0
    property int bellTotal: 0

    property bool volumeKnown: false
    property real volume: 0
    property bool muted: false
    property string soundDevice: ""
    property string netKind: "unknown"
    property int netStrength: 0
    property bool netBusy: false
    property string netText: ""
    property int btState: -1
    property int btCount: 0
    property string btText: ""
    property bool showNetCells: false
    property bool showGear: true
    property bool gearOpen: false
    property bool gearAlert: false
    property int gearBadge: 0             // v21: güncelleme sayısı
    property bool showShot: true          // v18: ekran görüntüsü düğmesi
    property string shotState: ""
    property string shotInfo: ""

    property bool dancing: false
    property int beatNo: 0
    property int beatMs: 480
    property real bass: 0
    property var levels: []
    property bool frozen: false          // tam ekran oyun / video: Kroko kıpırdamasın

    property string title: ""
    property string artist: ""
    property string artUrl: ""
    property string playerName: ""
    property bool playing: false

    property var appsModel: null
    property int vpnState: -1
    property string tsMode: ""
    property string tsBusy: ""
    property string tsTarget: ""
    property string tsCity: ""
    property string tsCountry: ""
    property string tsError: ""
    property string tsVerify: ""
    property string tsVerifyCity: ""
    property string favoriteName: ""

    signal previous()
    signal playPause()
    signal next()
    signal raise()
    signal activateApp(int row)
    signal newInstance(int row)
    signal appMenu(int row, Item item)
    signal launcherRequested(Item item)
    signal showDesktop()
    signal volumeToggle()
    signal volumeStep(int dir)
    signal volumeMenu(Item item)
    signal netMenu(Item item)
    signal btToggle()
    signal btMenu(Item item)
    signal controlPanel(Item item)
    signal shotFull()
    signal shotRegion()
    signal shotFolder()
    signal bellClicked(Item item)
    signal vpnClicked()
    signal vpnFavorite()
    signal vpnMenu(Item item)

    spacing: Math.round(height * 0.18)

    SynthColors { id: pal }

    // ---------- Kroko'nun drop hareketleri ----------
    property real flash: 0
    function drop(strength) { mascot.drop(strength); }
    function slam() {
        if (!pal.motion) return;     // sade temalarda sarsılma yok
        shakeAnim.restart();
        flashAnim.restart();
    }
    transform: Translate { id: shake }
    SequentialAnimation {
        id: shakeAnim
        ParallelAnimation {
            NumberAnimation { target: shake; property: "x"; to: -3; duration: 40 }
            NumberAnimation { target: shake; property: "y"; to: 2; duration: 40 }
        }
        NumberAnimation { target: shake; property: "x"; to: 3; duration: 50 }
        ParallelAnimation {
            NumberAnimation { target: shake; property: "x"; to: -2; duration: 50 }
            NumberAnimation { target: shake; property: "y"; to: -1; duration: 50 }
        }
        NumberAnimation { target: shake; property: "x"; to: 1.5; duration: 50 }
        ParallelAnimation {
            NumberAnimation { target: shake; property: "x"; to: 0; duration: 70 }
            NumberAnimation { target: shake; property: "y"; to: 0; duration: 70 }
        }
    }
    SequentialAnimation {
        id: flashAnim
        NumberAnimation { target: dock; property: "flash"; to: 1; duration: 40 }
        NumberAnimation { target: dock; property: "flash"; to: 0; duration: 650; easing.type: Easing.OutQuad }
    }

    readonly property Item menuAnchor: mascot.visible ? mascot : dock
    readonly property Item vpnAnchor: statusIsland.visible ? statusIsland : dock

    MascotIsland {
        objectName: "kroko"
        id: mascot
        visible: dock.showMascot
        height: dock.height
        fillOpacity: dock.fillOpacity
        flash: dock.flash
        dancing: dock.dancing
        beatNo: dock.beatNo
        beatMs: dock.beatMs
        bass: dock.bass
        frozen: dock.frozen
        onLauncherRequested: item => dock.launcherRequested(item)
        onSlam: dock.slam()
    }

    NowPlayingIsland {
        objectName: "sarki"
        visible: dock.showNowPlaying
        height: dock.height
        fillOpacity: dock.fillOpacity
        flash: dock.flash
        title: dock.title
        artist: dock.artist
        artUrl: dock.artUrl
        playerName: dock.playerName
        playing: dock.playing
        showEqualizer: dock.showEqualizer
        levels: dock.levels
        onPrevious: dock.previous()
        onPlayPause: dock.playPause()
        onNext: dock.next()
        onRaise: dock.raise()
    }

    AppsIsland {
        objectName: "uygulamalar"
        visible: dock.showApps
        height: dock.height
        fillOpacity: dock.fillOpacity
        flash: dock.flash
        model: dock.appsModel
        onActivate: row => dock.activateApp(row)
        onNewInstance: row => dock.newInstance(row)
        onContextMenu: (row, item) => dock.appMenu(row, item)
    }

    SystemIsland {
        objectName: "sistem"
        visible: dock.showSystem
        height: dock.height
        fillOpacity: dock.fillOpacity
        flash: dock.flash
        volumeKnown: dock.volumeKnown
        volume: dock.volume
        muted: dock.muted
        soundDevice: dock.soundDevice
        netKind: dock.netKind
        netStrength: dock.netStrength
        netBusy: dock.netBusy
        netText: dock.netText
        btState: dock.btState
        btCount: dock.btCount
        btText: dock.btText
        onVolumeToggle: dock.volumeToggle()
        onVolumeStep: dir => dock.volumeStep(dir)
        onVolumeMenu: item => dock.volumeMenu(item)
        onNetMenu: item => dock.netMenu(item)
        onBtToggle: dock.btToggle()
        onBtMenu: item => dock.btMenu(item)
        showNetCells: dock.showNetCells
        showGear: dock.showGear
        gearOpen: dock.gearOpen
        gearAlert: dock.gearAlert
        gearBadge: dock.gearBadge
        onControlPanel: item => dock.controlPanel(item)
        showShot: dock.showShot
        shotState: dock.shotState
        shotInfo: dock.shotInfo
        onShotFull: dock.shotFull()
        onShotRegion: dock.shotRegion()
        onShotFolder: dock.shotFolder()
    }

    BellIsland {
        objectName: "zil"
        visible: dock.showBell
        height: dock.height
        fillOpacity: dock.fillOpacity
        flash: dock.flash
        unread: dock.bellUnread
        total: dock.bellTotal
        onClicked: item => dock.bellClicked(item)
    }

    StatusIsland {
        objectName: "durum"
        id: statusIsland
        visible: dock.showVpn || dock.showClock
        height: dock.height
        fillOpacity: dock.fillOpacity
        flash: dock.flash
        showVpn: dock.showVpn
        showClock: dock.showClock
        vpnState: dock.vpnState
        tsMode: dock.tsMode
        tsBusy: dock.tsBusy
        tsTarget: dock.tsTarget
        tsCity: dock.tsCity
        tsCountry: dock.tsCountry
        tsError: dock.tsError
        tsVerify: dock.tsVerify
        tsVerifyCity: dock.tsVerifyCity
        favoriteName: dock.favoriteName
        clockFont: dock.clockFont
        onVpnClicked: dock.vpnClicked()
        onVpnFavorite: dock.vpnFavorite()
        onVpnMenu: item => dock.vpnMenu(item)
    }

    DesktopIsland {
        objectName: "masaustu"
        visible: dock.showDesktopButton
        height: dock.height
        fillOpacity: dock.fillOpacity
        flash: dock.flash
        onClicked: dock.showDesktop()
    }
}
