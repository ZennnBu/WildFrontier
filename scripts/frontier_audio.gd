extends Node

var _ambience: AudioStreamPlayer
var _rain: AudioStreamPlayer
var _night_ambience: AudioStreamPlayer
var _cave_ambience: AudioStreamPlayer
var _underwater_ambience: AudioStreamPlayer
var _underwater_active := false
var _underwater_target_db := -60.0
var _footstep_streams: Dictionary = {}
var _wildlife_streams: Dictionary = {}
var _zone := "wilderness"
var _rain_active := false
var _ambience_target_db := -27.0
var _rain_target_db := -60.0
var _cave_target_db := -60.0

func _ready() -> void:
	add_to_group("frontier_audio")
	_ambience = AudioStreamPlayer.new()
	_ambience.name = "ProceduralWildernessAmbience"
	_ambience.volume_db = -27.0
	_ambience.stream = _make_ambience()
	add_child(_ambience)
	_ambience.play()
	_rain = AudioStreamPlayer.new()
	_rain.name = "ProceduralRainBed"
	_rain.volume_db = -31.0
	_rain.stream = _make_rain_loop()
	add_child(_rain)
	_night_ambience = AudioStreamPlayer.new()
	_night_ambience.name = "NocturnalForestAmbience"
	_night_ambience.volume_db = -60.0
	_night_ambience.stream = _make_night_loop()
	add_child(_night_ambience)
	_night_ambience.play()
	_cave_ambience = AudioStreamPlayer.new()
	_cave_ambience.name = "UndergroundCaveResonance"
	_cave_ambience.volume_db = -60.0
	_cave_ambience.stream = _make_cave_loop()
	add_child(_cave_ambience)
	_cave_ambience.play()
	_underwater_ambience = AudioStreamPlayer.new()
	_underwater_ambience.name = "UnderwaterDepthAmbience"
	_underwater_ambience.volume_db = -60.0
	_underwater_ambience.stream = _make_underwater_loop()
	add_child(_underwater_ambience)
	_underwater_ambience.play()

func _process(delta: float) -> void:
	var blend := clampf(delta * 1.8, 0.0, 1.0)
	if is_instance_valid(_ambience):
		_ambience.volume_db = lerpf(_ambience.volume_db, _ambience_target_db, blend)
	if is_instance_valid(_rain):
		_rain.volume_db = lerpf(_rain.volume_db, _rain_target_db, blend)
		if _rain_active and not _rain.playing:
			_rain.play()
		elif not _rain_active and _rain.playing and _rain.volume_db < -58.0:
			_rain.stop()
	if is_instance_valid(_night_ambience):
		var hour := fposmod(float(GameState.world_time), 24.0)
		var evening := smoothstep(17.5, 21.0, hour)
		var dawn := 1.0 - smoothstep(4.0, 7.5, hour)
		var night_amount := maxf(evening, dawn)
		var target_volume := lerpf(-60.0, -31.0, night_amount)
		_night_ambience.volume_db = lerpf(_night_ambience.volume_db, target_volume, clampf(delta * 0.7, 0.0, 1.0))
	if is_instance_valid(_cave_ambience):
		_cave_ambience.volume_db = lerpf(_cave_ambience.volume_db, _cave_target_db, blend)
	if is_instance_valid(_underwater_ambience):
		_underwater_ambience.volume_db = lerpf(_underwater_ambience.volume_db, _underwater_target_db, blend)

func _refresh_mix_targets() -> void:
	var base_ambience := -27.0
	var rain_volume := -31.0
	match _zone:
		"cave":
			base_ambience = -34.0
			rain_volume = -35.0
		"village":
			base_ambience = -24.0
			rain_volume = -29.0
		_:
			base_ambience = -27.0
			rain_volume = -31.0
	_ambience_target_db = base_ambience - (3.0 if _rain_active else 0.0)
	_rain_target_db = rain_volume if _rain_active else -60.0
	_cave_target_db = -30.0 if _zone == "cave" and not _underwater_active else -60.0
	if _underwater_active:
		_ambience_target_db = -48.0
		_rain_target_db = -60.0
	_underwater_target_db = -27.0 if _underwater_active else -60.0

