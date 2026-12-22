# Scenes (`scenes/`)

Top-level Godot scenes:
- `main.tscn` — Locked `1080x2340` portrait root with mobile safe-area margins and desktop/web `#000000` pillarboxing.
- `bg_animated.tscn` — Procedural `apple2_grid` backdrop + switchable continuous Animated Backgrounds (`apple2_typewriter`, `matrix_digital_rain`, `honeycomb_curtain`, `none`).
- `onboarding_calibration.tscn` — Mandatory, non-skippable neutral 5-step first-run setup shown when `user://earreverent_prefs.json` does not exist (including explicit Native OS TTS choice).
