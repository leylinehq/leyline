# Changelog

All notable changes to Leyline. This project follows [Semantic Versioning](https://semver.org/), and while it is 0.x, anything may change between minor versions.

## [Unreleased]: everything CrossOver did, without CrossOver

Leyline no longer needs anything from CrossOver. Every graphics and video layer is Leyline's own, built from or downloaded from its project's release, and every CrossOver feature has a Leyline equivalent: see [docs/CROSSOVER-PARITY.md](docs/CROSSOVER-PARITY.md). `leyline doctor` checks it.

### Added

- **Components of its own.** `leyline components install gptk <Apple's .dmg>` imports D3DMetal from Apple's "Evaluation environment for Windows games" (several versions side by side), `components install dxmt` downloads DXMT's pinned release, and `launcher/build-dxvk.sh` and `launcher/build-gstreamer.sh` build DXVK (CodeWeavers' 1.10.3 source, patched for current MoltenVK) and video playback (GStreamer 1.28 with Apple's decoders) from source. `components list`, `use` and `remove`.
- **Automatic graphics:** `backend auto` picks D3DMetal, DXMT, DXVK or Wine's own from the DirectX version the game uses.
- **DLSS** through MetalFX on D3DMetal and DXMT (`dlss on`), an **AVX** switch for games that crash on it (`avx off`), and a choice of **Vulkan driver** for DXVK (`vulkan kosmickrisp`).
- **Bottles:** copy, rename (games follow), delete to the Trash, export and import (.leylinebottle), a default bottle, descriptions, Windows version at creation, repair, control panels, installed software and uninstall, running installers from a disc image, and publishing a bottle to every user of the Mac. A Bottle menu in the app.
- **Windows files from Finder:** Leyline opens .exe, .msi, .lnk and .bat files (`leyline start`), with File > Open Windows Program… and Open Recent.
- **Programs folder:** `leyline programs <bottle> rebuild` makes a Mac app, with its icon, for each program in a bottle's Start Menu. Each opens the file types its program handles. `associations <bottle>` lists them.
- **Launchers:** `leyline launcher <id>` (or Add to Dock as an App) makes a Mac app that starts a game.
- **Community ratings:** a game's page shows how it runs for others, and Rate Compatibility on GitHub… (`leyline rate`) opens a filled-in report. Accepted reports update `ratings/ratings.json`.
- **Updates:** Check for Updates… (`leyline update [--install]`), and preview releases for those who want them (`--preview`, and in Settings).
- **Uninstall a game** (⋯ > Uninstall…, `leyline uninstall <id>`): its bottle goes to the Trash when no other game uses it, otherwise just the game's own folder.
- Hide a game from the library, a download cache you can clear (`leyline cache`), Bottles and Programs folders in `config`, a Rosetta check before every launch, `leyline screenshare` for Discord, Zoom and Teams, and `leyline doctor`.
- **The app in 40 languages:** its menus, settings and messages. Help articles stay in English.

### Fixed

- Printing from Windows programs no longer crashes Wine's spooler: Leyline gives it the PDF converter it looks for (Ghostscript does the converting).
- Leyline's Settings window no longer drops the DXMT, DXVK and GStreamer folders from `config.json` when it saves.
- Programs without an icon show Leyline's in the Dock instead of a blank one.

## [0.3.0]: a Windows PC's worth of features, and a runtime you can download

The Wine runtime is now published with each release as `leyline-runtime-x86_64.tar.xz`. `leyline runtime install` fetches it, checks its SHA-256 and sets it up. Its libraries (MoltenVK, FreeType, GnuTLS, SDL2) are built from their official releases, so it needs nothing from CrossOver. Video playback still uses CrossOver's GStreamer when CrossOver is installed, and D3DMetal is still Apple's, from the Game Porting Toolkit.

### Added

- **Two more graphics layers: DXMT and DXVK.** `leyline set <id> backend dxmt` runs DirectX 10 and 11 straight on Metal. `backend dxvk` runs DirectX 9, 10 and 11 through Vulkan, and gives DirectX 9 games a fast route. Leyline uses your own copies (`leyline config dxmt|dxvk <folder>`) or the ones in an installed CrossOver; `leyline config components` shows which.
- **One-click installers.** `leyline install <id> essentials` (or `vcrun`, `directx`, `dotnet48`, `fonts`, `physx`, `xna`, `openal`, `mono`, `gecko`, or any winetricks verb), and an Install button for each in the app's new Components section. Wine Mono and Wine Gecko are checked against the checksums in Wine's source.
- **Windows and Mac settings per game:** Windows version, Option as Alt, Command as Ctrl, Retina resolution, DPI, vertical sync, full-display fullscreen and a virtual desktop. In the app's new Windows section, or with `leyline set`. They're written into the bottle when the game starts, and removed again when unset.
- **Drive letters for Mac folders:** `leyline drive <id> add D ~/Games`.
- **Video playback.** Cutscenes and in-game video play through GStreamer, from a GStreamer build of the same Wine (CrossOver's, or `leyline config gstreamer <folder>`). On by default; a Video playback switch in the app.
- **Known fixes.** `fixes.json` ships with Leyline and holds settings for games that need them; `leyline add` and the app apply a match by itself. `leyline fixes [<id> [apply]]`, and your own in `fixes.json` in Leyline's folder.
- **Steam.** `leyline steam setup` installs Steam for Windows in a bottle. `steam games` and `steam add <appid>` put its games in the library, launched through Steam. `steam open` hands Steam a `steam://` link.
- **Runtimes.** `leyline runtime` shows the runtime in use. `runtime install` installs a packaged one (checksummed), and `runtime use` switches between them. `launcher/package-runtime.sh` makes a package that doesn't depend on where it was built, and `launcher/build-runtime-libs.sh` builds the libraries it carries (MoltenVK, FreeType, GnuTLS, SDL2) from their official releases, so a package needs nothing from CrossOver.
- **Launch arguments** per game: `leyline set <id> args "-windowed"`, `add --args`, and a Launch options field in the app.
- DirectX 12 runs on every backend: D3DMetal, or Wine's vkd3d on the others.

### Changed

- A bottle with Wine Mono or Wine Gecko in it keeps .NET and built-in web pages turned on.
- `leyline get` and `leyline unset` know every option `set` does.
- A game added from a Windows path is named after its program, not the whole path.

## [0.2.1]: crash reports and environment variables

### Added

- **Per-game environment variables.** `leyline env <id> NAME=value` (or `leyline set <id> env.NAME value`, or `leyline add … --env NAME=value`) sets variables for one game. They reach `run`, `wine`, `exec` and `shell` and win over Leyline's own, so a workaround for a stubborn game never needs a code change.
- **`leyline crash`** explains a Wine or CrossOver crash report: which program crashed, where, in which thread, what else was running, and a plain-words hint. `leyline errors` now folds a crash report in a game's log into one line instead of hundreds of lines of module and thread lists.

## [0.2.0]: terminal control and headphones

### Added

- **Game states.** Every game is `starting`, `active`, `ending` or `stopped`, and `run`, `stop`, `status`, `list`, `watch` and `wait` all show it. At a terminal, `leyline run` shows the game start and `leyline stop` shows it end. `status --long` adds uptime, CPU, memory and bottle leftovers; `status --json` is for scripts.
- **Full terminal control.** `leyline add <program.exe>` adds a game without opening the app, and `remove`, `show`, `get`, `set`, `unset` and `edit` manage it. `run` takes `--wait` and program arguments after `--`. `wine`, `exec` and `shell` run anything inside a game's bottle with its environment set, `bottle new` creates a bottle, `config` sets the runtime and D3DMetal folders, `logs --follow` streams the log, `errors` pulls the errors out of it (repeats counted, usual noise hidden), and `report` makes a bug report to paste into an issue with your home folder and user name removed. `leyline help` lists every command and `leyline help <command>` explains one. Tab completion is included. See [docs/CLI.md](docs/CLI.md).
- **Headphones follow you.** Plug in, unplug or switch your output mid-game and the sound moves with it. Before, a game stayed on the device it opened with, so it kept playing to the speakers or went silent. Patch 0011; set `LEYLINE_AUDIO_FOLLOW_DEFAULT=0` to turn it off.

### Changed

- `leyline status` and `leyline list` say `active` where they said `running`, and can also say `starting` or `ending`. Exit codes are unchanged: `status` exits 0 unless the game is stopped (3).
- At a terminal, `leyline run` and `leyline stop` stay and show the game change state. The app and scripts without a terminal return at once as before; `--wait` and `--detach` choose either way.
- Eleven Wine patches, up from ten.

## [0.1.0]: early preview

The first public release. We built it to run one game properly first.

### Added

- **Leyline.app**, a native launcher: your library, real icons from each game, banners and logos from Steam's public store, Play and Quit, and settings that save as you change them.
- **Built-in help** covering setup, adding games, performance, quitting and troubleshooting.
- **The `leyline` command**, one launch path for everything: `list`, `run`, `status`, `stop` and `logs`.
- **Quit means quit.** Leyline asks the game to close, ends it if it doesn't answer, and clears what it left in the bottle.
- **Copy into a Bottle**, for adding a program that isn't in one yet.
- **Ten Wine patches:** Game Mode, a frame cap for D3DMetal, Windows-style scrolling with trackpad glide, macOS fonts for CJK and other scripts, optional server priority, per-game backends and shader fixes. See [docs/PATCHES.md](docs/PATCHES.md).
- Microphone and camera access are declared, so games with voice chat can ask permission instead of being stopped by macOS.

### Known limits

- The Wine runtime isn't published yet. Build it with [docs/BUILDING.md](docs/BUILDING.md).
- D3DMetal is Apple's, so it isn't included. Import the Game Porting Toolkit yourself.
- The app is ad-hoc signed, not notarized.
- One game is rated so far: Blood Strike, Playable.

[Unreleased]: https://github.com/leylinehq/leyline/compare/v0.3.0...HEAD
[0.3.0]: https://github.com/leylinehq/leyline/compare/v0.2.1...v0.3.0
[0.2.1]: https://github.com/leylinehq/leyline/compare/v0.2.0...v0.2.1
[0.2.0]: https://github.com/leylinehq/leyline/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/leylinehq/leyline/releases/tag/v0.1.0
