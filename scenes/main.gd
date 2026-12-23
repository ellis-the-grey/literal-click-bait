extends Control
## Root viewport shell + Step 2.5 Center-Pan Synth & 30-Second Pulse Check Harness.
## Includes a live visual ProgressBar and elapsed countdown during 30s timed runs.

const VIRTUAL_SIZE: Vector2 = Vector2(1080.0, 2340.0)
const MAX_LOG_LINES: int = 22
const QUICK_CHECK_USEC: int = 30000000

@onready var _safe_area_container: MarginContainer = $SafeAreaContainer
@onready var _status_label: Label = $SafeAreaContainer/StageRoot/TempHarness/StatusLabel
@onready var _timer_bar: ProgressBar = $SafeAreaContainer/StageRoot/TempHarness/TimerRow/TimerBar
@onready var _timer_label: Label = $SafeAreaContainer/StageRoot/TempHarness/TimerRow/TimerLabel
@onready var _log_view: RichTextLabel = $SafeAreaContainer/StageRoot/TempHarness/LogView

var _clock: BeatClock = BeatClock.new()
var _router: ChainRouter = ChainRouter.new()
var _voices: VoiceBank = VoiceBank.new()
var _player: ClickPlayer = ClickPlayer.new()
var _log_lines: PackedStringArray = PackedStringArray()
var _start_usec: int = 0
var _auto_stop_30s: bool = false
var _pulse_counter: int = 0


func _ready() -> void:
	get_viewport().size_changed.connect(_apply_safe_area_margins)
	_apply_safe_area_margins()

	add_child(_player)
	_voices.load_all()
	var baked_count: int = _player.bake_all_from_bank(_voices)

	_clock.set_div(_router.bank_a.div)
	_clock.pulse_triggered.connect(_on_clock_pulse)
	_router.routed_pulse.connect(_on_routed_pulse)
	_router.bank_switched.connect(_on_bank_switched)

	_append_log("[READY] Baked %d stereo WAV voices (44.1 kHz). All panning centered at 0.00." % baked_count)
	_append_log("[INFO] Headless 4x30s check logs save to: %s/pulse_checks/" % ProjectSettings.globalize_path("user://"))
	_refresh_status()


func _process(_delta: float) -> void:
	if not _clock.is_running:
		return

	var now_usec: int = Time.get_ticks_usec()
	var elapsed_usec: int = now_usec - _start_usec

	if _auto_stop_30s and elapsed_usec >= QUICK_CHECK_USEC:
		_clock.update(_start_usec + QUICK_CHECK_USEC)
		_clock.stop()
		_auto_stop_30s = false
		_timer_bar.value = 30.0
		_timer_label.text = "30.0 / 30.0s | Pulses: %d" % _pulse_counter
		_append_log("[30.00s COMPLETE] Auto-stopped cleanly at exact 30-second mark (pulses=%d)." % _pulse_counter)
		_refresh_status()
		return

	_clock.update(now_usec)
	_update_live_counter(elapsed_usec)
	_refresh_status()


func _update_live_counter(elapsed_usec: int) -> void:
	var elapsed_sec: float = float(elapsed_usec) / 1000000.0
	if _auto_stop_30s:
		_timer_bar.value = clampf(elapsed_sec, 0.0, 30.0)
		_timer_label.text = "%04.1f / 30.0s | Pulses: %d" % [minf(elapsed_sec, 30.0), _pulse_counter]
	else:
		_timer_bar.value = fmod(elapsed_sec, 30.0)
		_timer_label.text = "RUN: %05.1fs | Pulses: %d" % [elapsed_sec, _pulse_counter]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE:
			_on_toggle_play_pressed()
			get_viewport().set_input_as_handled()


func _on_toggle_play_pressed() -> void:
	if _clock.is_running:
		_clock.stop()
		_auto_stop_30s = false
		_router.reset()
		_clock.set_div(_router.bank_a.div)
		_append_log("[STOP] Playback halted (total pulses=%d)." % _pulse_counter)
	else:
		_auto_stop_30s = false
		_pulse_counter = 0
		_timer_bar.value = 0.0
		_router.reset()
		_clock.set_div(_router.bank_a.div)
		_start_usec = Time.get_ticks_usec()
		_clock.start(_start_usec)
	_refresh_status()


func _on_run_30s_check_pressed() -> void:
	_clock.stop()
	_router.reset()
	_clock.set_div(_router.bank_a.div)
	_auto_stop_30s = true
	_pulse_counter = 0
	_timer_bar.value = 0.0
	_timer_label.text = "00.0 / 30.0s | Pulses: 0"
	_start_usec = Time.get_ticks_usec()
	_append_log("[30s RUN] Started 30.00s timed run (auto-stops at 30.00s)...")
	_clock.start(_start_usec)
	_refresh_status()


func _on_toggle_bank_b_pressed() -> void:
	_router.set_bank_b_enabled(not _router.bank_b.enabled)
	_append_log("[BANK B] Chaining -> %s" % ("ON" if _router.bank_b.enabled else "OFF"))
	_refresh_status()


func _on_toggle_mono_pressed() -> void:
	_player.mono_output = not _player.mono_output
	_append_log("[OUTPUT] Mode -> %s" % ("MONO SUM" if _player.mono_output else "STEREO"))
	_refresh_status()


