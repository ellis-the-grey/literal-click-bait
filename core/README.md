# Core Engine (`core/`)

Pure GDScript rhythm and audio logic with **zero UI or scene-tree dependencies**. Every module here runs identically in headless unit tests (`tests/`) and live exports.

## Modules
- **`beat_clock.gd`** — PPQ-free continuous beat-phase clock anchored to `Time.get_ticks_usec()`. Computes exact subdivision timestamps (`t_k = beat_start + (k / div) * (60.0 / bpm)`) with zero rounding error across `DIV 1–8` and exposes normalized `beat_phase` (`0.0–1.0`) for visual tracing.
- **`bank_state.gd`** — Data model for Bank A and Bank B (`1–8` steps, `1–8` DIV, per-step audio voice, per-step visual flag, independent Downbeat/Beat/DIV voice IDs, independent Downbeat/DIV pan values, and flat-bottom/flat-top orientation state).
- **`chain_router.gd`** — Routes beat/subdivision events across Bank A/B chains while enforcing muted-step gating.
- **`synth_forge.gd`** — Parses JSON synth recipes (`data/voices.json` and `user://voices/*.json`) and pre-bakes 44.1 kHz stereo `AudioStreamWAV` buffers (`oscillator + noise + 1-pole LPF + envelope`).
- **`click_player.gd`** — Zero-allocation audio dispatcher applying Master Volume, unified Stereo/Mono sum, and independent per-bank Left/Right panning (`-1.0` to `+1.0`) for Bank A and Bank B Downbeat and `DIV` layers.
