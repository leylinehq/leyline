# The Wine patches

Leyline carries eleven patches against the Wine 11.0 tree in CodeWeavers' open-source CrossOver 26.3 release. They are in [`patches/`](../patches), they are LGPL-2.1-or-later like Wine, and they apply in order with `patch -p1`.

Most of the patches are opt-in: they do nothing until Leyline sets their option. The shader patches (0003, 0005), the font patch (0008) and the audio patch (0011) are always on, because they fix things that are simply broken.

| # | File | Option | What it does |
|---|---|---|---|
| [0001](../patches/0001-ntdll-LEYLINE_DLLPATH.patch) | `ntdll` | `LEYLINE_DLLPATH` | Searches a list of directories for builtin DLLs before Wine's own. This is how Leyline picks D3DMetal, DXMT, DXVK or wined3d per game without copying DLLs into the bottle. |
| [0002](../patches/0002-winemac.drv-generated-app-icon-mask.patch) | `winemac.drv` | `LEYLINE_SQUARE_APP_ICONS` (disables) | Draws the rounded app-icon mask in code instead of loading it from an asset, so Dock icons stay rounded in a runtime that doesn't ship the asset. |
| [0003](../patches/0003-vkd3d-shader-hlsl-sm4-half-as-float.patch) | `vkd3d-shader` | none | Generates SM4 code for `half` arithmetic as `float`. Without it, a shader using `half` hits a fatal assert. |
| [0004](../patches/0004-winemac.drv-ScrollWheelNotches.patch) | `winemac.drv` | registry `ScrollWheelNotches` | One physical wheel click is exactly one `WHEEL_DELTA`. macOS accelerates wheel clicks and adds inertia events, so games that treat each notch as one step felt hypersensitive. |
| [0005](../patches/0005-vkd3d-shader-hlsl-half-modulus-isnan-isfinite.patch) | `vkd3d-shader` | none | Lowers `half` modulus and adds `isnan()` and `isfinite()` to the HLSL compiler. |
| [0006](../patches/0006-ntdll-game-mode-app-bundle.patch) | `ntdll` | `LEYLINE_GAME_BUNDLE` | Starts listed games from a games-category app bundle so macOS Game Mode can engage. See below. |
| [0007](../patches/0007-server-optional-main-thread-priority.patch) | `server` | `LEYLINE_SERVER_QOS=1` | Raises the wineserver main thread's priority so background work can't hold up frames. |
| [0008](../patches/0008-win32u-macos-fallback-fonts.patch) | `win32u` | none | Links macOS system fonts into Wine's default fallback chains. |
| [0009](../patches/0009-winemac.drv-ScrollMomentum.patch) | `winemac.drv` | registry `ScrollMomentum` | Keeps trackpad glide in notch mode, scaled by a percentage. |
| [0010](../patches/0010-winemac.drv-LEYLINE_FPS_LIMIT.patch) | `winemac.drv` | `LEYLINE_FPS_LIMIT` | Frame-rate cap for D3DMetal, which has no limiter of its own. |
| [0011](../patches/0011-winecoreaudio.drv-follow-default-output.patch) | `winecoreaudio.drv` | `LEYLINE_AUDIO_FOLLOW_DEFAULT` (disables) | Sound follows your default output. Plug in, unplug or switch headphones mid-game and it moves with you. |

## Options

### `LEYLINE_DLLPATH` (0001)

A list of directories, searched for builtin PE and unix DLLs before Wine's own directory. Leyline sets it to the Game Porting Toolkit's `wine` folder for the D3DMetal backend.

### Scrolling (0004, 0009)

Both are registry values under `HKEY_CURRENT_USER\Software\Wine\Mac Driver`, or per program under `Software\Wine\AppDefaults\<exe>\Mac Driver`:

- `ScrollWheelNotches` = `y` turns on notch mode. Default off, so other programs are unchanged.
- `ScrollMomentum` is a percentage for trackpad glide in notch mode. Default `100`; `0` drops glide entirely; values are clamped to 0 to 200.

### Game Mode (0006)

macOS Game Mode needs the process to belong to an app bundle with the right category. Wine's loader isn't one, so `LEYLINE_GAME_BUNDLE=<name>[:<name>…]` makes `ntdll` hard-link the loader into a temporary `<name>.app` with a games-category `Info.plist` and start the game from there. Names are program names without `.exe`.

- It works for programs Wine starts with `CreateProcess`. It can't cover the very first program you run with `wine x.exe`, so Leyline's CLI lists the real game's name too.
- `*` or `1` applies to every program except Wine's own system programs; `0` turns it off.
- macOS shows Game Mode in the menu bar when a listed game is full screen.

### Server priority (0007)

`LEYLINE_SERVER_QOS=1` sets the Mach `THREAD_PRECEDENCE_POLICY` importance of the wineserver main thread to 16, raising its base priority. It is opt-in while we keep measuring it.

### Fallback fonts (0008)

Wine's default fonts fall back through the Microsoft Sans Serif and Tahoma chains, whose entries name Windows fonts a Mac doesn't have, so many scripts drew as boxes. On macOS the patch appends these families to both chains when they exist: Hiragino Sans GB, Heiti TC, Hiragino Sans, Apple SD Gothic Neo, Thonburi, Geeza Pro, Kohinoor Devanagari, Kohinoor Bangla, Arial Unicode MS and Apple Symbols.

### Frame-rate cap (0010)

`LEYLINE_FPS_LIMIT=<fps>` (10 to 1000) paces the render loop by waiting before each drawable is handed out. Unset or `0` means no cap. Leyline defaults a game to 60.

### Headphones and the default output (0011)

Wine's CoreAudio driver used to bind each stream to one device when it opened. Plug in headphones mid-game and the sound stayed on the speakers. Unplug them and it went silent. A stream opened on the default output now uses Apple's default output unit, which follows the system default and converts to the new device's format itself. Volume and latency are read from whichever device is current.

Capture streams, and streams a game opens on a specific non-default device, are unchanged. `LEYLINE_AUDIO_FOLLOW_DEFAULT=0` turns it off.

## Sending these upstream

Most of these are specific to how CrossOver's macOS driver is set up. If one is useful to Wine itself, we would like to see it there. Open an issue if you want to help port one.
