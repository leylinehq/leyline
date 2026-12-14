# Leyline brand

> **Every game finds its way.**
> Open-source Windows game layer for Apple Silicon Macs.

A ley line is a hidden line of power between distant places. Leyline is the line between a Windows game and your Mac. The mark is one carved L-shaped line, its ends cut at 45° like a rune, running into a diamond **waystone** with a gold core: the game, arriving.

The full brand book (voice, colour, type, spacing, components and do/don'ts) lives in [`design-system/project/README.md`](design-system/project/README.md). Its tokens in [`design-system/project/tokens.json`](design-system/project/tokens.json) are the source of truth.

## Files

| Path | What |
|---|---|
| `logo/mark.svg` | Primary mark (above 64px) |
| `logo/mark-small.svg` | Small mark, no dotted ley line (64px and below) |
| `logo/mark-mono-dark.svg`, `logo/mark-mono-light.svg` | Single-ink marks |
| `logo/wordmark-on-dark.*`, `logo/wordmark-on-light.*` | Horizontal lockups |
| `logo/favicon-32.png` | Favicon |
| `icon/icon.svg`, `icon/Leyline.icns` | macOS app icon (824/1024 grid) |
| `social/social-preview.png` | 1280×640 GitHub / Open Graph card |
| `design-system/project/` | Brand book, tokens, `tokens.css`, React components (Button, CompatBadge, GameTile) |
| `tools/make_brand.py` | Regenerates the logo, icon and social files (needs `rsvg-convert`, `iconutil`) |
| `tools/ds_tokens_css.py` | Compiles `design-system/project/tokens.json` into `tokens.css` |
| `concepts/` | Rejected exploration concepts, kept for history |

## Core palette

| Token | Hex | Role |
|---|---|---|
| ember | `#FF7A2E` | Primary: the line's origin, primary actions (text on it is `#17151A`) |
| rune | `#E5267A` | Secondary: gradient end, glows, selection (never carries text) |
| spark | `#FFB547` | Accent: the waystone core, the "it runs" moment, dark-theme focus |
| night | `#17151A` | Dark surface (home theme) |
| paper | `#F4F1EC` | Light surface |
| chalk / ink | `#F3EEE8` / `#1C1A1F` | Text on dark / on light |

The ley gradient runs 45° from ember to rune. Use it on the mark, the hero call to action and progress bars only.

Type: **Space Grotesk** for display, **Manrope** for UI and docs, **JetBrains Mono** for code. All three are OFL, from Google Fonts.

## Trademarks

"Leyline" and the waystone mark identify this project. Wine, CrossOver, Apple, Metal, DirectX, Windows and the names of games are trademarks of their owners. Leyline is not affiliated with or endorsed by any of them, and its materials never use their logos.
