# Literal Click Bait — Master Design, Scope & Architecture Plan (FINAL)

**Brand:** earreverent (earreverent.com)  
**Repository:** ellis-the-grey/literal-click-bait (clean rewrite; previous eltiempo alpha archived intact)  
**Engine & Stack:** Godot 4.3+ | GDScript (strict TAB indentation, static typing, beginner-readable comments)  
**License & Distribution:** MIT Open Source (GitHub source for free self-compiled Windows/Web/Desktop builds) | Android Google Play via Personal Developer Account (100% Feature-Complete Free Core + $0.99 one-time Lifetime Pro Unlock removing the brief startup splash screen forever, zero ads)

---

## 1. Core Identity & earreverent Brand Pillars
1. **Ultimate Inclusivity (Design-Out-the-Toggle):** True accessibility is engineered so deeply into the core product that separate "accessibility modes" disappear:
   - **No Colorblind Mode Needed:** A strict Primary + Secondary duotone phosphor palette paired with high luminance contrast, shape-redundant borders (solid, hollow, double-line), and opposing Bank A/B silhouettes means color never carries meaning alone.
   - **No Visual-Cue Mirror Toggle Needed:** Dynamic polygon tracing and geometric step states are first-class visual instruments by design—naturally serving deaf/hard-of-hearing musicians and visual learners identically.
   - **No Separate Tap-Only Mode Needed:** Every core control works via direct single taps; hold-and-drag gestures serve strictly as optional power shortcuts, never as required gates.
   - **No Duplicate Mono or High-Contrast Toggles:** `Stereo / Mono` lives once in Sound routing (serving single-ear monitoring, live PAs, and single-sided hearing alike), and high-contrast dark/light themes sit as equal peers inside `F1–F8`.
   - **No "Default" or "Normal" Bias:** A mandatory, non-skippable 5-step first-run setup requires explicit user choices (including Native OS TTS ON/OFF and Left/Right thumb ergonomics) and saves to `user://earreverent_prefs.json`. Settings simply start where the user sets them.
   - **Universal Zero-Motion Guardrail:** Display/Burst FX scale cleanly to `0.0` raw vectors with a 1-tap Calm/Zero-Motion lock (double-confirmation required to re-enable flashes/glitches), serving both photosensitive users and visual minimalists.
2. **One-Handed Portrait Ergonomics:** Strict portrait layout locked to 1080x2340 (19.5:9) with safe-area padding on mobile and clean black pillarboxing on desktop/web browsers. Padded touch targets and dominant-thumb X-mirroring.
3. **Retro Soul, Flagship Response:** Procedural Apple IIe CRT grid backdrop paired with optional switchable continuous Animated Backgrounds and a decoupled, zero-idle-CPU event-driven Glitch Engine.
4. **Geometry-First Global Design:** Mathematical pulse terminology (`STEPS`, `DIV`, dynamic polygons) replaces conservatory jargon. Angle-anchored navigation, bounding-box font clamping, LTR-locked numeric displays, and script-aware font fallbacks across **20 LTR languages + Arabic (`ar`) RTL testbed** (`20 + 1` minimum shipping quality for v1.0).
5. **100% Zero-Permission Trustware:** Strictly offline-first. Zero internet checks, zero ads, zero background analytics, and zero runtime permissions (no `INTERNET`, no `RECORD_AUDIO`). Local Debug HUD and plain-text practice logging are strictly opt-in and off by default.
6. **No Feature Paywalls:** Every rhythm, synth, panning, theme, background, and ergonomic feature is unlocked for everyone. The optional **$0.99 one-time Lifetime Pro Unlock** permanently removes a brief startup splash screen (design TBD) and covers all updates forever.

---

## 2. Core Rhythm Engine Architecture (PPQ-Free Precision)
### 2.1 Why PPQ Is Eliminated
Legacy PPQ (96 PPQ, 100 PPQ, 840 PPQ) is a MIDI hardware serialization artifact that introduces rounding artifacts on prime or odd subdivisions (e.g., 96 PPQ rounds DIV 5 and DIV 7; 100 PPQ breaks triplets DIV 3, DIV 6, DIV 7, and DIV 8). Because Godot runs native 64-bit floating-point math and microsecond monotonic clocks (`Time.get_ticks_usec()`), subdivisions are calculated directly and instantaneously with zero rounding error.

