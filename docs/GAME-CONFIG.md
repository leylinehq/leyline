# Game and settings files

Everything Leyline knows is plain JSON in `~/Library/Application Support/Leyline` (or `$LEYLINE_HOME`). You can read it, back it up and edit it by hand. The app keeps keys it doesn't recognise when it saves.

## `config.json`

```json
{
  "runtime": "/path/to/leyline/runtime",
  "gptk": "/path/to/game-porting-toolkit"
}
```

| Key | Meaning |
|---|---|
| `runtime` | The folder that contains `bin/wine`. |
| `gptk` | The Game Porting Toolkit folder that contains `external/libd3dshared.dylib` and `wine/`. Optional; needed for the D3DMetal backend. Leave it out if you don't use D3DMetal. |

## `games/<id>.json`

```json
{
  "name": "Blood Strike",
  "prefix": "/Users/you/Leyline/Bottles/default",
  "exe": "C:\\Program Files (x86)\\bloodstrike\\launcher.exe",
  "workdir": "/Users/you/Leyline/Bottles/default/drive_c/Program Files (x86)/bloodstrike",
  "processes": "BloodStrike.exe, bloodstrike\\launcher.exe",
  "backend": "d3dmetal",
  "rating": "playable",
  "steam_appid": 3199170,
  "options": {
    "fps_limit": 60,
    "hud": false,
    "game_mode": true,
    "msync": true,
    "server_priority": true,
    "shader_compiler": "leyline"
  }
}
```

| Key | Meaning |
|---|---|
| `name` | Shown in the library. |
| `prefix` | The bottle: the folder that contains `drive_c` and `system.reg`. |
| `exe` | The Windows path of the program to start. |
| `workdir` | Optional. The folder to start it in. Defaults to the bottle's `drive_c`. |
| `processes` | Comma-separated program names Leyline looks for to tell the game is running. An entry may include a folder, like `bloodstrike\launcher.exe`, to tell apart generic names. Defaults to `exe`'s file name. The first one gets Game Mode. |
| `backend` | `d3dmetal` (default), `dxmt`, `dxvk` or `wined3d`. |
| `rating` | `flawless`, `playable`, `tweaks`, `broken` or `untested`. |
| `steam_appid` | Optional. Used to fetch artwork and to find known fixes. |
| `args` | Optional. Launch arguments, split the way a shell would: `-windowed "-name=Big Game"`. |
| `env` | Optional. Environment variables for this game, as an object of strings: `{"WINEESYNC": "1"}`. They're set before the game starts and win over Leyline's own. `WINEPREFIX` is ignored. |
| `last_played` | Written by the app, ISO 8601. |

### `options`

Booleans accept `true`/`false`, `1`/`0`, or `"yes"`/`"on"`. A missing option takes its default.

| Option | Default | Meaning |
|---|---|---|
| `fps_limit` | `60` | Frame-rate cap. `0` is off. |
| `hud` | `false` | Show Apple's Metal HUD. |
| `game_mode` | `true` | Start the game so macOS Game Mode can engage. |
| `msync` | `true` | Keep thread synchronisation in shared memory. Turn it off if a game hangs at launch. |
| `server_priority` | `true` | Raise the Wine server's thread priority. |
| `shader_compiler` | `"leyline"` | `"leyline"` or `"microsoft"`. |
| `microsoft_compiler_dll` | none | Path to the game's `D3DCompiler_47.dll`. Required when `shader_compiler` is `"microsoft"`. |
| `dll_overrides` | none | Extra `WINEDLLOVERRIDES` entries, for example `dxgi=n`. |
| `winedebug` | `fixme-all` | The `WINEDEBUG` channel list. |
| `windows_version` | Wine's | `win11`, `win10`, `win81`, `win8`, `win7`, `vista`, `winxp64` or `winxp`. |
| `option_as_alt` | none | `off`, `left`, `right` or `both`: Option keys that act as Alt. |
| `command_as_ctrl` | none | `off`, `left`, `right` or `both`: Command keys that act as Ctrl. |
| `capture_displays` | none | Fullscreen takes over the whole display. |
| `vsync` | none | Whether the game may use vertical sync. |
| `retina` | none | Full Retina resolution, for the whole bottle. |
| `dpi` | none | Screen DPI from 72 to 480, for the whole bottle. |
| `virtual_desktop` | none | `"1920x1080"`: run inside a desktop window of that size. `"off"` or missing: don't. |
| `video` | `true` | Play cutscenes and in-game video through GStreamer. |

The Windows and Mac settings (`windows_version` to `dpi`) are written into the bottle's registry when the game starts. Leyline remembers what it wrote in `<bottle>/.leyline/registry-<id>`, so a setting you remove is removed from the registry too.
