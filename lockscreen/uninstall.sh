#!/usr/bin/env bash
# Puts the previous lock screen wallpaper back and removes the Nord Night lock screen.
#   ./uninstall.sh --keep   only switch back, keep the package installed
set -uo pipefail
ID=org.nordnight.lockscreen
STATE="$HOME/.local/share/nord-night-lockscreen"
RC=kscreenlockerrc
case "${1:-}" in
    ""|--keep) ;;
    -h|--help) sed -n 2,3p "$0"; exit 0 ;;
    *) echo "Unknown option: $1"; exit 1 ;;
esac
NOW=$(kreadconfig6 --file "$RC" --group Greeter --key WallpaperPlugin --default "")
if [ "$NOW" = "$ID" ]; then
    OLD=NONE
    [ -s "$STATE/previous" ] && OLD=$(head -n1 "$STATE/previous")
    if [ "$OLD" = NONE ] || [ "$OLD" = "$ID" ]; then
        kwriteconfig6 --file "$RC" --group Greeter --key WallpaperPlugin --delete ""
        echo "The lock screen is back to its default look."
    else
        kwriteconfig6 --file "$RC" --group Greeter --key WallpaperPlugin "$OLD"
        echo "The lock screen is back to: $OLD"
    fi
else
    echo "The lock screen uses another wallpaper; left alone."
fi
if [ "${1:-}" != "--keep" ]; then
    if kpackagetool6 -t Plasma/Wallpaper -r "$ID" >/dev/null 2>&1; then echo "Lock screen package removed."; else echo "The lock screen package isn't installed."; fi
    rm -f "$STATE/previous" "$STATE/uninstall.sh"
    rmdir "$STATE" 2>/dev/null || true
fi
exit 0
