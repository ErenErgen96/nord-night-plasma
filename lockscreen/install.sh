#!/usr/bin/env bash
# Nord Night lock screen: installs it (or updates it, your settings stay) and makes it the lock screen wallpaper.
# No sudo. To undo: ./uninstall.sh
#   ./install.sh               install and select
#   ./install.sh --no-select   install only, leave the lock screen as it is
set -euo pipefail
ID=org.nordnight.lockscreen
WALL=org.nordnight.wallpaper
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STATE="$HOME/.local/share/nord-night-lockscreen"
RC=kscreenlockerrc
SELECT=1
for a in "$@"; do
    case "$a" in
        --no-select) SELECT=0 ;;
        -h|--help) sed -n 2,5p "$0"; exit 0 ;;
        *) echo "Unknown option: $a"; exit 1 ;;
    esac
done

for k in kpackagetool6 kwriteconfig6 kreadconfig6; do
    command -v "$k" >/dev/null || { echo "$k not found. Plasma 6 is required."; exit 1; }
done
[ -f "$HERE/$ID/metadata.json" ] || { echo "The package folder is missing: $HERE/$ID"; exit 1; }

if kpackagetool6 -t Plasma/Wallpaper -l 2>/dev/null | grep -qx "$ID"; then
    kpackagetool6 -t Plasma/Wallpaper -u "$HERE/$ID"
else
    kpackagetool6 -t Plasma/Wallpaper -i "$HERE/$ID"
fi
DEST="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/wallpapers/$ID"
[ -f "$DEST/contents/ui/main.qml" ] || { echo "The install didn't finish: $DEST is missing. The lock screen wasn't changed."; exit 1; }
echo "Package installed."

# A copy of uninstall.sh stays on disk, so you can go back even if this folder is gone.
mkdir -p "$STATE"
cp "$HERE/uninstall.sh" "$STATE/uninstall.sh"
chmod +x "$STATE/uninstall.sh"

# Location and season: copied from the Nord Night desktop wallpaper, if you set them there.
put() { kwriteconfig6 --file "$RC" --group Greeter --group Wallpaper --group "$ID" --group General --key "$1" -- "$2"; }
APPLETS="${XDG_CONFIG_HOME:-$HOME/.config}/plasma-org.kde.plasma.desktop-appletsrc"
get() {   # one key from the [..][Wallpaper][org.nordnight.wallpaper][General] section
    awk -v key="$1" -v tail="[Wallpaper][$WALL][General]" '
        /^\[/ { on = (length($0) >= length(tail) && substr($0, length($0) - length(tail) + 1) == tail); next }
        on { i = index($0, "="); if (i > 0 && substr($0, 1, i - 1) == key) { print substr($0, i + 1); exit } }' "$APPLETS" 2>/dev/null || true
}
if [ -f "$APPLETS" ]; then
    LAT=$(get enlem); LON=$(get boylam); SEASON=$(get mevsim)
    num='^-?[0-9]+([.][0-9]+)?$'
    if [[ "$LAT" =~ $num && "$LON" =~ $num ]]; then put enlem "$LAT"; put boylam "$LON"; echo "Location copied from the wallpaper."; fi
    if [[ "$SEASON" =~ ^[0-4]$ ]]; then put mevsim "$SEASON"; fi
fi

if [ "$SELECT" = 1 ]; then
    OLD=$(kreadconfig6 --file "$RC" --group Greeter --key WallpaperPlugin --default "")
    if [ "$OLD" != "$ID" ]; then printf '%s\n' "${OLD:-NONE}" > "$STATE/previous"; fi
    kwriteconfig6 --file "$RC" --group Greeter --key WallpaperPlugin "$ID"
    echo "The lock screen is now the cabin. The old one was remembered."
    for g in /usr/lib/kscreenlocker_greet /usr/lib64/libexec/kscreenlocker_greet /usr/libexec/kscreenlocker_greet /usr/lib/x86_64-linux-gnu/libexec/kscreenlocker_greet; do
        [ -x "$g" ] && { echo "Try it in a window first, without locking: $g --testing"; break; }
    done
    echo "Then lock with Meta+L."
else
    echo "The lock screen wasn't changed. To pick it: System Settings > Screen Locking > Configure Appearance > Nord Night Cabin."
fi

echo "If the lock screen ever gets stuck: Ctrl+Alt+F3, log in, run ~/.local/share/nord-night-lockscreen/uninstall.sh, then: loginctl unlock-sessions"
