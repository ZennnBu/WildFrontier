extends Node

var _ambience: AudioStreamPlayer

func _ready() -> void:
	_ambience = AudioStreamPlayer.new()
	_ambience.name = "ProceduralWildernessAmbience"
	_ambience.volume_db = -27.0
	_ambience.stream = _make_ambience()
	add_child(_ambience)
	_ambience.play()

func _make_ambience() -> AudioStreamWAV:
	# A tiny original wind-and-distant-bird ambience loop, synthesized locally.
	# No large audio asset is loaded, keeping the Android package lightweight.
	var sample_rate := 11025
	var seconds := 6
	var sample_count := sample_rate * seconds
	var pcm := PackedByteArray()
	pcm.resize(sample_count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 918273
	var noise_state := 0.0
	var chirp_centers: Array[int] = [sample_rate, sample_rate * 3 + 1700, sample_rate * 5 + 800]
	for i in range(sample_count):
		var time := float(i) / float(sample_rate)
		noise_state = lerpf(noise_state, rng.randf_range(-1.0, 1.0), 0.035)
		var wind := noise_state * 0.10
		wind += sin(time * TAU * 0.19) * 0.025
		wind += sin(time * TAU * 0.37 + 0.8) * 0.012
		var bird := 0.0
		for center in chirp_centers:
			var age := float(i - center) / float(sample_rate)
			if age >= 0.0 and age < 0.22:
				var envelope := sin(PI * age / 0.22)
				var frequency := 1850.0 + age * 2100.0
				bird += sin(TAU * frequency * age) * envelope * 0.045
		var sample_value := clampf(wind + bird, -0.22, 0.22)
		pcm.encode_s16(i * 2, int(sample_value * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = sample_count
	stream.data = pcm
	return stream

func set_rain_active(active: bool) -> void:
	if is_instance_valid(_ambience):
		_ambience.volume_db = -25.0 if active else -27.0
