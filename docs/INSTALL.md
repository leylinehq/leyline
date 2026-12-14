# Install Leyline

Leyline is an early preview. This page gets you from nothing to a running game, and says plainly where you still have to do some work yourself.

## What you need

| You need | Why |
|---|---|
| A Mac with Apple silicon, macOS 15 or later | The launcher uses current SwiftUI. |
| Rosetta 2 | The Wine runtime is x86_64. Install it with `softwareupdate --install-rosetta --agree-to-license`. |
| A Leyline Wine runtime | Not distributed yet. [Build it](BUILDING.md); it is scripted. |
| Apple's Game Porting Toolkit (optional) | Provides D3DMetal, the fastest graphics backend. Leyline can't ship it. |
| A Wine bottle with your game installed in it | See [Create a bottle](#create-a-bottle). |

## Get the app

1. Download `Leyline-<version>.zip` from the [latest release](https://github.com/leylinehq/leyline/releases/latest).
2. Check the download against `SHA256SUMS` from the same release:

   ```sh
   shasum -a 256 -c SHA256SUMS
   ```

3. Unzip it and move **Leyline.app** to `/Applications`.

### First launch

The app is ad-hoc signed and not notarized, so macOS blocks the first launch. Control-click **Leyline.app**, choose **Open**, and confirm. You only do this once.

If macOS still refuses, you can remove the quarantine flag yourself. Only do this for a download you have verified above:

```sh
xattr -dr com.apple.quarantine /Applications/Leyline.app
```

## Point Leyline at your runtime and D3DMetal

Open **Leyline → Settings** (⌘,):

- **Wine runtime**: the folder that contains `bin/wine`, for example the `install` folder from [BUILDING.md](BUILDING.md).
- **D3DMetal**: the Game Porting Toolkit folder that contains `external/libd3dshared.dylib` and `wine/`.

The footer of the sidebar shows when both are ready. D3DMetal is optional: without it, set a game's backend to **wined3d**, which needs nothing extra but is slower.

### Getting the Game Porting Toolkit

Download it from [Apple's developer site](https://developer.apple.com/games/game-porting-toolkit/). Leyline only reads it from where you put it. It is never copied into the app or this repository.

## Create a bottle

A bottle is a folder that holds a Windows `C:` drive (`drive_c`) and a registry (`system.reg`). Create one with your runtime:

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

If you pick an `.exe` that isn't in a bottle yet, the sheet offers **Copy into a Bottle…**. It copies that single file into the bottle you choose. A program that needs other files next to it has to be copied with its folder by hand.

Press **Play** (⌘↩). The game's page has its settings: frame-rate cap, Game Mode, graphics backend and more. They save as you change them.

## Voice chat and the microphone

Games with voice chat open the microphone, and macOS asks for your permission the first time. Allow **Leyline** in **System Settings → Privacy & Security → Microphone** to use voice chat. You can change it there later.

Leyline declares microphone access in its `Info.plist` for a reason: without it, macOS aborts a game the moment it opens the microphone, and under Wine that shows up as a freeze.

## Uninstall

Delete `Leyline.app`. Your games and settings are plain files in `~/Library/Application Support/Leyline`, logs are in `~/Library/Logs/Leyline`, and artwork is cached in `~/Library/Caches/org.leyline.Leyline`. Delete those too for a clean slate. Your bottles are untouched.
