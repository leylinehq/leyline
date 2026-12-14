<p align="center">
  <picture>
    <source media="(prefers-color-scheme: light)" srcset="brand/logo/wordmark-on-light.png">
    <img alt="leyline" src="brand/logo/wordmark-on-dark.png" width="360">
  </picture>
</p>

<h3 align="center">Every game finds its way.</h3>

<p align="center">
  Open-source Windows game layer for Apple Silicon Macs.<br>
  A native launcher, a tuned build of Wine, and the patches that connect them.
</p>

<p align="center">
  <a href="https://github.com/leylinehq/leyline/releases/latest"><img alt="Release" src="https://img.shields.io/github/v/release/leylinehq/leyline?include_prereleases&style=flat-square&color=FF7A2E&labelColor=17151A"></a>
  <a href="https://github.com/leylinehq/leyline/actions/workflows/ci.yml"><img alt="CI" src="https://img.shields.io/github/actions/workflow/status/leylinehq/leyline/ci.yml?style=flat-square&label=build&labelColor=17151A"></a>
  <a href="LICENSE"><img alt="License: GPL-3.0-or-later" src="https://img.shields.io/badge/license-GPL--3.0--or--later-E5267A?style=flat-square&labelColor=17151A"></a>
  <img alt="Apple Silicon, macOS 15 or later" src="https://img.shields.io/badge/Apple_Silicon-macOS_15%2B-FFB547?style=flat-square&labelColor=17151A">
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

## What Leyline is

A ley line is a hidden line of power between distant places. Leyline is the line between a Windows game and your Mac.

You add a game, press **Play**, and it runs. Everything else is there when you need it: a frame-rate cap, macOS Game Mode, choice of graphics backend, a clean quit that leaves nothing running in the background. Settings save as you change them.

Leyline has three parts:

| Part | What it does |
|---|---|
| **Leyline.app** | A native SwiftUI launcher. Your library, real icons and artwork, one-click Play and Quit. |
| **`leyline` CLI** | The single launch path. The app, scripts and Game Mode all go through it. |
| **Wine patches** | Ten small, documented patches to CodeWeavers' open-source Wine tree. Each one fixes something we hit on a real game. |

## What you get

- **One place to launch games.** No terminal commands, no environment variables to remember.
- **Real artwork.** The icon comes from the game's own program. The banner and logo come from Steam's public store pages.
- **macOS Game Mode.** Full-screen games get priority and the system trims background work. Wine doesn't do this on its own, so a patch starts the game from a games-category app bundle ([patch 0006](docs/PATCHES.md)).
- **A frame-rate cap that works with D3DMetal.** D3DMetal has no limiter, so frames above your display's refresh rate only heat the Mac. Leyline paces them (default 60 fps).
- **Quit that means quit.** Leyline asks the game to close, ends it if it hangs, and clears what's left in its bottle so the next launch isn't blocked.
- **Windows-style scrolling and CJK fonts.** One wheel click is one notch, with trackpad glide kept. Chat text in Chinese, Japanese, Korean and other scripts falls back to macOS fonts instead of boxes.
- **Honest compatibility.** Every game is rated Flawless, Playable, Needs tweaks, Broken or Untested, and we say "Broken" when it's broken.

## Status

**Leyline is an early preview (0.1).** We built it to run one game properly first: Blood Strike on an M4 MacBook Air is rated [Playable](docs/COMPATIBILITY.md). We would rather ship a small thing that works than a large thing that promises.

What that means today:

