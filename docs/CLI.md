# The `leyline` command

`leyline` is the single launch path. The app, scripts and Game Mode all go through it, so anything the app does you can do from a terminal, and a few things only the terminal does. It's one zsh script: `launcher/cli/leyline`. Inside the app it lives at `Leyline.app/Contents/Resources/leyline`.

```
leyline add <program.exe> [options]     add a game
leyline run <id>                        launch it
leyline status                          every game and its state
```

## Put it on your PATH

`./launcher/build-app.sh --install` links the command into `~/.local/bin` and installs tab completion. Make sure `~/.local/bin` is on your `PATH` and `~/.local/share/zsh/site-functions` is on your `fpath`.

Or link it yourself:

```bash
ln -s ~/Applications/Leyline.app/Contents/Resources/leyline ~/.local/bin/leyline
```

`<id>` is a game's file name without `.json` in the games folder. Run `leyline help` for the whole list, `leyline help <command>` (or `leyline <command> --help`) for the details of one, and `leyline version` for the version.

## Set up

```bash
leyline config runtime ~/path/to/leyline-runtime     # the folder with bin/wine
leyline components install gptk ~/Downloads/Evaluation\ environment\ for\ Windows\ games\ 3.0.dmg   # D3DMetal
leyline components install dxmt                     # DXMT, from its pinned release
leyline components                                   # the graphics and video layers, and where each comes from
leyline doctor                                       # checks Rosetta, the runtime, components and printing
leyline runtime                                      # the runtime in use: version, libraries, video
leyline bottle new                                   # a Windows C: drive, at ~/Library/Application Support/Leyline/Bottles/default
```

