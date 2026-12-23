extends SceneTree
## Headless Extreme Real-Time Pulse Check with CLI Duration Argument (default: 300s / 5 min).
## Randomizes BPM (60..120), Bank A steps (1..8), Bank A DIV (1..8), Bank B steps (1..8),
## and Bank B DIV (1..8), runs in real time for N seconds, prints live progress bar,
## and writes an indented report to user://pulse_checks/extreme_rt_<N>s.txt
##
## Run headless (5 minutes = 300 seconds):
##   godot --headless --script res://tests/run_extreme_rt_check.gd -- 300

const DEFAULT_SECONDS: int = 300
const OUTPUT_DIR: String = "user://pulse_checks"

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _duration_sec: int = DEFAULT_SECONDS
var _duration_usec: int = DEFAULT_SECONDS * 1000000

var _bpm: float = 90.0
var _a_steps: int = 4
var _a_div: int = 2
var _b_steps: int = 4
var _b_div: int = 3

var _clock: BeatClock
var _router: ChainRouter
var _start_usec: int = 0
var _expected_full_beats: int = 0
var _expected_schedule: Array[Dictionary] = []
var _logged_pulses: Array[Dictionary] = []
var _last_printed_sec: int = -1
var _active: bool = false


func _initialize() -> void:
	_rng.randomize()
	DirAccess.make_dir_recursive_absolute(OUTPUT_DIR)
	_parse_duration_arg()

	_bpm = float(_rng.randi_range(60, 120))
	_a_steps = _rng.randi_range(1, 8)
	_a_div = _rng.randi_range(1, 8)
	_b_steps = _rng.randi_range(1, 8)
	_b_div = _rng.randi_range(1, 8)

	_clock = BeatClock.new()
	_clock.bpm = _bpm
	_clock.div = _a_div

	_router = ChainRouter.new()
	_router.bank_a.enabled = true
	_router.bank_a.set_steps(_a_steps)
	_router.bank_a.set_div(_a_div)
	_router.bank_b.enabled = true
	_router.bank_b.set_steps(_b_steps)
	_router.bank_b.set_div(_b_div)
	_router.reset()

	_clock.pulse_triggered.connect(_on_pulse_triggered)
	_start_usec = Time.get_ticks_usec()

	var beat_dur_sec: float = 60.0 / _bpm
	_expected_full_beats = int(floor(float(_duration_sec) / beat_dur_sec))
	if float(_expected_full_beats + 1) * beat_dur_sec <= float(_duration_sec) + 0.000001:
		_expected_full_beats += 1

	var beat_dur_usec: float = beat_dur_sec * 1000000.0
	var cycle_beats: int = _a_steps + _b_steps
	for b: int in range(_expected_full_beats):
		var cycle_idx: int = b / cycle_beats
		var pos_in_cycle: int = b % cycle_beats
		var is_bank_a: bool = (pos_in_cycle < _a_steps)
		var exp_bank: String = "A" if is_bank_a else "B"
		var exp_bar: int = (cycle_idx * 2) + (1 if is_bank_a else 2)
		var exp_step: int = pos_in_cycle if is_bank_a else (pos_in_cycle - _a_steps)
		var exp_div: int = _a_div if is_bank_a else _b_div

		for k: int in range(exp_div):
			var exp_ts: int = _start_usec + int(round((float(b) + float(k) / float(exp_div)) * beat_dur_usec))
			_expected_schedule.append({
				"bank_id": exp_bank,
				"bar_num": exp_bar,
				"step_num": exp_step + 1,
				"sub_num": k + 1,
				"div_count": exp_div,
				"timestamp_usec": exp_ts,
				"rel_sec": float(exp_ts - _start_usec) / 1000000.0
			})

	print("=================================================================")
	print("LITERAL CLICK BAIT — EXTREME REAL-TIME A <-> B CHECK (%ds / %.1f min)" % [
		_duration_sec, float(_duration_sec) / 60.0
	])
	print("Config: BPM=%.0f | Bank A=%d stp/%d DIV | Bank B=%d stp/%d DIV" % [
		_bpm, _a_steps, _a_div, _b_steps, _b_div
	])
	print("Expected Full Beats=%d | Expected Full-Beat Pulses=%d" % [
		_expected_full_beats, _expected_schedule.size()
	])
	print("=================================================================")

	_active = true
	_last_printed_sec = 0
	_clock.start(_start_usec)
	_print_progress_line(0)


