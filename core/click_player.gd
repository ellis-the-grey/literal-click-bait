class_name ClickPlayer
extends Node
## Zero-allocation stereo click audio dispatcher for Literal Click Bait.
## Pre-bakes all VoiceBank recipes into stereo AudioStreamWAV buffers and
## routes playback through a small AudioStreamPlayer pool with Master Volume,
## unified Stereo / Mono Sum toggle, and continuous Left/Right panning (-1..+1).

const POOL_SIZE: int = 8

var master_volume: float = 0.85
var mono_output: bool = false

var _baked_streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _pool_cursor: int = 0


func _ready() -> void:
	for i: int in range(POOL_SIZE):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = "Master"
		add_child(player)
		_players.append(player)


func bake_all_from_bank(voice_bank: VoiceBank) -> int:
	_baked_streams.clear()
	var ids: Array[String] = voice_bank.get_voice_ids()
	for vid: String in ids:
		bake_single_voice(vid, voice_bank.get_voice(vid))
	return _baked_streams.size()


func bake_single_voice(voice_id: String, recipe: Dictionary) -> void:
	if voice_id == "" or recipe.is_empty():
		return
	_baked_streams[voice_id] = SynthForge.bake_recipe(recipe)


func has_voice(voice_id: String) -> bool:
	return _baked_streams.has(voice_id)


func trigger_voice(voice_id: String, pan: float = 0.0) -> void:
	if voice_id == "" or not _baked_streams.has(voice_id):
		return
	if _players.is_empty():
		return

	var base_wav: AudioStreamWAV = _baked_streams[voice_id]
	var effective_pan: float = 0.0 if mono_output else clampf(pan, -1.0, 1.0)
	var stream_to_play: AudioStreamWAV = _apply_stereo_pan(base_wav, effective_pan)

	var player: AudioStreamPlayer = _players[_pool_cursor]
	_pool_cursor = (_pool_cursor + 1) % _players.size()
	player.stop()
	player.stream = stream_to_play
	player.volume_db = linear_to_db(clampf(master_volume, 0.0001, 1.0)) if master_volume > 0.001 else -80.0
	player.play()


func _apply_stereo_pan(src: AudioStreamWAV, pan: float) -> AudioStreamWAV:
	# Center pan (or mono mode) reuses the pre-baked buffer directly with zero copy
	if absf(pan) < 0.005:
		return src

	# Equal-power stereo panning law (-1.0 Left .. 0.0 Center .. +1.0 Right)
	var angle: float = (pan + 1.0) * 0.25 * PI
	var gain_l: float = cos(angle) * 1.41421356
	var gain_r: float = sin(angle) * 1.41421356

	var src_data: PackedByteArray = src.data
	var out_data: PackedByteArray = PackedByteArray()
	out_data.resize(src_data.size())

	var frame_count: int = src_data.size() / 4
	for i: int in range(frame_count):
		var offset: int = i * 4
		var mono_s16: int = src_data.decode_s16(offset)
		var l_val: int = clampi(int(round(float(mono_s16) * gain_l)), -32768, 32767)
		var r_val: int = clampi(int(round(float(mono_s16) * gain_r)), -32768, 32767)
		out_data.encode_s16(offset, l_val)
		out_data.encode_s16(offset + 2, r_val)

	var panned: AudioStreamWAV = AudioStreamWAV.new()
	panned.format = src.format
	panned.mix_rate = src.mix_rate
	panned.stereo = true
	panned.loop_mode = AudioStreamWAV.LOOP_DISABLED
	panned.data = out_data
	return panned
