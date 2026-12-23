extends SceneTree
## Headless Exhaustive Simulated Matrix Sweep (192 Total 30s Runs in One Report):
##   Section 1: All 64 Bank-A-Only combinations (Steps 1..8 x DIV 1..8)
##   Section 2: All 64 Bank-B-Only combinations (Steps 1..8 x DIV 1..8)
##   Section 3: 64 Randomized Full A <-> B Chained Combos (A_steps, A_div, B_steps, B_div, BPM 60..120)
## Writes all 3 sections into user://pulse_checks/bank_a_matrix_30s.txt
##
## Run headless:
##   godot --headless --script res://tests/run_bank_a_matrix_sim.gd

const SIM_DURATION_SEC: float = 30.0
const SIM_DURATION_USEC: int = 30000000
const SIM_STEP_USEC: int = 1000 # 1ms simulated tick resolution
const OUTPUT_PATH: String = "user://pulse_checks/bank_a_matrix_30s.txt"

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _logged_events: Array[Dictionary] = []


func _init() -> void:
	_rng.randomize()
	DirAccess.make_dir_recursive_absolute("user://pulse_checks")

	var report_lines: PackedStringArray = PackedStringArray()
	report_lines.append("================================================================================")
	report_lines.append("LITERAL CLICK BAIT — EXHAUSTIVE 30s SIMULATED MATRIX (192 TOTAL RUNS)")
	report_lines.append("  Part 1: Bank A Only (8x8 = 64 combinations)")
	report_lines.append("  Part 2: Bank B Only (8x8 = 64 combinations)")
	report_lines.append("  Part 3: Randomized Full A <-> B Chained Combos (64 runs)")
	report_lines.append("================================================================================")
	report_lines.append("")

	# -------------------------------------------------------------------------
	# PART 1: BANK A ONLY (64 COMBINATIONS)
	# -------------------------------------------------------------------------
	var a_passed: int = 0
	var a_failed: int = 0
	var a_max_delta: int = 0
	var a_total_pulses: int = 0

	report_lines.append("--------------------------------------------------------------------------------")
	report_lines.append("PART 1: BANK-A-ONLY 30s SIMULATED MATRIX (8x8 = 64)")
	report_lines.append("--------------------------------------------------------------------------------")
	report_lines.append("	%-4s | %-6s | %-5s | %-4s | %-10s | %-11s | %-10s | %-6s" % [
		"Case", "BPM", "Steps", "DIV", "FullBeats", "Pulses(A/E)", "MaxDelta", "Status"
	])
	report_lines.append("	-----+--------+-------+------+------------+-------------+------------+-------")

	var case_num: int = 0
	for steps_val: int in range(1, 9):
		for div_val: int in range(1, 9):
			case_num += 1
			var bpm_val: float = float(_rng.randi_range(60, 120))
			var res: Dictionary = _simulate_single_bank_case("A", bpm_val, steps_val, div_val)
			a_total_pulses += int(res["actual_full_pulses"])
			a_max_delta = maxi(a_max_delta, int(res["max_delta_usec"]))
			if bool(res["passed"]):
				a_passed += 1
			else:
				a_failed += 1
			report_lines.append("	#%02d  | %6.1f | %-5d | %-4d | %-10d | %5d/%-5d | %+6d us  | %s" % [
				case_num,
				bpm_val,
				steps_val,
				div_val,
				int(res["expected_full_beats"]),
				int(res["actual_full_pulses"]),
				int(res["expected_full_pulses"]),
				int(res["max_delta_usec"]),
				"PASS" if bool(res["passed"]) else "FAIL"
			])
			if not bool(res["passed"]):
				report_lines.append("	     -> ERROR: %s" % str(res["error"]))

	report_lines.append("")

	# -------------------------------------------------------------------------
	# PART 2: BANK B ONLY (64 COMBINATIONS)
	# -------------------------------------------------------------------------
	var b_passed: int = 0
	var b_failed: int = 0
	var b_max_delta: int = 0
	var b_total_pulses: int = 0

	report_lines.append("--------------------------------------------------------------------------------")
	report_lines.append("PART 2: BANK-B-ONLY 30s SIMULATED MATRIX (8x8 = 64)")
	report_lines.append("--------------------------------------------------------------------------------")
	report_lines.append("	%-4s | %-6s | %-5s | %-4s | %-10s | %-11s | %-10s | %-6s" % [
		"Case", "BPM", "Steps", "DIV", "FullBeats", "Pulses(A/E)", "MaxDelta", "Status"
	])
	report_lines.append("	-----+--------+-------+------+------------+-------------+------------+-------")

	case_num = 0
	for steps_val: int in range(1, 9):
		for div_val: int in range(1, 9):
			case_num += 1
			var bpm_val: float = float(_rng.randi_range(60, 120))
			var res: Dictionary = _simulate_single_bank_case("B", bpm_val, steps_val, div_val)
			b_total_pulses += int(res["actual_full_pulses"])
			b_max_delta = maxi(b_max_delta, int(res["max_delta_usec"]))
			if bool(res["passed"]):
				b_passed += 1
			else:
				b_failed += 1
			report_lines.append("	#%02d  | %6.1f | %-5d | %-4d | %-10d | %5d/%-5d | %+6d us  | %s" % [
				case_num,
				bpm_val,
				steps_val,
				div_val,
				int(res["expected_full_beats"]),
				int(res["actual_full_pulses"]),
				int(res["expected_full_pulses"]),
				int(res["max_delta_usec"]),
				"PASS" if bool(res["passed"]) else "FAIL"
			])
			if not bool(res["passed"]):
				report_lines.append("	     -> ERROR: %s" % str(res["error"]))

	report_lines.append("")

	# -------------------------------------------------------------------------
	# PART 3: 64 RANDOMIZED FULL A <-> B CHAINED COMBOS
	# -------------------------------------------------------------------------
	var ab_passed: int = 0
	var ab_failed: int = 0
	var ab_max_delta: int = 0
	var ab_total_pulses: int = 0

	report_lines.append("--------------------------------------------------------------------------------")
	report_lines.append("PART 3: 64 RANDOMIZED FULL A <-> B CHAINED COMBOS (30s EACH)")
	report_lines.append("--------------------------------------------------------------------------------")
	report_lines.append("	%-4s | %-6s | %-9s | %-9s | %-9s | %-11s | %-10s | %-6s" % [
		"Run", "BPM", "Bank A", "Bank B", "FullBeats", "Pulses(A/E)", "MaxDelta", "Status"
	])
	report_lines.append("	-----+--------+-----------+-----------+-----------+-------------+------------+-------")

	for run_idx: int in range(1, 65):
		var bpm_val: float = float(_rng.randi_range(60, 120))
		var a_steps: int = _rng.randi_range(1, 8)
		var a_div: int = _rng.randi_range(1, 8)
		var b_steps: int = _rng.randi_range(1, 8)
		var b_div: int = _rng.randi_range(1, 8)

		var res: Dictionary = _simulate_ab_chained_case(bpm_val, a_steps, a_div, b_steps, b_div)
		ab_total_pulses += int(res["actual_full_pulses"])
		ab_max_delta = maxi(ab_max_delta, int(res["max_delta_usec"]))
		if bool(res["passed"]):
			ab_passed += 1
		else:
			ab_failed += 1

		report_lines.append("	#%02d  | %6.1f | %d stp/%d d | %d stp/%d d | %-9d | %5d/%-5d | %+6d us  | %s" % [
			run_idx,
			bpm_val,
			a_steps,
			a_div,
			b_steps,
			b_div,
			int(res["expected_full_beats"]),
			int(res["actual_full_pulses"]),
			int(res["expected_full_pulses"]),
			int(res["max_delta_usec"]),
			"PASS" if bool(res["passed"]) else "FAIL"
		])
		if not bool(res["passed"]):
			report_lines.append("	     -> ERROR: %s" % str(res["error"]))

	report_lines.append("")
	report_lines.append("================================================================================")
	report_lines.append("GRAND VERIFICATION SUMMARY (ALL 3 MATRICES)")
	report_lines.append("================================================================================")
	var total_passed: int = a_passed + b_passed + ab_passed
	var total_failed: int = a_failed + b_failed + ab_failed
	var total_pulses_all: int = a_total_pulses + b_total_pulses + ab_total_pulses
	var global_max_delta: int = maxi(a_max_delta, maxi(b_max_delta, ab_max_delta))

	report_lines.append("	Part 1 (Bank A Only 8x8)     : %d/64 passed | pulses=%d | max_delta=%d us" % [a_passed, a_total_pulses, a_max_delta])
	report_lines.append("	Part 2 (Bank B Only 8x8)     : %d/64 passed | pulses=%d | max_delta=%d us" % [b_passed, b_total_pulses, b_max_delta])
	report_lines.append("	Part 3 (Random A<->B 64 runs): %d/64 passed | pulses=%d | max_delta=%d us" % [ab_passed, ab_total_pulses, ab_max_delta])
	report_lines.append("	Total Simulated Runs         : %d/192 passed (%d failed)" % [total_passed, total_failed])
	report_lines.append("	Total Simulated Pulses       : %d pulses across 5,760.0 simulated seconds" % total_pulses_all)
	report_lines.append("	Global Max Timing Delta      : %d usec (tolerance <= 1 usec)" % global_max_delta)
	report_lines.append("	Overall Result               : %s" % ("PASS — All 192 simulated runs verified." if total_failed == 0 else "FAIL — Mismatch detected."))
	report_lines.append("================================================================================")

	var file: FileAccess = FileAccess.open(OUTPUT_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string("
".join(report_lines) + "
")
		file.close()

	print("=================================================================")
	print("192-RUN SIMULATED MATRIX COMPLETE (A-ONLY + B-ONLY + RANDOM A<->B)")
	print("Passed: %d/192 | Total Pulses: %d | Global Max Delta: %d us" % [
		total_passed, total_pulses_all, global_max_delta
	])
	print("Report saved to: %s" % ProjectSettings.globalize_path(OUTPUT_PATH))
	print("=================================================================")
	quit(0 if total_failed == 0 else 1)


func _simulate_single_bank_case(target_bank: String, bpm_val: float, steps_val: int, div_val: int) -> Dictionary:
	var clock: BeatClock = BeatClock.new()
	clock.bpm = bpm_val
	clock.div = div_val

	var router: ChainRouter = ChainRouter.new()
	if target_bank == "A":
		router.bank_a.set_steps(steps_val)
		router.bank_a.set_div(div_val)
		router.set_bank_b_enabled(false)
		router.active_bank_id = "A"
	else:
		# Isolate Bank B only by disabling Bank A routing and locking active_bank_id = "B"
		router.bank_a.enabled = false
		router.bank_b.enabled = true
		router.bank_b.set_steps(steps_val)
		router.bank_b.set_div(div_val)
		router.active_bank_id = "B"

	_logged_events.clear()
	var start_usec: int = 1000000

	var cb: Callable = func(b_idx: int, s_idx: int, d_cnt: int, ts_usec: int) -> void:
		var ev: Dictionary = router.process_clock_pulse(clock, b_idx, s_idx, d_cnt, ts_usec)
		_logged_events.append({
			"beat_idx": b_idx,
			"sub_idx": s_idx,
			"bank_id": ev["bank_id"],
			"bar_num": ev["bar_number"],
			"step_idx": ev["step_index"],
			"flat_top": ev["flat_top"],
			"timestamp_usec": ts_usec
		})

	clock.pulse_triggered.connect(cb)
	clock.start(start_usec)

	var t: int = start_usec + SIM_STEP_USEC
	var end_usec: int = start_usec + SIM_DURATION_USEC
	while t <= end_usec:
		clock.update(t)
		t += SIM_STEP_USEC
	clock.stop()
	clock.pulse_triggered.disconnect(cb)

	var beat_dur_sec: float = 60.0 / bpm_val
	var expected_full_beats: int = int(floor(SIM_DURATION_SEC / beat_dur_sec))
	if float(expected_full_beats + 1) * beat_dur_sec <= SIM_DURATION_SEC + 0.000001:
		expected_full_beats += 1
	var expected_full_pulses: int = expected_full_beats * div_val

	var full_events: Array[Dictionary] = []
	for ev: Dictionary in _logged_events:
		if int(ev["beat_idx"]) < expected_full_beats:
			full_events.append(ev)

	var max_delta_usec: int = 0
	var error_msg: String = ""
	var beat_dur_usec: float = beat_dur_sec * 1000000.0
	var expected_flat_top: bool = (target_bank == "B")

	if full_events.size() != expected_full_pulses:
		error_msg = "Pulse count mismatch: expected %d, got %d" % [expected_full_pulses, full_events.size()]
	else:
		for i: int in range(full_events.size()):
			var ev: Dictionary = full_events[i]
			var b: int = i / div_val
			var k: int = i % div_val
			var expected_ts: int = start_usec + int(round((float(b) + float(k) / float(div_val)) * beat_dur_usec))
			var delta_us: int = abs(int(ev["timestamp_usec"]) - expected_ts)
			max_delta_usec = maxi(max_delta_usec, delta_us)

			var expected_bar: int = (b / steps_val) + 1
			var expected_step: int = b % steps_val
			if str(ev["bank_id"]) != target_bank or bool(ev["flat_top"]) != expected_flat_top:
				error_msg = "Bank identity/orientation mismatch at pulse %d (got bank=%s flat_top=%s)" % [
					i, str(ev["bank_id"]), str(ev["flat_top"])
				]
				break
			if int(ev["bar_num"]) != expected_bar or int(ev["step_idx"]) != expected_step:
				error_msg = "Routing mismatch at pulse %d: expected bar=%d step=%d, got bar=%d step=%d" % [
					i, expected_bar, expected_step, int(ev["bar_num"]), int(ev["step_idx"])
				]
				break

	var passed: bool = (error_msg == "") and (max_delta_usec <= 1) and (expected_full_pulses > 0)
	if not passed and error_msg == "":
		error_msg = "Max timing delta %d us exceeded 1 us" % max_delta_usec

	return {
		"passed": passed,
		"expected_full_beats": expected_full_beats,
		"expected_full_pulses": expected_full_pulses,
		"actual_full_pulses": full_events.size(),
		"max_delta_usec": max_delta_usec,
		"error": error_msg
	}


func _simulate_ab_chained_case(bpm_val: float, a_steps: int, a_div: int, b_steps: int, b_div: int) -> Dictionary:
	var clock: BeatClock = BeatClock.new()
	clock.bpm = bpm_val
	clock.div = a_div

	var router: ChainRouter = ChainRouter.new()
	router.bank_a.enabled = true
	router.bank_a.set_steps(a_steps)
	router.bank_a.set_div(a_div)
	router.bank_b.enabled = true
	router.bank_b.set_steps(b_steps)
	router.bank_b.set_div(b_div)
	router.reset()

	_logged_events.clear()
	var start_usec: int = 1000000

	var cb: Callable = func(b_idx: int, s_idx: int, d_cnt: int, ts_usec: int) -> void:
		var ev: Dictionary = router.process_clock_pulse(clock, b_idx, s_idx, d_cnt, ts_usec)
		_logged_events.append({
			"beat_idx": b_idx,
			"sub_idx": s_idx,
			"bank_id": ev["bank_id"],
			"bar_num": ev["bar_number"],
			"step_idx": ev["step_index"],
			"div_count": ev["div_count"],
			"flat_top": ev["flat_top"],
			"timestamp_usec": ts_usec
		})

	clock.pulse_triggered.connect(cb)
	clock.start(start_usec)

	var t: int = start_usec + SIM_STEP_USEC
	var end_usec: int = start_usec + SIM_DURATION_USEC
	while t <= end_usec:
		clock.update(t)
		t += SIM_STEP_USEC
	clock.stop()
	clock.pulse_triggered.disconnect(cb)

	var beat_dur_sec: float = 60.0 / bpm_val
	var expected_full_beats: int = int(floor(SIM_DURATION_SEC / beat_dur_sec))
	if float(expected_full_beats + 1) * beat_dur_sec <= SIM_DURATION_SEC + 0.000001:
		expected_full_beats += 1

	# Build exact expected alternating A <-> B pulse schedule across expected_full_beats
	var expected_schedule: Array[Dictionary] = []
	var beat_dur_usec: float = beat_dur_sec * 1000000.0
	var cycle_beats: int = a_steps + b_steps

	for b: int in range(expected_full_beats):
		var cycle_idx: int = b / cycle_beats
		var pos_in_cycle: int = b % cycle_beats
		var is_bank_a: bool = (pos_in_cycle < a_steps)
		var exp_bank: String = "A" if is_bank_a else "B"
		var exp_bar: int = (cycle_idx * 2) + (1 if is_bank_a else 2)
		var exp_step: int = pos_in_cycle if is_bank_a else (pos_in_cycle - a_steps)
		var exp_div: int = a_div if is_bank_a else b_div
		var exp_flat_top: bool = not is_bank_a

		for k: int in range(exp_div):
			var exp_ts: int = start_usec + int(round((float(b) + float(k) / float(exp_div)) * beat_dur_usec))
			expected_schedule.append({
				"bank_id": exp_bank,
				"bar_num": exp_bar,
				"step_idx": exp_step,
				"sub_idx": k,
				"div_count": exp_div,
				"flat_top": exp_flat_top,
				"timestamp_usec": exp_ts
			})

	var full_events: Array[Dictionary] = []
	for ev: Dictionary in _logged_events:
		if int(ev["beat_idx"]) < expected_full_beats:
			full_events.append(ev)

	var max_delta_usec: int = 0
	var error_msg: String = ""

	if full_events.size() != expected_schedule.size():
		error_msg = "Chained pulse count mismatch: expected %d, got %d" % [expected_schedule.size(), full_events.size()]
	else:
		for i: int in range(full_events.size()):
			var actual: Dictionary = full_events[i]
			var exp: Dictionary = expected_schedule[i]
			var delta_us: int = abs(int(actual["timestamp_usec"]) - int(exp["timestamp_usec"]))
			max_delta_usec = maxi(max_delta_usec, delta_us)

			if str(actual["bank_id"]) != str(exp["bank_id"]) 				or int(actual["bar_num"]) != int(exp["bar_num"]) 				or int(actual["step_idx"]) != int(exp["step_idx"]) 				or int(actual["sub_idx"]) != int(exp["sub_idx"]) 				or int(actual["div_count"]) != int(exp["div_count"]) 				or bool(actual["flat_top"]) != bool(exp["flat_top"]):
				error_msg = "Chained state mismatch at pulse %d: expected %s, got %s" % [i, str(exp), str(actual)]
				break

	var passed: bool = (error_msg == "") and (max_delta_usec <= 1) and (expected_schedule.size() > 0)
	if not passed and error_msg == "":
		error_msg = "Max timing delta %d us exceeded 1 us" % max_delta_usec

	return {
		"passed": passed,
		"expected_full_beats": expected_full_beats,
		"expected_full_pulses": expected_schedule.size(),
		"actual_full_pulses": full_events.size(),
		"max_delta_usec": max_delta_usec,
		"error": error_msg
	}
