class_name VoiceBank
extends RefCounted
## Manages factory and user-editable JSON click voice recipes.
## Reads immutable factory defaults from res://data/voices.json and persists
## user modifications to user://voices.json so every voice supports:
## Save / Revert (previous saved state) / Factory (defaults).

const FACTORY_PATH: String = "res://data/voices.json"
const USER_PATH: String = "user://voices.json"

var _factory_voices: Dictionary = {}
var _saved_voices: Dictionary = {}
var _working_voices: Dictionary = {}
var _voice_order: Array[String] = []


func load_all() -> void:
	_factory_voices.clear()
	_saved_voices.clear()
	_working_voices.clear()
	_voice_order.clear()

	var factory_list: Array[Dictionary] = _read_voice_array(FACTORY_PATH)
	for entry: Dictionary in factory_list:
		var vid: String = str(entry.get("id", ""))
		if vid == "":
			continue
		_factory_voices[vid] = entry.duplicate(true)
		_saved_voices[vid] = entry.duplicate(true)
		_working_voices[vid] = entry.duplicate(true)
		_voice_order.append(vid)

	# Overlay any user-saved recipes from user://voices.json
	if FileAccess.file_exists(USER_PATH):
		var user_list: Array[Dictionary] = _read_voice_array(USER_PATH)
		for entry: Dictionary in user_list:
			var vid: String = str(entry.get("id", ""))
			if vid == "":
				continue
			if not _voice_order.has(vid):
				_voice_order.append(vid)
			_saved_voices[vid] = entry.duplicate(true)
			_working_voices[vid] = entry.duplicate(true)


func get_voice_ids() -> Array[String]:
	return _voice_order.duplicate()


func get_voice(voice_id: String) -> Dictionary:
	if _working_voices.has(voice_id):
		return _working_voices[voice_id].duplicate(true)
	if not _voice_order.is_empty():
		return _working_voices[_voice_order[0]].duplicate(true)
	return {}


func update_working_voice(voice_id: String, recipe: Dictionary) -> void:
	var clean_recipe: Dictionary = recipe.duplicate(true)
	clean_recipe["id"] = voice_id
	if not _voice_order.has(voice_id):
		_voice_order.append(voice_id)
	_working_voices[voice_id] = clean_recipe


func save_voice(voice_id: String) -> bool:
	# Commit current working recipe to saved state and write user://voices.json
	if not _working_voices.has(voice_id):
		return false
	_saved_voices[voice_id] = _working_voices[voice_id].duplicate(true)
	return _write_user_file()


func revert_voice(voice_id: String) -> Dictionary:
	# Revert working copy back to the last saved state
	if _saved_voices.has(voice_id):
		_working_voices[voice_id] = _saved_voices[voice_id].duplicate(true)
	return get_voice(voice_id)


func reset_voice_to_factory(voice_id: String) -> Dictionary:
	# Restore factory recipe into working copy (call save_voice to persist)
	if _factory_voices.has(voice_id):
		_working_voices[voice_id] = _factory_voices[voice_id].duplicate(true)
	return get_voice(voice_id)


func is_dirty(voice_id: String) -> bool:
	if not _working_voices.has(voice_id) or not _saved_voices.has(voice_id):
		return false
	return JSON.stringify(_working_voices[voice_id]) != JSON.stringify(_saved_voices[voice_id])


func is_modified_from_factory(voice_id: String) -> bool:
	if not _working_voices.has(voice_id) or not _factory_voices.has(voice_id):
		return false
	return JSON.stringify(_working_voices[voice_id]) != JSON.stringify(_factory_voices[voice_id])


func format_recipe_line(voice_id: String) -> String:
	var v: Dictionary = get_voice(voice_id)
	if v.is_empty():
		return "[MISSING] %s" % voice_id
	var flags: String = ""
	if is_dirty(voice_id):
		flags += " [UNSAVED]"
	elif is_modified_from_factory(voice_id):
		flags += " [CUSTOM]"
	return "%s (%s): wave=%s %.0f->%.0fHz decay=%.0fms noise=%.2f(%s) gain=%+.1fdB%s" % [
		str(v.get("slot", "--")),
		str(v.get("name", voice_id)),
		str(v.get("waveform", "sine")),
		float(v.get("start_hz", 0.0)),
		float(v.get("end_hz", 0.0)),
		float(v.get("decay_ms", 0.0)),
		float(v.get("noise_mix", 0.0)),
		str(v.get("noise_color", "white")),
		float(v.get("gain_db", 0.0)),
		flags
	]


func _read_voice_array(path: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not FileAccess.file_exists(path):
		return result
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return result
	var raw_text: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(raw_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return result
	var root_dict: Dictionary = parsed
	var arr: Variant = root_dict.get("voices", [])
	if typeof(arr) != TYPE_ARRAY:
		return result
	for item: Variant in arr:
		if typeof(item) == TYPE_DICTIONARY:
			result.append(item)
	return result


func _write_user_file() -> bool:
	var out_list: Array[Dictionary] = []
	for vid: String in _voice_order:
		if _saved_voices.has(vid):
			out_list.append(_saved_voices[vid].duplicate(true))
	var payload: Dictionary = {
		"schema_version": 1,
		"voices": out_list
	}
	var file: FileAccess = FileAccess.open(USER_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true
