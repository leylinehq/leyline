# Install Leyline

Leyline is an early preview. This page takes you from nothing to a running game, and says where you still have to do some work yourself.

## What you need

| You need | Why |
|---|---|
| A Mac with Apple Silicon, on macOS 15 or later | The launcher uses current SwiftUI. |
| Rosetta 2 | The Wine runtime is x86_64. Install it with `softwareupdate --install-rosetta --agree-to-license`. |
| A Leyline Wine runtime | `leyline runtime install` downloads it from the releases (below). Or [build it](BUILDING.md). |
| Apple's Game Porting Toolkit (optional) | It provides D3DMetal, the fastest graphics backend. We can't ship it. |
| A Wine bottle with your game in it | See [Create a bottle](#create-a-bottle). |

## Get the app

1. Download `Leyline-<version>.zip` from the [releases](https://github.com/leylinehq/leyline/releases).
2. Check it against `SHA256SUMS` from the same release:

   ```sh
   shasum -a 256 -c SHA256SUMS
   ```

3. Unzip it and move **Leyline.app** to `/Applications`.

### First launch

The app is ad-hoc signed, not notarized, so macOS blocks the first launch. Control-click **Leyline.app**, choose **Open**, and confirm. You only do this once.

If macOS still refuses, you can remove the quarantine flag. Do this only for a download you've checked above:

```sh
xattr -dr com.apple.quarantine /Applications/Leyline.app
```

## Point Leyline at your runtime

The quickest way is to let Leyline fetch it. In Terminal:

```sh
/Applications/Leyline.app/Contents/Resources/leyline runtime install
```

That downloads `leyline-runtime-x86_64.tar.xz` from the newest release, checks it against its `.sha256`, unpacks it into `~/Library/Application Support/Leyline/Runtimes`, and sets it as the runtime. `leyline runtime` shows what's in use.

Or open **Leyline → Settings** (⌘,) and set two things:

- **Wine runtime:** the folder that contains `bin/wine`, such as the `install` folder from [BUILDING.md](BUILDING.md).
- **D3DMetal:** choose Apple's "Evaluation environment for Windows games" `.dmg` (or a folder unpacked from it). Leyline imports it into `~/Library/Application Support/Leyline/components`.

The sidebar footer shows when both are ready. D3DMetal is optional. Without it, the other backends (DXMT, DXVK, wined3d) still work.

**Getting D3DMetal:** sign in at [developer.apple.com/download/all](https://developer.apple.com/download/all/) with a free Apple ID, search for "Evaluation environment for Windows games", and download it. From the terminal: `leyline components install gptk ~/Downloads/Evaluation\ environment\ for\ Windows\ games\ 3.0.dmg`. Several versions can sit side by side (`leyline components use gptk-3.0`). It stays on your Mac: Leyline never ships it.

**The other layers:** `leyline components install dxmt` downloads DXMT. DXVK and video playback are built from source with `launcher/build-dxvk.sh` and `launcher/build-gstreamer.sh` ([BUILDING.md](BUILDING.md#components)), then installed with `leyline components install dxvk|gstreamer <the .tar.xz>`. `leyline doctor` checks everything.

## Create a bottle

A bottle is a folder with a Windows `C:` drive (`drive_c`) and a registry (`system.reg`). Make one with your runtime:

```sh
WINEPREFIX="$HOME/Leyline/Bottles/default" /path/to/runtime/bin/wine wineboot --init
```

Then run the game's installer inside it:

```sh
WINEPREFIX="$HOME/Leyline/Bottles/default" /path/to/runtime/bin/wine /path/to/setup.exe
```

## Add your game

1. Press **⌘N**.
2. Click **Choose…** and pick the game's `.exe` inside the bottle.
3. Check the name and press **Add Game**.

If the `.exe` isn't in a bottle yet, the sheet offers **Copy into a Bottle…**. That copies the one file into the bottle you pick. If the program needs other files beside it, copy its whole folder by hand.

Press **Play** (⌘↩). The game's page holds its settings: frame cap, Game Mode, graphics backend and more. They save as you change them.

## Voice chat

Games with voice chat open your microphone, and macOS asks permission the first time. To change it later, go to **System Settings → Privacy & Security → Microphone** and allow **Leyline**.

Leyline declares microphone access on purpose. Without that, macOS stops a game the moment it opens the microphone, and under Wine that looks like a freeze.

## Uninstall

Delete `Leyline.app`. Your games and settings are plain files in `~/Library/Application Support/Leyline`, logs are in `~/Library/Logs/Leyline`, and artwork is cached in `~/Library/Caches/org.leyline.Leyline`. Delete those too for a clean slate. Your bottles aren't touched.