| Command | What it does |
|---|---|
| `config` | Prints the settings. `config <key>` prints one; `config <key> <folder>` sets it; `config <key> --unset` clears it. Keys are `runtime`, `gptk`, `dxmt`, `dxvk`, `gstreamer`, `kosmickrisp`, `bottles` (where new bottles go), `programs` (where Mac apps for programs go) and `default_bottle`, each checked before it's saved. `config components` shows where each layer comes from. |
| `components [list]` | The graphics and video layers installed in Leyline's `components` folder, as `<name>-<version>`, and which each setting uses. `components install gptk <Apple's .dmg or folder>`, `install dxmt [file]` (no file: the pinned release), `install dxvk\|gstreamer <folder or .tar.xz>`; `use <folder name>` switches, `remove <folder name>` deletes. A layer that isn't installed is taken from CrossOver if it's there; `doctor` says so. |
| `bottle new [name\|path] [--windows win10]` | Creates a bottle. A bare name goes in Leyline's `Bottles` folder (`config bottles` moves it); a path is used as it is. |
| `bottle list [--long]` | The bottles, with size, description and games; `*` marks the default. |
| `bottle show\|copy\|rename\|delete\|export\|import\|default\|describe\|repair` | One bottle's details; duplicate (a fast APFS copy); rename (games follow); move to the Trash; archive as `.leylinebottle` and restore; the default for new games and `start`; a note; fix permissions, drive links and a stuck server. |
| `bottle panels`, `bottle panel <bottle> <name>` | Wine's control panels: winecfg, control, programs, joystick, internet, regedit, taskmgr, explorer, cmd, reboot. |
| `bottle software\|uninstall` | Installed Windows software, and removing one. |
| `bottle setup <bottle> <installer\|folder\|disc image>` | Runs an installer, or the setup on a disc (its `autorun.inf`), with the disc as a drive letter. |
| `bottle publish\|unpublish` | Shares a read-only copy with every user of this Mac; they take their own with `bottle copy published:<name> <new>`. |
| `doctor` | Checks Rosetta, the runtime, the components (and whether any come from CrossOver), printing and free space. |
| `runtime` | The runtime in use: its Wine version, where its libraries come from, and whether videos play. |
| `runtime install [file or URL]` | Installs a packaged runtime into Leyline's `Runtimes` folder and switches to it. It's checked against `--sha256 <hex>` or a `.sha256` file beside it. With no file it downloads Leyline's from the GitHub releases (`--preview`: preview releases too). |
| `runtime list`, `use <name>`, `remove <name>` | The installed runtimes, and switching between them. |

To build a runtime package yourself, first build the libraries Wine loads: `launcher/build-runtime-libs.sh <work folder>`. It takes MoltenVK and SDL2 from their official prebuilt releases and builds FreeType and GnuTLS (with Nettle, GMP and libtasn1) for x86_64 from source. Every download is pinned to a version and SHA-256, and each library's license is kept. Then `launcher/package-runtime.sh <runtime> <work folder>/lib <output>`. It copies Wine and the libraries it loads (MoltenVK, FreeType, GnuTLS, SDL2, libffi) into one folder and points Wine at its own copies. It also takes the build machine's home folder out of the files, checks the result runs from another place, and writes `leyline-runtime-x86_64.tar.xz` with its `.sha256`. It refuses libraries taken from CrossOver unless given `--local-test`, which marks the result as not for publishing.

## Add and manage games

```bash
leyline add ~/Games/Foo/Foo.exe --name "Foo"              # a program on your Mac
leyline add 'C:\Games\Foo\Foo.exe' --prefix ~/bottles/x   # a Windows path in a bottle
leyline add Foo.exe --set fps_limit=120 --rating playable --run
```

`add` works out the rest the way the app does:

- A program inside a bottle (a folder that holds `drive_c` and `system.reg`) uses that bottle.
- Any other program runs from the default bottle through its `Z:` drive, so nothing is copied. Use `--prefix` to pick another bottle.
- The game starts in the program's own folder and is recognised by its file name.

| Option | Meaning |
|---|---|
| `--name <text>` | Name in the library. Default: the file name. |
| `--id <id>` | The id used on the command line. Default: made from the name, with `-2`, `-3` if it's taken. |
| `--prefix <bottle>` | The bottle to use. |
| `--workdir <folder>` | The folder to start in. |
| `--processes <list>` | Comma-separated program names that show it's running. |
| `--backend <name>` | `d3dmetal` (default), `dxmt`, `dxvk` or `wined3d`. See [Graphics layers](#graphics-layers). |
| `--rating <name>` | `flawless`, `playable`, `tweaks`, `broken` or `untested`. |
| `--steam-appid <n>` | Used for artwork and to find known fixes. |
| `--args <text>` | Launch arguments, split the way a shell would. |
| `--no-fixes` | Don't apply the known fixes for this program. |
| `--set <key=value>` | Any [setting](GAME-CONFIG.md). Repeat it. |
| `--env <NAME=value>` | An environment variable for the game. Repeat it. |
| `--replace` | Overwrite a game that already has this id. |
| `--run` | Start it once it's added. |

Games you add show up in the app the next time you switch to it.

| Command | What it does |
|---|---|
| `show <id>` | Prints the game's settings as JSON. |
| `get <id> <key>` | Prints one setting. Exit 1 if it isn't set. |
| `set <id> <key> <value>` | Changes a setting, checking the value. Option names work without the `options.` prefix: `leyline set foo fps_limit 144`. |
| `unset <id> <key>` | Puts a setting back to its default. |
| `edit <id>` | Opens the settings file in `$VISUAL` or `$EDITOR`. It's checked before it replaces the original. |
| `env <id> [NAME[=value]…]` | The game's [environment variables](#environment-variables). |
| `remove <id> [--yes]` | Removes the game from the library. Its files and bottle stay. |
| `uninstall <id> [--yes \| --dry-run]` | Removes the game and moves its files to the Trash: the whole bottle when no other game uses it, else the game's own folder (the one it was installed to under Program Files, ProgramData or AppData). `--dry-run` prints what would go, and its size. |

### Environment variables

Each game can carry its own environment variables, set before it starts. They win over the ones Leyline sets itself, so a workaround never needs a code change.

```bash
leyline env foo                         # list them
leyline env foo WINEESYNC=1 DXVK_HUD=1  # set some
leyline env foo DXVK_HUD                # print one
leyline env foo --unset DXVK_HUD        # remove one
leyline add Foo.exe --env WINE_D3D11=on # or when adding
```

`leyline set foo env.NAME value` and `leyline get foo env.NAME` work too. They apply to `run`, `wine`, `exec` and `shell`. Names are letters, digits and `_`. `WINEPREFIX` can't be set here: it's the game's bottle, which `leyline set <id> prefix` changes.

### Graphics layers

`leyline set <id> backend <name>` picks how a game's DirectX reaches the GPU.

| Backend | DirectX | Runs on | Comes from |
|---|---|---|---|
| `auto` | any | one of these | picked from the DirectX version the game's files import: D3DMetal for 11/12, DXMT for 10, DXVK for 9, `wined3d` for older |
| `d3dmetal` | 11, 12 | Metal | Apple's D3DMetal (`components install gptk <Apple's .dmg>`) |
| `dxmt` | 10, 11 | Metal | DXMT's release (`components install dxmt`) |
| `dxvk` | 9, 10, 11 | Vulkan, through MoltenVK | CodeWeavers' DXVK source, built by `launcher/build-dxvk.sh` |
| `wined3d` | all | OpenGL or Vulkan | Wine itself; nothing extra, slower |

