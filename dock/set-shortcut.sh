#!/usr/bin/env bash
# Kroko menüsüne yedek bir klavye kısayolu verir (varsayılan Alt+F1).
# Meta tuşu kısayol gerektirmez; o, dock'un başlatıcı olarak tanınmasıyla çalışır.
# sudo kullanmaz, yalnızca dock'un kendi Plasma ayarına yazar.
# Geri almak için: dock'a sağ tık > Yapılandır > Klavye Kısayolları > Yok.
#
# Kullanım: ./set-shortcut.sh            (Alt+F1)
#           ./set-shortcut.sh Meta+Space (istediğin kısayol)
set -euo pipefail

KEY="${1:-Alt+F1}"
if ! [[ "$KEY" =~ ^[A-Za-z0-9+]+$ ]]; then
    echo "Kısayol yalnızca harf, rakam ve + içermeli (ör. Alt+F1)." >&2
    exit 1
fi

read -r -d '' JS <<JSEOF || true
var DOCK = "org.nordnight.synthwavedock";
var all = panels();
var found = 0;
for (var i = 0; i < all.length; ++i) {
    var ws = all[i].widgets();
    for (var j = 0; j < ws.length; ++j) {
        if (ws[j].type !== DOCK) continue;
        ws[j].currentConfigGroup = ["Shortcuts"];
        ws[j].writeConfig("global", "$KEY");
        try { ws[j].globalShortcut = "$KEY"; } catch (e) {}
        found++;
    }
}
if (found === 0)
    throw new Error("Synthwave Dock hiçbir panelde bulunamadı.");
JSEOF

if ! command -v dbus-send >/dev/null 2>&1; then
    echo "dbus-send bulunamadı." >&2
    exit 1
fi

dbus-send --session --print-reply --dest=org.kde.plasmashell /PlasmaShell \
    org.kde.PlasmaShell.evaluateScript string:"$JS" >/dev/null

echo "Tamam: Kroko menüsünün kısayolu $KEY."
echo "Etkinleşmesi için: systemctl --user restart plasma-plasmashell"
