extends SceneTree
## Step 2.5 Preliminary Pulse Checks (4 Real-Time 30-Second Engine Verification Logs).
## Includes a live 1-second console countdown / progress bar for each 30s check.
## Writes 4 indented plain-text reports:
##   user://pulse_checks/prelim_check_01.txt .. prelim_check_04.txt

const CHECK_COUNT: int = 4
const DURATION_SEC: float = 30.0
const DURATION_USEC: int = 30000000
const OUTPUT_DIR: String = "user://pulse_checks"

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _configs: Array[Dictionary] = []
var _current_idx: int = 0

var _clock: BeatClock
var _router: ChainRouter
var _check_start_usec: int = 0
var _expected_beats: int = 0
var _expected_pulses: Array[Dictionary] = []
var _logged_pulses: Array[Dictionary] = []
var _last_printed_sec: int = -1
var _active: bool = false


func _initialize() -> void:
	_rng.randomize()
	DirAccess.make_dir_recursive_absolute(OUTPUT_DIR)
	_build_unique_configs()

	print("=================================================================")
	print("LITERAL CLICK BAIT — 4 PRELIMINARY 30-SECOND REAL-TIME PULSE CHECKS")
	print("Output directory: %s" % ProjectSettings.globalize_path(OUTPUT_DIR))
	print("=================================================================")
	_begin_check(0)


func _process(_delta: float) -> bool:
	if not _active:
		return false

	var now_usec: int = Time.get_ticks_usec()
	var elapsed_usec: int = now_usec - _check_start_usec

	if elapsed_usec >= DURATION_USEC:
		_clock.update(_check_start_usec + DURATION_USEC)
		_clock.stop()
		_active = false
		_print_progress_line(30)
		_finalize_check(_current_idx)
		if _clock != null and _clock.pulse_triggered.is_connected(_on_pulse_triggered):
			_clock.pulse_triggered.disconnect(_on_pulse_triggered)
		_clock = null
		_router = null

		if _current_idx + 1 < CHECK_COUNT:
			_begin_check(_current_idx + 1)
			return false
		else:
			print("=================================================================")
			print("ALL 4 PRELIMINARY 30-SECOND PULSE CHECKS COMPLETE.")
			print("=================================================================")
			quit(0)
			return true

	_clock.update(now_usec)

	var elapsed_sec_int: int = int(elapsed_usec / 1000000)
	if elapsed_sec_int > _last_printed_sec and elapsed_sec_int < 30:
		_last_printed_sec = elapsed_sec_int
		_print_progress_line(elapsed_sec_int)

	return false


func _print_progress_line(sec_elapsed: int) -> void:
	var bar_width: int = 30
	var filled: int = clampi(sec_elapsed, 0, bar_width)
	var empty: int = bar_width - filled
	var bar: String = "#".repeat(filled) + "-".repeat(empty)
	var pct: int = int(round((float(filled) / float(bar_width)) * 100.0))
	var full_beat_pulses_so_far: int = mini(_logged_pulses.size(), _expected_pulses.size())
	print("  [Check %d/%d] [%s] %02d/30s (%3d%%) | full-beat pulses=%d/%d" % [
		_current_idx + 1,
		CHECK_COUNT,
		bar,
		sec_elapsed,
		pct,
		full_beat_pulses_so_far,
		_expected_pulses.size()
	])


func _on_pulse_triggered(b_idx: int, s_idx: int, d_cnt: int, ts_usec: int) -> void:
	var ev: Dictionary = _router.process_clock_pulse(_clock, b_idx, s_idx, d_cnt, ts_usec)
	_logged_pulses.append({
		"pulse_num": _logged_pulses.size() + 1,
		"beat_num": b_idx + 1,
		"bar_num": ev["bar_number"],
		"step_num": ev["step_index"] + 1,
		"sub_num": s_idx + 1,
		"div_count": d_cnt,
		"timestamp_usec": ts_usec,
		"rel_sec": float(ts_usec - _check_start_usec) / 1000000.0
	})


func _build_unique_configs() -> void:
	var bpms: Array[int] = []
	while bpms.size() < CHECK_COUNT:
		var candidate_bpm: int = _rng.randi_range(60, 120)
		if not bpms.has(candidate_bpm):
			bpms.append(candidate_bpm)

	var step_pool: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]
	var div_pool: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]
	_shuffle_int_array(step_pool)
	_shuffle_int_array(div_pool)

	_configs.clear()
	for i: int in range(CHECK_COUNT):
		_configs.append({
			"check_number": i + 1,
			"bpm": float(bpms[i]),
			"beats_per_bar": step_pool[i],
			"div": div_pool[i]
		})


