# Color-Only Theme Schema (`themes_schema.md`)

Themes store **strictly Primary + Secondary color palette data** (never glitch or display FX settings). Because the interface relies on duotone luminance and geometric shape redundancy rather than multi-hue color coding, no separate colorblind modes are needed.

Factory slots (`F1–F8`) live in `data/themes.json` (Cathode Cadence P1 Green, Amber Terminal, Electric Yellow, Cyan Phosphor, Ice White, Crimson Vector, High-Contrast Dark, High-Contrast Light). User slots (`C1–C8`) live in `user://themes.json`.

## JSON Fields
```json
{
	"id": "f1_p1_green",
	"name_key": "THEME_P1_GREEN",
	"primary_hex": "#33FF66",
	"secondary_hex": "#1A8033",
	"background_hex": "#000000"
}
```
