class_name AudioDirector
extends Node

## Real-time procedural mix. The game ships without copyrighted music or audio
## files; engine, ambience, rhythm bed and feedback are synthesized locally.

const MIX_RATE := 22050.0
const MAX_EVENTS := 16
const Wake := preload("res://scripts/audio/surface_wake.gd")
var surface: Wake
var canopy := 0.0
# Early reflections use fixed-size buffers. Only the machine and its wake
# enter the delay, keeping navigation cues intelligible in a long vault.
var _vault := PackedVector2Array()
var _head := 0
var _warmth := 0.0
var _wall := Vector2.ZERO
var suspended := false
var _revving := false
var _event_serial := 0

var speed_ratio := 0.0
var boost_amount := 0.0
var damage_ratio := 0.0
var drive_power := Vector2.ONE
var _motor_gain := Vector2.ONE
var chassis_tone := 1.0
var engine_voice := 0
var audition := false
var master_gain := 0.72
var music_gain := 0.46
var sfx_gain := 0.8
var engine_gain := 0.72
var muted := false
var weather_level := 0.0
var thunder := 0.0
var rain := false
var _noise_seed := 1761
var _wind := 0.0
var _rumble := 0.0

var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _phase_engine := 0.0
var _phase_motor := 0.0
var _phase_music := 0.0
var _sample_clock := 0.0
var _events: Array[Dictionary] = []
var _procedural_enabled := true
var _awaiting_web_activation := OS.has_feature("web")


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.name = "ProceduralMix"
	# Godot Web defaults to sample playback, which cannot host a live generator.
	# Stream playback keeps the same procedural mix on desktop and in browsers.
	_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = MIX_RATE
	stream.buffer_length = 0.28
	_player.stream = stream
	add_child(_player)
	_start_playback()
	set_process_input(_awaiting_web_activation)


func _exit_tree() -> void:
	close()


func close() -> void:
	# Several grids can replace one another in a frame. Stop the producer
	# first, including the browser input callback, then release the stream.
	# A paused player must leave pause before Godot can drain the tail.
	set_process(false)
	set_process_input(false)
	_awaiting_web_activation = false
	suspended = true
	if _playback == null:
		return
	if is_instance_valid(_player):
		_player.stream_paused = false
		_player.stop()
	_playback = null


func configure(settings: Dictionary) -> void:
	master_gain = clampf(float(settings.get("master_volume", settings.get("volume", 0.72))), 0.0, 1.0)
	music_gain = clampf(float(settings.get("music_volume", 0.46)), 0.0, 1.0)
	sfx_gain = clampf(float(settings.get("effects_volume", settings.get("sfx_volume", 0.8))), 0.0, 1.0)
	engine_gain = clampf(float(settings.get("engine_volume", settings.get("effects_volume", 0.72))), 0.0, 1.0)
	muted = bool(settings.get("muted", false))


func set_world(zone: String, drive_id: String) -> void:
	surface = Wake.new(zone,drive_id in ["hover_skids","twin_antigrav","ducted_fans"])
	if zone in ["kharis","nacre","vesper","silex","oree","ione"]:
		_vault.resize(4096)
		_vault.fill(Vector2.ZERO)


func _reflection(raw: Vector2) -> Vector2:
	# Two echos at 83 and 127 ms. Low-pass feedback crosses channels,
	# then decays smoothly at each mouth. No echo survives a long exit.
	_warmth += (canopy-_warmth)*0.0015
	if _warmth<0.0001 and canopy<=0:
		if _warmth>0.0:
			_vault.fill(Vector2.ZERO)
			_wall = Vector2.ZERO
			_warmth = 0.0
		return Vector2.ZERO
	var left := _vault[(_head-1829)&4095]
	var right := _vault[(_head-2801)&4095]
	var reflected := Vector2(left.x*0.52+right.y*0.32,right.y*0.58+left.x*0.28)
	_wall += (reflected-_wall)*0.39
	_vault[_head] = (raw+Vector2(_wall.y,_wall.x)*0.38)*_warmth
	_head = (_head+1)&4095
	return _wall*0.51*_warmth


func suspend(value: bool) -> void:
	suspended = value
	if _player:
		_player.stream_paused = value