func _shuffle_int_array(arr: Array[int]) -> void:
	for i: int in range(arr.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: int = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


func _begin_check(idx: int) -> void:
	_current_idx = idx
	_last_printed_sec = 0
	var cfg: Dictionary = _configs[idx]
	var bpm_val: float = cfg["bpm"]
	var beats_per_bar: int = cfg["beats_per_bar"]
	var div_val: int = cfg["div"]

	_clock = BeatClock.new()
	_clock.bpm = bpm_val
	_clock.div = div_val

	_router = ChainRouter.new()
	_router.bank_a.set_steps(beats_per_bar)
	_router.bank_a.set_div(div_val)
	_router.set_bank_b_enabled(false)

	_logged_pulses.clear()
	_expected_pulses.clear()

	_clock.pulse_triggered.connect(_on_pulse_triggered)
	_check_start_usec = Time.get_ticks_usec()

	var beat_dur_sec: float = 60.0 / bpm_val
	_expected_beats = int(floor(DURATION_SEC / beat_dur_sec))
	if float(_expected_beats + 1) * beat_dur_sec <= DURATION_SEC + 0.000001:
		_expected_beats += 1

	var beat_dur_usec: float = beat_dur_sec * 1000000.0
	for b: int in range(_expected_beats):
		var b_start_usec: int = _check_start_usec + int(round(float(b) * beat_dur_usec))
		for k: int in range(div_val):
			var sub_ts: int = b_start_usec + int(round((float(k) / float(div_val)) * beat_dur_usec))
			_expected_pulses.append({
				"beat_num": b + 1,
				"sub_num": k + 1,
				"timestamp_usec": sub_ts,
				"rel_sec": float(sub_ts - _check_start_usec) / 1000000.0
			})

	print("
[CHECK %d/4] BPM=%.0f | Beats/Bar=%d | DIV=%d | Expected Full Beats=%d | Full-Beat Pulses=%d" % [
		cfg["check_number"],
		bpm_val,
		beats_per_bar,
		div_val,
		_expected_beats,
		_expected_pulses.size()
	])

	_active = true
	_clock.start(_check_start_usec)
	_print_progress_line(0)


