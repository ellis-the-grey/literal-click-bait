# Literal Click Bait

An offline-first, zero-permission Godot 4.3+ rhythm engine and practice sandbox by **earreverent** (`earreverent.com`).

Built on a PPQ-free continuous beat-phase clock, dynamic subdivision polygons (`1–8` steps, `1–8` DIV), a JSON-driven stereo PCM synthesizer with full Bank A / Bank B audio parity, and a locked portrait (`1080x2340`) CRT vector interface where inclusivity is engineered directly into the core design rather than bolted on as separate modes.

## Philosophy & Distribution
- **Ultimate Inclusivity (Design-Out-the-Toggle):** Primary + Secondary duotone luminance, shape-redundant borders, opposing Bank A/B silhouettes, first-class visual polygon tracing, single-tap-first controls, unified Stereo/Mono routing, and a mandatory neutral first-run setup eliminate separate "colorblind", "tap-only", "visual mirror", or "default" modes.
- **100% Offline & Zero Permissions:** Runs entirely on your device. No internet checks, no microphone access, no accounts, no ads, and no background telemetry.
- **No Feature Paywalls:** Every rhythm, synth, panning, theme, animated background, and ergonomic feature is unlocked for all users.
- **Open Source (MIT):** Inspect every line of code, customize JSON voices/themes/locales, or compile your own desktop/web builds freely from this repository.
- **Google Play Convenience Model:** Pre-built binaries are not hosted in GitHub Releases. A signed Android build is published on Google Play with an optional **$0.99 one-time Lifetime Pro Unlock** that permanently removes a brief startup splash screen and covers all future updates forever.

## Core Features
- **PPQ-Free Rhythm Engine (`core/beat_clock.gd`):** Continuous 64-bit monotonic microsecond clock (`20–420 BPM`, tap tempo, exact zero-rounding math for `DIV 1–8`).
- **Bank A / Bank B Chaining:** `1–8` steps and `DIV 1–8` per bank, per-step audio (`Sound A` / `Sound B` / `Off`) and shape-redundant visual (`VIS ON/OFF`) control.
- **Full Bank A & Bank B Audio Parity:** Independent Downbeat, Beat, and `DIV` voice assignments plus independent continuous Left-to-Right panning sliders (`-1.0` to `+1.0`) for **both** Bank A and Bank B, alongside Master Volume and unified Stereo/Mono sum.
- **JSON-Driven Stereo PCM Synth:** All factory (`F1–F8`) and custom (`C1–C8`) clicks are generated at load time from lightweight JSON synth recipes—zero runtime DSP overhead.
- **Dynamic Polygon Visuals:** Bank A renders **Flat-Side Down** and Bank B automatically flips **Flat-Side Up** for instant visual separation by silhouette across both the Beat Editor and Focus Mode (independently toggleable in Options).
- **Decoupled Visual Pipeline:** Pure Primary+Secondary color palettes (`F1–F8` / `C1–C8`), procedural Apple IIe CRT Grid with switchable continuous **Animated Backgrounds** (`apple2_typewriter`, `matrix_digital_rain`, `honeycomb_curtain`, `none`), and a zero-idle-CPU event-driven Glitch Engine.
- **Mandatory Neutral Setup & Diagnostics:** Non-skippable 5-step first-run setup (`earreverent_prefs.json`) explicitly setting thumb side, theme, font, motion safety, and Native OS TTS—plus an opt-in Debug & Telemetry HUD (off by default).

## Architecture Overview
- `core/` — Decoupled clock, bank router, and JSON stereo PCM synthesizer (zero UI dependencies).
- `services/` — Persistence (`EarreverentPrefs`, `SessionStore`), `ThemeManager`, `GlitchRegistry`, and `LocaleManager`.
- `scenes/` & `ui/` — Locked `1080x2340` portrait shell, Animated Backgrounds, Focus Mode, Dynamic Polygon Editor, streamlined Options, and Debug HUD.
- `data/` & `i18n/` — Factory JSON voices, themes, presets, and `20 + 1` localization tables.
- `tests/` & `tools/` — Headless unit tests and future build/permission audit scripts.

## Building From Source
1. Install **Godot 4.3+** (Standard GDScript edition).
2. Clone this repository:
   ```bash
   git clone https://github.com/ellis-the-grey/literal-click-bait.git
   ```
3. Open `project.godot` in Godot and press **F5** to run.

## Localization (`20 + 1` Shipping Standard)
- **Minimum v1.0 Shipping Quality:** All **20 LTR languages** plus **Arabic (`ar`)** as our experimental RTL layout and font-shaping testbed ship in v1.0.
- Built with bounding-box font clamping, script-aware open-source fonts, LTR-locked numeric displays, and drop-in `user://i18n/` translation overrides.

## Branches
This repository uses five branches (formal merge and promotion policies will be finalized later):
- `main`
- `release`
- `stage`
- `test`
- `fuckitweball`

## License
Released under the [MIT License](LICENSE).
