Leyline is an open-source layer that lets Apple Silicon Macs run Windows games. The name comes from ley lines: hidden lines of power linking distant places. Leyline is the line between a Windows game and your Mac. **Tagline: "Every game finds its way."**

Build every Leyline surface (the launcher app, the website, docs, release notes, social cards) from these rules. Dark is home: use the `dark` theme by default and offer `light` as the alternative.

## The mark

The logo is one carved line and one waystone.

- **The line** is a single L-shaped stroke. Both ends are cut at 45°, like a rune carved in stone. Fill it with the ley gradient: `ember` at the bottom-left to `rune` at the top-right, at 45°.
- **The waystone** is a diamond outline in the same gradient, with a solid `spark` core: the game, arriving.
- **The ley line** is a dotted 45° path in `spark` running from the L's bevel to the waystone. Drop it below 64px by using `assets/Logos/mark-small.svg`.

How to use it:
- Use `assets/Logos/mark.svg` above 64px and `assets/Logos/mark-small.svg` at 64px and below (favicons, menu bar, Dock at small sizes).
- On a single-ink surface (print, engraving, embossing) use `assets/Logos/mark-mono-dark.svg` (ink `#F3EEE8` on dark grounds) or `assets/Logos/mark-mono-light.svg` (ink `#1C1A1F` on light grounds). Their waystone core is cut out to the ground colour.
- The app icon is `assets/App icon/icon.svg`: the mark on a `surface`-dark rounded square on the macOS 824/1024 grid, with a soft `rune` glow behind the waystone. Never put the bare mark in the Dock.
- Lockups: `assets/Logos/wordmark-on-dark.png` and `assets/Logos/wordmark-on-light.png`. The wordmark is always lowercase "leyline" in the `display` family at 700 weight, tracked -2%.
- Clear space around any lockup is at least the waystone's width on all sides.
- The minimum size is 16px for the mark and 96px wide for the wordmark lockup.
- Don't:
  - recolour the gradient, rotate the mark, or separate the waystone from the line;
  - add drop shadows, outlines or bevels;
  - set the wordmark in caps or another face;
  - place the mark on a busy screenshot without a `surface` plate behind it;
  - pair the mark with any platform vendor's logo. Leyline is not affiliated with Apple, Microsoft, Valve or CodeWeavers.

## Voice

Leyline sounds like a friend who knows the internals and is excited you're playing. It is confident, plain and a little bit mythic, but never cheesy.

