# Nord Night for KDE Plasma

A living wallpaper, a matching neon dock and a lock screen for KDE Plasma 6.

![Nord Night on a winter night](screenshots/wallpaper-winter-night.jpg)

- **Nord Night** (`wallpaper/`): snowy mountains, a lake and a watchman's cabin under the auroras.
  It follows the seasons, the time of day, the weather where you live and the music you play, and a
  whole cast of animals drops by now and then.
- **Synthwave Dock** (`dock/`): a panel widget with floating neon islands: apps, now playing with a
  music-reactive equalizer, a one-click VPN button (Tailscale exit nodes), a retro clock, a control
  panel and Kroko, a crocodile that dances to your music. Four themes: Synthwave, Glass, Mono, Pastel.
- **Lock screen** (`lockscreen/`): the inside of the cabin. The camera flies in through the window, the man
  lights the fire, and the evening goes on while you're away. New, see [the note](#lock-screen-inside-the-cabin).

Each works on its own; together the squirrel can run across the dock.

[Türkçe](README.tr.md)

## Install

Needs **KDE Plasma 6** (`kpackagetool6`). No root needed; everything goes under your home folder.

```sh
git clone https://github.com/ErenErgen96/nord-night-plasma && cd nord-night-plasma && ./install.sh --set
```

`--set` makes Nord Night your wallpaper right away. Other options:

