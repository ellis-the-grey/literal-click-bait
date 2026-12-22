# Shared Brand Preferences Schema (`prefs_schema.md`)

Stored at `user://earreverent_prefs.json` so ergonomic, display FX, and audio routing settings carry across **earreverent** apps. Populated explicitly during mandatory, non-skippable first-run setup (zero redundant accessibility toggles).

## JSON Fields
```json
{
	"schema_version": 1,
	"calibrated": false,
	"dominant_thumb": "right",
	"font_mode": "pixel",
	"haptic_strength": 1.0,
	"tts_enabled": false,
	"seizure_safe": false,
	"animated_bg": "apple2_grid",
	"display_fx": {
		"backlight": 0.2,
		"glow": 0.35,
		"scanlines": 0.25
	},
	"burst_fx": {
		"trigger_mode": "rhythm_coupled",
		"master_intensity": 0.4,
		"raster_shift": true,
		"radiation": true,
		"chromatic_split": true,
		"vector_jitter": true
	},
	"audio_routing": {
		"master_volume": 0.85,
		"mono_output": false,
		"bank_a": {
			"downbeat_voice": "wood",
			"beat_voice": "rim",
			"div_voice": "hat",
			"downbeat_pan": 0.0,
			"div_pan": 0.0
		},
		"bank_b": {
			"downbeat_voice": "beep",
			"beat_voice": "sub",
			"div_voice": "hat",
			"downbeat_pan": 0.0,
			"div_pan": 0.0
		}
	},
	"pro_unlocked": false
}
```
