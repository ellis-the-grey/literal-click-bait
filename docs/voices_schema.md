# JSON Synth Recipe Schema (`voices_schema.md`)

Factory voices live in `data/voices.json` (read-only slots `F1–F8`). Custom user voices live in `user://voices/*.json` (editable slots `C1–C8`). Both Bank A and Bank B can assign any factory or custom voice independently to their Downbeat (Sound A), Beat (Sound B), and Subdivision (DIV) channels.

## JSON Fields
```json
{
	"id": "wood",
	"name_key": "VOICE_WOOD",
	"waveform": "triangle",
	"start_hz": 1200.0,
	"end_hz": 420.0,
	"pitch_decay_ms": 12.0,
	"overtone_ratio": 1.5,
	"noise_mix": 0.15,
	"noise_color": "white",
	"cutoff_hz": 3200.0,
	"attack_ms": 1.0,
	"decay_ms": 38.0,
	"gain_db": -2.0
}
```