| Command | What it does |
|---|---|
| `./install.sh` | install the wallpaper and the dock |
| `./install.sh --extras` | also install the optional `hud-stats` and `hud-audio` helpers |
| `./install.sh --lockscreen` | also install the lock screen and select it ([read this first](#lock-screen-inside-the-cabin)) |
| `./install.sh --wallpaper` / `--dock` | only one of them |
| `./uninstall.sh` | remove everything (restores your previous wallpaper and lock screen) |

Then add the dock: right-click a panel > **Add Widgets** > **Synthwave Dock**.
`dock/setup-panel.sh` turns that panel into a floating, centered, fit-to-content one.

To update later: `git pull && ./install.sh`.

## Screenshots

| | |
|---|---|
| ![Spring](screenshots/wallpaper-spring.jpg) | ![Summer](screenshots/wallpaper-summer.jpg) |
| ![Autumn](screenshots/wallpaper-autumn.jpg) | ![A squirrel riding a bear](screenshots/wallpaper-bear-and-squirrel.jpg) |

![Dock control panel, Synthwave and Pastel themes](screenshots/dock-control-panel-synthwave-pastel.png)

## Nord Night: what's in it

- **Seasons**: automatic (by date, northern climate) or fixed winter, spring, summer or autumn. Snow
  melts in patches, lake ice breaks into floes, birches turn green, then yellow and red, and the first
  snow comes back in November.
- **Day and night** from real sunrise and sunset at your location, a moon that rises and sets on time
  with its real phase, stars and a faint Milky Way on clear nights, auroras.
- **Weather** from [Open-Meteo](https://open-meteo.com/): clouds, rain and snow, rainbows after spring
  showers, autumn wind with flying leaves, summer mist and fireflies.
- **The cabin**: a man lives there and comes out now and then: splits wood, ice-fishes, builds a
  snowman, sleds, plays guitar by the fire, rows out in a boat, feeds the birds, and sometimes a friend
  visits for a barbecue. His cat follows him around.
- **Animals**, rare and one at a time: squirrel, a sleepy bear, foxes, reindeer, hare, otter, wolves on
  full-moon nights, lynx eyes in the dark, a lost penguin, woodpecker, a beaver building a dam, loon,
  hedgehog, moose, geese, cranes, owls, an eagle, crows and bullfinches. They leave tracks.
- **Music**: auroras, the lake and the fire react to the beat; synced lyrics from
  [LRCLIB](https://lrclib.net/) float on the lake and the song title shows on the fence.
- **Sign board**: CPU, GPU, VRAM, RAM and network numbers, with a lantern that shows whether a VPN is on.
- **Settings > Try it**: start any event right away, plus a 2-minute showcase mode.
- **Language**: English or Turkish (follows the system by default).

Set your city under **Location** in the wallpaper settings and press **Find**. If you leave it empty, the
city of your system time zone is used.

## Synthwave Dock: what's in it

- Apps with open-window indicators; left click opens or focuses, middle click opens a new window, right
  click pins, unpins or closes.
- Now playing: cover, controls and a mini equalizer. Kroko dances while music plays and sleeps when it stops.
- Kroko's app menu (also on the Meta key): search, favorites, categories, power actions.
- VPN label: with Tailscale installed, a one-click exit-node button (click: auto connect / disconnect,
  right click: pick a country, middle click: your favorite node if you set one). Without Tailscale it
  shows any NetworkManager / WireGuard VPN as on or off.
- Control panel: network speed graph, Wi-Fi, Bluetooth, brightness (DDC/CI), Do Not Disturb, night
  light, microphone, screenshots, clipboard history and pending system updates (Arch-based systems;
  it only counts them, **Update** opens Konsole and you type the password yourself).
- Screenshot button: click for the full screen, middle click for a region, right click opens the folder.
- **Language**: English or Turkish (follows the system by default; right click > Configure > Language).

## Lock screen: inside the cabin

![The man and his cat watching the weather report by the fire](screenshots/lockscreen-night.jpg)

- **Opening**: it starts on the wallpaper view, flies across the lake and in through the window. A match, then
  the fire, and the light slowly fills the room. By day he opens the curtains instead.
- **The evening goes on**: he reads, naps, plays the guitar, stirs his soup, drinks tea and puts logs on the
  fire. The cat sleeps, stretches and climbs onto his lap.
- **Now and then something happens**: the cat pushes his cup off the table, a squirrel knocks on the window, a bear
  looks in, the storm blows the door open, a train goes by.
- **Television**: a weather report by a bear in a suit, a fireplace channel, and the ice fishing final.
- Follows the season and the time of day, and never touches Plasma's password box.

![The opening, from the wallpaper to the fire](screenshots/lockscreen-opening.jpg)

| By day | On TV |
|---|---|
| ![Playing the guitar at noon](screenshots/lockscreen-day.jpg) | ![The three TV channels](screenshots/lockscreen-tv-channels.jpg) |

**Not tested on a real Plasma desktop yet.** The scene was run and checked outside Plasma, so it isn't part
of the default install. Add it with `lockscreen/install.sh`, and try it in a window before you lock:

```sh
/usr/lib/kscreenlocker_greet --testing    # Arch path; the installer prints yours if it finds it
```

If the lock screen ever gets stuck: press Ctrl+Alt+F3, log in, run
`~/.local/share/nord-night-lockscreen/uninstall.sh`, then `loginctl unlock-sessions`, and go back with
Ctrl+Alt+F1 or Ctrl+Alt+F2. More in [lockscreen/README.md](lockscreen/README.md).

## Optional parts

Without these the related features just stay off.

| Part | For | Package (Arch) |
|---|---|---|
| `extras/hud-stats` | numbers on the sign board | `jq` (optional), `nvidia-utils` or AMD sysfs for the GPU line |
| `extras/hud-audio` | beat reactions, equalizer, Kroko's dance moves | `libpulse` (`parec`), `python-numpy` for the equalizer bands |
| `swayidle` | the cat and squirrel fall asleep when you're away, lullaby mode after an hour | `swayidle` |
| Tailscale | the dock's VPN button | `tailscale`, then once: `sudo tailscale set --operator=$USER` |
| `spectacle`, `sqlite3`, `wl-clipboard`, `pacman-contrib` | screenshots, clipboard history, update count | same names |

`./install.sh --extras` (or `extras/install-extras.sh`) copies `hud-stats` and `hud-audio` to
`~/.local/bin` and starts `hud-audio` as a user service. It never overwrites files that are already
there unless you add `--force`. `hud-audio` only listens on `127.0.0.1:8899` and sends nothing anywhere.

**Mullvad users**: the dock can check that traffic really leaves through Mullvad (dock settings >
"Mullvad exit node'larında trafiği doğrula"), and so can the sign board's lantern
(`echo MULLVAD_CHECK=1 >> ~/.config/hud-stats.conf`). Both are off by default because they ask
am.i.mullvad.net.

## Network use

The wallpaper asks Open-Meteo for the weather and sunrise times (and its geocoding API when you search a
city) and LRCLIB for lyrics. The dock pings 1.1.1.1 while its control panel is open, shows the album
cover your player provides, and its update counter runs `checkupdates` (and `paru`/`yay` for the AUR if
installed). The Mullvad checks above only run if you turn them on. The lock screen makes no requests.

## Performance

The sky, mountains and lake are cached and redrawn at a low rate; only moving animals run at 20 fps. The
trees and the cabin are pre-drawn pictures that take about 45 MB of video memory. The wallpaper and the
dock's animations stop while a maximized or fullscreen window covers them.

## Debugging

```sh
journalctl --user -f -o cat | grep --line-buffered -E 'NordGece|SynthwaveDock'
```

## License

[MIT](LICENSE). The bundled Audiowide font is under the SIL Open Font License.
