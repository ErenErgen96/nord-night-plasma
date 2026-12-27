#!/usr/bin/env bash
# Synthwave Dock'un durduğu paneli adacık düzenine sokar:
#   kalınlık (varsayılan 64), yüzen, ortada, içeriğe göre genişlik.
# Kroko'nun kendi menüsü olduğu için ayrı bir başlatıcı eklemez.
# sudo kullanmaz, yalnızca Plasma panel ayarını değiştirir.
# Geri almak için: panele sağ tık > Paneli düzenle.
#
# Kullanım: ./setup-panel.sh            (64 kalınlık)
#           ./setup-panel.sh 72         (istediğin kalınlık)
set -euo pipefail

H="${1:-64}"
if ! [[ "$H" =~ ^[0-9]+$ ]] || (( H < 32 || H > 128 )); then
    echo "Kalınlık 32 ile 128 arasında bir sayı olmalı." >&2
    exit 1
fi

read -r -d '' JS <<JSEOF || true
var DOCK = "org.nordnight.synthwavedock";
var all = panels();
var target = null;
for (var i = 0; i < all.length; ++i) {
    var ws = all[i].widgets();
    for (var j = 0; j < ws.length; ++j) {
        if (ws[j].type === DOCK && target === null) target = all[i];
    }
}
if (target === null)
    throw new Error("Synthwave Dock hiçbir panelde bulunamadı. Önce dock'u bir panele ekle.");

target.height = $H;
try { target.floating = true; } catch (e) { print("floating ayarlanamadı: " + e); }
try { target.alignment = "center"; } catch (e) { print("alignment ayarlanamadı: " + e); }
try { target.lengthMode = "fit"; } catch (e) { print("lengthMode ayarlanamadı: " + e); }

JSEOF

if ! command -v dbus-send >/dev/null 2>&1; then
    echo "dbus-send bulunamadı." >&2
    exit 1
fi

dbus-send --session --print-reply --dest=org.kde.plasmashell /PlasmaShell \
    org.kde.PlasmaShell.evaluateScript string:"$JS" >/dev/null

echo "Tamam: panel ${H} kalınlıkta, yüzen, ortada ve içeriğe göre genişlikte olmalı."
echo "Bir şey tuhaf durursa: panele sağ tık > Paneli düzenle."