### 2.2 Continuous Beat-Phase Clock (`BeatClock`)
- **Timing Source:** Monotonic 64-bit microsecond clock anchored per beat/tempo change (eliminates cumulative frame-delta drift).
- **Exact Subdivision Math:** For any BPM (`20–420 BPM`, starter state `60 BPM`) and any `DIV` (`1–8`), beat duration is `60.0 / bpm` and subdivision `k` triggers at exact normalized phase `k / div`.
- **Unified Audio & Visual Driver:** The same continuous `beat_phase` (`0.0` to `1.0`) schedules audio hits and drives 120 FPS polygon edge-tracing animations with zero tick-loop overhead.
- **Tap Tempo & Live Drag:** Moving average tap tempo and seamless real-time BPM dragging without audio skips or phase jumps.

### 2.3 Bank A / Bank B State & `ChainRouter`
- **Bank Parameters:** `1–8` steps per bank, `DIV 1–8` per bank, Bank B toggle (OFF initially).
- **Per-Step Controls:** Independent Audio Voice (`Sound A`, `Sound B`, `Muted/Off`) and Visual Flag (`VIS ON/OFF`).
- **Bar Chaining:** Clean sequential chaining between Bank A and Bank B with strict muted-step gating. Intuitive bar-drop / silent-bar practice controls will be designed visually alongside the UI shell (no cryptic ratio codes).

---

## 3. JSON-Driven Stereo Synth & Per-Bank Audio Routing
### 3.1 Procedural PCM Synth Engine (`ClickPlayer` + `SynthForge`)
All clicks—both factory voices (`WOOD`, `RIM`, `HAT`, `BEEP`, `SUB`, etc.) and custom user voices—are generated at runtime from lightweight JSON recipes (`data/voices.json` + `user://voices/*.json`) and pre-baked into short (25–120 ms) 44.1 kHz stereo `AudioStreamWAV` buffers whenever loaded or edited (zero runtime DSP CPU load during playback).
- **Oscillator Parameters:** `waveform` (`sine`, `triangle`, `square`), `start_hz`, `end_hz`, `pitch_decay_ms`, `overtone_ratio`
- **Noise Layer Parameters:** `noise_mix` (`0.0–1.0`), `noise_color` (`white`, `pink`), `cutoff_hz` (1-pole low-pass filter)
- **Envelope Parameters:** `attack_ms`, `decay_ms`, `gain_db`
- **Customization:** Exposed in Options > Sound with sliders, a live "Preview Click" test trigger, and Save / Duplicate / Reset Slot controls (8 read-only factory slots `F1–F8` + 8 editable user slots `C1–C8`).

### 3.2 Per-Bank Sound Assignment & Independent Stereo Panning
Bank A and Bank B have **complete 1:1 parity** in voice selection and stereo ear placement:
- **Global Output Controls:**
  - **Master Volume:** Continuous 0–100% (dB-scaled) output slider.
  - **Output Mode:** Unified `Stereo / Mono Sum` toggle (single control for live/single-ear monitoring and hearing parity).
- **Bank A Independent Controls:**
  - Unique voice assignments for **Bank A Downbeat (Sound A)**, **Bank A Regular Beat (Sound B)**, and **Bank A Subdivision (DIV)**.
  - **Bank A Downbeat Pan Slider** (`-1.0` Left to `0.0` Center to `+1.0` Right).
  - **Bank A DIV Pan Slider** (`-1.0` Left to `0.0` Center to `+1.0` Right).
- **Bank B Independent Controls:**
  - Unique voice assignments for **Bank B Downbeat (Sound A)**, **Bank B Regular Beat (Sound B)**, and **Bank B Subdivision (DIV)**.
  - **Bank B Downbeat Pan Slider** (`-1.0` Left to `0.0` Center to `+1.0` Right).
  - **Bank B DIV Pan Slider** (`-1.0` Left to `0.0` Center to `+1.0` Right).

---

## 4. Viewport, Visual Pipeline & Animated Backgrounds
### 4.1 Locked Portrait Canvas (1080x2340)
- **Virtual Resolution:** `1080x2340` (19.5:9 modern smartphone standard), `canvas_items` stretch, `keep` aspect, portrait orientation lock, 2x/4x 2D MSAA for crisp vector line work at any DPI.
- **Safe Area & Pillarbox Framing:** Root UI wrapped in a centered portrait container querying `DisplayServer.get_display_safe_area()` on phones (avoiding notches/gesture bars) and rendering solid `#000000` black side pillarboxes on desktop and web browsers.

