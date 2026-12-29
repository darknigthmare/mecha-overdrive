extends RefCounted

## Cosmetic only. Each chassis owns its film and the materials it has
## already issued, including the copies mounted during a weld.
const RINSE_SECONDS := 2.8
var film := Vector4.ZERO # water, dust/mud, snow, salt
var exposure := Vector4.ZERO # spray height, heat, ash, wash progression
var _coats: Array[ShaderMaterial] = []
var _last_film := Vector4.ZERO
var _last_exposure := Vector4.ZERO
# Only the timestamp index is rebuilt on opening a film. Seven shader channels
# use hundredths, like _publish. Washing is local to the garage.
const INTERVAL := 0.5
const KEY_BYTES := 11 # float32 seconds, water/dust/snow/salt, height/heat/ash
const CLOCK_EPSILON := 0.0002 # float32 rounding at the 30-minute limit
var _time := PackedFloat32Array()
var _keys := PackedByteArray()


func bind(coat: ShaderMaterial) -> void:
	_coats.append(coat)
	coat.set_shader_parameter("film", _last_film)
	coat.set_shader_parameter("exposure", _last_exposure)


func _publish(layer: Vector4, environment: Vector4) -> void:
	var tick := Vector4.ONE / 100.0
	layer = layer.snapped(tick)
	environment = environment.snapped(tick)
	if layer == _last_film and environment == _last_exposure:
		return
	for coat in _coats:
		if layer != _last_film:
			coat.set_shader_parameter("film", layer)
		if environment != _last_exposure:
			coat.set_shader_parameter("exposure", environment)
	_last_film = layer
	_last_exposure = environment


func advance(dt: float, climate: String, front: float, wet: float, speed: float, heat: float,
		loose: float, lift := 0.0, water := 0.0, saline := false, clock := -1.0) -> void:
	if dt <= 0.0:
		return
	speed = clampf(speed, 0.0, 1.0)
	var contact := 1.0 - smoothstep(0.08, 1.6, lift)
	var spray := speed * contact
	var grit := spray * clampf(loose, 0.0, 1.0)
	var rain := front if climate in ["tempest", "canopy", "rain"] else 0.0
	var frost := climate in ["glacier", "ice"]
	var sand := climate in ["dunes", "sand"]
	var cinder := climate in ["caldera", "foundry", "vent", "eruption"]
	var rinse := clampf(water * contact, 0.0, 1.0)
	var wash := rinse * 1.6 + rain * 0.14
	var dry := (0.035 + 0.054 * speed + 0.22 * heat) * (1.0 - rain)
	var melt := film.z * (0.17 * heat + (0.0 if frost else 0.12))
	var soak := rain * 0.63 + spray * wet * 0.32 + rinse + melt
	film.x = clampf(film.x + dt * (soak * (1.0 - film.x) - dry * film.x), 0.0, 1.0)
	var dust := 0.0
	if not saline and not frost and climate != "orbital":
		dust = 0.19 * grit + spray * (0.047 if sand else 0.004)
		if sand or climate == "spores":
			dust += 0.095 * front
	var snow := 0.1 * front + 0.05 * spray + 0.11 * grit if frost else 0.0
	var salt := 0.075 * spray + grit * 0.14 if saline else 0.0
	var ash := 0.085 * front + 0.018 * spray if cinder else 0.0
	film.y = clampf(film.y + dt * (dust * (1.0 - film.y) - wash * film.y), 0.0, 1.0)
	film.z = clampf(film.z + dt * (snow * (1.0 - film.z) - melt - wash * film.z), 0.0, 1.0)
	film.w = clampf(film.w + dt * (salt * (1.0 - film.w) - wash * film.w), 0.0, 1.0)
	exposure.z = clampf(exposure.z + dt * (ash * (1.0 - exposure.z) - wash * exposure.z), 0.0, 1.0)
	# A high splash leaves a tide mark even after slowing down.
	exposure.x = maxf(exposure.x * maxf(0.0, 1.0 - wash * dt),
			0.19 + spray * 0.49 + grit * 0.21 + (front * 0.18 if sand else 0.0))
	exposure.y = move_toward(exposure.y, heat, dt * 0.42)
	_publish(film, exposure)
	if clock >= 0.0 and (_time.is_empty() or clock - _time[-1] >= INTERVAL):
		_record(clock)


func _record(clock: float) -> void:
	var offset := _keys.size()
	_time.append(clock)
	_keys.resize(offset + KEY_BYTES)
	_keys.encode_float(offset, clock)
	for i in 4:
		_keys[offset + 4 + i] = roundi(film[i] * 100.0)
	for i in 3:
		_keys[offset + 8 + i] = roundi(exposure[i] * 100.0)


func finish_track(seconds: float) -> PackedByteArray:
	# Keep the last partial interval, including a rider eliminated before the flag.
	if not _time.is_empty() and seconds - _time[-1] > CLOCK_EPSILON:
		_record(seconds)
	return _keys


static func valid_track(data: PackedByteArray, duration: float) -> bool:
	if data.is_empty():
		return true
	if data.size() % KEY_BYTES != 0:
		return false
	var previous := -1.0
	for offset in range(0, data.size(), KEY_BYTES):
		var time := data.decode_float(offset)
		if not is_finite(time) or time < 0.0 or time <= previous:
			return false
		if offset + KEY_BYTES < data.size() and time - previous < INTERVAL - CLOCK_EPSILON:
			return false
		for i in range(4, KEY_BYTES):
			# Dune spray can rise slightly above the chassis.
			if data[offset + i] > (107 if i == 8 else 100):
				return false
		previous = time
	return absf(previous - duration) <= CLOCK_EPSILON


func load_track(data: PackedByteArray) -> void:
	# ReplayArchive has checked lengths, timestamps and channel ranges.
	_keys = data
	_time.resize(data.size() / KEY_BYTES)
	for i in _time.size():
		_time[i] = data.decode_float(i * KEY_BYTES)


func _layer(i: int) -> Vector4:
	var p := i * KEY_BYTES + 4
	return Vector4(_keys[p], _keys[p+1], _keys[p+2], _keys[p+3]) * 0.01


func _environment(i: int) -> Vector4:
	var p := i * KEY_BYTES + 8
	return Vector4(_keys[p], _keys[p+1], _keys[p+2], 0) * 0.01


func seek(seconds: float) -> void:
	if _time.is_empty():
		return
	var i := _time.bsearch(seconds, false) - 1
	if i < 0:
		_publish(Vector4.ZERO, Vector4.ZERO)
	elif i + 1 == _time.size():
		_publish(_layer(i), _environment(i))
	else:
		var t := inverse_lerp(_time[i], _time[i+1], seconds)
		_publish(_layer(i).lerp(_layer(i+1), t), _environment(i).lerp(_environment(i+1), t))


func snapshot() -> PackedVector4Array:
	if film == Vector4.ZERO and exposure.z == 0.0:
		return PackedVector4Array()
	return PackedVector4Array([film, exposure])


func restore(state: PackedVector4Array) -> void:
	if state.size() != 2:
		return
	film = state[0]
	exposure = state[1]
	_publish(film, exposure)


func rinse(dt: float, quiet: bool) -> bool:
	exposure.w += dt / RINSE_SECONDS
	var done := quiet or exposure.w >= 1.0
	if done:
		film = Vector4.ZERO
		exposure = Vector4.ZERO
	_publish(film, exposure)
	return done


func status() -> String:
	return "Rinçage de la coque    /    %d %%" % int(100 * exposure.w)
