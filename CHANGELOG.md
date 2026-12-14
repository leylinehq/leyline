# Changelog

All notable changes to Leyline. This project follows [Semantic Versioning](https://semver.org/), and while it is 0.x, anything may change between minor versions.

## [Unreleased]

### Added

- **Headphones follow you.** Plug in, unplug or switch your output mid-game and the sound moves with it. Before, a game stayed on the device it opened with, so it kept playing to the speakers or went silent. Patch 0011; set `LEYLINE_AUDIO_FOLLOW_DEFAULT=0` to turn it off.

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

[Unreleased]: https://github.com/leylinehq/leyline/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/leylinehq/leyline/releases/tag/v0.1.0
