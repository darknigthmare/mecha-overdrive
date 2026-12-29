extends RefCounted

## Cosmetic only. Each chassis owns its film and the materials it has
## already issued, including the copies mounted during a weld.
const RINSE_SECONDS := 2.8
var film := Vector4.ZERO # water, dust/mud, snow, salt
var exposure := Vector4.ZERO # spray height, heat, ash, wash progression
var _coats: Array[ShaderMaterial] = []
var _last_film := Vector4.ZERO
var _last_exposure := Vector4.ZERO
# Sparse, session-local replay keys. No change to archive or profile data.
var _time := PackedFloat32Array()
var _keys := PackedVector4Array()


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
	if clock >= 0.0 and (_time.is_empty() or clock - _time[-1] >= 0.5):
		_time.append(clock)
		_keys.append(film)
		_keys.append(exposure)


func seek(seconds: float) -> void:
	if _time.is_empty():
		return
	var i := _time.bsearch(seconds, false) - 1
	if i < 0:
		_publish(Vector4.ZERO, Vector4.ZERO)
	elif i + 1 == _time.size():
		_publish(film, exposure)
	else:
		var t := inverse_lerp(_time[i], _time[i+1], seconds)
		_publish(_keys[i*2].lerp(_keys[i*2+2], t), _keys[i*2+1].lerp(_keys[i*2+3], t))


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
