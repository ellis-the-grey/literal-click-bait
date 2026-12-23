class_name BeatClock
extends RefCounted
## PPQ-free monotonic microsecond rhythm clock.
## Computes exact subdivision timestamps (k / div) using 64-bit floating-point
## beat-phase math anchored to _session_start_usec with zero cumulative drift.

signal pulse_triggered(beat_index: int, sub_index: int, div_count: int, timestamp_usec: int)
signal state_changed()

const MIN_BPM: float = 20.0
const MAX_BPM: float = 420.0
const MIN_DIV: int = 1
const MAX_DIV: int = 8
const MAX_TAP_SAMPLES: int = 6
const TAP_RESET_USEC: int = 2500000

var bpm: float = 60.0
var div: int = 1
var is_running: bool = false
var beat_phase: float = 0.0
var beat_index: int = 0
var sub_index: int = 0

var _anchor_usec: int = 0
var _anchor_beat: int = 0
var _beat_start_usec: int = 0
var _last_triggered_sub: int = -1
var _tap_timestamps_usec: Array[int] = []


func get_beat_duration_usec() -> int:
	return int(round((60.0 / bpm) * 1000000.0))


func _get_exact_beat_start_usec(target_beat: int) -> int:
	var beat_dur_usec: float = (60.0 / bpm) * 1000000.0
	return _anchor_usec + int(round(float(target_beat - _anchor_beat) * beat_dur_usec))


func get_sub_timestamp_usec(target_beat_start_usec: int, k: int, target_div: int) -> int:
	var beat_dur_usec: float = (60.0 / bpm) * 1000000.0
	var offset_usec: float = (float(k) / float(target_div)) * beat_dur_usec
	return target_beat_start_usec + int(round(offset_usec))


func start(start_usec: int = -1) -> void:
	var now_usec: int = start_usec if start_usec >= 0 else Time.get_ticks_usec()
	is_running = true
	beat_index = 0
	sub_index = 0
	beat_phase = 0.0
	_anchor_usec = now_usec
	_anchor_beat = 0
	_beat_start_usec = now_usec
	_last_triggered_sub = 0
	pulse_triggered.emit(beat_index, sub_index, div, now_usec)
	state_changed.emit()


func stop() -> void:
	is_running = false
	beat_phase = 0.0
	_last_triggered_sub = -1
	state_changed.emit()


func set_bpm(new_bpm: float, now_usec: int = -1) -> void:
	var clamped_bpm: float = clampf(new_bpm, MIN_BPM, MAX_BPM)
	if is_equal_approx(clamped_bpm, bpm):
		return
	var current_usec: int = now_usec if now_usec >= 0 else Time.get_ticks_usec()
	if is_running:
		update(current_usec)
		var new_beat_dur_usec: float = (60.0 / clamped_bpm) * 1000000.0
		_beat_start_usec = current_usec - int(round(beat_phase * new_beat_dur_usec))
		_anchor_usec = _beat_start_usec
		_anchor_beat = beat_index
	bpm = clamped_bpm
	state_changed.emit()


func set_div(new_div: int) -> void:
	var clamped_div: int = clampi(new_div, MIN_DIV, MAX_DIV)
	if clamped_div == div:
		return
	div = clamped_div
	if is_running:
		_last_triggered_sub = int(floor(beat_phase * float(div)))
		sub_index = clampi(_last_triggered_sub, 0, div - 1)
	state_changed.emit()


func register_tap(now_usec: int = -1) -> float:
	var current_usec: int = now_usec if now_usec >= 0 else Time.get_ticks_usec()
	if not _tap_timestamps_usec.is_empty():
		var delta_from_last: int = current_usec - _tap_timestamps_usec[-1]
		if delta_from_last > TAP_RESET_USEC or delta_from_last <= 0:
			_tap_timestamps_usec.clear()

	_tap_timestamps_usec.append(current_usec)
	if _tap_timestamps_usec.size() > MAX_TAP_SAMPLES:
		_tap_timestamps_usec.pop_front()

	if _tap_timestamps_usec.size() >= 2:
		var total_span_usec: int = _tap_timestamps_usec[-1] - _tap_timestamps_usec[0]
		var intervals: int = _tap_timestamps_usec.size() - 1
		var avg_beat_sec: float = (float(total_span_usec) / float(intervals)) / 1000000.0
		if avg_beat_sec > 0.0:
			set_bpm(60.0 / avg_beat_sec, current_usec)

	return bpm


func update(now_usec: int = -1) -> void:
	if not is_running:
		return

	var current_usec: int = now_usec if now_usec >= 0 else Time.get_ticks_usec()
	var beat_dur_usec: float = (60.0 / bpm) * 1000000.0
	if beat_dur_usec <= 0.0:
		return

	var elapsed_usec: float = float(current_usec - _beat_start_usec)
	if elapsed_usec < 0.0:
		elapsed_usec = 0.0

	while elapsed_usec >= beat_dur_usec:
		for rem_sub: int in range(_last_triggered_sub + 1, div):
			var rem_ts: int = get_sub_timestamp_usec(_beat_start_usec, rem_sub, div)
			sub_index = rem_sub
			pulse_triggered.emit(beat_index, sub_index, div, rem_ts)

		beat_index += 1
		_beat_start_usec = _get_exact_beat_start_usec(beat_index)
		_last_triggered_sub = -1
		elapsed_usec = float(current_usec - _beat_start_usec)
		if elapsed_usec < 0.0:
			elapsed_usec = 0.0

	beat_phase = clampf(elapsed_usec / beat_dur_usec, 0.0, 0.999999)
	var target_sub: int = clampi(int(floor(beat_phase * float(div))), 0, div - 1)

	while _last_triggered_sub < target_sub:
		_last_triggered_sub += 1
		sub_index = _last_triggered_sub
		var exact_ts: int = get_sub_timestamp_usec(_beat_start_usec, sub_index, div)
		pulse_triggered.emit(beat_index, sub_index, div, exact_ts)
