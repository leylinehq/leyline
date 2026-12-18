# CrossOver parity

Every feature of CrossOver 26.3 (taken from its menus, windows, messages, launcher and bottle settings), and
what Leyline has in its place. Leyline uses none of CrossOver's files: each layer comes from its own
project's release, built or downloaded by Leyline. `leyline doctor` says whether anything still comes
from CrossOver.

Status: **done**, **partly** (what's missing is said), or **left out** (with the reason).

## Graphics and video

| CrossOver | Leyline | Status |
|---|---|---|
| D3DMetal backend (Apple's Game Porting Toolkit) | `backend d3dmetal`; `leyline components install gptk <Apple's .dmg>` (Settings > D3DMetal > Choose… in the app) | done |
| DXMT backend | `backend dxmt`; `leyline components install dxmt` (3Shain/dxmt v0.81, pinned SHA-256) | done |
| DXVK backend (MoltenVK) | `backend dxvk`; built from CodeWeavers' DXVK 1.10.3 source by `launcher/build-dxvk.sh` | done |
| Wine graphics backend | `backend wined3d` | done |
| Automatic graphics backend | `backend auto`: reads which DirectX the game's files import. D3DMetal for 11/12, DXMT for 10, DXVK for 9, Wine's for older | done |
| DLSS for D3DMetal and DXMT (MetalFX) | `dlss on`: the MetalFX switch, and NVIDIA's DLSS libraries placed in the bottle | done (not yet tried with a DLSS game) |
| Vulkan backend: MoltenVK or MTLVK (KosmicKrisp) | `vulkan moltenvk` / `vulkan kosmickrisp` | partly: KosmicKrisp isn't packaged; `config kosmickrisp <folder>` uses your build |
| Video playback through GStreamer | `video on`; GStreamer 1.28 built from its releases by `launcher/build-gstreamer.sh` (Apple's decoders, nothing patent-encumbered) | done |
| High Resolution Mode | `retina on` | done |
| MSync | `msync on` | done |
| Metal Performance HUD | `hud on` | done |
| Don't advertise AVX (Rosetta) | `avx off` (AVX is advertised by default) | done |
| Screenshare support (a help page) | `leyline screenshare`: what to allow, and opens that page of System Settings | done |

## Bottles

| CrossOver | Leyline | Status |
|---|---|---|
| New bottle, with a bottle type | `bottle new <name> [--windows win10]`; Bottle > New Bottle… | done |
| Duplicate, rename, delete | `bottle copy`, `bottle rename` (games follow), `bottle delete` (to the Trash) | done |
| Export to archive, import archive | `bottle export`, `bottle import` (.leylinebottle) | done |
| Default bottle | `bottle default <name>` | done |
| Description | `bottle describe <name> <text>` | done |
| Quit bottle, force quit bottle | `stop <id> --bottle`, `stop <id> --force` | done |
| Repair bottles | `bottle repair [--all]`; Bottle > Repair Bottle | done |
| Open C: drive, open shell | `open <id> bottle`, `shell <id>` | done |
| Control panels | `bottle panels`, `bottle panel <name> <panel>`; Bottle > Control Panels | done |
| Installed software, uninstall | `bottle software`, `bottle uninstall` | done |
| Publish bottle (shared with every user of the Mac) | `bottle publish`, `bottle unpublish`, `bottle copy published:<name> <new>` | done |
| 32-bit bottles | not needed: Wine 11 runs 32-bit programs in every bottle | done |

## Installing and running

| CrossOver | Leyline | Status |
|---|---|---|
| Install software (CrossTie recipes) | `install <id> <name>`: winetricks verbs and Leyline's sets | done |
| Install from a CD, DVD or disk image | `bottle setup <name> <installer, folder or disc image>`; Bottle > Run an Installer… | done |
| Installer cache, Clear | `cache`, `cache clear` | done |
| Run Command, Run With Options | `start`, `wine`, `exec`, `env`, `winedebug` | done |
| Save Command as a Launcher | `launcher <id>`; a game's ••• > Add to Dock as an App | done |
| Logging channels, log file | `winedebug`, `logs` | done |
| Steam | `steam` | done |
| Rosetta check | checked before every launch; `leyline doctor` | done |

## Mac integration

| CrossOver | Leyline | Status |
|---|---|---|
| Programs folder: Windows Start Menu as Mac apps | `programs <bottle> rebuild` (with the programs' icons); Bottle > Make Mac Apps for Its Start Menu | done |
| Clear and Rebuild Programs | `programs <bottle> clear`, `programs <bottle> rebuild` | done |
| Open .exe, .msi and .lnk files from Finder | Leyline.app opens them (`leyline start`), and File > Open Windows Program… | done |
| Open documents with Windows programs | the Mac apps for a bottle's programs open their file types (Finder: Open With); `associations <bottle>` lists them | done |
| Printing to Mac printers | Wine prints through macOS, turning the job into PDF the way CrossOver does | partly: needs Ghostscript (`brew install ghostscript`), which CrossOver bundles |
| Opening links and files in Mac apps | Wine hands them to macOS | done |
| Dock icon for programs without one | the Leyline icon, as CrossOver shows its own | done |
| Recent Files | File > Open Recent; `leyline recent` | done |
| Hide from Home | `hidden on`; a game's ••• > Hide from Library; View > Show Hidden Games | done |
| Check for updates | `leyline update [--install]`; Leyline > Check for Updates… | done |
| Preferences: Bottles and Programs folders | `config bottles <folder>`, `config programs <folder>` | done |

## Community

| CrossOver | Leyline | Status |
|---|---|---|
| Ratings (Runs Great ... Will Not Install) | `ratings [<id>]` and the Community row on a game's page, from `ratings/ratings.json` in Leyline's repo | done |
| Submit a rating | `rate <id> [rating]`; a game's ••• > Rate Compatibility on GitHub… opens a filled-in report; accepted reports update the ratings (`.github/workflows/ratings.yml`) | done |
| CrossOver Preview (beta engine) | `runtime install --preview`, `update --preview`; Settings > Include preview releases | done |
| UI in 50 languages | String Catalog in 40 languages (`launcher/app/Localization`) | partly: the app's interface is translated; the Help articles and the CLI are English |
| License, trial, unlock | Leyline is free | left out |