### 4.2 Animated Backgrounds (`animated_bg`)
- **Starter Background:** Procedural **Apple IIe CRT Grid** (`apple2_grid`) tinted by the active theme's primary color.
- **Switchable Options (in Theme / Display Options):** Users can switch to any Animated Background or disable it completely (`none` / solid `#000000`):
  - `apple2_grid` (subtle phosphor grid)
  - `apple2_typewriter` (streams `res://assets/backgrounds/spacewar_1962.txt` or a user-selected `.txt` file via OS file picker)
  - `matrix_digital_rain`
  - `honeycomb_curtain`
  - `none` (pure black)
- **Focus Mode Integration:** The active Animated Background runs strictly as **continuous, low-contrast subtle motion** behind the Focus Mode polygons (no beat-synced pulse stepping) so beat geometry always stays clear and primary.

### 4.3 Pure Color Themes (Decoupled from Glitches — Zero Colorblind Mode Needed)
- Themes store **strictly Primary + Secondary color palette data**—never glitch settings. Because the entire interface relies on high-contrast duotone luminance and geometric shape redundancy rather than multi-hue color coding, every palette works cleanly across all types of color vision without needing specialized colorblind modes.
- **Factory Bank (`F1–F8`, Read-Only):** Eight equal-peer palettes—Cathode Cadence P1 Green, Amber Terminal, Electric Yellow, Cyan Phosphor, Ice White, Crimson Vector, High-Contrast Dark, and High-Contrast Light.
- **User Bank (`C1–C8`, Editable):** Saved in `user://themes.json` with one-tap Reset Slot protection.

### 4.4 Smart, Low-Resource Glitch Engine (`GlitchRegistry`)
Replaces legacy prime-number timers with a deterministic, event-driven controller that disables `_process()` completely when idle (zero idle CPU/GPU cost). Fully user-accessible in Options and persistent across theme switches:
- **Baseline Display FX Sliders (tunable down to `0.0` raw vectors):** CRT Backlight, Phosphor Glow, Scanlines.
- **Event Burst FX (50–150 ms smooth decay):** Raster/Scanline Shift, Phosphor Radiation, Chromatic Split, Vector Jitter.
- **4 User-Selectable Trigger Modes:** `Off`, `Tactile Touch`, `Rhythm-Coupled` (downbeats, bank transitions), and `Ambient Drift`, plus a Master Intensity slider.

---

## 5. Dynamic Polygon Stage, Beat Editor & Navigation
### 5.1 Polygon Orientation Rules (Bank A vs. Bank B)
- **Bank A Orientation:** Polygons (`DIV 3–8`) draw **Flat-Side Down** initially.
- **Automatic Visual Contrast:** When Bank B is enabled, Bank B automatically draws **Flat-Side Up** so the two banks are instantly distinguishable by silhouette alone.
- **Global Sync & User Control:** Matched identically across the Beat Editor and Focus Mode, with simple independent toggles (`Flat Bottom` / `Flat Top`) for both Bank A and Bank B in Options.

### 5.2 Focus Mode (`FocusView`)
- Split-screen Bank A/B dynamic polygons (`DIV 1` = circle, `DIV 2` = bi-node ring, `DIV 3–8` = regular polygon).
- Clockwise animated edge-tracing with leading spark, BPM-scaled phosphor decay, enlarged center Bank/Step/DIV readouts, and muted/visual-off step gating over the continuous subtle active Animated Background.

### 5.3 Unified Dynamic Polygon Beat Editor
- Each beat step (`1–8`) dynamically morphs into its bank's active `DIV` (`1–8`) polygon shape (respecting Bank A/B flat-bottom vs. flat-top orientation) and traces its active edge clockwise during playback.
- **Direct Per-Beat Controls (Single-Tap Accessible):**
  - **Single Tap:** Cycles Audio Voice (`Sound A` -> `Sound B` -> `Off`).
  - **Long-Press / Right-Click (or direct icon toggle):** Toggles `VIS` (`ON / OFF`) using shape-redundant solid, hollow, and double-line borders so every state is immediately readable without color.