func _finalize_check(idx: int) -> void:
	var cfg: Dictionary = _configs[idx]
	var check_num: int = cfg["check_number"]
	var bpm_val: float = cfg["bpm"]
	var beats_per_bar: int = cfg["beats_per_bar"]
	var div_val: int = cfg["div"]
	var beat_dur_sec: float = 60.0 / bpm_val
	var beat_dur_usec: float = beat_dur_sec * 1000000.0

	var full_beat_pulses: Array[Dictionary] = []
	var partial_tail_pulses: Array[Dictionary] = []
	for p: Dictionary in _logged_pulses:
		if int(p["beat_num"]) <= _expected_beats:
			full_beat_pulses.append(p)
		else:
			partial_tail_pulses.append(p)

	var lines: PackedStringArray = PackedStringArray()
	lines.append("========================================================================")
	lines.append("LITERAL CLICK BAIT — PRELIMINARY REAL-TIME PULSE CHECK #%02d" % check_num)
	lines.append("========================================================================")
	lines.append("	Check Number            : %d of %d" % [check_num, CHECK_COUNT])
	lines.append("	Random BPM (60..120)    : %.0f BPM (beat duration = %.6f s)" % [bpm_val, beat_dur_sec])
	lines.append("	Random Beats/Bar (1..8) : %d beats" % beats_per_bar)
	lines.append("	Random DIV (1..8)       : %d subdivisions per beat" % div_val)
	lines.append("	Test Window             : %.2f seconds (%d usec)" % [DURATION_SEC, DURATION_USEC])
	lines.append("	Initiation Timestamp    : %d usec (t = 0.000000 s)" % _check_start_usec)
	lines.append("	Calculated Full Beats   : %d full beats fit inside 30.00 seconds" % _expected_beats)
	lines.append("	Calculated Full Pulses  : %d pulses (%d full beats x %d DIV)" % [_expected_pulses.size(), _expected_beats, div_val])
	lines.append("")

	lines.append("------------------------------------------------------------------------")
	lines.append("PRE-RUN CALCULATION TABLE — BEAT 1 (INIT & SUBDIVISIONS)")
	lines.append("------------------------------------------------------------------------")
	lines.append("	%-10s | %-18s | %-14s" % ["Subdivision", "Timestamp (usec)", "Offset (sec)"])
	lines.append("	-----------+--------------------+---------------")
	var beat1_start_usec: int = _check_start_usec
	for k: int in range(div_val):
		var sub_ts: int = beat1_start_usec + int(round((float(k) / float(div_val)) * beat_dur_usec))
		var label: String = "1 (INIT)" if k == 0 else str(k + 1)
		lines.append("	%-10s | %-18d | %.6f s" % [label, sub_ts, float(sub_ts - _check_start_usec) / 1000000.0])
	lines.append("")

	lines.append("------------------------------------------------------------------------")
	lines.append("PRE-RUN CALCULATION TABLE — FINAL FITTING BEAT (#%d) (INIT & SUBDIVISIONS)" % _expected_beats)
	lines.append("------------------------------------------------------------------------")
	lines.append("	%-10s | %-18s | %-14s" % ["Subdivision", "Timestamp (usec)", "Offset (sec)"])
	lines.append("	-----------+--------------------+---------------")
	var final_beat_idx: int = maxi(0, _expected_beats - 1)
	var final_beat_start_usec: int = _check_start_usec + int(round(float(final_beat_idx) * beat_dur_usec))
	for k: int in range(div_val):
		var sub_ts: int = final_beat_start_usec + int(round((float(k) / float(div_val)) * beat_dur_usec))
		var label: String = "1 (INIT)" if k == 0 else str(k + 1)
		lines.append("	%-10s | %-18d | %.6f s" % [label, sub_ts, float(sub_ts - _check_start_usec) / 1000000.0])
	lines.append("")

	lines.append("------------------------------------------------------------------------")
	lines.append("REAL-TIME ENGINE PULSE STREAM (FULL FITTING BEATS 1..%d)" % _expected_beats)
	lines.append("------------------------------------------------------------------------")
	lines.append("	%-6s | %-5s | %-4s | %-5s | %-18s | %-12s | %-10s" % [
		"Pulse", "Beat", "Bar", "Sub", "Actual (usec)", "Offset (s)", "Delta (us)"
	])
	lines.append("	-------+-------+------+-------+--------------------+--------------+-----------")

	var max_delta_usec: int = 0
	var count_to_compare: int = mini(_expected_pulses.size(), full_beat_pulses.size())

	for i: int in range(full_beat_pulses.size()):
		var actual: Dictionary = full_beat_pulses[i]
		var delta_us: int = 0
		if i < _expected_pulses.size():
			delta_us = int(actual["timestamp_usec"]) - int(_expected_pulses[i]["timestamp_usec"])
			if abs(delta_us) > max_delta_usec:
				max_delta_usec = abs(delta_us)
		lines.append("	#%-5d | %-5d | %-4d | %d/%-3d | %-18d | %10.6f s | %+6d us" % [
			actual["pulse_num"],
			actual["beat_num"],
			actual["bar_num"],
			actual["sub_num"],
			actual["div_count"],
			actual["timestamp_usec"],
			actual["rel_sec"],
			delta_us
		])

	if not partial_tail_pulses.is_empty():
		lines.append("")
		lines.append("	[Trailing partial beat pulses before 30.000000s cutoff: %d pulses in incomplete Beat #%d]" % [
			partial_tail_pulses.size(),
			_expected_beats + 1
		])

	lines.append("")
	lines.append("========================================================================")
	lines.append("VERIFICATION SUMMARY")
	lines.append("========================================================================")
	var count_match: bool = (full_beat_pulses.size() == _expected_pulses.size())
	var timing_match: bool = (max_delta_usec <= 2)
	var all_passed: bool = count_match and timing_match and (count_to_compare > 0)

	lines.append("	Expected Full-Beat Pulses : %d" % _expected_pulses.size())
	lines.append("	Actual Full-Beat Pulses   : %d" % full_beat_pulses.size())
	lines.append("	Trailing Partial Pulses   : %d" % partial_tail_pulses.size())
	lines.append("	Max Timestamp Delta       : %d usec (tolerance <= 2 usec)" % max_delta_usec)
	lines.append("	Result                    : %s" % ("PASS — Exact match with calculated schedule." if all_passed else "FAIL — Mismatch detected."))
	lines.append("========================================================================")

	var file_path: String = "%s/prelim_check_%02d.txt" % [OUTPUT_DIR, check_num]
	var out_file: FileAccess = FileAccess.open(file_path, FileAccess.WRITE)
	if out_file != null:
		out_file.store_string("
".join(lines) + "
")
		out_file.close()
		print("  [SAVED] %s -> %s (full_pulses=%d/%d, max_delta=%dus)" % [
			ProjectSettings.globalize_path(file_path),
			"PASS" if all_passed else "FAIL",
			full_beat_pulses.size(),
			_expected_pulses.size(),
			max_delta_usec
		])
	else:
		printerr("  [ERROR] Failed to write %s" % file_path)
