# Changelog

All notable changes to Leyline. This project follows [Semantic Versioning](https://semver.org/), and while it is 0.x, anything may change between minor versions.

## [Unreleased]

## [0.1.0]: early preview

The first public release. We built it to run one game properly first.

### Added

- **Leyline.app**, a native SwiftUI launcher: library, real icons from the game's program, banner and logo from Steam's public store pages, one-click Play and Quit, and per-game settings that save as you change them.
- **Built-in help** with topics for setup, adding games, performance, quitting and troubleshooting.
- **`leyline` CLI**, the single launch path: `list`, `run`, `status`, `stop` and `logs`.
- **Quit that means quit.** Leyline asks the game to close, ends it if it doesn't answer, and clears what the game left in its bottle.
- **Copy into a Bottle** when you add a program that isn't in a Wine bottle yet.
- **Ten Wine patches:** macOS Game Mode, frame-rate cap for D3DMetal, Windows-style scrolling with trackpad glide, macOS fallback fonts for CJK and other scripts, optional server priority, per-game backend directories, and shader compiler fixes. See [docs/PATCHES.md](docs/PATCHES.md).
- Microphone and camera access declared, so games that use voice chat can ask for permission instead of being stopped by macOS.

### Known limits

- The Wine runtime is not distributed yet. Build it with [docs/BUILDING.md](docs/BUILDING.md).
- D3DMetal is Apple's and isn't included. Import the Game Porting Toolkit yourself.
- The app is ad-hoc signed, not notarized.
- One game is rated: Blood Strike, Playable.

[Unreleased]: https://github.com/leylinehq/leyline/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/leylinehq/leyline/releases/tag/v0.1.0
