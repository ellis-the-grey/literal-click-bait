class_name SynthForge
extends RefCounted
## Procedural PCM buffer synthesizer for Literal Click Bait.
## Converts JSON voice recipes into pre-baked 44.1 kHz stereo AudioStreamWAV
## assets (oscillator + overtone + white/pink noise + 1-pole LPF + envelope)
## so runtime playback incurs zero DSP CPU overhead.

const SAMPLE_RATE: int = 44100
const MIN_DURATION_MS: float = 12.0
const MAX_DURATION_MS: float = 250.0


static func bake_recipe(recipe: Dictionary) -> AudioStreamWAV:
	var waveform: String = str(recipe.get("waveform", "sine")).to_lower()
	var start_hz: float = maxf(20.0, float(recipe.get("start_hz", 1000.0)))
	var end_hz: float = maxf(20.0, float(recipe.get("end_hz", start_hz)))
	var pitch_decay_ms: float = maxf(0.0, float(recipe.get("pitch_decay_ms", 10.0)))
	var overtone_ratio: float = maxf(0.0, float(recipe.get("overtone_ratio", 0.0)))
	var noise_mix: float = clampf(float(recipe.get("noise_mix", 0.0)), 0.0, 1.0)
	var noise_color: String = str(recipe.get("noise_color", "white")).to_lower()
	var cutoff_hz: float = clampf(float(recipe.get("cutoff_hz", 8000.0)), 80.0, 20000.0)
	var attack_ms: float = maxf(0.1, float(recipe.get("attack_ms", 1.0)))
	var decay_ms: float = maxf(5.0, float(recipe.get("decay_ms", 40.0)))
	var gain_db: float = clampf(float(recipe.get("gain_db", 0.0)), -36.0, 6.0)

	var total_ms: float = clampf(attack_ms + decay_ms, MIN_DURATION_MS, MAX_DURATION_MS)
	var frame_count: int = maxi(1, int(round((total_ms / 1000.0) * float(SAMPLE_RATE))))
	var attack_samples: int = maxi(1, int(round((attack_ms / 1000.0) * float(SAMPLE_RATE))))
	var decay_samples: int = maxi(1, frame_count - attack_samples)
	var pitch_decay_samples: float = (pitch_decay_ms / 1000.0) * float(SAMPLE_RATE)
	var linear_gain: float = db_to_linear(gain_db)

	# 1-pole low-pass filter alpha coefficient for noise shaping
	var dt: float = 1.0 / float(SAMPLE_RATE)
	var rc: float = 1.0 / (TAU * cutoff_hz)
	var lpf_alpha: float = clampf(dt / (rc + dt), 0.001, 1.0)

	# Deterministic RNG per recipe so clicks remain phase-consistent across bakes
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(str(recipe.get("id", "voice")))

	var data: PackedByteArray = PackedByteArray()
	data.resize(frame_count * 4) # 16-bit stereo = 4 bytes per frame

	var phase: float = 0.0
	var overtone_phase: float = 0.0
	var lpf_state: float = 0.0
	var pink_b0: float = 0.0
	var pink_b1: float = 0.0
	var pink_b2: float = 0.0

	for i: int in range(frame_count):
		# Pitch envelope
		var pitch_env: float = 0.0
		if pitch_decay_samples > 0.0:
			pitch_env = exp(-float(i) / (pitch_decay_samples * 0.35))
		var freq: float = lerpf(end_hz, start_hz, pitch_env)

		# Primary oscillator + optional harmonic overtone
		var osc: float = _eval_wave(waveform, phase)
		if overtone_ratio > 0.0:
			osc = osc * 0.78 + _eval_wave(waveform, overtone_phase) * 0.22

		phase = fmod(phase + (freq / float(SAMPLE_RATE)), 1.0)
		if overtone_ratio > 0.0:
			overtone_phase = fmod(overtone_phase + ((freq * overtone_ratio) / float(SAMPLE_RATE)), 1.0)

		# Noise layer (white or Paul Kellet pink approximation) + 1-pole LPF
		var white: float = rng.randf_range(-1.0, 1.0)
		var raw_noise: float = white
		if noise_color == "pink":
			pink_b0 = 0.99765 * pink_b0 + white * 0.0990460
			pink_b1 = 0.96300 * pink_b1 + white * 0.2965164
			pink_b2 = 0.57000 * pink_b2 + white * 1.0526913
			raw_noise = clampf((pink_b0 + pink_b1 + pink_b2 + white * 0.1848) * 0.22, -1.0, 1.0)

		lpf_state += lpf_alpha * (raw_noise - lpf_state)
		var mixed: float = lerpf(osc, lpf_state, noise_mix)

		# Amplitude attack / exponential decay envelope
		var env: float = 1.0
		if i < attack_samples:
			env = float(i) / float(attack_samples)
		else:
			var decay_pos: float = float(i - attack_samples) / float(decay_samples)
			env = pow(maxf(0.0, 1.0 - decay_pos), 2.2)

		var sample_f: float = clampf(mixed * env * linear_gain, -1.0, 1.0)
		var sample_i16: int = int(round(sample_f * 32767.0))

		var byte_offset: int = i * 4
		data.encode_s16(byte_offset, sample_i16)     # Left channel
		data.encode_s16(byte_offset + 2, sample_i16) # Right channel

	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = true
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	wav.data = data
	return wav


static func _eval_wave(waveform: String, phase: float) -> float:
	match waveform:
		"triangle":
			return 1.0 - 4.0 * absf(roundf(phase - 0.25) - (phase - 0.25))
		"square":
			return 1.0 if phase < 0.5 else -1.0
		_:
			return sin(phase * TAU)