### 5.4 Main Menu & Navigation Shell (Active Design Exploration)
- Navigation architecture (`ui/shell/`) and Options visual formatting are intentionally decoupled so layout prototypes (hex hub, binary-tree branches, optional radial hold-and-drag shortcuts, opposite-triangle `CANCEL / OK`, and intuitive bar-mute practice controls) can be tested and finalized interactively without rewriting `core/` or `services/`.

---

## 6. Streamlined Options, Ergonomics & Debug HUD
Because inclusivity is engineered directly into the visuals, gestures, and audio routing, Options stay lean, neutral, and clutter-free:
1. **Ergonomics & Comfort:** Dominant-thumb X-mirror (`Left / Right`), Font Switcher (`Pixel` vs. `Clean Mono`), Haptic Strength, Native OS TTS (`DisplayServer.tts_speak()` with stale-speech interruption, chosen explicitly on first run), and **Zero-Motion / Seizure-Safe Guardrail** (1-tap ON clamping all flashes/glitches/motion to `0.0`; Opposite-Triangle double-confirmation required to re-enable).
2. **Sound & Synth:** Master Volume, unified `Stereo / Mono Sum` toggle, independent Bank A & Bank B voice selectors (Downbeat / Beat / DIV), independent Bank A & Bank B Downbeat Pan and DIV Pan sliders, and 8+8 JSON Synth Forge sliders + Preview Click button.
3. **Geometry:** Bank A & Bank B `Flat Bottom / Flat Top` orientation toggles (plus intuitive bar-drop controls once finalized in shell design).
4. **Themes, Animated BGs & Glitches:** `F1–F8` / `C1–C8` Primary+Secondary palettes, Animated Background selector, Baseline Display FX sliders, Burst FX toggles, Trigger Mode, Master Intensity.
5. **Language (`20 + 1` v1.0 Minimum Standard):** All 20 LTR languages + Arabic (`ar`) experimental RTL testbed shipped in v1.0, drop-in `user://i18n/` loader, and "Export English Template" button.
6. **Diagnostics (User-Accessible Debug & Telemetry HUD — Off by Default):** Clean, user-toggleable HUD showing live clock drift (ms), normalized beat phase, audio latency, active bank/bar, FPS/frame time, safe-area viewport bounds, last gesture, active polygon orientation, and glitch impulse. Stops `_process()` completely when off. Includes an opt-in local practice log (`user://practice_log.json`, off by default) with an "Open Log Folder" button.

---

## 7. Persistence & Presets
- **Shared Brand Prefs (`user://earreverent_prefs.json`):** Stores ergonomic choices, mandatory calibration state, display FX, burst FX, animated BG, audio routing, and Pro unlock state.
- **Session Persistence (`user://last_session.cfg`):** Automatically restores last BPM, Bank A/B patterns (`1–8` steps, `1–8` DIV), per-bank voices/panning, and theme separately from named presets.
- **Factory Baseline Reset:** Restores clean state (`60 BPM`, Bank A 4 steps @ DIV 1, Sound A on 1 / Sound B on 2–4, Bank B OFF) without wiping user presets or custom voices.
- **Named Presets (`user://presets/`):** Save, load, and delete custom rhythm setups.

---

## 8. Git Branch Structure (5 Branches — Promotion Rules TBD)
- `main` — Primary baseline / source of truth (promotion rules TBD)
- `release` — Production-ready tagged builds for Google Play & public releases (rules TBD)
- `stage` — Pre-release integration and closed-beta candidate builds (rules TBD)
- `test` — QA verification, device testing, and automated headless checks (rules TBD)
- `fuckitweball` — Experimental sandbox, rapid UI prototyping, and AI agent development (rules TBD)

---

## 9. Bite-Sized Action Plan (ADHD-Friendly Execution Checklist)

## Execution Status (Updated: Dec 22, 2026)
- **Active Phase:** Ready to begin **Section 3.1** (`services/earreverent_prefs.gd` & `services/session_store.gd`)
- **Completed:** Section 1 (Repo Setup & Locked 1080x2340 Safe-Area Shell) & Section 2 (PPQ-Free Core Engine, JSON Stereo Synth & Extreme Verification Suite)