func _make_ambience() -> AudioStreamWAV:
	# Original low-cost wind and distant bird ambience, synthesized locally.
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
		var wind := noise_state * 0.10 + sin(time * TAU * 0.19) * 0.025 + sin(time * TAU * 0.37 + 0.8) * 0.012
		var bird := 0.0
		for center in chirp_centers:
			var age := float(i - center) / float(sample_rate)
			if age >= 0.0 and age < 0.22:
				var envelope := sin(PI * age / 0.22)
				bird += sin(TAU * (1850.0 + age * 2100.0) * age) * envelope * 0.045
		pcm.encode_s16(i * 2, int(clampf(wind + bird, -0.22, 0.22) * 32767.0))
	return _make_wav(pcm, sample_rate, true)

func _make_night_loop() -> AudioStreamWAV:
	# Original looping cricket bed with layered, softly pulsing nocturnal calls.
	var sample_rate := 11025
	var sample_count := sample_rate * 6
	var pcm := PackedByteArray()
	pcm.resize(sample_count * 2)
	for i in range(sample_count):
		var time := float(i) / float(sample_rate)
		var chirp_phase := fposmod(time * 4.2, 1.0)
		var chirp_envelope := pow(maxf(0.0, sin(PI * chirp_phase)), 5.0)
		var cricket_a := sin(TAU * (3900.0 + 110.0 * sin(time * 0.7)) * time) * chirp_envelope * 0.045
		var second_phase := fposmod(time * 3.1 + 0.43, 1.0)
		var second_envelope := pow(maxf(0.0, sin(PI * second_phase)), 7.0)
		var cricket_b := sin(TAU * 4700.0 * time) * second_envelope * 0.026
		var low_wind := sin(TAU * 0.18 * time) * 0.008
		var sample_value := cricket_a + cricket_b + low_wind
		pcm.encode_s16(i * 2, int(clampf(sample_value, -0.12, 0.12) * 32767.0))
	return _make_wav(pcm, sample_rate, true)

func _make_cave_loop() -> AudioStreamWAV:
	# Quiet original low resonance with slow water-like pulses for enclosed spaces.
	var sample_rate := 11025
	var sample_count := sample_rate * 6
	var pcm := PackedByteArray()
	pcm.resize(sample_count * 2)
	for i in range(sample_count):
		var time := float(i) / float(sample_rate)
		var pulse := 0.72 + 0.28 * sin(TAU * 0.11 * time)
		var low := sin(TAU * 54.0 * time) * 0.026
		var overtone := sin(TAU * 81.0 * time + 0.4) * 0.012
		var drip_tone := sin(TAU * 620.0 * time) * pow(maxf(0.0, sin(TAU * 0.23 * time)), 18.0) * 0.008
		var value := (low + overtone) * pulse + drip_tone
		pcm.encode_s16(i * 2, int(clampf(value, -0.06, 0.06) * 32767.0))
	return _make_wav(pcm, sample_rate, true)

func set_underwater_active(active: bool) -> void:
	if _underwater_active == active:
		return
	_underwater_active = active
	_refresh_mix_targets()

func _make_underwater_loop() -> AudioStreamWAV:
	var sample_rate := 11025
	var sample_count := sample_rate * 6
	var pcm := PackedByteArray()
	pcm.resize(sample_count * 2)
	for i in range(sample_count):
		var time := float(i) / float(sample_rate)
		var deep_tone := sin(TAU * 48.0 * time) * 0.018 + sin(TAU * 73.0 * time + 0.7) * 0.010
		var bubble_phase := fposmod(time * 0.37, 1.0)
		var bubble_envelope := pow(maxf(0.0, sin(PI * bubble_phase)), 14.0)
		var bubbles := sin(TAU * (260.0 + 80.0 * sin(time * 0.9)) * time) * bubble_envelope * 0.012
		var value := deep_tone + bubbles
		pcm.encode_s16(i * 2, int(clampf(value, -0.05, 0.05) * 32767.0))
	return _make_wav(pcm, sample_rate, true)

