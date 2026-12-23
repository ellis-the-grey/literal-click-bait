extends SceneTree
## Headless Extreme Endurance Simulated Stress Test (8 Long-Duration A <-> B Runs):
##   - 2 runs @ 1 hour  (3,600s simulated)
##   - 2 runs @ 2 hours (7,200s simulated)
##   - 2 runs @ 4 hours (14,400s simulated)
##   - 2 runs @ 8 hours (28,800s simulated)
## Randomizes BPM (20..420), Bank A steps (1..8), Bank A DIV (1..8),
## Bank B steps (1..8), and Bank B DIV (1..8) for every run.
## Writes summary report to user://pulse_checks/extreme_ab_endurance_sim.txt
##
## Run headless:
##   godot --headless --script res://tests/run_extreme_sim_endurance.gd

const OUTPUT_PATH: String = "user://pulse_checks/extreme_ab_endurance_sim.txt"
const DURATIONS_HOURS: Array[int] = [1, 1, 2, 2, 4, 4, 8, 8]

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()
	DirAccess.make_dir_recursive_absolute("user://pulse_checks")

	var report_lines: PackedStringArray = PackedStringArray()
	report_lines.append("================================================================================")
	report_lines.append("LITERAL CLICK BAIT — EXTREME LONG-DURATION A <-> B ENDURANCE SIM (8 RUNS)")
	report_lines.append("  2x 1-Hour | 2x 2-Hour | 2x 4-Hour | 2x 8-Hour (30.0 Hours Total Simulated)")
	report_lines.append("================================================================================")
	report_lines.append("	%-4s | %-6s | %-6s | %-9s | %-9s | %-10s | %-13s | %-10s | %-6s" % [
		"Run", "Dur", "BPM", "Bank A", "Bank B", "FullBeats", "Pulses(A/E)", "MaxDelta", "Status"
	])
	report_lines.append("	-----+--------+--------+-----------+-----------+------------+---------------+------------+-------")

	print("=================================================================")
	print("LITERAL CLICK BAIT — EXTREME A <-> B ENDURANCE SIM (30 SIM HOURS)")
	print("=================================================================")

	var passed_runs: int = 0
	var failed_runs: int = 0
	var total_pulses_all: int = 0
	var global_max_delta: int = 0
	var wall_start_msec: int = Time.get_ticks_msec()

	for idx: int in range(DURATIONS_HOURS.size()):
		var run_num: int = idx + 1
		var hours: int = DURATIONS_HOURS[idx]
		var duration_sec: float = float(hours) * 3600.0
		var bpm_val: float = float(_rng.randi_range(20, 420))
		var a_steps: int = _rng.randi_range(1, 8)
		var a_div: int = _rng.randi_range(1, 8)
		var b_steps: int = _rng.randi_range(1, 8)
		var b_div: int = _rng.randi_range(1, 8)

		print("[RUN %d/8] Simulating %dh (%ds) -> BPM=%.0f | A=%d/%d | B=%d/%d ..." % [
			run_num, hours, int(duration_sec), bpm_val, a_steps, a_div, b_steps, b_div
		])

		var res: Dictionary = _simulate_endurance_run(duration_sec, bpm_val, a_steps, a_div, b_steps, b_div)
		total_pulses_all += int(res["actual_full_pulses"])
		global_max_delta = maxi(global_max_delta, int(res["max_delta_usec"]))

		var ok: bool = bool(res["passed"])
		if ok:
			passed_runs += 1
		else:
			failed_runs += 1

		var line: String = "	#%02d  | %4dh  | %6.1f | %d stp/%d d | %d stp/%d d | %-10d | %6d/%-6d | %+6d us  | %s" % [
			run_num,
			hours,
			bpm_val,
			a_steps,
			a_div,
			b_steps,
			b_div,
			int(res["expected_full_beats"]),
			int(res["actual_full_pulses"]),
			int(res["expected_full_pulses"]),
			int(res["max_delta_usec"]),
			"PASS" if ok else "FAIL"
		]
		report_lines.append(line)
		print("  -> %s | pulses=%d/%d | max_delta=%d us" % [
			"PASS" if ok else "FAIL",
			int(res["actual_full_pulses"]),
			int(res["expected_full_pulses"]),
			int(res["max_delta_usec"])
		])
		if not ok:
			report_lines.append("	     -> ERROR: %s" % str(res["error"]))
			printerr("  -> ERROR: %s" % str(res["error"]))

	var wall_elapsed_sec: float = float(Time.get_ticks_msec() - wall_start_msec) / 1000.0
	report_lines.append("")
	report_lines.append("================================================================================")
	report_lines.append("EXTREME ENDURANCE VERIFICATION SUMMARY")
	report_lines.append("================================================================================")
	report_lines.append("	Runs Completed           : %d/8 passed (%d failed)" % [passed_runs, failed_runs])
	report_lines.append("	Total Simulated Span     : 30.0 hours (108,000.0 seconds)")
	report_lines.append("	Total Verified Pulses    : %d pulses" % total_pulses_all)
	report_lines.append("	Global Max Timing Delta  : %d usec (tolerance <= 1 usec)" % global_max_delta)
	report_lines.append("	Wall-Clock Execution     : %.2f seconds" % wall_elapsed_sec)
	report_lines.append("	Overall Result           : %s" % ("PASS — Zero drift across 1h/2h/4h/8h runs." if failed_runs == 0 else "FAIL — Mismatch detected."))
	report_lines.append("================================================================================")

	var out_file: FileAccess = FileAccess.open(OUTPUT_PATH, FileAccess.WRITE)
	if out_file != null:
		out_file.store_string("\n".join(report_lines) + "\n")
		out_file.close()

	print("=================================================================")
	print("EXTREME ENDURANCE SIM COMPLETE: %d/8 PASSED in %.2fs" % [passed_runs, wall_elapsed_sec])
	print("Report saved to: %s" % ProjectSettings.globalize_path(OUTPUT_PATH))
	print("=================================================================")
	quit(0 if failed_runs == 0 else 1)


