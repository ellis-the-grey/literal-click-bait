class_name BankState
extends RefCounted
## Data model for Bank A or Bank B in Literal Click Bait.
## Stores 1..8 steps, 1..8 DIV, per-step audio/visual flags,
## independent Downbeat/Beat/DIV voice IDs, independent stereo panning (default 0.0 center),
## and polygon orientation (flat-side down vs. flat-side up).

enum VoiceSlot {
	SOUND_A = 0,
	SOUND_B = 1,
	OFF = 2
}

const MIN_STEPS: int = 1
const MAX_STEPS: int = 8
const MIN_DIV: int = 1
const MAX_DIV: int = 8

var bank_id: String = "A"
var enabled: bool = true
var steps: int = 4
var div: int = 1
var flat_top: bool = false

# Per-step audio voice (VoiceSlot) and visual flag (bool)
var step_audio: Array[int] = []
var step_vis: Array[bool] = []

# Independent voice assignments for Downbeat (step 0), Beat (steps 1..N-1), and Subdivisions (k > 0)
var downbeat_voice_id: String = "wood"
var beat_voice_id: String = "rim"
var div_voice_id: String = "hat"

# Independent stereo panning (-1.0 Left .. 0.0 Center .. +1.0 Right)
var downbeat_pan: float = 0.0
var div_pan: float = 0.0


func _init(p_bank_id: String = "A", p_enabled: bool = true, p_flat_top: bool = false) -> void:
	bank_id = p_bank_id
	enabled = p_enabled
	flat_top = p_flat_top
	if bank_id == "B":
		downbeat_voice_id = "beep"
		beat_voice_id = "sub"
		div_voice_id = "hat"
	reset_steps(4)


func reset_steps(new_step_count: int) -> void:
	steps = clampi(new_step_count, MIN_STEPS, MAX_STEPS)
	step_audio.clear()
	step_vis.clear()
	for i: int in range(steps):
		var slot: int = VoiceSlot.SOUND_A if i == 0 else VoiceSlot.SOUND_B
		step_audio.append(slot)
		step_vis.append(true)


func set_steps(new_step_count: int) -> void:
	var clamped: int = clampi(new_step_count, MIN_STEPS, MAX_STEPS)
	while step_audio.size() < clamped:
		var idx: int = step_audio.size()
		step_audio.append(VoiceSlot.SOUND_A if idx == 0 else VoiceSlot.SOUND_B)
		step_vis.append(true)
	while step_audio.size() > clamped:
		step_audio.pop_back()
		step_vis.pop_back()
	steps = clamped


func set_div(new_div: int) -> void:
	div = clampi(new_div, MIN_DIV, MAX_DIV)


func cycle_step_audio(step_idx: int) -> int:
	if step_idx < 0 or step_idx >= steps:
		return VoiceSlot.OFF
	var next_slot: int = (step_audio[step_idx] + 1) % 3
	step_audio[step_idx] = next_slot
	return next_slot


func toggle_step_vis(step_idx: int) -> bool:
	if step_idx < 0 or step_idx >= steps:
		return false
	step_vis[step_idx] = not step_vis[step_idx]
	return step_vis[step_idx]


func get_step_audio(step_idx: int) -> int:
	if step_idx < 0 or step_idx >= steps:
		return VoiceSlot.OFF
	return step_audio[step_idx]


func get_step_vis(step_idx: int) -> bool:
	if step_idx < 0 or step_idx >= steps:
		return false
	return step_vis[step_idx]


func resolve_voice_id(step_idx: int, sub_idx: int) -> String:
	var slot: int = get_step_audio(step_idx)
	if slot == VoiceSlot.OFF:
		return ""
	if sub_idx > 0:
		return div_voice_id
	return downbeat_voice_id if slot == VoiceSlot.SOUND_A else beat_voice_id


func resolve_pan(sub_idx: int) -> float:
	return div_pan if sub_idx > 0 else downbeat_pan


func format_pattern_summary() -> String:
	var tokens: PackedStringArray = PackedStringArray()
	for i: int in range(steps):
		var a_char: String = "A"
		if step_audio[i] == VoiceSlot.SOUND_B:
			a_char = "B"
		elif step_audio[i] == VoiceSlot.OFF:
			a_char = "-"
		var v_char: String = "v" if step_vis[i] else "."
		tokens.append("%d:%s%s" % [i + 1, a_char, v_char])
	return " ".join(tokens)
