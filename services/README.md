# Services (`services/`)

Global autoload singletons managing local persistence, theming, decoupled glitch bursts, and localization.
- `earreverent_prefs.gd` — Reads/writes `user://earreverent_prefs.json`.
- `session_store.gd` — Auto-saves `user://last_session.cfg`, manages `user://presets/`, and executes Factory Baseline Reset.
- `theme_manager.gd` — Loads `data/themes.json` (`F1–F8` Primary+Secondary palettes) and `user://themes.json` (`C1–C8`).
- `glitch_registry.gd` — Event-driven zero-idle-CPU controller for Display FX and Burst FX.
- `locale_manager.gd` — Manages `20 + 1` locales (20 LTR languages + Arabic RTL testbed), LTR number locking, and `user://i18n/` overrides.
