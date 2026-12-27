import QtQuick
import org.kde.bluezqt as BluezQt

// BluezQt üzerinden Bluetooth durumu. Yüklenemezse main.qml bunu yok sayar.
Item {
    id: bt

    readonly property var mgr: BluezQt.Manager
    readonly property bool present: mgr.operational && mgr.adapters.length > 0
    readonly property bool on: present && mgr.bluetoothOperational && !mgr.bluetoothBlocked
    property int connectedCount: 0
    property var connectedNames: []
    // kontrol paneli için eşleşmiş cihazlar: [{ name, address, connected, icon, battery }]
    property var devices: []
    property string busyAddress: ""

    function recount() {
        var n = 0, names = [], devs = [];
        var list = mgr.devices || [];
        for (var i = 0; i < list.length; ++i) {
            var d = list[i];
            if (!d)
                continue;
            if (d.connected) {
                n++;
                names.push(d.name);
            }
            if (d.paired || d.connected) {
                var bat = -1;
                try { if (d.battery) bat = d.battery.percentage; } catch (e) {}
                devs.push({ name: d.name || d.address, address: d.address, connected: d.connected === true,
                            icon: d.icon || "", battery: bat });
            }
        }
        devs.sort((a, b) => (b.connected - a.connected) || String(a.name).localeCompare(String(b.name)));
        connectedCount = n;
        connectedNames = names;
        devices = devs;
    }
    function toggleDevice(address) {
        var d = mgr.deviceForAddress ? mgr.deviceForAddress(address) : null;
        if (!d) {
            var list = mgr.devices || [];
            for (var i = 0; i < list.length; ++i)
                if (list[i] && list[i].address === address) { d = list[i]; break; }
        }
        if (!d)
            return;
        busyWasConnected = d.connected === true;
        busyAddress = address;
        busyTimer.restart();
        if (d.connected)
            d.disconnectFromDevice();
        else
            d.connectToDevice();
    }
    // bağlanma bitince ya da en geç 15 sn sonra "bağlanıyor" yazısını kaldır
    Timer { id: busyTimer; interval: 15000; onTriggered: bt.busyAddress = "" }
    property bool busyWasConnected: false
    onDevicesChanged: {
        for (var i = 0; i < devices.length; ++i)
            if (devices[i].address === busyAddress && devices[i].connected !== busyWasConnected)
                busyAddress = "";
    }

    function setOn(enable) {
        mgr.bluetoothBlocked = !enable;
        var ads = mgr.adapters || [];
        for (var i = 0; i < ads.length; ++i)
            ads[i].powered = enable;
    }

    Connections {
        target: bt.mgr
        ignoreUnknownSignals: true
        function onDeviceAdded() { bt.recount(); }
        function onDeviceRemoved() { bt.recount(); }
        function onDeviceChanged() { bt.recount(); }
        function onBluetoothOperationalChanged() { bt.recount(); }
    }
    // cihaz bağlanınca sinyal gelmezse diye seyrek yedek sayım (süreç başlatmaz)
    Timer {
        interval: 8000
        repeat: true
        running: bt.on
        onTriggered: bt.recount()
    }
    Component.onCompleted: recount()
}
