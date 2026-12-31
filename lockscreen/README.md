# Nord Night lock screen

The inside of the cabin from the Nord Night wallpaper, as a Plasma 6 lock screen. See the
[main README](../README.md) for pictures.

It starts on the wallpaper view, flies across the lake and in through the window, and then the man
lights the fire. After that the evening just goes on: he reads, naps, plays the guitar, stirs his soup and
watches TV, and now and then something happens. By day he opens the curtains instead. The scene never
touches Plasma's password box; you can start typing at any moment.

> **Not tested on a real Plasma desktop yet.** The scene was run and checked frame by frame outside
> Plasma, and the scripts were run against stand-ins for the KDE tools. Try it in a window first (below),
> and keep the way back in mind.

## Install

```sh
./install.sh               # install or update (your settings stay) and make it the lock screen
./install.sh --no-select   # install only
```

No root needed. The previous lock screen wallpaper is remembered. If you typed your location into the Nord
Night wallpaper, it is copied, so sunrise and sunset match.

Try it in a window first, without locking anything. On Arch:

```sh
/usr/lib/kscreenlocker_greet --testing
```

The path differs between distributions; `install.sh` prints yours if it finds it. Close it by typing your
password in the window, or with Ctrl+C in the terminal. If it looks right, lock with Meta+L.

## If the lock screen gets stuck

1. Press Ctrl+Alt+F3 and log in with your user name and password.
2. Run `~/.local/share/nord-night-lockscreen/uninstall.sh` (the installer keeps a copy there). It puts your
   old lock screen back.
3. Run `loginctl unlock-sessions`.
4. Go back to the desktop with Ctrl+Alt+F1 or Ctrl+Alt+F2.

If the scene can't load, or Plasma falls back to drawing without the GPU, a still picture of the cabin is
shown instead.

## Remove

```sh
./uninstall.sh          # back to your previous lock screen, and remove the package
./uninstall.sh --keep   # only switch back
```

## Settings

System Settings > Screen Locking > Configure Appearance > **Nord Night Cabin**: the opening (full, short or
none), season, a fixed time of day, your location, and **Try an event** to start one right after the opening.

The scene makes no network requests. It asks your media player whether music is playing (the record on
the gramophone turns if it is), and shows the numbers from `extras/hud-stats` on the sign board if you
installed it.

## Adding a TV channel

Each channel is one file in `org.nordnight.lockscreen/contents/ui/kanallar/`. Write a new one based on `Kanal.qml`
(a 320x240 picture and a clock `t`; call `komik()` when he should laugh) and add its name to
`Kanallar.js`.

The code comments are mostly in Turkish. The `.qsb` files are the compiled shaders; `ortak.glsl` is pasted in
place of its `#include` line before compiling with Qt's `qsb` tool.
