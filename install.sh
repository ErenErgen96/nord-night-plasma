#!/usr/bin/env bash
# Nord Night + Synthwave Dock (and the optional lock screen): one-step install. No sudo.
# Usage:
#   ./install.sh                  wallpaper + dock
#   ./install.sh --set            ...and make Nord Night your wallpaper right away
#   ./install.sh --extras         ...and the optional hud-stats / hud-audio helpers
#   ./install.sh --lockscreen     ...and the lock screen (new, see the note in README.md)
#   ./install.sh --wallpaper      wallpaper only
#   ./install.sh --dock           dock only
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
W=1; D=1; SET=""; EXTRAS=0; LOCK=0
for a in "$@"; do
    case "$a" in
        --set) SET="--sec" ;;
        --extras) EXTRAS=1 ;;
        --lockscreen) LOCK=1 ;;
        --wallpaper) D=0 ;;
        --dock) W=0 ;;
        -h|--help) sed -n 2,9p "$0"; exit 0 ;;
        *) echo "Unknown option: $a"; exit 1 ;;
    esac
done
[ "$EXTRAS" = 1 ] && "$HERE/extras/install-extras.sh"
[ "$D" = 1 ] && "$HERE/dock/install.sh"
[ "$W" = 1 ] && "$HERE/wallpaper/install.sh" $SET
[ "$LOCK" = 1 ] && "$HERE/lockscreen/install.sh"
exit 0
