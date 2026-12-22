# Changelog

All notable changes to **Literal Click Bait** will be documented in this file.

## [Unreleased]
### Added
- Clean rewrite repository structure (`core/`, `services/`, `scenes/`, `ui/`, `shaders/`, `data/`, `i18n/`, `assets/`, `tests/`, `tools/`, `docs/`).
- PPQ-free continuous beat-phase clock architecture (`BeatClock`) supporting `1–8` steps and `1–8` DIV per bank.
- JSON-driven stereo PCM synthesizer (`SynthForge` + `ClickPlayer`) with full independent Bank A and Bank B voice assignments, independent stereo panning sliders, and unified Stereo/Mono routing.
- Locked `1080x2340` portrait viewport with safe-area padding and desktop/web pillarboxing.
- Decoupled Primary+Secondary color themes (`F1–F8` / `C1–C8`), Apple IIe CRT Grid backdrop, switchable continuous Animated Backgrounds, and zero-idle-CPU Glitch Engine.
- Bank A (Flat-Side Down) and Bank B (Flat-Side Up) automatic polygon contrast across Focus Mode and the Beat Editor.
- Ultimate Inclusivity (Design-Out-the-Toggle) architecture: eliminated colorblind modes, visual-cue mirror toggles, tap-only modes, and duplicate mono/high-contrast switches.
- Mandatory, non-skippable 5-step first-run setup (including explicit Native OS TTS selection), Zero-Motion / Seizure-Safe Guardrail with double-confirmation, and opt-in Debug & Telemetry HUD.
- `20 + 1` localization minimum shipping standard (20 LTR languages + Arabic RTL testbed).
