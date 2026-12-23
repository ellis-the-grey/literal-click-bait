extends SceneTree
## Headless unit test for BankState & ChainRouter (1..8 steps, 1..8 DIV, Bank A/B, center pan default).
## Run: godot --headless --script res://tests/test_chain_router.gd

var _events: Array[Dictionary] = []
var _router: ChainRouter
var _clock: BeatClock


func _init() -> void:
	var passed: int = 0
	var failed: int = 0

	_router = ChainRouter.new()

	# Verify default center pan = 0.0 on both banks
	if is_zero_approx(_router.bank_a.downbeat_pan) and is_zero_approx(_router.bank_a.div_pan) 		and is_zero_approx(_router.bank_b.downbeat_pan) and is_zero_approx(_router.bank_b.div_pan):
		passed += 1
	else:
		failed += 1
		printerr("[FAIL] Default pan should be 0.0 center on Bank A and Bank B")

	# Verify 1..8 step clamping
	_router.bank_a.set_steps(1)
	if _router.bank_a.steps == 1:
		passed += 1
	else:
		failed += 1
		printerr("[FAIL] Expected 1 step minimum")

	_router.bank_a.set_steps(12)
	if _router.bank_a.steps == 8:
		passed += 1
	else:
		failed += 1
		printerr("[FAIL] Expected 8 step maximum")

	# Verify Bank A (2 steps, DIV 2) -> Bank B (3 steps, DIV 1) chaining & step muting
	_router.bank_a.set_steps(2)
	_router.bank_a.set_div(2)
	# Step 1 starts at SOUND_B; one cycle moves it SOUND_B -> OFF (muted)
	_router.bank_a.cycle_step_audio(1)

	_router.bank_b.set_steps(3)
	_router.bank_b.set_div(1)
	_router.set_bank_b_enabled(true)

	_clock = BeatClock.new()
	_clock.bpm = 120.0
	_clock.div = 2
	_clock.pulse_triggered.connect(_on_pulse)

	_clock.start(0)
	for ms: int in range(1, 2501):
		_clock.update(ms * 1000)

	# Bank A has 2 beats * 2 DIV = 4 events (indices 0..3), Bank B has 3 beats * 1 DIV = 3 events (indices 4..6)
	if _events.size() >= 7:
		var step2_muted: bool = (not _events[2]["audible"]) and (not _events[3]["audible"])
		var switched_to_b: bool = (_events[4]["bank_id"] == "B") and (_events[4]["flat_top"] == true)
		if step2_muted and switched_to_b:
			passed += 1
		else:
			failed += 1
			printerr("[FAIL] Muted step gating or Bank B switch mismatch (ev2=%s, ev4=%s)" % [str(_events[2]), str(_events[4])])
	else:
		failed += 1
		printerr("[FAIL] Expected at least 7 routed events, got %d" % _events.size())

	_clock.pulse_triggered.disconnect(_on_pulse)
	_events.clear()
	_clock = null
	_router = null

	print("[SUMMARY] test_chain_router: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)


func _on_pulse(b: int, s: int, d: int, ts: int) -> void:
	_events.append(_router.process_clock_pulse(_clock, b, s, d, ts))
