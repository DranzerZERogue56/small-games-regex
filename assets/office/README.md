# Office assets (basic office)

Sprites for the starting office. Style rules: `art_style_template.md` in the Brain vault (Small Games / Regex Game).

- Canvas **360 x 400 px**, native size. Scale up by whole numbers only.
- Each sprite is its own transparent PNG. `manifest.json` has every sprite's position (`x`, `y`), size, draw order and interactions.
- Regenerate everything: `python tools/office_assets/make_assets.py` (needs Pillow). Also rewrites `tools/office_assets/preview.html`, a self-contained page where the lamp, curtains, computer and duck can be tapped.

## Interactive items

| Item | Sprites | Tap does |
|---|---|---|
| Lamp | `lamp_on`, `lamp_off` | Toggles the lamp light |
| Window | `curtains_open`, `curtains_closed` | Opens or closes the curtains (window light beam and room brightness change) |
| Computer | `computer_crt_on`, `computer_crt_off` | Opens the task list (the day's batches and lessons) |
| Duck | `duck` | Opens notes and ideas |

Every interactive sprite has a `*_outline.png` (1 px cream outline) for hover and "show what's tappable" hints. Outline sprites are 2 px larger than their source; their `x`, `y` in the manifest already account for it.

Not interactive yet: hutch, filing cabinet, keyboard, mouse, computer tower, desk.

## Lighting is not in the sprites

Lamp glow, screen glow, the window beam, vignette and dust motes are a separate layer (see `tools/office_assets/preview.html` for the reference version). Contact shadows are separate translucent sprites (`shadow_*`) so they work on any desk tier.
