<p align="center">
  <picture>
    <source media="(prefers-color-scheme: light)" srcset="brand/logo/wordmark-on-light.png">
    <img alt="leyline" src="brand/logo/wordmark-on-dark.png" width="360">
  </picture>
</p>

<h3 align="center">Every game finds its way.</h3>

<p align="center">
  Run Windows games on your Mac. Add a game, press Play.<br>
  Free and open source, for Apple Silicon.
</p>

<p align="center">
  <a href="https://github.com/leylinehq/leyline/releases/latest"><img alt="Release" src="https://img.shields.io/github/v/release/leylinehq/leyline?include_prereleases&style=flat-square&color=FF7A2E&labelColor=17151A"></a>
  <a href="https://github.com/leylinehq/leyline/releases"><img alt="Downloads" src="https://img.shields.io/github/downloads/leylinehq/leyline/total?style=flat-square&color=FFB547&labelColor=17151A"></a>
  <a href="https://github.com/leylinehq/leyline/actions/workflows/ci.yml"><img alt="Build" src="https://img.shields.io/github/actions/workflow/status/leylinehq/leyline/ci.yml?style=flat-square&label=build&labelColor=17151A"></a>
  <a href="LICENSE"><img alt="License: GPL-3.0-or-later" src="https://img.shields.io/badge/license-GPL--3.0--or--later-E5267A?style=flat-square&labelColor=17151A"></a>
</p>

<p align="center">
  <a href="https://leylinehq.github.io/leyline/">Website</a> ·
  <a href="https://github.com/leylinehq/leyline/releases/latest">Download</a> ·
  <a href="docs/INSTALL.md">Install</a> ·
  <a href="docs/COMPATIBILITY.md">Compatibility</a> ·
  <a href="docs/BUILDING.md">Build it</a> ·
  <a href="CONTRIBUTING.md">Contribute</a>
</p>

<p align="center">
  <img alt="Leyline's library: Blood Strike with its artwork, a Play button and per-game settings" src="docs/images/leyline-library.png" width="860">
</p>

## What it is

A ley line is a hidden path between distant places. Leyline is the path between a Windows game and your Mac.

You add a game and press **Play**. When you need more, it's there: a frame-rate cap, macOS Game Mode, a choice of graphics backend, and a quit that leaves nothing running. Settings save as you change them.

There are three parts:

| Part | What it does |
|---|---|
| **Leyline.app** | A native Mac app. Your library, real icons and artwork, Play and Quit. |
| **`leyline`** | One small command that launches, stops and cleans up. The app uses it, and so can you. |
| **Wine patches** | Eleven small patches to CodeWeavers' open-source Wine. Each fixes something we hit on a real game. |

## What you get

- **Real artwork.** The icon comes from the game itself. The banner and logo come from Steam's public store.
- **Game Mode.** Full-screen games get macOS Game Mode, which Wine doesn't switch on by itself.
- **A frame cap that works.** D3DMetal has no limiter, so extra frames just heat your Mac. Leyline holds 60 fps by default.
- **Quit means quit.** It asks the game to close, ends it if it hangs, and clears what it left behind.
- **Headphones.** Plug in, unplug or switch mid-game and the sound follows.
- **Full terminal control.** Add, run, tune and script every game with `leyline`, and run anything inside a game's bottle. See [CLI.md](docs/CLI.md).
- **Mouse and text.** One wheel click is one notch, and Chinese, Japanese and Korean text uses macOS fonts instead of boxes.
- **Plain files.** Each game is one small JSON file you can read, back up or edit.

## Where it stands

Leyline is an **early preview**. We built it to run one game properly first: Blood Strike on an M4 MacBook Air is rated [Playable](docs/COMPATIBILITY.md).

