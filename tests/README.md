# Headless Unit Tests (`tests/`)

Automated GDScript verification scripts run via Godot CLI (`godot --headless --script ...`):
- `test_beat_clock.gd` — Verifies PPQ-free microsecond subdivision timestamps and zero drift across `20–420 BPM` and `DIV 1–8`.
- `test_chain_router.gd` — Verifies `1–8` steps per bank, Bank A/B transitions, independent per-bank audio routing, and muted-step gating.
- `test_synth_forge.gd` — Verifies JSON voice recipe parsing and 44.1 kHz stereo PCM buffer generation.