- Address the player as **you**. The project speaks as **we** in release notes and docs, never "I".
- Use sentence case everywhere: buttons, menus, headings. "Add a game", not "Add A Game".
- Lead with what the player gets, then the mechanism: "Blood Strike runs. We fixed the anti-cheat crash at startup", not "Patched SIGSYS handler".
- Name technical things exactly and set them in `code`: `WINEMSYNC=1`, `D3DMetal`, `DXMT`, `ntdll`.
- Keep the mythic flavour light and only in the hero, empty states and the splash screen ("Every game finds its way.", "No games yet. Every line starts somewhere."). Error messages are always literal: "D3DMetal isn't installed. Import it from Apple's Game Porting Toolkit."
- No emoji in the UI or docs. The waystone ◆ and status glyphs are the only ornaments.
- Be honest about compatibility. Say "Broken" when a game is broken. Never promise anti-cheat support we don't have.
- Name other projects by name and credit them (Wine, CodeWeavers' CrossOver sources, DXMT, DXVK, MoltenVK). Never imply endorsement.

Real copy to match:
- Empty library: "No games yet. Every line starts somewhere." [Add a game]
- Running: "Launching Blood Strike on D3DMetal…"
- Compatibility: "Flawless — runs perfectly with default settings."
- Settings help: "MSync keeps thread sync in shared memory, so games wait less. Leave it on unless a game hangs at launch."

## Colour

- **Grounds.** Paint windows and pages `surface`, cards and game tiles `surface-raised`, and wells, logs and inputs `surface-sunken`. Separate them with `line` hairlines. Every control edge uses `line-strong`, which reaches 3:1.
- **Text.** Set text in `ink`, and secondary text in `ink-muted`. Accent text and links use `accent-ink`, which is `ember` in dark and burnt `#B5480F` in light. Gold labels use `spark-ink`.
- **Brand colours.**
  - `ember` (the line's origin, heat) is the one primary action colour, filled with `on-ember` text. Never put white text on ember.
  - `rune` (magenta) is the charge. It is for gradients, glows, selection marks and node outlines only, and never carries text.
  - `spark` (gold) is the core. It marks the moment a game runs and is the dark-theme `focus` ring.
- **The ley gradient** runs `ember` → `rune` at 45° (bottom-left to top-right). Use it only on the mark, the primary hero call to action and progress bars. One gradient per view.
- **Compatibility statuses** each carry a glyph and a word:

  | Status | Glyph | Token |
  |---|---|---|
  | Flawless | ◆ | `status-flawless` (cyan) |
  | Playable | ◈ | `status-playable` (gold) |
  | Needs tweaks | ◇ | `status-tweaks` (ember) |
  | Broken | ✕ | `status-broken` (red) |

  Flawless is cyan, not green, so it never depends on red/green hue against Broken.
- **Focus.** Draw a 2px solid ring in `focus` with a 2px offset on every interactive element. It is `spark` in dark and `rune` in light, and reaches 4.5:1 on all surfaces.
- **Contrast.** Every text pair in this book has been checked at WCAG AA (4.5:1 for body text) in both themes. The exceptions: `accent-ink` and `status-tweaks` reach only 4.3:1 on light `surface-sunken`, so don't put them there.

## Type

- Display and headings use the `display` family, Space Grotesk: geometric and slightly technical, with a rune-like `y` and `l`. Its styles are `display-xl` for the hero, `display-lg` for page titles, `heading` for sections and `title` for game names.
- UI and docs copy use the `body` family, Manrope: warm, open and very legible at 13–15px. Its styles are `body`, `body-strong` for button labels and emphasis, `body-sm` for metadata, and `label` (uppercase, +1px tracking) for chips such as `D3DMETAL` or `FLAWLESS`.
- Commands, environment variables, paths and logs use the `code` style (JetBrains Mono).
- All three faces are free under the Open Font License and load from Google Fonts. Each stack falls back to the SF Pro system fonts.
- Keep one `display-xl` per view. Use sentence case throughout and caps only in `label`.

## Space, shape, light

- **Spacing.** Use the 4px scale (`space-1` … `space-12`). Pad cards with `space-4`, separate tiles with `space-6` and use `space-12` for page margins.
- **Corners.**
  - `radius-sm` for chips and inputs.
  - `radius-md` for buttons and game tiles.
  - `radius-lg` for sheets and dialogs.
  - `radius-pill` only for toggle tracks and status pills.
  - The brand's own geometry is 45°: diamonds, bevels and chevrons. Use it in illustrations and dividers, not by cutting corners off UI controls.
- **Elevation is light, not shadow.** A selected or hovered game tile gets `glow-rune`. Floating menus and sheets get `lift`. Never stack both.
- **Motion.** Short and directional: 120–200ms ease-out, moving along the 45° ley axis where it makes sense, such as a waystone pulse when a game launches. Respect Reduce Motion.

## Imagery

- Game art belongs to its publishers. Show it inside `radius-md` tiles, never cropped into the mark, and never on marketing pages without permission.
- Brand illustration is built from the logo's own parts: 45° dotted ley lines, diamond waystones and bevelled strokes, in `ember`, `rune` and `spark` on `surface`. There are no characters, mascots or photos.
- The social card is `assets/Social/social-preview.png` (1280×640, GitHub repository preview).

## Iconography

- **UI icons: Lucide** (ISC licence), 1.75px stroke, sized 16/20/24, in `ink` or `ink-muted`. *Flagged:* the Lucide set is not bundled with this system yet; add it as `assets/Icons/` when the launcher UI starts.
- **Brand glyphs:** ◆ ◈ ◇ ✕ for compatibility, and the waystone diamond for "launch" or "play" moments. Don't use emoji.
- **Platform logos:** never use Apple, Windows, Xbox, Steam or graphics-API logos as UI icons. Name the technology in a `label` chip instead (`D3DMETAL`, `DXMT`, `DXVK`, `WINED3D`).

## Components

- `Button` is primary (`ember` fill), secondary (`line-strong` outline) or ghost. Keep one primary per view.
- `CompatBadge` shows the four compatibility statuses plus "Untested", always with a glyph and a word.
- `GameTile` is the library card: art, title, rating, backend chip and a Play action.
- Each component's README lists its props and its dos and don'ts.

## Legal and naming

- **Name and spelling.** "Leyline" is capitalised in prose and lowercase in the logo, the `leyline` CLI and repo names.
- **Licences.** Code is GPL-3.0-or-later. Wine-derived code stays LGPL-2.1-or-later, as its upstream licence requires.
- **Credits.** Credit upstream in every release.
- **Trademarks.** Describe compatibility with trademarks nominatively ("runs Windows games", "translates DirectX 11 to Metal"). Never in the product name, never with their logos.