func _parse_duration_arg() -> void:
	var user_args: PackedStringArray = OS.get_cmdline_user_args()
	for arg: String in user_args:
		var cleaned: String = arg.strip_edges()
		if cleaned.begins_with("--seconds="):
			cleaned = cleaned.trim_prefix("--seconds=")
		elif cleaned.begins_with("-s="):
			cleaned = cleaned.trim_prefix("-s=")
		if cleaned.is_valid_int():
			var val: int = int(cleaned)
			if val > 0:
				_duration_sec = val
				_duration_usec = _duration_sec * 1000000
				return


func _process(_delta: float) -> bool:
	if not _active:
		return false

	var now_usec: int = Time.get_ticks_usec()
	var elapsed_usec: int = now_usec - _start_usec

	if elapsed_usec >= _duration_usec:
		_clock.update(_start_usec + _duration_usec)
		_clock.stop()
		_active = false
		_print_progress_line(_duration_sec)
		_finalize_report()
		if _clock != null and _clock.pulse_triggered.is_connected(_on_pulse_triggered):
			_clock.pulse_triggered.disconnect(_on_pulse_triggered)
		_clock = null
		_router = null
		quit(0)
		return true

	_clock.update(now_usec)

	var elapsed_sec_int: int = int(elapsed_usec / 1000000)
	var step_interval: int = 5 if _duration_sec > 60 else 1
	if elapsed_sec_int >= _last_printed_sec + step_interval and elapsed_sec_int < _duration_sec:
		_last_printed_sec = elapsed_sec_int
		_print_progress_line(elapsed_sec_int)

	return false


func _print_progress_line(sec_elapsed: int) -> void:
	var bar_width: int = 30
	var ratio: float = clampf(float(sec_elapsed) / float(maxi(1, _duration_sec)), 0.0, 1.0)
	var filled: int = int(round(ratio * float(bar_width)))
	var empty: int = bar_width - filled
	var bar: String = "#".repeat(filled) + "-".repeat(empty)
	var pct: int = int(round(ratio * 100.0))
	var full_pulses_so_far: int = mini(_logged_pulses.size(), _expected_schedule.size())
	print("  [%s] %03d/%03ds (%3d%%) | full-beat pulses=%d/%d" % [
		bar,
		sec_elapsed,
		_duration_sec,
		pct,
		full_pulses_so_far,
		_expected_schedule.size()
	])


func _on_pulse_triggered(b_idx: int, s_idx: int, d_cnt: int, ts_usec: int) -> void:
	var ev: Dictionary = _router.process_clock_pulse(_clock, b_idx, s_idx, d_cnt, ts_usec)
	# Use ev["div_count"] (the active bank's resolved DIV after any bar-switch rollover)
	_logged_pulses.append({
		"pulse_num": _logged_pulses.size() + 1,
		"beat_num": b_idx + 1,
		"bank_id": ev["bank_id"],
		"bar_num": ev["bar_number"],
		"step_num": ev["step_index"] + 1,
		"sub_num": s_idx + 1,
		"div_count": ev["div_count"],
		"timestamp_usec": ts_usec,
		"rel_sec": float(ts_usec - _start_usec) / 1000000.0
	})


