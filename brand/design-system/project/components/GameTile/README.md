GameTile is the library card in the launcher: 16:9 art, title, CompatBadge, backend chip and Play.

- Provide `title`, optional `art` (URL; omitted shows the brand placeholder of 45° ley lines and a waystone), `rating`, `backend` ("D3DMetal", "DXMT", "DXVK", "wined3d"), `selected`, `onPlay`, `onSettings`.
- Place tiles on `surface` in a grid with `space-6` gaps; the selected/hovered tile glows with `glow-rune`.
- A `broken` rating disables Play and relabels it "Not playable".
- Don't: crop art into diamonds, overlay text on the art, or show more than one primary action per tile.
