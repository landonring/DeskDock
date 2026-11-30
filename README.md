<p align="center">
  <img src="Sources/DeskDock/Resources/icon-1024.png" alt="DeskDock app icon" width="144">
</p>

# DeskDock

<p align="center">
  <a href="https://github.com/landonring/DeskDock/releases/latest"><img src="https://img.shields.io/github/v/release/landonring/DeskDock?style=for-the-badge&color=2ea44f" alt="Download the latest release"></a>
  <img src="https://img.shields.io/badge/platform-macOS%2014%2B-1f6feb?style=for-the-badge" alt="macOS 14 or later">
  <img src="https://img.shields.io/badge/binary-universal-8b949e?style=for-the-badge" alt="Universal binary">
  <img src="https://img.shields.io/badge/dependencies-none-brightgreen?style=for-the-badge" alt="No dependencies">
</p>

<p align="center">
  <strong>A full-screen clock face for an idle Mac.</strong><br>
  One borderless window, one shortcut, and the screen you leave on the desk stops being a screensaver.
</p>

<p align="center">
  <img src="docs/deskdock-hero.png" alt="The DeskDock Black & White face: a large serif clock beside a November calendar" width="860">
</p>

---

## What it is

A Mac at rest usually shows one of two things: a black rectangle, or a screensaver that has nothing to do with the time. DeskDock replaces that idle screen with a face you would actually leave on purpose.

Press <kbd>⌃</kbd><kbd>⌥</kbd><kbd>⌘</kbd><kbd>S</kbd> and every display fills with a large clock and date — or whatever else you put in its two columns: weather, a month calendar, battery rings, a photo. Move the mouse, touch a key, click — any input at all — and the face disappears back to whatever you were doing. Leave the Mac alone for a while and it appears on its own.

Everything about it is yours: the background, the accent colour (or your own two-colour versions of both), the clock style, the size, what each column shows, how long the Mac has to sit still first, and the shortcut itself.

The app opens as a borderless window with a sidebar of settings panes and a live preview of the face, and it also lives in the menu bar. Close the window and the idle face keeps working; click the Dock icon to bring the window back.

There is no dependency, no account, and no analytics. The only network request is the optional Weather widget, which asks Open-Meteo for the city you name. The app is a single 6.6 MB app (2.6 MB as a download) that reads the idle timer, the battery, the disk, and the model name, and draws with system fonts.

## Features

**Clocks**

- **Digital** — oversized numerals filled with the accent gradient, a colon that breathes, optional seconds.
- **Analog** — a dial with 60 ticks, numerals, rounded hands, and a second hand in the accent colour.
- 12-hour or 24-hour, a date line underneath, and a size slider from 70% to 130%.

**Type**

- Four faces — Rounded, Standard, Serif and Mono — with weights from Light to Black, applied to the clock, the date line and the dial numerals.
- Letter spacing from tight to open, and tabular digits for a clock that never shifts as the minutes change.
- Separate size controls for the clock, the date line and the panels, so the time can dominate or the details can.
- A **Widget size** slider from 50% to 100% scales the calendar, storage, year, system, battery and photo columns inside their column.

**Backgrounds and accents**

| | |
|---|---|
| Backgrounds | Pure Black, Graphite, Midnight, Nebula, Aurora, Ocean, Sunset, Forest, Black & White, and Custom |
| Accents | Aqua, Blue, Violet, Pink, Orange, Green, B&W, Candy, Sunrise, Ice, and Custom |
| Columns | Two columns or one, each set to Time, Date, Weather, Calendar, Batteries, Photos, Storage, Year progress or System |

**Columns** — the face is a pair of columns. Choose Two columns or One column in Appearance, then give each one a job; the default is Time beside Date, and a Date column replaces the small date line under the clock. The same menu places a Weather column with temperature, conditions and the day's range, a month calendar, battery rings, a photo, or the machine's storage, year and chip readings.

**Custom** is a set of colour wells, not a preset: a two-stop background with its own glow colour, and a two-stop accent that paints the numerals, the rings and the controls. Both are stored as hex in the settings file, so they survive a relaunch.