func _make_rain_loop() -> AudioStreamWAV:
	var sample_rate := 11025
	var sample_count := sample_rate * 4
	var pcm := PackedByteArray()
	pcm.resize(sample_count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 47219
	var filtered := 0.0
	for i in range(sample_count):
		filtered = lerpf(filtered, rng.randf_range(-1.0, 1.0), 0.22)
		var sample_value := filtered * 0.11 + rng.randf_range(-0.025, 0.025)
		pcm.encode_s16(i * 2, int(clampf(sample_value, -0.18, 0.18) * 32767.0))
	return _make_wav(pcm, sample_rate, true)

func _make_wav(pcm: PackedByteArray, sample_rate: int, looping: bool) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD if looping else AudioStreamWAV.LOOP_DISABLED
	stream.loop_begin = 0
	stream.loop_end = int(pcm.size() / 2) if looping else 0
	stream.data = pcm
	return stream

func _make_one_shot(frequency: float, duration: float, noise_mix: float, seed_value: int) -> AudioStreamWAV:
	var sample_rate := 11025
	var sample_count := maxi(1, int(sample_rate * duration))
	var pcm := PackedByteArray()
	pcm.resize(sample_count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in range(sample_count):
		var time := float(i) / float(sample_rate)
		var progress := float(i) / float(sample_count)
		var envelope := pow(1.0 - progress, 2.2)
		var tone := sin(TAU * frequency * time) * (1.0 - noise_mix)
		var noise := rng.randf_range(-1.0, 1.0) * noise_mix
		var sample_value := clampf((tone + noise) * envelope * 0.36, -0.8, 0.8)
		pcm.encode_s16(i * 2, int(sample_value * 32767.0))
	return _make_wav(pcm, sample_rate, false)

func _play_at(stream: AudioStream, at: Vector3, volume_db: float, pitch: float) -> void:
	if stream == null:
		return
	var one_shot := AudioStreamPlayer3D.new()
	one_shot.stream = stream
	one_shot.volume_db = volume_db
	one_shot.pitch_scale = pitch
	one_shot.max_distance = 42.0
	one_shot.unit_size = 8.0
	one_shot.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	add_child(one_shot)
	one_shot.global_position = at
	one_shot.finished.connect(one_shot.queue_free)
	one_shot.play()

func play_footstep(at: Vector3, sprinting: bool = false, surface: String = "grass") -> void:
	var key := surface + ("_run" if sprinting else "_walk")
	if not _footstep_streams.has(key):
		var base_frequency := 76.0
		var noise_mix := 0.72
		match surface:
			"wood":
				base_frequency = 118.0
				noise_mix = 0.38
			"sand":
				base_frequency = 58.0
				noise_mix = 0.92
			"snow":
				base_frequency = 64.0
				noise_mix = 0.88
			"stone":
				base_frequency = 150.0
				noise_mix = 0.30
			"leaves":
				base_frequency = 82.0
				noise_mix = 0.96
			"mud":
				base_frequency = 54.0
				noise_mix = 0.82
			"water":
				base_frequency = 92.0
				noise_mix = 0.98
		var run_factor := 1.28 if sprinting else 1.0
		_footstep_streams[key] = _make_one_shot(base_frequency * run_factor, 0.13, noise_mix, abs(hash(key)) + 302)
	_play_at(_footstep_streams[key], at, -13.0 if sprinting else -16.0, randf_range(0.92, 1.08))

func play_thunder(at: Vector3) -> void:
	# A low, rolling original thunder sound; generated locally to avoid extra audio assets.
	var thunder := _make_one_shot(46.0, 2.1, 0.94, 77123)
	_play_at(thunder, at + Vector3(0, 18, 0), -7.0, randf_range(0.72, 0.88))

func play_wildlife_call(at: Vector3, species: String) -> void:
	if not _wildlife_streams.has(species):
		var frequency := 540.0
		if species in ["wolf", "husky", "shiba_inu"]:
			frequency = 360.0
		elif species in ["bear", "bull", "bison", "cow"]:
			frequency = 145.0
		elif species in ["deer", "elk", "moose", "horse", "donkey"]:
			frequency = 720.0
		_wildlife_streams[species] = _make_one_shot(frequency, 0.42, 0.28, abs(hash(species)) + 917)
	_play_at(_wildlife_streams[species], at, -20.0, randf_range(0.86, 1.14))

func set_rain_active(active: bool) -> void:
	_rain_active = active
	_refresh_mix_targets()

func set_environment_zone(zone: String) -> void:
	if zone == _zone:
		return
	_zone = zone
	_refresh_mix_targets()
