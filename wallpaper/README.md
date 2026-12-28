# Nord Night (Nord Gece) wallpaper

See the [main README](../README.md) for features and the one-line install.

```sh
./install.sh          # install or update (your settings stay)
./install.sh --sec    # install and make it your wallpaper (remembers the old one)
./uninstall.sh        # remove it and go back to your previous wallpaper
```

The plugin itself is in `org.nordnight.wallpaper/` (QML + GLSL shaders, plus the pre-drawn trees and
cabin in `contents/ui/resim/`; the `.qsb` files are the compiled shaders; if you edit a `.frag`, rebuild
its `.qsb` with Qt's `qsb` tool, e.g. `pyside6-qsb`).
