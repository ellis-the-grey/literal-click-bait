extends SceneTree
## Headless unit test for BeatClock (PPQ-free continuous microsecond phase math).
## Run: godot --headless --script res://tests/test_beat_clock.gd

var _emitted: Array[int] = []


func _init() -> void:
	var passed: int = 0
	var failed: int = 0

	# Test 1: Exact subdivision timestamps across DIV 1..8 at 120 BPM (500,000 us/beat)
	var clock: BeatClock = BeatClock.new()
	clock.bpm = 120.0
	for d: int in range(1, 9):
		var expected_step_us: float = 500000.0 / float(d)
		for k: int in range(d):
			var ts: int = clock.get_sub_timestamp_usec(1000000, k, d)
			var expected_ts: int = 1000000 + int(round(float(k) * expected_step_us))
			if ts == expected_ts:
				passed += 1
			else:
				failed += 1
				printerr("[FAIL] DIV=%d k=%d expected=%d got=%d" % [d, k, expected_ts, ts])

	# Test 2: Zero cumulative drift over 60 seconds at 137 BPM, DIV 7
	var drift_clock: BeatClock = BeatClock.new()
	drift_clock.bpm = 137.0
	drift_clock.div = 7
	var start_us: int = 5000000
	_emitted.clear()
	drift_clock.pulse_triggered.connect(_on_drift_pulse)
	drift_clock.start(start_us)

	var step_us: int = 1000
	var end_us: int = start_us + 60000000
	var t: int = start_us
	while t <= end_us:
		drift_clock.update(t)
		t += step_us

	var beat_dur_us: float = (60.0 / 137.0) * 1000000.0
	var max_err_us: int = 0
	for idx: int in range(_emitted.size()):
		var b: int = idx / 7
		var k: int = idx % 7
		var expected: int = start_us + int(round((float(b) + float(k) / 7.0) * beat_dur_us))
		var err: int = abs(_emitted[idx] - expected)
		if err > max_err_us:
			max_err_us = err

	drift_clock.pulse_triggered.disconnect(_on_drift_pulse)

	if max_err_us <= 1:
		passed += 1
		print("[PASS] 60s drift check (137 BPM, DIV 7): max_err=%d us across %d pulses" % [max_err_us, _emitted.size()])
	else:
		failed += 1
		printerr("[FAIL] 60s drift exceeded 1 us: max_err=%d us" % max_err_us)

	print("[SUMMARY] test_beat_clock: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)


func _on_drift_pulse(_b: int, _s: int, _d: int, ts: int) -> void:
	_emitted.append(ts)
