#!/usr/bin/env bash
# Removes Synthwave Dock. Remove the widget from your panel first (right-click > Remove).
# Synthwave Dock'u kaldırır. Önce paneldeki widget'ı sağ tık > Kaldır ile silmen iyi olur.
set -uo pipefail
kpackagetool6 -t Plasma/Applet -r org.nordnight.synthwavedock && echo "Synthwave Dock removed / kaldırıldı."
