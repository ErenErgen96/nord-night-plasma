#!/usr/bin/env bash
# Removes Nord Night, Synthwave Dock, the lock screen and the optional helpers. / Hepsini kaldırır.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -d "${XDG_DATA_HOME:-$HOME/.local/share}/plasma/wallpapers/org.nordnight.lockscreen" ]; then "$HERE/lockscreen/uninstall.sh"; fi
"$HERE/wallpaper/uninstall.sh"
"$HERE/dock/uninstall.sh"
[ -e "$HOME/.local/bin/hud-audio" ] || [ -e "$HOME/.local/bin/hud-stats" ] && "$HERE/extras/install-extras.sh" --remove
exit 0
