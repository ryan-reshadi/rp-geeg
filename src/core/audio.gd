extends Node

## Procedural audio. No imported sounds: every stream is synthesized at boot, so the
## project stays asset-light and the headless build can still exercise the audio graph.
## Gameplay only emits signals; this node decides what that sounds like.

const RATE := 22050

var _streams := {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _ui_player: AudioStreamPlayer = null
var _music_a: AudioStreamPlayer = null
var _music_b: AudioStreamPlayer = null
var _music_current: AudioStreamPlayer = null
var _current_track := ""
var _sfx_index := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 20261205
	_ensure_buses()
	_build_streams()
	_build_players()
	apply_settings()
	_connect_events()
	play_music("hub", 0.0)


# --- mixing --------------------------------------------------------------------

func _ensure_buses() -> void:
	for bus_name in ["Music", "SFX", "UI"]:
		if AudioServer.get_bus_index(bus_name) >= 0:
			continue
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, "Master")


func apply_settings() -> void:
	var settings := GameState.settings()
	var master := clampf(float(settings.get("master_volume", 0.8)), 0.001, 1.0)
	var music := clampf(float(settings.get("music_volume", 0.6)), 0.001, 1.0)
	var sfx := clampf(float(settings.get("sfx_volume", 0.8)), 0.001, 1.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(master))
	_set_bus_db("Music", music)
	_set_bus_db("SFX", sfx)
	_set_bus_db("UI", sfx)