`dlss on` turns on NVIDIA DLSS through Apple's MetalFX for games that offer DLSS (D3DMetal and DXMT). `avx off` stops Rosetta telling the game the CPU has AVX, for games that crash on it. `vulkan kosmickrisp` gives DXVK the KosmicKrisp Vulkan driver instead of MoltenVK (`config kosmickrisp <folder>`).

DirectX 12 games run best on `d3dmetal` (feature level 12_1, shader model 6.6). With any other backend, DirectX 12 still works through Wine's own vkd3d over Vulkan, at feature level 11_0 and shader model 6.0. That's enough for some games, not all.

### Video

Wine plays cutscenes and in-game video through GStreamer. Leyline's runtime is built without it, so Leyline uses a GStreamer build of the same Wine: `launcher/build-gstreamer.sh` builds one from GStreamer's releases (with Apple's VideoToolbox and AudioToolbox decoders), and `leyline components install gstreamer <the .tar.xz>` installs it. As with DXMT, it links that build's `winegstreamer` into a folder of its own, so it joins Leyline's Wine, and registers it in each bottle once. H.264 video and AAC audio play. Windows Media (WMV/WMA) doesn't, as CrossOver's GStreamer has no decoder for it either. Turn it off for one game with `leyline set <id> video off`.

Leyline doesn't ship D3DMetal: it's Apple's, and `components install gptk` imports it from Apple's download. For DXMT it keeps a small folder of links in `~/Library/Application Support/Leyline/components/dxmt`, so DXMT joins Leyline's Wine, and puts `winemetal.dll` in the game's bottle.

### Windows and Mac settings

| Setting | Values | What it does |
|---|---|---|
| `windows_version` | `win11` `win10` `win81` `win8` `win7` `vista` `winxp64` `winxp` | The Windows version the game is told it runs on. |
| `option_as_alt` | `off` `left` `right` `both` | Which Option keys act as Alt. |
| `command_as_ctrl` | `off` `left` `right` `both` | Which Command keys act as Ctrl. |
| `capture_displays` | `on` `off` | Fullscreen takes over the whole display. |
| `vsync` | `on` `off` | Whether the game may use vertical sync. |
| `retina` | `on` `off` | Full Retina resolution. Applies to the whole bottle. |
| `dpi` | `72`–`480` | Screen DPI; `96` is Windows' 100%. Applies to the whole bottle. |
| `virtual_desktop` | `1920x1080` or `off` | Runs the game inside a desktop window of that size. |
| `video` | `on` `off` | Cutscenes and in-game video through GStreamer (on by default). |
| `args` | any text | Launch arguments, like `-windowed "-name=Big Game"`. |
| `msync` | `on` `off` | Keeps thread synchronisation in shared memory (on by default). |

They go into the bottle's registry the next time the game starts, and only when they changed. The per-game ones are kept under the game's own program names, so games sharing a bottle keep their own. Unsetting one removes its value again. Values Leyline never set are left alone. For anything else, `leyline wine <id> regedit` or `leyline wine <id> reg add …`.

### Drives

```bash
leyline drive foo                  # C: is the bottle, Z: is the whole Mac
leyline drive foo add D ~/Games    # ~/Games shows up as D:
leyline drive foo remove D
```

### Installers

```bash
leyline install --list             # the one-click sets
leyline install foo essentials     # Visual C++, D3DX 9, d3dcompiler_47, core fonts
leyline install foo directx fonts vcrun2019
leyline install foo                # what the bottle has
```

| Name | Installs |
|---|---|
| `essentials` | `vcrun2022`, `d3dx9`, `d3dcompiler_47`, `corefonts`: what most games need |
| `vcrun` | Visual C++ 2015–2022 |
| `directx` | D3DX 9/10/11, `d3dcompiler_43` and `_47`, XACT |
| `dotnet48` | .NET Framework 4.8 |
| `fonts` `physx` `xna` `openal` | core fonts, PhysX, XNA 4.0, OpenAL |
| `mono` `gecko` | Wine Mono and Wine Gecko, the versions Leyline's Wine expects, checked against the SHA-256 in Wine's source |

Any other [winetricks](https://github.com/Winetricks/winetricks) verb works as itself. The game must be stopped. Installers run on winetricks: `leyline install --setup` downloads it into Leyline's folder, or use `brew install winetricks`. DirectX, fonts and some others also need `brew install cabextract`.

When a bottle has Wine Mono or Wine Gecko, Leyline stops turning off `mscoree` or `mshtml` for it, so .NET programs and built-in web pages work.

### Known fixes

```bash
leyline fixes                      # every game with known settings
leyline fixes foo                  # what's known for foo, and what's already set
leyline fixes foo apply
```

`leyline add` applies a game's known settings by itself (`--no-fixes` skips them), and so does adding a game in the app. A game matches by its Steam app id, or by the end of its program's path, like `bloodstrike\launcher.exe`. Leyline's list (`fixes.json`, shipped with the app) is short so far: it only holds games tested on Leyline. Put your own in `~/Library/Application Support/Leyline/fixes.json`, in the same shape. Yours are read first.

```json
{"fixes": [{
  "name": "Some Game",
  "exe": "somegame\\game.exe, Game-Win64-Shipping.exe",
  "steam_appid": 12345,
  "set": {"backend": "dxvk", "windows_version": "win7", "args": "-dx11"},
  "env": {"WINE_SOMETHING": "1"},
  "install": "vcrun directx",
  "notes": "What and why.",
  "tested": "Leyline 0.3.0, Apple M4"
}]}
```

### Steam

```bash
leyline steam setup                # downloads Valve's installer, installs Steam in Bottles/steam, adds it as 'steam'
leyline run steam                  # sign in and install games as usual
leyline steam games steam          # what's installed, with app ids
leyline steam add steam 400        # put one in the library
leyline steam open steam steam://rungameid/400
```

A Steam game starts through Steam (`steam.exe -silent -applaunch <appid>`), so sign-in, updates and DRM work. Leyline watches the game's own programs, found in its install folder, to know it's running, and the app id brings its artwork and known fixes. `steam open` does what CrossOver's Steam URL helper does: it hands a `steam://` link to the bottle's Steam, starting Steam first when it isn't running.

## Mac

| Command | What it does |
|---|---|
| `start [--bottle <name>] <file> [args]` | Opens a Windows program, installer (.msi), shortcut (.lnk) or document in a bottle: `--bottle`, else the one the file is in, else the default. Leyline.app does this for files opened from Finder. `--with <program>` opens a document with that program. |
| `recent [clear]` | What `start` opened, newest first (File > Open Recent in the app). |
| `programs <bottle> [list\|rebuild\|clear\|open]` | A Mac app, with its icon, for each program in the bottle's Start Menu, in `~/Applications/Leyline/<bottle>`. Spotlight, Launchpad and the Dock see them, and each offers to open the file types its program handles. |
| `associations <bottle>` | Which Windows program opens which file type. |
| `launcher <id> [folder]` | A Mac app that starts the game, for the Dock. |
| `rate <id> [rating]`, `ratings [<id>]` | Rate a game and open a filled-in compatibility report on GitHub; the community's ratings. |
| `screenshare` | Letting Windows apps share or record the screen. |
| `cache [clear]` | What Leyline has downloaded. |
| `update [--preview] [--install]` | A newer Leyline, checked against the release's SHA256SUMS before it's installed. |

Printing from Windows programs goes through macOS, which takes PDF; like CrossOver, Leyline's Wine turns the job into PDF with Ghostscript (`brew install ghostscript`).

## Run

### States

Every game is in one of four states, and the commands show you which.

| State | Meaning |
|---|---|
| `starting` | Launched, but not yet running as a Windows program. Wine's loader is still handing over. |
| `active` | The game's processes are running. |
| `ending` | You asked it to quit with `leyline stop` and it hasn't finished. |
| `stopped` | Nothing of the game is running. |

`run` and `stop` leave a small marker in `~/Library/Application Support/Leyline/state` while a game is starting or ending. It's cleared as soon as that's over, so a crash never leaves a game stuck in a state.

### `run`

```
leyline run <id> [--wait | --detach] [-- <program arguments>]
```

Prepares the environment from the game's settings, starts the game and prints the log path. At a terminal it then shows the game's state as it changes:

```
~/Library/Logs/Leyline/foo-20261215-180249.log
00:00  starting  pid 15714
00:01  active    pid 15714
Foo is up. Quit it with: leyline stop foo
```

It refuses to start when the game is already starting, active or ending, and it clears whatever a previous session left in the game's bottle first. It exits non-zero with a plain message when something is missing: no runtime, no bottle, D3DMetal not imported.

- `--wait` stays until the game quits and shows every change on the way, which suits scripts. It exits 1 if the game stopped without ever becoming active, with the first errors from its log.
- `--detach` returns at once, even at a terminal. The app and scripts without a terminal always do.
- Without either, the command waits up to two minutes for `active`, then exits 4 and tells you how to keep watching.
- Everything after `--` goes to the program: `leyline run foo -- -windowed -nosound`.

The launch log goes to `~/Library/Logs/Leyline/<id>-<date>.log`.

### `status`

```
leyline status [<id>] [--long | --json]
```

| Form | What it prints |
|---|---|
| `status <id>` | The state, then the process ids: `active 15714`, `starting 15714`, `ending 15714`, or `stopped`. Exit 0 unless it's stopped (3). |
| `status` | A table of every game: id, state, uptime, name. |
| `status <id> --long` | State, processes, uptime, CPU, memory, the bottle (and how many processes it holds), backend and newest log. It warns when a stopped game left processes behind in its bottle. |
| `status <id> --json` | The same as JSON, for scripts. |

It looks for the game's [process names](GAME-CONFIG.md) in the running processes, including another Wine's copy of the same files, because two copies can't share a game folder. `list` shows the same states, one line per game.

### `watch` and `wait`

`watch <id>` follows a game and prints each change of state until you press Ctrl-C. `wait <id> active|stopped [--timeout <seconds>]` blocks until the game gets there: exit 0 when it does, 1 if it stopped before it ever became active, 4 on timeout.

```bash
leyline run foo --detach && leyline wait foo active --timeout 90 && echo "Foo is up"
```

### `stop`

| Form | What it does |
|---|---|
| `stop <id>` | Asks every game process to quit, like ⌘Q in the game, then shows it ending and stopped, and clears what it left in the bottle. If the game isn't running, it just ends whatever is left in its bottle. |
| `stop <id> --force` | Ends the game's processes and everything in its bottle at once. Unsaved progress is lost. |
| `stop <id> --bottle` | Ends only the leftovers in the bottle. Refuses while the game is running. |

At a terminal `stop` waits up to 20 seconds for the game to end, then exits 4 and suggests `--force`. `--wait` does the same without a terminal; `--detach` sends the quit and returns.

### `logs`

`logs <id>` prints the path of the game's newest launch log. `--follow` streams it, `--cat` prints it.

### `errors`

```
leyline errors <id> [--all] [--log N]
```

Pulls the errors out of a game's launch log: Wine `err:` lines, `wineserver crashed`, unhandled exceptions, assertions and failures. Each distinct error shows once with a count, so a message repeated a thousand times is one line. The Kerberos and sandbox messages Wine always prints on macOS are hidden; `--all` brings them back. `--log 2` reads the second newest log. If macOS wrote a crash report for Wine after the log started, its path is listed.

### `crash`

```
leyline crash <file> | --clipboard | -
```

Explains a Wine crash report: the long text with `Modules:` and `Threads:` lists that Wine and CrossOver print when a program crashes. It says which program crashed, where, in which thread, what else was running, and what that kind of crash usually means.

```bash
leyline crash --clipboard          # copy the report, then run this
pbpaste | leyline crash
```

In a game's own log, `errors` folds a crash report into one `CRASH in <program>: <module>+<offset>` line instead of hundreds of lines of module and thread lists.

### `report`

```
leyline report <id> [--copy]
```

Prints a bug report to paste into an [issue](https://github.com/leylinehq/leyline/issues): Leyline, macOS and Wine versions, the game's settings and its errors. Your home folder and user name are replaced before it's printed. `--copy` puts it on the clipboard instead.

## Terminal control

These run inside a game's bottle with the same environment the game gets: `WINEPREFIX`, the DLL overrides, D3DMetal when it's set up, and the runtime's `bin` folder on `PATH`. They start in the game's folder.

| Command | What it does |
|---|---|
| `wine <id> <args…>` | Runs the runtime's `wine`. `leyline wine foo winecfg`, `regedit`, `cmd`, `notepad`, `start /unix ~/Downloads/setup.exe`. |
| `exec <id> <command…>` | Runs any command with that environment: `leyline exec foo wineserver -k`, or a tool you installed yourself, like `winetricks`. |
| `shell <id>` | Opens your shell with the same environment. Type `exit` to leave. |
| `open <id> [game\|bottle\|logs]` | Shows the game's folder, its bottle or the log folder in Finder. |

These don't stop you running things while the game is up, so `regedit` works mid-session. They exit with the command's own exit code.

## Environment

| Variable | Meaning |
|---|---|
| `LEYLINE_HOME` | Where games and settings live. Default `~/Library/Application Support/Leyline`. |
| `LEYLINE_LOG_DIR` | Where logs go. Default `~/Library/Logs/Leyline`. |
| `LEYLINE_CX_SUPPORT` | `:`-separated CrossOver support folders to look in for graphics layers. Default: CrossOver in `/Applications` and `~/Applications`. |

## Exit codes

`0` success. `1` an error with a message on stderr. `2` usage. `3` from `status` when the game is stopped. `4` a wait that ran out of time (`run`, `stop`, `wait`).