func set_motion(next_speed_ratio: float, boosting: bool, next_damage_ratio: float, tone: float = 1.0) -> void:
	if surface and boosting and not _revving:
		surface.impulse(1.0)
	_revving = boosting
	speed_ratio = clampf(next_speed_ratio, 0.0, 1.6)
	boost_amount = move_toward(boost_amount, 1.0 if boosting else 0.0, 0.08)
	damage_ratio = clampf(next_damage_ratio, 0.0, 1.0)
	chassis_tone = clampf(tone, 0.62, 1.55)


func play_event(event_name: String) -> void:
	var frequency := 440.0
	var duration := 0.14
	var gain := 0.22
	match event_name:
		"pickup": frequency = 880.0; duration = 0.2; gain = 0.35
		"boost": frequency = 135.0; duration = 0.38; gain = 0.5
		"impact": frequency = 72.0; duration = 0.22; gain = 0.7
		"shield": frequency = 520.0; duration = 0.5; gain = 0.32
		"repair": frequency = 640.0; duration = 0.35; gain = 0.28
		"emp": frequency = 94.0; duration = 0.46; gain = 0.55
		"finish": frequency = 660.0; duration = 0.95; gain = 0.42
		"count": frequency = 330.0; duration = 0.16; gain = 0.25
		"go": frequency = 760.0; duration = 0.4; gain = 0.42
		"gate": frequency = 650.0; duration = 0.145; gain = 0.22
		"signal": frequency = 815.0; duration = 0.32; gain = 0.24
		"launch": frequency = 186.0; duration = 0.49; gain = 0.25
		"land": frequency = 91.0; duration = 0.19; gain = 0.34
		"capacitor": frequency = 102.0; duration = 0.39; gain = 0.26
	# Deterministic local variations, independent from racers and weather.
	_event_serial += 1
	var sweep := 0.0
	if event_name in ["gate","impact","signal","capacitor","pickup","boost","land","launch"]:
		frequency *= 0.96 + posmod(_event_serial*13,9)*0.01
		sweep = -0.57 if event_name in ["impact","land"] else 1.65 if event_name in ["capacitor","boost","launch"] else 0.46
		if surface:
			surface.impulse(1.15 if event_name in ["capacitor","boost","impact","land"] else 0.41)
	if _events.size() >= MAX_EVENTS:
		_events.remove_at(0)
	_events.append({"frequency": frequency, "sweep":sweep, "remaining": duration, "duration": duration, "gain": gain, "phase": 0.0})


func procedural_audio_enabled() -> bool:
	return _procedural_enabled


func uses_stream_playback() -> bool:
	return _player != null and _player.playback_type == AudioServer.PLAYBACK_TYPE_STREAM


func awaiting_user_activation() -> bool:
	return _awaiting_web_activation


func _start_playback() -> void:
	if _player == null:
		return
	if _player.playing:
		_player.stop()
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback
	_procedural_enabled = _playback != null
	set_process(_procedural_enabled)


func _input(event: InputEvent) -> void:
	if audition or not _awaiting_web_activation or not _is_activation_event(event):
		return
	# Browser AudioContext activation must happen synchronously in the trusted
	# input callback. Restarting the stream here is safe and releases autoplay.
	_awaiting_web_activation = false
	set_process_input(false)
	_start_playback()


func _is_activation_event(event: InputEvent) -> bool:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		return key_event.pressed
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		return mouse_event.pressed
	if event is InputEventJoypadButton:
		var joypad_event := event as InputEventJoypadButton
		return joypad_event.pressed
	if event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		return touch_event.pressed
	return false


func _process(_delta: float) -> void:
	if _playback == null or suspended:
		return
	var frames := _playback.get_frames_available()
	for _index in range(frames):
		if audition:
			if _sample_clock >= 2.45:
				# Let the last buffer drain before removing the preview player.
				set_process(false)
				get_tree().create_timer(0.30).timeout.connect(queue_free)
				return
			speed_ratio = smoothstep(0.0, 1.6, _sample_clock) * (1.0 - smoothstep(1.7, 2.4, _sample_clock))
			var envelope := smoothstep(0.0, 0.05, _sample_clock) * (1.0 - smoothstep(2.2, 2.44, _sample_clock))
			_playback.push_frame(_sample_frame() * envelope)
		else:
			_playback.push_frame(_sample_frame())


static func chassis_pitch(chassis_id: String) -> float:
	match chassis_id:
		"hover", "monowheel": return 1.35
		"tracked", "octopod": return 0.72
		"orb": return 1.18
		"centurion": return 0.86
		_: return 1.0


