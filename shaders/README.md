# Shaders (`shaders/`)

Decoupled CRT phosphor and burst glitch shaders driven by `ThemeManager` and `GlitchRegistry`:
- `crt_display_fx.gdshader` — Continuous baseline sliders (CRT Backlight, Phosphor Glow, Scanlines; tunable down to `0.0`).
- `crt_burst_fx.gdshader` — Short-decay event bursts (Raster Shift, Phosphor Radiation, Chromatic Split, Vector Jitter).