**Interface**

- A vibrant window: the settings pane is a real behind-window blur — white translucency in light mode, deep charcoal in dark — with grouped material cards instead of borders.
- SF Pro type with a strict hierarchy: a 26 pt bold title, 13 pt labels, 11.5 pt secondary captions, and generous space between groups rather than grid lines.
- Every slider is a liquid-glass control: a recessed translucent track, a tinted fill, and a glossy knob with a rim light that lifts and glows as you drag it.
- Light physical feedback: cards and swatches press with a spring, the glass knob settles with one, and the window expands on an overshooting curve.
- The face itself fades in over half a second when standby starts and fades away before its windows close.

**Widgets**

Every widget is a column, drawn like the app it comes from rather than a generic panel. Pick one from a column menu in **Appearance** and set its source in **Widgets**.

| Widget | Shows | Setup |
|---|---|---|
| Batteries | Ring gauges for the Mac's battery and its keyboard, mouse and trackpad | Nothing to set up |
| Weather | Current temperature, conditions, the day's range | Your location (macOS asks once) or a city — `London` or `London, UK`; Celsius or Fahrenheit; conditions come from Open-Meteo, no key |
| Photos | The photos you pick, rotating on the face | Choose them from your Photos library in **Widgets**

<p align="center">
  <img src="docs/deskdock-widgets.png" alt="The DeskDock Black & White face with a serif clock beside the year-progress column" width="860">
</p>

Photos is read-only and asks once for access to your Photos library. If you decline, the picker explains where to turn it back on in System Settings → Privacy & Security → Photos.

Weather can use your current location, which asks for Location Services permission the first time you turn it on, or a city you type instead. **Units** switches between Celsius and Fahrenheit and follows your region when you first install; the face shows the chosen unit beside the high and low.

**Window**

- Borderless by design, with its own close, minimize and fill controls at the top left.
- Drag the top strip to move it; double-click the strip or the green control to fill the desktop; double-click again to return.
- Settings are split into a sidebar — General, Appearance, Clock, Typography, Widgets and About — and each pane shows only its own controls, under a preview that stays in view while the rest scrolls.
- Clicking the Dock icon or pressing <kbd>⌘</kbd><kbd>,</kbd> brings the window back; closing it leaves the menu-bar agent running.

**Columns** — each one is assigned independently in Appearance.

| Column | What it shows |
|---|---|
| Time | The digital clock or the analog dial, with your typography and accent |
| Date | Weekday and month in the accent, with a day number far larger than the rest |
| Weather | Your location or a city, temperature in °C or °F, conditions, and the day's high and low from Open-Meteo |
| Calendar | The current month, with today in an accent dot, following your region's first day of the week |
| Batteries | Ring gauges for the Mac and its keyboard, mouse or trackpad |
| Photos | Chosen photos from your Photos library, rotating with their capture date |
| Storage | Free space on the startup volume, with a used-space ring |
| Year progress | Days left in the year, as a number, a ring, and a bar |
| System | Chip name, core count, memory, and model identifier |

**Behaviour**