func _sample_frame() -> Vector2:
	if suspended:
		return Vector2.ZERO
	var engine_hz := (42.0 + speed_ratio * 118.0 + boost_amount * 38.0) * chassis_tone
	_phase_engine = fmod(_phase_engine + engine_hz / MIX_RATE, 1.0)
	_phase_motor = fmod(_phase_motor + engine_hz * 2.013 / MIX_RATE, 1.0)
	_phase_music = fmod(_phase_music + 55.0 / MIX_RATE, 1.0)
	_sample_clock += 1.0 / MIX_RATE

	var saw := _phase_engine * 2.0 - 1.0
	var motor := sin(_phase_motor * TAU) * 0.5 + saw * 0.32
	# All timbres follow the same RPM, damage and independent left/right drive gains.
	match engine_voice:
		1: motor = sin(_phase_engine * TAU) * (0.62 + 0.30 * sin(_phase_motor * TAU))
		2: motor = sin(_phase_motor * TAU * 3.0) * 0.29 + sin(_phase_motor * TAU * 2.0) * 0.32
		3: motor = sin(_phase_engine * TAU + 1.5 * sin(_phase_motor * TAU)) * 0.56
		4: motor = (absf(saw) * 2.0 - 1.0) * (0.52 + 0.38 * sin(_sample_clock * (36.0 + speed_ratio * 3.0)))
		5: motor = sin(_phase_motor * TAU + 0.9 * sin(_phase_engine * TAU * 5.0)) * 0.55
	motor *= (0.055 + speed_ratio * 0.07 + boost_amount * 0.035) * engine_gain
	motor *= 1.0 - damage_ratio * 0.2

	var beat_phase := fmod(_sample_clock * 2.4, 1.0)
	var kick := sin(_phase_music * TAU) * exp(-beat_phase * 15.0) * 0.12
	var pulse := sin(_phase_music * TAU * 1.5) * (0.018 if beat_phase < 0.5 else 0.009)
	var music := (kick + pulse) * music_gain

	var event_mix := 0.0
	var event_index := _events.size() - 1
	while event_index >= 0:
		var event: Dictionary = _events[event_index]
		var duration := float(event.get("duration", 0.0))
		var remaining := float(event.get("remaining", 0.0))
		var envelope := clampf(remaining / maxf(0.001, duration), 0.0, 1.0)
		var hz := float(event.frequency)*(1.0+(1.0-envelope)*float(event.sweep))
		var phase := fmod(float(event.phase) + hz / MIX_RATE, 1.0)
		event_mix += sin(phase * TAU) * envelope * float(event.get("gain", 0.0)) * sfx_gain
		var next_remaining := remaining - 1.0 / MIX_RATE
		if next_remaining <= 0.0:
			_events.remove_at(event_index)
		else:
			event["phase"] = phase
			event["remaining"] = next_remaining
			_events[event_index] = event
		event_index -= 1

	# Smooth the channel gains independently. A failing drive stutters only
	# on its side, leaving feedback events in the centre of the stereo mix.
	if drive_power != Vector2.ONE or _motor_gain != Vector2.ONE:
		var flutter := 0.85 + 0.15 * sin(_sample_clock * 79.0)
		var target := Vector2.ONE - (Vector2.ONE - drive_power) * flutter
		_motor_gain = _motor_gain.move_toward(target, 45.0 / MIX_RATE)
	var gain := 0.0 if muted else master_gain
	# Non-tonal gusts, rain hiss and a low-pass pressure roll. This source
	# never consumes the random sequence used for the grid or its hazards.
	if weather_level > 0.001:
		_noise_seed = (_noise_seed * 1664525 + 1013904223) & 0xffffffff
		var white := float(_noise_seed >> 16) / 32768.0 - 1.0
		_wind += (white - _wind) * 0.09
		_rumble += (_wind - _rumble) * 0.018
		var gust := _wind * 0.17 + (white * 0.026 if rain else 0.0)
		event_mix += (gust * weather_level + _rumble * 1.25 * thunder) * sfx_gain
	var wake := surface.frame() * sfx_gain if surface and sfx_gain>0 else Vector2.ZERO
	var direct := _motor_gain * motor + wake
	if not _vault.is_empty() and (canopy>0.0 or _warmth>0.0):
		direct += _reflection(direct)
	var stereo := (direct + Vector2.ONE * (music + event_mix)) * gain
	return stereo.clamp(Vector2.ONE * -0.92, Vector2.ONE * 0.92)