func _finalize_report() -> void:
	var beat_dur_sec: float = 60.0 / _bpm
	var full_beat_pulses: Array[Dictionary] = []
	var partial_tail_pulses: Array[Dictionary] = []

	for p: Dictionary in _logged_pulses:
		if int(p["beat_num"]) <= _expected_full_beats:
			full_beat_pulses.append(p)
		else:
			partial_tail_pulses.append(p)

	var max_delta_usec: int = 0
	var routing_errors: int = 0
	var count_to_compare: int = mini(_expected_schedule.size(), full_beat_pulses.size())

	for i: int in range(count_to_compare):
		var actual: Dictionary = full_beat_pulses[i]
		var exp: Dictionary = _expected_schedule[i]
		var delta_us: int = abs(int(actual["timestamp_usec"]) - int(exp["timestamp_usec"]))
		max_delta_usec = maxi(max_delta_usec, delta_us)
		if str(actual["bank_id"]) != str(exp["bank_id"]) 			or int(actual["bar_num"]) != int(exp["bar_num"]) 			or int(actual["step_num"]) != int(exp["step_num"]) 			or int(actual["sub_num"]) != int(exp["sub_num"]) 			or int(actual["div_count"]) != int(exp["div_count"]):
			routing_errors += 1

	var count_match: bool = (full_beat_pulses.size() == _expected_schedule.size())
	var timing_match: bool = (max_delta_usec <= 2)
	var all_passed: bool = count_match and timing_match and (routing_errors == 0) and (count_to_compare > 0)

	var lines: PackedStringArray = PackedStringArray()
	lines.append("========================================================================")
	lines.append("LITERAL CLICK BAIT — EXTREME REAL-TIME A <-> B PULSE CHECK (%ds)" % _duration_sec)
	lines.append("========================================================================")
	lines.append("	Duration Window         : %d seconds (%.2f minutes)" % [_duration_sec, float(_duration_sec) / 60.0])
	lines.append("	Random BPM (60..120)    : %.0f BPM (beat duration = %.6f s)" % [_bpm, beat_dur_sec])
	lines.append("	Random Bank A           : %d steps @ DIV %d" % [_a_steps, _a_div])
	lines.append("	Random Bank B           : %d steps @ DIV %d" % [_b_steps, _b_div])
	lines.append("	Initiation Timestamp    : %d usec (t = 0.000000 s)" % _start_usec)
	lines.append("	Calculated Full Beats   : %d full beats fit inside %d seconds" % [_expected_full_beats, _duration_sec])
	lines.append("	Calculated Full Pulses  : %d pulses" % _expected_schedule.size())
	lines.append("")

	lines.append("------------------------------------------------------------------------")
	lines.append("REAL-TIME ENGINE PULSE STREAM (FULL FITTING BEATS 1..%d)" % _expected_full_beats)
	lines.append("------------------------------------------------------------------------")
	lines.append("	%-6s | %-4s | %-5s | %-4s | %-4s | %-5s | %-18s | %-12s | %-10s" % [
		"Pulse", "Bank", "Beat", "Bar", "Step", "Sub", "Actual (usec)", "Offset (s)", "Delta (us)"
	])
	lines.append("	-------+------+-------+------+------+-------+--------------------+--------------+-----------")

	for i: int in range(full_beat_pulses.size()):
		var actual: Dictionary = full_beat_pulses[i]
		var delta_us: int = 0
		if i < _expected_schedule.size():
			delta_us = int(actual["timestamp_usec"]) - int(_expected_schedule[i]["timestamp_usec"])
		lines.append("	#%-5d | %-4s | %-5d | %-4d | %-4d | %d/%-3d | %-18d | %10.6f s | %+6d us" % [
			actual["pulse_num"],
			actual["bank_id"],
			actual["beat_num"],
			actual["bar_num"],
			actual["step_num"],
			actual["sub_num"],
			actual["div_count"],
			actual["timestamp_usec"],
			actual["rel_sec"],
			delta_us
		])

	if not partial_tail_pulses.is_empty():
		lines.append("")
		lines.append("	[Trailing partial beat pulses before %d.000000s cutoff: %d pulses in incomplete Beat #%d]" % [
			_duration_sec,
			partial_tail_pulses.size(),
			_expected_full_beats + 1
		])

	lines.append("")
	lines.append("========================================================================")
	lines.append("EXTREME REAL-TIME VERIFICATION SUMMARY")
	lines.append("========================================================================")
	lines.append("	Expected Full-Beat Pulses : %d" % _expected_schedule.size())
	lines.append("	Actual Full-Beat Pulses   : %d" % full_beat_pulses.size())
	lines.append("	Trailing Partial Pulses   : %d" % partial_tail_pulses.size())
	lines.append("	Routing Mismatches        : %d" % routing_errors)
	lines.append("	Max Timestamp Delta       : %d usec (tolerance <= 2 usec)" % max_delta_usec)
	lines.append("	Result                    : %s" % ("PASS — Exact match across full real-time run." if all_passed else "FAIL — Mismatch detected."))
	lines.append("========================================================================")

	var file_path: String = "%s/extreme_rt_%ds.txt" % [OUTPUT_DIR, _duration_sec]
	var out_file: FileAccess = FileAccess.open(file_path, FileAccess.WRITE)
	if out_file != null:
		out_file.store_string("
".join(lines) + "
")
		out_file.close()
		print("=================================================================")
		print("[SAVED] %s -> %s (pulses=%d/%d, max_delta=%dus)" % [
			ProjectSettings.globalize_path(file_path),
			"PASS" if all_passed else "FAIL",
			full_beat_pulses.size(),
			_expected_schedule.size(),
			max_delta_usec
		])
		print("=================================================================")
	else:
		printerr("[ERROR] Failed to write %s" % file_path)