- Idle trigger from 15 seconds to 30 minutes.
- Waits for media: while a video, song or call is playing the face stays away, and steps down if it is already showing, so nothing covers the screen. Audio on the output device and the same "keep the display awake" signals macOS lists in the battery menu are what it watches; **Wait for media** in General turns it off.
- Holds the display awake while the face is showing, so it stays readable across the room; stops the moment you come back.
- "Dim after" gently darkens the face after a set time, and burn-in protection nudges it a few pixels every 30 seconds.
- Optional coverage of every connected display.
- Launch at login, from the menu bar or System Settings. At login it starts quietly in the menu bar; launching it yourself opens the window.

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/landonring/DeskDock/main/install.sh | bash
```

That is the whole install.

### What the script does, so there are no surprises

1. Downloads the latest `DeskDock-<version>.zip` and its `SHA256SUMS` from the newest GitHub release.
2. Compares the SHA-256 of the zip with the published value and refuses to continue on a mismatch.
3. Unpacks the app with `ditto` and checks its code signature, warning rather than stopping if the copy is unsigned.
4. Quits a running copy, replaces it in `/Applications` (or `~/Applications` when `/Applications` is not writable), and clears the quarantine flag.
5. Opens the app: its borderless window appears, and a crescent-moon item is added to the menu bar.

It never asks for `sudo`. Pass `--prefix DIR` to install somewhere else, `--no-launch` to stay quiet, and `--help` for the rest.

### Updating

Re-run the same command. Your settings live outside the app bundle and are never touched. The script quits the running copy, swaps the bundle, and reopens it.

### Uninstalling

```bash
curl -fsSL https://raw.githubusercontent.com/landonring/DeskDock/main/install.sh | bash -s -- --uninstall
```

Add `--purge` to remove the saved settings as well. Dragging the app to the Trash leaves its login item and its settings file behind; the script removes both.

### Why there's no .dmg

A disk image downloaded through a browser carries the quarantine flag, so macOS blocks it with "Apple could not verify this app is free of malware" until somebody pays for a notarized Developer ID. A `curl | bash` install never gets that flag, so it opens normally with the free Apple Development certificate this build is signed with.

If you already have a copy that a browser flagged:

```bash
xattr -dr com.apple.quarantine /Applications/DeskDock.app
```

## Your first run

1. Open DeskDock from Applications or the Dock. A borderless window opens with settings in a sidebar and a live preview of the face.
2. Press <kbd>⌃</kbd><kbd>⌥</kbd><kbd>⌘</kbd><kbd>S</kbd>. The face fills the screen.
3. Move the mouse. It disappears.
4. Drag the window along its top strip to move it. Double-click the strip, or the green control, to fill the desktop; double-click again to go back.
5. Set **Enter standby after** to a time that suits you — 3 minutes is a reasonable start — and pick a background and accent. The preview follows every change.
6. Press the shortcut again to try the real thing full-screen. The face also appears on its own when the Mac has been idle long enough.

To change the shortcut, click the shortcut chip in Settings and press the new combination. It must include at least one of <kbd>⌃</kbd>, <kbd>⌥</kbd>, or <kbd>⌘</kbd>. Escape cancels recording.

## A look around

| | |
|---|---|
| ![Two columns](docs/deskdock-hero.png) | ![One column](docs/deskdock-one-column.png) |
| Black & White: Time beside Calendar | Black & White: one column, clock with seconds |

![24-hour face](docs/deskdock-seconds.png)

*One column, 24-hour clock with seconds and the date underneath.*

These images were captured from the running app, not mocked up.

## Where your data lives

```
~/Library/Application Support/DeskDock/
└── settings.json
```

That one file holds every preference — theme, accent, column choices, shortcut, timing. Delete it (or press **Reset to defaults**) to start over. Nothing is stored in the app bundle, and there is no login keychain entry.

Apart from the optional Weather widget, the app makes no network requests: no update pings, no analytics, no accounts. It reads the system idle timer, the power source, free disk space, the chip model, and the photos you choose from your library.

## Troubleshooting

| Symptom | Fix |
|---|---|
| The shortcut does nothing | Another app already owns that combination. Record a different one in Settings. |
| Nothing appears after the idle delay | Check that **Automatic DeskDock** is on in the menu, that the display is awake, and that the Settings window is closed. |
| The face appears during a film or a call | DeskDock does not watch the camera or the microphone. Raise the delay, or turn off Automatic DeskDock for the evening. |
| It wakes the instant it appears | A device is sending input — a drifting mouse, a controller, a remote session. Unplug it or raise the idle delay. |
| The face appeared over a video or a song | Playback was not visible to the system: a muted video is silent, and some apps block no sleep at all. Leave **Wait for media** on and use the shortcut to leave and re-enter, or raise the idle delay. |
| A second monitor stays dark | Turn on **Cover every display**. |
| The window has no title bar | It is borderless by design. Drag the top strip to move it, double-click it to fill the desktop, and use the three controls at the top left to close, minimize and fill. |
| Only one column shows | **Appearance → Layout** is set to One column. Switch to Two columns and choose what the right one holds. |
| The battery panel says Desktop on an iMac | No accessory batteries were found. Pair a Magic Keyboard, Mouse or Trackpad and it lists their charge levels; with none connected it shows AC power. |
| The calendar starts on the wrong day | It follows System Settings → General → Language & Region → First day of week. |
| "DeskDock is damaged" after a browser download | `xattr -dr com.apple.quarantine /Applications/DeskDock.app` |
| Closing the window did not quit the app | By design: the menu-bar agent keeps the idle face working. Quit with <kbd>⌘</kbd><kbd>Q</kbd> or from the menu bar. |

Something else? [Open an issue](https://github.com/landonring/DeskDock/issues).

## Build from source

Requirements: macOS 14 or later and the Xcode command line tools with Swift 5.9 or newer. No other packages.

```bash
git clone https://github.com/landonring/DeskDock.git
cd DeskDock
./build.sh
```

The script builds `arm64` and `x86_64` separately, merges them with `lipo`, draws the icon, assembles the bundle, signs it with whatever certificate it finds, and writes:

```
dist/DeskDock.app
dist/DeskDock-1.0.0.zip
dist/SHA256SUMS
dist/install.sh
```

Universal builds are the default. If one architecture fails to compile, the script falls back to a native build and says so.

### Signing

| Keychain state | Result |
|---|---|
| Developer ID Application | Signed with the hardened runtime and a timestamp; ready to notarize |
| Apple Development | Signed, not notarized; fine for your own Mac and for `curl` installs |
| No certificate | Ad-hoc signed; still runs locally |

Notarization runs only when `NOTARY_PROFILE` is set alongside a Developer ID identity:

```bash
NOTARY_PROFILE=standby ./build.sh
```

### Installing a build you made

```bash
./dist/install.sh dist/DeskDock-1.0.0.zip --prefix ~/Applications
```

The local script verifies the checksum next to the zip and the signature on the app, then installs it.

### Publishing a release

Bump `VERSION` in `build.sh` and `SCRIPT_VERSION` in `install.sh`, run `./build.sh`, then attach exactly three files to a GitHub release tagged `v1.0.0`:

```
install.sh
DeskDock-1.0.0.zip
SHA256SUMS
```

The README install command points at `releases/latest/download`, so it never changes between versions.

### Project layout

```
Package.swift                 Swift package, macOS 14 target
Sources/DeskDock/
  main.swift                  App entry plus the CLI modes
  StandbyApp.swift            SwiftUI App shell
  AppDelegate.swift           Menu bar item, idle loop, menu actions
  StandbyController.swift     The borderless windows that cover each display
  AppSettings.swift           Settings, themes, accents, JSON persistence
  HotKey.swift                Carbon global shortcut registration
  SystemInfo.swift            Idle time, power, disk, chip, launch at login
  MediaActivity.swift         Detects video, music and calls that are playing
  LocationProvider.swift      Location permission and reverse geocoding
  ToolMode.swift              --render, --render-settings, --make-icon, --self-test
  UI/
    StandbyRootView.swift     Face assembly, background, dim overlay
    ColumnViews.swift         Two-or-one column layout and its contents
    PhotosLibrary.swift       Photos access, picker and thumbnails
    ClockViews.swift          Digital and analog clocks
    PanelViews.swift          Calendar and status panels
    SettingsView.swift        Settings window and shortcut recorder
    StyleKit.swift            Cards, ring gauges, shared rows
Resources/Info.plist          Bundle metadata (LSUIElement = true)
docs/                         README screenshots
build.sh, install.sh
```

Useful while working on the face:

```bash
swift run DeskDock --self-test
swift run DeskDock --render --out /tmp/face.png --theme aurora --accent ice --clock analog
swift run DeskDock --render-settings --out /tmp/settings.png
```

## License

DeskDock is source-available, not open source. You can download it, run it, read the source, change it, and build your own copy for yourself. You cannot redistribute it or publish modified builds, in source or binary form. See [LICENSE](LICENSE) for the exact terms.

Copyright © 2026 Blue Hour Studio. All rights reserved.
