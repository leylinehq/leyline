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
  <a href="https://github.com/leylinehq/leyline/releases/latest"><img alt="Download for Mac" src="https://img.shields.io/badge/Download_for_Mac-FF7A2E?style=for-the-badge&logo=apple&logoColor=white"></a>
</p>

<p align="center">
  <a href="https://github.com/leylinehq/leyline/releases/latest"><img alt="Release" src="https://img.shields.io/github/v/release/leylinehq/leyline?include_prereleases&style=flat-square&color=FF7A2E&labelColor=17151A"></a>
  <a href="https://github.com/leylinehq/leyline/releases"><img alt="Downloads" src="https://img.shields.io/endpoint?url=https%3A%2F%2Fraw.githubusercontent.com%2Fleylinehq%2Fdownloads%2Fmain%2Fdata%2Fbadge.json&style=flat-square&color=FFB547&labelColor=17151A"></a>
  <a href="https://github.com/leylinehq/leyline/actions/workflows/ci.yml"><img alt="Build" src="https://img.shields.io/github/actions/workflow/status/leylinehq/leyline/ci.yml?style=flat-square&label=build&labelColor=17151A"></a>
  <img alt="Apple Silicon, macOS 15 or later" src="https://img.shields.io/badge/Apple_Silicon-macOS_15+-F3EEE8?style=flat-square&labelColor=17151A">
  <a href="LICENSE"><img alt="License: GPL-3.0-or-later" src="https://img.shields.io/badge/license-GPL--3.0--or--later-E5267A?style=flat-square&labelColor=17151A"></a>
</p>

<p align="center">
  <a href="https://leylinehq.github.io/leyline/"><b>Website</b></a> ·
  <a href="docs/INSTALL.md"><b>Install</b></a> ·
  <a href="docs/COMPATIBILITY.md"><b>Compatibility</b></a> ·
  <a href="docs/CLI.md"><b>Command line</b></a> ·
  <a href="docs/BUILDING.md"><b>Build it</b></a> ·
  <a href="CONTRIBUTING.md"><b>Contribute</b></a>
</p>

<br>

<p align="center">
  <img alt="Leyline playing Blood Strike: its artwork, a Quit button, community rating, and performance, graphics and game settings" src="docs/images/leyline-library.png" width="880">
</p>

<br>

<table>
  <tr>
    <td width="33%" valign="top">
      <h3>▶ Press Play</h3>
      Add a game and play it. Real icons and artwork, a frame-rate cap, macOS Game Mode, and a quit that leaves nothing running.
    </td>
    <td width="33%" valign="top">
      <h3>◆ The right graphics</h3>
      D3DMetal, DXMT, DXVK or Wine's own, chosen for you from the DirectX the game uses. DLSS through MetalFX where games offer it.
    </td>
    <td width="33%" valign="top">
      <h3>⌘ At home on a Mac</h3>
      Open <code>.exe</code> and <code>.msi</code> files from Finder, get Mac apps for Windows programs, and keep it all in tidy bottles.
    </td>
  </tr>
  <tr>
    <td width="33%" valign="top">
      <h3>◎ Honest ratings</h3>
      Every game shows how it runs for other players. Rate yours in two clicks; nothing is sent until you submit it.
    </td>
    <td width="33%" valign="top">
      <h3>❯ Yours to script</h3>
      Everything the app does, the <code>leyline</code> command does too. Each game is one small JSON file you can read and back up.
    </td>
    <td width="33%" valign="top">
      <h3>◇ Open all the way</h3>
      Wine with eleven small patches, and every layer built from its own project's source. No borrowed files, no subscription.
    </td>
  </tr>
</table>

## Get started

> [!NOTE]
> Leyline needs an **Apple Silicon Mac with macOS 15 or later**. Windows games run under Rosetta 2, which macOS offers to install the first time.