- The launcher and command are ready to use.
- **The Wine runtime comes with each release** (about 80 MB), with the libraries it needs built in. You can also [build it from source](docs/BUILDING.md).
- **It needs nothing from CrossOver.** DXMT, DXVK and video playback (GStreamer) are Leyline's own, downloaded or built from their projects' releases, and everything CrossOver does has a Leyline equivalent: [the list](docs/CROSSOVER-PARITY.md).
- **D3DMetal is Apple's, so you bring it.** Download Apple's "Evaluation environment for Windows games" and import it (`leyline components install gptk <the .dmg>`, or Settings in the app). Without it, the other backends still work.
- It needs **Apple Silicon and macOS 15 or later**. The runtime is x86_64 and runs under Rosetta 2.
- The scrolling and font patches are the newest and the least tested.
- The app is ad-hoc signed, not notarized, so macOS asks you to confirm the first launch ([how](docs/INSTALL.md#first-launch)).

## Install

1. Download `Leyline-0.3.0.zip` from the [releases](https://github.com/leylinehq/leyline/releases) and unzip it.
2. Move **Leyline.app** to Applications and open it. [First launch](docs/INSTALL.md#first-launch) explains the macOS prompt.
3. Get the Wine runtime: in Terminal, run `/Applications/Leyline.app/Contents/Resources/leyline runtime install`. It downloads the runtime from the same release, checks it, and sets it up.
4. Optional: in Settings, choose your Game Porting Toolkit folder for D3DMetal.

[docs/INSTALL.md](docs/INSTALL.md) covers creating a bottle and adding your first game. The app also has built-in help under **Help → Leyline Help**.

## How it fits together

```mermaid
flowchart LR
    A["Leyline.app<br/>SwiftUI library"] --> B["leyline<br/>one launch command"]
    B --> C["Wine 11<br/>CrossOver 26.3 source<br/>+ 11 Leyline patches"]
    C --> D["D3DMetal or wined3d"]
    D --> E["Metal"]
    E --> F["Your Mac"]
```

Games live in **Wine bottles**: folders holding a Windows `C:` drive and registry. See [GAME-CONFIG.md](docs/GAME-CONFIG.md) and [CLI.md](docs/CLI.md).

## The patches

Eleven patches on the open-source Wine tree in [CrossOver 26.3](https://www.codeweavers.com/crossover/source). They're LGPL-2.1-or-later, like Wine, and each stays small.

| # | Patch | Why |
|---|---|---|
| 0001 | `ntdll`: `LEYLINE_DLLPATH` | Pick a graphics backend per game without copying DLLs |
| 0002 | `winemac.drv`: app-icon mask | Rounded Dock icons with no bundled asset |
| 0003 | `vkd3d-shader`: SM4 `half` as float | Stops a fatal assert on shaders that use `half` |
| 0004 | `winemac.drv`: `ScrollWheelNotches` | One wheel click is one notch |
| 0005 | `vkd3d-shader`: `half` modulus, `isnan()`, `isfinite()` | More shader functions games need |
| 0006 | `ntdll`: Game Mode bundle | macOS Game Mode for Wine games |
| 0007 | `server`: main-thread priority | Keeps Wine's server from holding up frames |
| 0008 | `win32u`: macOS fallback fonts | CJK, Thai, Arabic and Indic text instead of boxes |
| 0009 | `winemac.drv`: `ScrollMomentum` | Keeps trackpad glide in notch mode |
| 0010 | `winemac.drv`: `LEYLINE_FPS_LIMIT` | A frame cap for D3DMetal |
| 0011 | `winecoreaudio.drv`: follow default output | Sound moves with your headphones |

The reasoning behind each is in [docs/PATCHES.md](docs/PATCHES.md).

## Downloads

<a href="https://github.com/leylinehq/downloads"><img src="https://raw.githubusercontent.com/leylinehq/downloads/main/chart.svg" width="100%" alt="Leyline downloads over time"></a>

## What we won't do

- **Bypass anti-cheat or fake hardware.** If anti-cheat won't run on Wine, Leyline says so. A pull request that spoofs a GPU will be closed.
- **Ship Apple's D3DMetal.** You import it yourself.
- **Copy CrossOver's compatibility database.** Our notes come from our own testing.
- **Promise what we haven't tested.** Every rating names the Mac and the date.

## Build it

```sh
git clone https://github.com/leylinehq/leyline.git
cd leyline/launcher
./build-app.sh            # builds build/Leyline.app (needs Xcode 16 or later)
./build-app.sh --install  # also copies it to ~/Applications (or: --install /Applications)
```

The Wine runtime is covered in [docs/BUILDING.md](docs/BUILDING.md).

## Thanks

Leyline stands on other people's work: [Wine](https://www.winehq.org/); [CodeWeavers](https://www.codeweavers.com/), for CrossOver and for publishing its source; [vkd3d](https://gitlab.winehq.org/wine/vkd3d), [DXVK](https://github.com/doitsujin/dxvk) and [MoltenVK](https://github.com/KhronosGroup/MoltenVK); and Apple's Game Porting Toolkit. Artwork in the app belongs to its owners. It's fetched from Steam's public store at runtime and isn't part of this repository.

## License

The launcher, command and scripts are **GPL-3.0-or-later** ([LICENSE](LICENSE)). The Wine patches are **LGPL-2.1-or-later**, like Wine ([LICENSES/LGPL-2.1-or-later.txt](LICENSES/LGPL-2.1-or-later.txt)).

"Leyline" and its mark identify this project. Wine, CrossOver, Apple, Metal, DirectX, Windows, Steam and game names belong to their owners, and Leyline isn't affiliated with or endorsed by any of them. See [brand/BRAND.md](brand/BRAND.md).
