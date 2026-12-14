Button is Leyline's action control: `primary` (ember fill, `on-ember` text) for the one main action per view, `secondary` (`line-strong` outline) for alternatives, `ghost` for low-emphasis actions.

- Provide `children` (sentence-case label), optional `variant`, `size`, `icon`, `onClick`, `disabled`.
- Use `size="lg"` only for launch/hero actions ("Play", "Get Leyline").
- Do: one primary per view; verbs first ("Add a game", "Import D3DMetal").
- Don't: white text on ember, gradients on buttons (the ley gradient is reserved for the mark, hero CTA and progress), icon-only buttons without `aria-label`.
- Focus ring is `focus`, 2px, offset 2px; hover on primary adds `glow-rune`.