func _on_cycle_bank_a_voices_pressed() -> void:
	var ids: Array[String] = _voices.get_voice_ids()
	if ids.is_empty():
		return
	var next_idx: int = (ids.find(_router.bank_a.downbeat_voice_id) + 1) % ids.size()
	_router.bank_a.downbeat_voice_id = ids[next_idx]
	_router.bank_a.beat_voice_id = ids[(next_idx + 1) % ids.size()]
	_router.bank_a.div_voice_id = ids[(next_idx + 2) % ids.size()]
	_append_log("[BANK A VOICES] Down=%s | Beat=%s | DIV=%s" % [
		_router.bank_a.downbeat_voice_id,
		_router.bank_a.beat_voice_id,
		_router.bank_a.div_voice_id
	])
	_refresh_status()


func _on_bpm_delta_pressed(delta_bpm: float) -> void:
	_clock.set_bpm(_clock.bpm + delta_bpm)
	_append_log("[BPM] -> %.1f" % _clock.bpm)
	_refresh_status()


func _on_div_delta_pressed(delta_div: int) -> void:
	_router.bank_a.set_div(_router.bank_a.div + delta_div)
	if _router.get_active_bank().bank_id == "A":
		_clock.set_div(_router.bank_a.div)
	_append_log("[BANK A DIV] -> %d" % _router.bank_a.div)
	_refresh_status()


func _on_clock_pulse(b_idx: int, s_idx: int, div_count: int, ts_usec: int) -> void:
	_router.process_clock_pulse(_clock, b_idx, s_idx, div_count, ts_usec)


func _on_bank_switched(new_bank_id: String, bar_num: int) -> void:
	_append_log("--- BAR %d -> BANK %s ---" % [bar_num, new_bank_id])


func _on_routed_pulse(ev: Dictionary) -> void:
	_pulse_counter += 1
	if ev["audible"]:
		_player.trigger_voice(str(ev["voice_id"]), float(ev["pan"]))

	var rel_sec: float = float(ev["timestamp_usec"] - _start_usec) / 1000000.0
	var aud_str: String = ("%-5s" % ev["voice_id"]) if ev["audible"] else "MUTED"
	_append_log("[%s stp=%d/%d sub=%d/%d] %s pan=%+.2f | t=%.4fs" % [
		ev["bank_id"],
		ev["step_index"] + 1,
		ev["step_count"],
		ev["sub_index"] + 1,
		ev["div_count"],
		aud_str,
		float(ev["pan"]),
		rel_sec
	])


func _refresh_status() -> void:
	var mode_str: String = "MONO" if _player.mono_output else "STEREO"
	var timer_str: String = " [30s TIMED]" if _auto_stop_30s else ""
	_status_label.text = (
		"STEP 2.5 CENTER-PAN & 30s TEST HARNESS%s | %s | BPM=%.1f
"
		+ "BANK A (%s/%s/%s) DIV=%d pan: Down=%+.2f DIV=%+.2f
"
		+ "BANK B [%s] (%s/%s/%s) DIV=%d pan: Down=%+.2f DIV=%+.2f"
	) % [
		timer_str,
		mode_str,
		_clock.bpm,
		_router.bank_a.downbeat_voice_id,
		_router.bank_a.beat_voice_id,
		_router.bank_a.div_voice_id,
		_router.bank_a.div,
		_router.bank_a.downbeat_pan,
		_router.bank_a.div_pan,
		"ON" if _router.bank_b.enabled else "OFF",
		_router.bank_b.downbeat_voice_id,
		_router.bank_b.beat_voice_id,
		_router.bank_b.div_voice_id,
		_router.bank_b.div,
		_router.bank_b.downbeat_pan,
		_router.bank_b.div_pan
	]


func _append_log(line: String) -> void:
	_log_lines.append(line)
	while _log_lines.size() > MAX_LOG_LINES:
		_log_lines.remove_at(0)
	_log_view.text = "
".join(_log_lines)


func _apply_safe_area_margins() -> void:
	var screen_size: Vector2i = DisplayServer.screen_get_size()
	var safe_rect: Rect2i = DisplayServer.get_display_safe_area()

	if screen_size.x <= 0 or screen_size.y <= 0:
		_set_margins(0, 0, 0, 0)
		return

	var scale_x: float = VIRTUAL_SIZE.x / float(screen_size.x)
	var scale_y: float = VIRTUAL_SIZE.y / float(screen_size.y)

	var left_px: int = int(round(float(safe_rect.position.x) * scale_x))
	var top_px: int = int(round(float(safe_rect.position.y) * scale_y))
	var right_raw: int = screen_size.x - (safe_rect.position.x + safe_rect.size.x)
	var bottom_raw: int = screen_size.y - (safe_rect.position.y + safe_rect.size.y)
	var right_px: int = maxi(0, int(round(float(right_raw) * scale_x)))
	var bottom_px: int = maxi(0, int(round(float(bottom_raw) * scale_y)))

	_set_margins(left_px, top_px, right_px, bottom_px)


func _set_margins(left_val: int, top_val: int, right_val: int, bottom_val: int) -> void:
	_safe_area_container.add_theme_constant_override("margin_left", left_val)
	_safe_area_container.add_theme_constant_override("margin_top", top_val)
	_safe_area_container.add_theme_constant_override("margin_right", right_val)
	_safe_area_container.add_theme_constant_override("margin_bottom", bottom_val)