### Section 1: Repository Setup & Locked Viewport [COMPLETE]
- [x] **1.1** Initialize `ellis-the-grey/literal-click-bait` with the 5 branches (`main`, `release`, `stage`, `test`, `fuckitweball`), `.gitignore`, `.editorconfig`, `.gitattributes`, `LICENSE` (MIT), `README.md`, and `CONTRIBUTING.md`.
- [x] **1.2** Create the standardized folder skeleton (`core/`, `services/`, `scenes/`, `ui/`, `shaders/`, `data/`, `i18n/`, `assets/`, `tests/`, `tools/`, `docs/`).
- [x] **1.3** Configure `project.godot` for `1080x2340` (19.5:9), `canvas_items` stretch, `keep` aspect, portrait lock, and `4x` 2D MSAA.
- [x] **1.4** Build `scenes/main.tscn` with a safe-area container wrapper (edge-to-edge on phones, black pillarbox on desktop/web).

### Section 2: PPQ-Free Core Engine & Per-Bank JSON Stereo Synth [COMPLETE]
- [x] **2.1** Build `core/beat_clock.gd` using monotonic `Time.get_ticks_usec()` continuous beat-phase math (`20–420 BPM`, exact `DIV 1–8`, tap tempo, drift-free live BPM drag; verified `<= 1 us` max delta across multi-hour runs).
- [x] **2.2** Port and clean `core/bank_state.gd` and `core/chain_router.gd` (`1–8` steps per bank, `1–8` DIV per bank, Bank A/B chaining, muted-step gating, independent per-bank voice & pan configs defaulting to `0.0` center).
- [x] **2.3** Create `data/voices.json` defining factory clicks (`WOOD`, `RIM`, `HAT`, `BEEP`, `SUB`, `CLAVE`, `TICK`, `PULSE`) in JSON synth recipe format + `core/voice_bank.gd` (`user://voices.json` Save / Revert / Factory lifecycle).
- [x] **2.4** Build `core/synth_forge.gd` and `core/click_player.gd` to pre-bake 44.1 kHz stereo `AudioStreamWAV` buffers with Master Volume, unified Stereo/Mono sum, independent Bank A & Bank B Downbeat/Beat/DIV voice slots, and independent Bank A & Bank B Downbeat/DIV pan sliders (`-1.0` to `+1.0`).
- [x] **2.5** Write headless unit tests and extreme verification suites in `tests/` (archived to `archive/test results/2026.12.22/`):
  - Unit tests (`test_beat_clock.gd`, `test_chain_router.gd`, `test_synth_forge.gd`) — all passing.
  - 4x 30s real-time preliminary checks (`run_preliminary_pulse_checks.gd`) — `0 us` delta.
  - 192-run 30s simulated matrix (`run_bank_a_matrix_sim.gd`: 64 Bank A + 64 Bank B + 64 random `A <-> B` combos, 37,265 pulses) — `192/192 PASS`.
  - 30-hour extreme endurance simulation (`run_extreme_sim_endurance.gd`: 2x 1h, 2x 2h, 2x 4h, 2x 8h, 1,919,700 pulses) — `8/8 PASS`.
  - 5-minute (300s) extreme real-time `A <-> B` check (`run_extreme_rt_check.gd -- 300`, 690/690 pulses, 0 routing mismatches) — `PASS`.

### Section 3: Persistence, Themes, Animated BGs & Smart Glitches [NEXT]
- [ ] **3.1** Build `services/earreverent_prefs.gd` (`user://earreverent_prefs.json`) and `services/session_store.gd` (`user://last_session.cfg` + `user://presets/` + Factory Reset).
- [ ] **3.2** Create read-only `data/themes.json` (`F1–F8` pure Primary+Secondary palettes including high-contrast dark/light peers) and `services/theme_manager.gd` (`C1–C8` user slots in `user://themes.json`).
- [ ] **3.3** Build `scenes/bg_animated.tscn` with procedural `apple2_grid`, `apple2_typewriter` (`spacewar_1962.txt` + user `.txt`), `matrix_digital_rain`, `honeycomb_curtain`, and `none`.
- [ ] **3.4** Build `services/glitch_registry.gd` and decoupled `shaders/` (zero-idle-CPU decay, Baseline Display FX sliders, 4 Burst FX toggles, 4 Trigger Modes, Master Intensity).

