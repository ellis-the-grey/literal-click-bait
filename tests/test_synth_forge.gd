extends SceneTree
## Headless unit test for VoiceBank JSON loading & SynthForge 44.1 kHz stereo WAV baking.
## Run: godot --headless --script res://tests/test_synth_forge.gd


func _init() -> void:
	var passed: int = 0
	var failed: int = 0

	var vb: VoiceBank = VoiceBank.new()
	vb.load_all()
	var ids: Array[String] = vb.get_voice_ids()

	if ids.size() == 8:
		passed += 1
	else:
		failed += 1
		printerr("[FAIL] Expected 8 factory voices, got %d" % ids.size())

	for vid: String in ids:
		var wav: AudioStreamWAV = SynthForge.bake_recipe(vb.get_voice(vid))
		if wav != null and wav.stereo and wav.mix_rate == 44100 and wav.data.size() > 0:
			passed += 1
		else:
			failed += 1
			printerr("[FAIL] Failed baking stereo WAV for voice: %s" % vid)

	print("[SUMMARY] test_synth_forge: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)
