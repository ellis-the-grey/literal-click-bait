class_name ChainRouter
extends RefCounted
## Routes BeatClock pulse events across Bank A and optional Bank B chaining.
## Emits resolved audio/visual trigger events with per-bank voice IDs,
## stereo pan values, muted-step gating, and active polygon orientation.

signal routed_pulse(event_data: Dictionary)
signal bank_switched(new_bank_id: String, bar_number: int)

var bank_a: BankState
var bank_b: BankState

var active_bank_id: String = "A"
var bar_index: int = 0
var _bank_step_cursor: int = 0


func _init(p_bank_a: BankState = null, p_bank_b: BankState = null) -> void:
	bank_a = p_bank_a if p_bank_a != null else BankState.new("A", true, false)
	bank_b = p_bank_b if p_bank_b != null else BankState.new("B", false, true)


func reset() -> void:
	active_bank_id = "A" if bank_a.enabled else "B"
	bar_index = 0
	_bank_step_cursor = 0


func get_active_bank() -> BankState:
	if active_bank_id == "B" and bank_b.enabled:
		return bank_b
	if bank_a.enabled:
		return bank_a
	return bank_b


func set_bank_b_enabled(is_enabled: bool) -> void:
	bank_b.enabled = is_enabled
	if not is_enabled and active_bank_id == "B":
		active_bank_id = "A"
		_bank_step_cursor = 0


func process_clock_pulse(clock: BeatClock, _beat_idx: int, sub_idx: int, _div_count: int, ts_usec: int) -> Dictionary:
	# Advance step cursor when a new beat (sub_idx == 0) arrives
	if sub_idx == 0:
		if _bank_step_cursor >= get_active_bank().steps:
			_advance_to_next_bar(clock)

	var bank: BankState = get_active_bank()
	var step_idx: int = clampi(_bank_step_cursor, 0, bank.steps - 1)
	var audio_slot: int = bank.get_step_audio(step_idx)
	var vis_on: bool = bank.get_step_vis(step_idx)

	# Muted steps gate both beat and subdivision audio
	var voice_id: String = bank.resolve_voice_id(step_idx, sub_idx)
	var audible: bool = (audio_slot != BankState.VoiceSlot.OFF) and (voice_id != "")
	var pan: float = bank.resolve_pan(sub_idx)

	var event_data: Dictionary = {
		"bank_id": bank.bank_id,
		"bar_number": bar_index + 1,
		"step_index": step_idx,
		"step_count": bank.steps,
		"sub_index": sub_idx,
		"div_count": bank.div,
		"audible": audible,
		"vis_on": vis_on,
		"voice_id": voice_id,
		"pan": pan,
		"flat_top": bank.flat_top,
		"timestamp_usec": ts_usec
	}

	# Advance cursor after the final subdivision of the current step
	if sub_idx >= bank.div - 1:
		_bank_step_cursor += 1

	routed_pulse.emit(event_data)
	return event_data


func _advance_to_next_bar(clock: BeatClock) -> void:
	_bank_step_cursor = 0
	bar_index += 1
	if bank_a.enabled and bank_b.enabled:
		var next_id: String = "B" if active_bank_id == "A" else "A"
		active_bank_id = next_id
		clock.set_div(get_active_bank().div)
		bank_switched.emit(active_bank_id, bar_index + 1)
	elif bank_b.enabled:
		active_bank_id = "B"
		clock.set_div(bank_b.div)
	else:
		active_bank_id = "A"
		clock.set_div(bank_a.div)