func _set_bus_db(bus_name: String, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index >= 0:
		AudioServer.set_bus_volume_db(index, linear_to_db(linear))


func _build_players() -> void:
	_music_a = _make_player("Music")
	_music_b = _make_player("Music")
	_ui_player = _make_player("UI")
	for index in range(8):
		_sfx_players.append(_make_player("SFX"))


func _make_player(bus_name: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus_name
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(player)
	return player


func _connect_events() -> void:
	EventBus.hit_landed.connect(_on_hit)
	EventBus.ability_used.connect(_on_ability)
	EventBus.super_activated.connect(func(_id: String, _duration: float) -> void: play_sfx("super", -8.0))
	EventBus.loot_dropped.connect(func(_item) -> void: play_sfx("loot", -10.0))
	EventBus.player_leveled.connect(func(_level: int) -> void: play_sfx("level", -9.0))
	EventBus.player_died.connect(func() -> void: play_sfx("death", -6.0))
	EventBus.mission_started.connect(func(_id: String) -> void: play_music("mission"))
	EventBus.mission_completed.connect(func(_id: String) -> void: play_music("hub"))
	EventBus.boss_spawned.connect(func(_boss, _name: String) -> void: play_sfx("super", -12.0, 0.6))


func _on_hit(_position: Vector3, heavy: bool) -> void:
	play_sfx("heavy" if heavy else "hit", -15.0, _rng.randf_range(0.92, 1.08))


func _on_ability(ability_id: String, _cooldown: float) -> void:
	match ability_id:
		"grenade":
			play_sfx("fire", -12.0)
		"melee":
			play_sfx("hit", -12.0, 0.9)
		"class":
			play_sfx("ui_open", -12.0)
		"secondary":
			play_sfx("lightning", -14.0)
		_:
			play_sfx("hit", -14.0)


# --- playback ------------------------------------------------------------------

func play_sfx(stream_name: String, volume_db: float = -8.0, pitch: float = 1.0) -> void:
	if not _streams.has(stream_name) or _sfx_players.is_empty():
		return
	var player := _sfx_players[_sfx_index % _sfx_players.size()]
	_sfx_index += 1
	player.stream = _streams[stream_name]
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()


func play_ui() -> void:
	if _ui_player == null or not _streams.has("click"):
		return
	_ui_player.stream = _streams["click"]
	_ui_player.volume_db = -14.0
	_ui_player.play()


func play_music(track: String, fade: float = 1.2) -> void:
	var stream_name := "music_" + track
	if not _streams.has(stream_name) or track == _current_track:
		return
	_current_track = track
	var next: AudioStreamPlayer = _music_b if _music_current == _music_a else _music_a
	var previous := _music_current
	next.stream = _streams[stream_name]
	next.volume_db = -40.0
	next.play()
	if fade <= 0.0:
		next.volume_db = 0.0
		if previous != null:
			previous.stop()
		_music_current = next
		return
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(next, "volume_db", 0.0, fade)
	if previous != null and previous.playing:
		tween.tween_property(previous, "volume_db", -40.0, fade)
		tween.chain().tween_callback(previous.stop)
	_music_current = next


func current_track() -> String:
	return _current_track


func has_stream(stream_name: String) -> bool:
	return _streams.has(stream_name)


# --- synthesis -----------------------------------------------------------------

func _build_streams() -> void:
	_streams["hit"] = _encode(_sfx_hit(), false)
	_streams["heavy"] = _encode(_sfx_heavy(), false)
	_streams["fire"] = _encode(_sfx_fire(), false)
	_streams["ice"] = _encode(_sfx_ice(), false)
	_streams["lightning"] = _encode(_sfx_lightning(), false)
	_streams["super"] = _encode(_sfx_super(), false)
	_streams["loot"] = _encode(_sfx_loot(), false)
	_streams["level"] = _encode(_sfx_level(), false)
	_streams["death"] = _encode(_sfx_death(), false)
	_streams["click"] = _encode(_sfx_click(), false)
	_streams["ui_open"] = _encode(_sfx_open(), false)
	_streams["music_hub"] = _encode(_music_hub(), true)
	_streams["music_mission"] = _encode(_music_mission(), true)


func _buffer(duration: float) -> PackedFloat32Array:
	var count := int(duration * RATE)
	var buffer := PackedFloat32Array()
	buffer.resize(count)
	buffer.fill(0.0)
	return buffer


func _encode(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for index in range(samples.size()):
		bytes.encode_s16(index * 2, int(clampf(samples[index], -1.0, 1.0) * 32000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = bytes
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = samples.size()
	return stream


func _sfx_hit() -> PackedFloat32Array:
	var buffer := _buffer(0.14)
	for index in range(buffer.size()):
		var t := float(index) / RATE
		var env := exp(-t * 34.0)
		var noise := _rng.randf_range(-1.0, 1.0)
		buffer[index] = (noise * 0.45 + sin(TAU * 150.0 * t) * 0.55) * env * 0.9
	return buffer


func _sfx_heavy() -> PackedFloat32Array:
	var buffer := _buffer(0.3)
	for index in range(buffer.size()):
		var t := float(index) / RATE
		var env := exp(-t * 12.0)
		var noise := _rng.randf_range(-1.0, 1.0)
		buffer[index] = (sin(TAU * 70.0 * t) * 0.7 + noise * 0.3) * env
	return buffer


func _sfx_fire() -> PackedFloat32Array:
	var buffer := _buffer(0.42)
	var low := 0.0
	for index in range(buffer.size()):
		var t := float(index) / RATE
		low += (_rng.randf_range(-1.0, 1.0) - low) * 0.08
		var env := minf(t * 26.0, 1.0) * exp(-t * 6.0)
		buffer[index] = (low * 1.4 + sin(TAU * 92.0 * t) * 0.3) * env
	return buffer


func _sfx_ice() -> PackedFloat32Array:
	var buffer := _buffer(0.36)
	for index in range(buffer.size()):
		var t := float(index) / RATE
		var env := exp(-t * 9.0)
		var shimmer := sin(TAU * (1568.0 + 40.0 * sin(TAU * 7.0 * t)) * t)
		buffer[index] = (shimmer * 0.4 + sin(TAU * 2093.0 * t) * 0.22) * env
	return buffer


func _sfx_lightning() -> PackedFloat32Array:
	var buffer := _buffer(0.3)
	var crackle := 0.0
	for index in range(buffer.size()):
		var t := float(index) / RATE
		if _rng.randf() < 0.07:
			crackle = 1.0
		crackle = maxf(crackle - 0.06, 0.0)
		var env := exp(-t * 10.0)
		var noise := _rng.randf_range(-1.0, 1.0)
		buffer[index] = (noise * 0.25 + crackle * noise * 0.8 + sin(TAU * 1200.0 * t) * 0.12) * env
	return buffer


func _sfx_super() -> PackedFloat32Array:
	var buffer := _buffer(0.9)
	for index in range(buffer.size()):
		var t := float(index) / RATE
		var freq := 180.0 + 540.0 * (t / 0.9) + 12.0 * sin(TAU * 6.0 * t)
		var env := minf(t * 12.0, 1.0) * exp(-t * 2.2)
		buffer[index] = (sin(TAU * freq * t) * 0.5 + sin(TAU * freq * 2.0 * t) * 0.18) * env
	return buffer


func _sfx_loot() -> PackedFloat32Array:
	var buffer := _buffer(0.55)
	for index in range(buffer.size()):
		var t := float(index) / RATE
		var freq := 880.0 if t < 0.16 else 1318.0
		var local := t if t < 0.16 else t - 0.16
		buffer[index] = sin(TAU * freq * t) * exp(-local * 9.0) * 0.35
	return buffer


func _sfx_level() -> PackedFloat32Array:
	var buffer := _buffer(0.85)
	var notes := [523.25, 659.25, 783.99, 1046.5]
	for index in range(buffer.size()):
		var t := float(index) / RATE
		var step := mini(int(t / 0.18), notes.size() - 1)
		var local := t - step * 0.18
		buffer[index] = sin(TAU * float(notes[step]) * t) * exp(-local * 6.0) * 0.3
	return buffer


func _sfx_death() -> PackedFloat32Array:
	var buffer := _buffer(1.1)
	for index in range(buffer.size()):
		var t := float(index) / RATE
		var freq := lerpf(320.0, 70.0, clampf(t / 1.1, 0.0, 1.0))
		var env := minf(t * 8.0, 1.0) * exp(-t * 2.4)
		buffer[index] = (sin(TAU * freq * t) * 0.45 + sin(TAU * freq * 0.5 * t) * 0.2) * env
	return buffer


func _sfx_click() -> PackedFloat32Array:
	var buffer := _buffer(0.06)
	for index in range(buffer.size()):
		var t := float(index) / RATE
		var env := exp(-t * 90.0)
		buffer[index] = (sin(TAU * 720.0 * t) * 0.5 + sin(TAU * 1440.0 * t) * 0.2) * env
	return buffer


func _sfx_open() -> PackedFloat32Array:
	var buffer := _buffer(0.22)
	for index in range(buffer.size()):
		var t := float(index) / RATE
		var freq := lerpf(420.0, 880.0, clampf(t / 0.22, 0.0, 1.0))
		buffer[index] = sin(TAU * freq * t) * exp(-t * 12.0) * 0.35
	return buffer


func _music_hub() -> PackedFloat32Array:
	var duration := 8.0
	var buffer := _buffer(duration)
	for index in range(buffer.size()):
		var t := float(index) / RATE
		var swell := 0.55 + 0.45 * sin(TAU * 0.125 * t)
		var value := (
			sin(TAU * 55.0 * t) * 0.16
			+ sin(TAU * 82.5 * t + 0.4) * 0.11
			+ sin(TAU * 110.0 * t + 1.1) * 0.07
			+ sin(TAU * 164.8 * t + 0.2) * 0.04
		)
		buffer[index] = value * swell * 0.8
	return buffer


func _music_mission() -> PackedFloat32Array:
	var duration := 8.0
	var buffer := _buffer(duration)
	for index in range(buffer.size()):
		var t := float(index) / RATE
		var beat := fmod(t, 0.75)
		var pulse := exp(-beat * 13.0) * 0.22
		var value := (
			sin(TAU * 55.0 * t) * 0.14
			+ sin(TAU * 73.42 * t + 0.5) * 0.1
			+ sin(TAU * 110.0 * t + 1.3) * 0.06
			+ sin(TAU * 146.8 * t) * 0.04
			+ pulse * sin(TAU * 60.0 * t)
		)
		var swell := 0.7 + 0.3 * sin(TAU * 0.25 * t)
		buffer[index] = value * swell * 0.8
	return buffer