1. **Download** `Leyline-0.3.0.zip` from the [latest release](https://github.com/leylinehq/leyline/releases/latest), unzip it, and move **Leyline.app** to Applications.
2. **Open it.** If macOS asks you to confirm, [First launch](docs/INSTALL.md#first-launch) shows how.
3. **Get the Wine runtime** (about 80 MB, checked before it's installed):
   ```sh
   /Applications/Leyline.app/Contents/Resources/leyline runtime install
   ```
4. **Add D3DMetal** (optional, the fastest for DirectX 11 and 12): download Apple's *Evaluation environment for Windows games* from [developer.apple.com](https://developer.apple.com/download/all/) and choose it in **Leyline → Settings**.
5. **Add your game** with **File → Add a Game…** (⌘N), and press **Play**.

[docs/INSTALL.md](docs/INSTALL.md) walks through each step. The app has built-in help under **Help → Leyline Help**, and `leyline doctor` checks that everything is in place.

## What's inside

<details open>
<summary><b>Playing</b></summary>
<br>

- **Real artwork.** The icon comes from the game itself; the banner and logo come from Steam's public store.
- **Game Mode.** Full-screen games get macOS Game Mode, which Wine doesn't switch on by itself.
- **A frame cap that works.** Extra frames only heat your Mac, so Leyline holds 60 fps by default.
- **Quit means quit.** It asks the game to close, ends it if it hangs, and clears what it left behind.
- **Sound follows you.** Plug in, unplug or switch headphones mid-game.
- **Mouse and text.** One wheel click is one notch, and Chinese, Japanese and Korean text uses macOS fonts instead of boxes.
- **Video.** Cutscenes and in-game video play, decoded by macOS.

</details>

<details>
<summary><b>Graphics</b></summary>
<br>

| Backend | DirectX | Best for |
|---|---|---|
| **Automatic** | any | Picks one of these from what the game uses |
| **D3DMetal** | 11, 12 | Most modern games: Apple's translation, straight to Metal |
| **DXMT** | 10, 11 | Games that misbehave on D3DMetal |
| **DXVK** | 9, 10, 11 | Older DirectX 9 games, through Vulkan |
| **wined3d** | all | Anything else: needs nothing extra, runs slower |

Plus **DLSS** through MetalFX, an **AVX** switch for games that crash at start, and Retina, vsync, DPI and virtual-desktop settings per game.

</details>

<details>
<summary><b>Windows programs on your Mac</b></summary>
<br>

- **Open from Finder.** Double-click an `.exe`, `.msi` or `.lnk`, or drop it on Leyline. **File → Open Recent** keeps the last ones.
- **Mac apps for Windows programs.** Each program in a bottle's Start Menu gets a Mac app with its icon, for Spotlight, Launchpad and the Dock. It opens the file types its program handles.
- **Bottles.** Create, copy, rename, export and share them, run installers from a disc image, and reach Wine's control panels from the **Bottle** menu.
- **Printing** goes to your Mac's printers, through Ghostscript.
- **Dock launchers** for any game, and **Check for Updates** built in.

</details>

<details>
<summary><b>In 40 languages</b></summary>
<br>

The app speaks English, Arabic, Bulgarian, Catalan, Chinese (Simplified, Traditional and Hong Kong), Croatian, Czech, Danish, Dutch, Finnish, French, German, Greek, Hebrew, Hindi, Hungarian, Indonesian, Italian, Japanese, Korean, Lithuanian, Malay, Norwegian, Polish, Portuguese (Brazil and Portugal), Romanian, Russian, Slovak, Spanish, Swedish, Tagalog, Turkish, Ukrainian, Urdu, Vietnamese, Amharic and Haitian Creole.

</details>

## Compatibility

<p align="center">
  <img alt="Blood Strike loading in its own window on a Mac, started from Leyline" src="docs/images/leyline-in-game.png" width="720">
</p>

| Game | Rating | Backend | Tested on |
|---|---|---|---|
| Blood Strike | ◆ Flawless | D3DMetal | MacBook Air (M4), macOS 27 |

We'd rather list one true row than many guesses. Every rating names the Mac and the date: see [COMPATIBILITY.md](docs/COMPATIBILITY.md). Tried a game? [Report how it went](https://github.com/leylinehq/leyline/issues/new?template=compatibility_report.yml), or use **Rate Compatibility on GitHub…** in the app.

## How it fits together

```mermaid
flowchart LR
    A["Leyline.app<br/>your library"] --> B["leyline<br/>the command"]
    B --> C["Wine 11<br/>+ 11 Leyline patches"]
    C --> D["D3DMetal · DXMT"]
    C --> E["DXVK · wined3d"]
    E --> F["MoltenVK"]
    D --> G["Metal"]
    F --> G
    G --> H["Your Mac"]
```

Games live in **bottles**: folders holding a Windows `C:` drive and registry. See [GAME-CONFIG.md](docs/GAME-CONFIG.md) and [CLI.md](docs/CLI.md).

<details>
<summary><b>The eleven Wine patches</b></summary>
<br>

On the open-source Wine tree in [CrossOver 26.3](https://www.codeweavers.com/crossover/source). They're LGPL-2.1-or-later, like Wine, and each stays small. The reasoning behind each is in [PATCHES.md](docs/PATCHES.md).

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

</details>

<details>
<summary><b>Build it yourself</b></summary>
<br>

```sh
git clone https://github.com/leylinehq/leyline.git
cd leyline/launcher
./build-app.sh                           # builds build/Leyline.app (Xcode 16 or later)
./build-app.sh --install /Applications   # and installs it
```

The Wine runtime, graphics layers and translations are covered in [BUILDING.md](docs/BUILDING.md).

</details>

## What we won't do

- **Bypass anti-cheat or fake hardware.** If anti-cheat won't run on Wine, Leyline says so. A pull request that spoofs a GPU will be closed.
- **Ship Apple's D3DMetal.** You download it from Apple yourself.
- **Copy anyone's compatibility database.** Our ratings come from our own testing and yours.
- **Promise what we haven't tested.**

## Downloads

<a href="https://github.com/leylinehq/downloads"><img src="https://raw.githubusercontent.com/leylinehq/downloads/main/chart.svg" width="100%" alt="Leyline downloads over time"></a>

## Thanks

Leyline stands on other people's work: [Wine](https://www.winehq.org/); [CodeWeavers](https://www.codeweavers.com/), for publishing CrossOver's source; [vkd3d](https://gitlab.winehq.org/wine/vkd3d), [DXVK](https://github.com/doitsujin/dxvk), [DXMT](https://github.com/3Shain/dxmt), [MoltenVK](https://github.com/KhronosGroup/MoltenVK) and [GStreamer](https://gstreamer.freedesktop.org/); and Apple's D3DMetal. Game artwork in the app belongs to its owners; it's fetched from Steam's public store and isn't part of this repository.

## License

The launcher, command and scripts are **GPL-3.0-or-later** ([LICENSE](LICENSE)). The Wine patches are **LGPL-2.1-or-later**, like Wine ([LICENSES/LGPL-2.1-or-later.txt](LICENSES/LGPL-2.1-or-later.txt)).

<sub>"Leyline" and its mark identify this project. Wine, CrossOver, Apple, Metal, DirectX, Windows, Steam and game names belong to their owners, and Leyline isn't affiliated with or endorsed by any of them. See [brand/BRAND.md](brand/BRAND.md).</sub>