### Section 4: Dynamic Polygon Focus Mode & Beat Editor
- [ ] **4.1** Build reusable polygon math helper (`ui/common/poly_math.gd`) supporting `DIV 1–8`, Flat-Side Down (Bank A), and Flat-Side Up automatic flip (Bank B).
- [ ] **4.2** Port and upgrade `ui/focus/focus_view.gd` with Bank A/B orientation sync, clockwise edge-tracing spark, BPM-scaled decay, enlarged center readouts, and continuous subtle Animated BG layer.
- [ ] **4.3** Build `ui/editor/polygon_sequencer.gd` supporting `1–8` steps per bank where every beat morphs to its bank's `DIV 1–8` polygon, traces clockwise live, works via single taps without requiring holds, and displays shape-redundant borders for `VIS ON/OFF`.

### Section 5: Streamlined Options, Mandatory First-Run Setup & Debug HUD
- [ ] **5.1** Build modular, text-driven `ui/options/` sections: Ergonomics & Comfort, Sound & Synth, Geometry, Themes/BGs/Glitches, Language, Diagnostics.
- [ ] **5.2** Wire Ergonomics & Comfort controls (`dominant_thumb` mirror, Pixel/Clean Mono fonts, haptics, Native OS TTS, and 1-tap Zero-Motion / Seizure-Safe Guardrail with Opposite-Triangle double-confirmation to re-enable).
- [ ] **5.3** Wire Options > Sound (Master Vol, unified Stereo/Mono toggle, independent Bank A & Bank B Downbeat/Beat/DIV voice pickers, independent Bank A & Bank B Downbeat/DIV pan sliders, JSON Synth Forge sliders + Preview Click).
- [ ] **5.4** Wire Options > Geometry (Bank A & Bank B `Flat Bottom / Flat Top` toggles).
- [ ] **5.5** Build `ui/debug/debug_hud.gd` (off by default, zero CPU when hidden) displaying live clock drift, beat phase, audio latency, FPS/frame time, viewport safe area, last gesture, polygon orientation, glitch impulse, and opt-in local practice log folder button.
- [ ] **5.6** Build mandatory, non-skippable neutral 5-step `scenes/onboarding_calibration.tscn` (triggered when `earreverent_prefs.json` does not exist) requiring explicit user selection for every step including Native OS TTS ON/OFF.

### Section 6: Navigation Shell Prototyping & Startup Splash
- [ ] **6.1** Prototype 2–3 main navigation shell layouts in `ui/shell/` (exploring hex hub, binary-tree branches, single-tap-first + optional radial hold-and-drag shortcuts, and intuitive bar-drop controls) and lock the winner alongside Options layout.
- [ ] **6.2** Design and implement the brief startup splash screen (automatically hidden permanently once the `$0.99` Lifetime Pro Unlock is purchased).

### Section 7: Localization (`20 + 1`), Exports & Google Play Release
- [ ] **7.1** Populate `i18n/translations.json` for all 20 LTR languages + Arabic (`ar`) RTL testbed (v1.0 minimum shipping standard), add LTR-locked number formatting, drop-in `user://i18n/` loader, and English template export.
- [ ] **7.2** Create build/export automation in `tools/` for Windows `.exe`, Web HTML5, and Android `.apk`/`.aab` + automated permission audit verifying zero `INTERNET`/`RECORD_AUDIO` permissions.
- [ ] **7.3** Complete Personal Google Play Console setup, Privacy Policy page, `$0.99` Lifetime Pro Unlock billing integration (splash screen removal), 12-tester / 14-day closed beta, and Production launch.

---

## 10. Open Design Tracks (To Be Designed / Finalized Later)
- [ ] **Main Menu & Navigation Shell (`ui/shell/`):** Actively prototype and play with layout ergonomics (hex hub, binary-tree branches, single-tap-first + optional radial hold-and-drag shortcuts, corner triggers) before locking the shell.
- [ ] **Intuitive Bar-Drop / Silent-Bar Controls:** Design a clear, visual way to mute bars or drop audio/visuals during practice without cryptic `AUD:VIS:BLK` ratios.
- [ ] **Options Visual Presentation:** Lock visual container style (scroll drawer vs. tabbed cards vs. polygon sub-menu) alongside the navigation shell.
- [ ] **Startup Splash Screen Design:** Design the brief, non-intrusive splash screen shown in Free Core and permanently removed by the `$0.99` Lifetime Pro Unlock.
- [ ] **Git Branch Promotion Rules:** Define merge/protection rules between `main`, `release`, `stage`, `test`, and `fuckitweball` later.