- The launcher and CLI are usable now. The **Wine runtime is not distributed yet**: you [build it from source](docs/BUILDING.md), which takes a while but is scripted.
- **D3DMetal is Apple's, and you bring it.** We can't ship it. Download Apple's Game Porting Toolkit and point Leyline at it. The `wined3d` backend works without it, more slowly.
- **Apple Silicon and macOS 15 or later.** The runtime is x86_64 and runs under Rosetta 2.
- The font-fallback and scrolling patches are the newest and have had the least testing.
- The app is ad-hoc signed, not notarized. macOS will ask you to confirm the first launch ([how](docs/INSTALL.md#first-launch)).

## Install

```sh
# 1. Download Leyline-0.1.0.zip from the latest release and unzip it.
# 2. Move Leyline.app to /Applications, then open it (see "First launch" in docs/INSTALL.md).
# 3. In Settings, choose your Wine runtime and your Game Porting Toolkit folder.
```

The full walkthrough, including creating a bottle and adding your first game, is in [docs/INSTALL.md](docs/INSTALL.md). The app also has built-in help: **Help → Leyline Help**.

## How it fits together

```mermaid
flowchart LR
    A["Leyline.app<br/>SwiftUI library"] --> B["leyline CLI<br/>one launch path"]
    B --> C["Wine 11<br/>CrossOver 26.3 source<br/>+ 10 Leyline patches"]
    C --> D["D3DMetal or wined3d"]
    D --> E["Metal"]
    E --> F["Your Mac"]
```

Games live in **Wine bottles**, folders that hold a Windows `C:` drive and registry. Each game is one small JSON file; everything is plain text you can read, back up or edit. See [docs/GAME-CONFIG.md](docs/GAME-CONFIG.md) and [docs/CLI.md](docs/CLI.md).

## The patches

Leyline carries ten patches against the open-source Wine tree in [CrossOver 26.3](https://www.codeweavers.com/crossover/source). They are LGPL-2.1-or-later, like Wine, and kept small and self-contained.

| # | Patch | Why |
|---|---|---|
| 0001 | `ntdll`: search `LEYLINE_DLLPATH` | Pick a graphics backend per game without copying DLLs into the bottle |
| 0002 | `winemac.drv`: draw the app-icon mask | Rounded Dock icons without a bundled asset |
| 0003 | `vkd3d-shader`: SM4 `half` as float | Fixes a fatal assert when a game's shaders use `half` |
| 0004 | `winemac.drv`: `ScrollWheelNotches` | One wheel click is one notch |
| 0005 | `vkd3d-shader`: `half` modulus, `isnan()`, `isfinite()` | More shader functions the game needs |
| 0006 | `ntdll`: Game Mode app bundle | macOS Game Mode for Wine games |
| 0007 | `server`: optional main-thread priority | Keeps Wine's server from holding up frames |
| 0008 | `win32u`: macOS fallback fonts | CJK, Thai, Arabic and Indic text instead of boxes |
| 0009 | `winemac.drv`: `ScrollMomentum` | Keeps trackpad glide in notch mode |
| 0010 | `winemac.drv`: `LEYLINE_FPS_LIMIT` | Frame-rate cap for D3DMetal |

Details, options and the reasoning behind each are in [docs/PATCHES.md](docs/PATCHES.md).

## What we won't do

- **We don't bypass anti-cheat, and we don't spoof hardware.** If a game's anti-cheat doesn't work on Wine, Leyline says so. Faking a GPU vendor to get past a check is out of scope, and a pull request that adds it will be closed.
- **We don't redistribute Apple's D3DMetal.** You import it yourself.
- **We don't copy CrossOver's proprietary compatibility database.** Leyline's rules come from testing games, written by us.
- **We don't promise what we haven't tested.** Compatibility ratings come with the hardware and date they were tested on.

## Build it

```sh
git clone https://github.com/leylinehq/leyline.git
cd leyline/launcher
./build-app.sh            # builds build/Leyline.app (needs Xcode 16 or later)
./build-app.sh --install  # also copies it to ~/Applications
```

Building the Wine runtime is covered in [docs/BUILDING.md](docs/BUILDING.md).

## Credit where it's due

Leyline stands on a lot of other people's work: [Wine](https://www.winehq.org/) and the Wine developers; [CodeWeavers](https://www.codeweavers.com/) for CrossOver and for publishing its source; [vkd3d](https://gitlab.winehq.org/wine/vkd3d), [DXVK](https://github.com/doitsujin/dxvk) and [MoltenVK](https://github.com/KhronosGroup/MoltenVK); Apple's Game Porting Toolkit. Artwork shown in the app belongs to its owners and is fetched from Steam's public store at runtime; it is not part of this repository.

## License

The launcher, CLI and scripts are **GPL-3.0-or-later** ([LICENSE](LICENSE)). The Wine patches are **LGPL-2.1-or-later**, matching Wine ([LICENSES/LGPL-2.1-or-later.txt](LICENSES/LGPL-2.1-or-later.txt)).

"Leyline" and the waystone mark identify this project. Wine, CrossOver, Apple, Metal, DirectX, Windows, Steam and the names of games are trademarks of their owners. Leyline is not affiliated with or endorsed by any of them. See [brand/BRAND.md](brand/BRAND.md).