func _simulate_endurance_run(duration_sec: float, bpm_val: float, a_steps: int, a_div: int, b_steps: int, b_div: int) -> Dictionary:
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

	var beat_dur_sec: float = 60.0 / bpm_val
	var beat_dur_usec: float = beat_dur_sec * 1000000.0
	var expected_full_beats: int = int(floor(duration_sec / beat_dur_sec))
	if float(expected_full_beats + 1) * beat_dur_sec <= duration_sec + 0.000001:
		expected_full_beats += 1

	var cycle_beats: int = a_steps + b_steps
	var full_cycles: int = expected_full_beats / cycle_beats
	var rem_beats: int = expected_full_beats % cycle_beats
	var rem_a: int = mini(rem_beats, a_steps)
	var rem_b: int = maxi(0, rem_beats - a_steps)
	var expected_full_pulses: int = full_cycles * (a_steps * a_div + b_steps * b_div) + (rem_a * a_div) + (rem_b * b_div)

	var start_usec: int = 1000000
	var duration_usec: int = int(round(duration_sec * 1000000.0))

	# O(1) streaming verification state (handles hundreds of thousands of pulses without array bloat)
	var state: Dictionary = {
		"pulse_idx": 0,
		"full_pulses": 0,
		"max_delta_usec": 0,
		"error": ""
	}

	var cb: Callable = func(b_idx: int, s_idx: int, d_cnt: int, ts_usec: int) -> void:
		var ev: Dictionary = router.process_clock_pulse(clock, b_idx, s_idx, d_cnt, ts_usec)
		if b_idx >= expected_full_beats:
			return
		if state["error"] != "":
			return

		var cycle_idx: int = b_idx / cycle_beats
		var pos_in_cycle: int = b_idx % cycle_beats
		var is_bank_a: bool = (pos_in_cycle < a_steps)
		var exp_bank: String = "A" if is_bank_a else "B"
		var exp_bar: int = (cycle_idx * 2) + (1 if is_bank_a else 2)
		var exp_step: int = pos_in_cycle if is_bank_a else (pos_in_cycle - a_steps)
		var exp_div: int = a_div if is_bank_a else b_div
		var exp_flat_top: bool = not is_bank_a
		var exp_ts: int = start_usec + int(round((float(b_idx) + float(s_idx) / float(exp_div)) * beat_dur_usec))

		var delta_us: int = abs(ts_usec - exp_ts)
		state["max_delta_usec"] = maxi(int(state["max_delta_usec"]), delta_us)
		state["full_pulses"] = int(state["full_pulses"]) + 1

		if str(ev["bank_id"]) != exp_bank 			or int(ev["bar_number"]) != exp_bar 			or int(ev["step_index"]) != exp_step 			or int(ev["sub_index"]) != s_idx 			or int(ev["div_count"]) != exp_div 			or bool(ev["flat_top"]) != exp_flat_top:
			state["error"] = "Routing mismatch at beat=%d sub=%d (got bank=%s bar=%d step=%d div=%d)" % [
				b_idx, s_idx, str(ev["bank_id"]), int(ev["bar_number"]), int(ev["step_index"]), int(ev["div_count"])
			]

	clock.pulse_triggered.connect(cb)
	clock.start(start_usec)

	# Step at ~half the shortest possible subdivision interval so every pulse fires naturally in order
	var min_div_usec: float = beat_dur_usec / float(maxi(a_div, b_div))
	var step_usec: int = clampi(int(floor(min_div_usec * 0.45)), 500, 10000)

	var t: int = start_usec + step_usec
	var end_usec: int = start_usec + duration_usec
	while t <= end_usec:
		clock.update(t)
		t += step_usec
	clock.update(end_usec)
	clock.stop()
	clock.pulse_triggered.disconnect(cb)

	var error_msg: String = str(state["error"])
	var actual_full: int = int(state["full_pulses"])
	var max_delta: int = int(state["max_delta_usec"])

	if error_msg == "" and actual_full != expected_full_pulses:
		error_msg = "Pulse count mismatch: expected %d, got %d" % [expected_full_pulses, actual_full]
	if error_msg == "" and max_delta > 1:
		error_msg = "Max timing delta %d us exceeded 1 us" % max_delta

	return {
		"passed": (error_msg == "") and (actual_full > 0),
		"expected_full_beats": expected_full_beats,
		"expected_full_pulses": expected_full_pulses,
		"actual_full_pulses": actual_full,
		"max_delta_usec": max_delta,
		"error": error_msg
	}
