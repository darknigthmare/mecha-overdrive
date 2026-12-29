extends RefCounted

## Same front for every pilot. Only the simulation clock drives the forecast.
## Event, cloud shadow, sunlit edge, haze, cover, drift, extra fog, loss of grip, wetness.
const PROFILES := {
	"foundry": ["PLUIE DE SCORIES", "452940", "ffa865", "d67753", 0.62, Vector2(-1, 0.2), 0.0026, 0.038, 0.08],
	"dunes": ["MUR DE SABLE", "966753", "fff2cf", "f7af72", 0.32, Vector2(1, 0.56), 0.0068, 0.065, 0.02],
	"glacier": ["BLIZZARD", "486497", "ddeaff", "99bada", 0.46, Vector2(-1, -0.5), 0.0051, 0.082, 0.36],
	"orbital": ["ESSAIM MÉTÉORIQUE", "332369", "a6eaff", "6450be", 0.0, Vector2.ZERO, 0.00035, 0.0, 0.0],
	"canopy": ["MOUSSON", "415f66", "f7ffe2", "80ba9e", 0.53, Vector2(0.52, -1), 0.0040, 0.071, 0.26],
	"tempest": ["ORAGE ÉLECTRIQUE", "16182f", "7371ad", "7386cb", 0.86, Vector2(1, 0.28), 0.0038, 0.092, 0.65],
	"abyss": ["MARÉE LUMINEUSE", "034568", "67f8ff", "0897a7", 0.0, Vector2(0.7, -0.48), 0.0031, 0.0, 0.54],
	"caldera": ["NUÉE DE CENDRES", "382332", "ff9654", "c45339", 0.65, Vector2(-0.88, 0.48), 0.0049, 0.049, 0.07],
}
const VOLUME := preload("res://scripts/visual/cloud_volume.gdshader")
const FIELD := preload("res://assets/textures/cloud_density.res")
const CIRCUITS := preload("res://scripts/visual/circuit_presentation.gd")

var id: String
var label: String
var strength := 0.0
var wetness := 0.0
var burst := 0.0
var quality := -1
var grip := 1.0
var _profile: Array
var _period: float
var _active: bool
var _reduced: bool
var _env: Environment
var _fog: Color
var _territory := false
var _density: float
var _key: DirectionalLight3D
var _rim: DirectionalLight3D
var _main_color: Color
var _sky: ShaderMaterial
const Foliage := preload("res://scripts/visual/frontier_foliage.gd")
var _road: ShaderMaterial
var _plants: Foliage
var _view: Viewport
var _crossing := 0.0
var _water := false
var _dust := false
var _sky_tint: Color
var phase := "cycle"
# Used only to frame a paused photograph in exploration.
var filter := "auto"
var solar_height := 0.0
var sun := Vector3.UP
var _ambient: Color
var _coatings: Array[ShaderMaterial] = []
const FINISH := preload("res://scripts/visual/scenery_finish.gdshader")
const PHASES := {"day":0.0, "sunset":1.40, "night":PI}
const ORBIT_SECONDS := 96.0


static func competitive(mode: String) -> bool:
	return mode in ["quick", "elimination", "grand_prix"]


func _init(world: String, mode: String, reduced: bool) -> void:
	id = world if PROFILES.has(world) else "foundry"
	_profile = PROFILES[id]
	_period = 22.0 + float(CIRCUITS.WORLDS.find(id) % 4) * 2.0
	label = _profile[0]
	_active = competitive(mode)
	_reduced = reduced
	_water = id in ["tempest", "canopy"]
	_dust = id in ["dunes", "glacier", "caldera"]
	_sky_tint = Color(_profile[3])


static func scatter(climate: String) -> float:
	return 0.0 if climate=="orbital" else 0.13


func attach(track: Node3D, viewport: Viewport) -> void:
	_view = viewport
	_territory = track.has_meta("frontier")
	if _territory:
		_plants=track.get_node_or_null("Territory/Prairie") as Foliage
		if _plants:
			_plants.coat.set_shader_parameter("wind",Vector2(_profile[5]).normalized())
	_env = (track.get_node("WorldEnvironment") as WorldEnvironment).environment
	_key = track.get_node("KeyLight") as DirectionalLight3D
	_rim = track.get_node("SkyRim") as DirectionalLight3D
	_road = (track.get_node("Road") as MeshInstance3D).material_override as ShaderMaterial
	_density = _env.fog_density
	_fog = _env.fog_light_color
	_main_color = _key.light_color
	_ambient = _env.ambient_light_color
	# Instanced cliffs and terrain props share the same light pass.
	for inst: Node in track.find_children("*","MultiMeshInstance3D",true,false):
		var coating := (inst as MultiMeshInstance3D).material_override as ShaderMaterial
		if coating and coating.shader == FINISH and not _coatings.has(coating):
			_coatings.append(coating)
	# Collect the shared finishes once. No material duplication per prop.
	for node: Node in track.find_children("*", "MeshInstance3D", true, false):
		var coating := (node as MeshInstance3D).material_override as ShaderMaterial
		if coating and coating.shader == FINISH and not _coatings.has(coating):
			_coatings.append(coating)
	_env.fog_sun_scatter = scatter(id)
	var shell := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 900.0
	sphere.height = 1800.0
	sphere.radial_segments = 32
	sphere.rings = 16
	shell.name = "WeatherVolume"
	shell.mesh = sphere
	# The vertex shader places the cloud shell at the active camera.
	shell.ignore_occlusion_culling = true
	shell.extra_cull_margin = 2048.0
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shell.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_sky = ShaderMaterial.new()
	_sky.shader = VOLUME
	_sky.render_priority = -100
	_sky.set_shader_parameter("field", FIELD)
	_sky.set_shader_parameter("world", CIRCUITS.WORLDS.find(id))
	_sky.set_shader_parameter("cover", _profile[4])
	_sky.set_shader_parameter("underside", Color(_profile[1]))
	_sky.set_shader_parameter("rim", Color(_profile[2]))
	shell.material_override = _sky
	track.add_child(shell)
	_road.set_shader_parameter("sky_tint", _sky_tint)
	_road.set_shader_parameter("clouds", FIELD)
	_road.set_shader_parameter("atmospheric", id not in ["orbital","abyss"])
	_road.set_shader_parameter("rain", _water)
	if _water:
		var panorama := _env.sky.sky_material as ShaderMaterial
		_road.set_shader_parameter("horizon", panorama.get_shader_parameter("panorama"))
		_road.set_shader_parameter("row", panorama.get_shader_parameter("sector"))
	_road.set_shader_parameter("dust_color", Color("dbefff") if id == "glacier" else Color("ddb183") if id == "dunes" else Color("625667"))
	advance(0.0)
	present(0.0)


func advance(seconds: float) -> void:
	_crossing = 0.0 if filter=="clear" else 8.5 if filter=="front" else fposmod(seconds, _period)
	# Three seconds of radio notice precede gradual arrival, peak and retreat.
	strength = smoothstep(4.0, 8.0, _crossing) * (1.0 - smoothstep(10.0, 16.0, _crossing))
	wetness = float(_profile[8])
	if _water:
		var puddles := smoothstep(4.0, 9.0, _crossing) * (1.0 - smoothstep(12.0, _period - 0.2, _crossing))
		wetness = lerpf(wetness, 1.0, puddles)
	grip = 1.0 - float(_profile[7]) * strength if _active else 1.0
	# Two soft, separated discharges. No strobe or bolt in reduced motion.
	burst = 0.0
	if not _reduced and id == "tempest":
		var gap := minf(absf(_crossing - 7.3), absf(_crossing - 11.6))
		burst = 1.0 - smoothstep(0.0, 0.43, gap)


func notice() -> String:
	if _crossing >= 1.0 and _crossing < 4.0:
		return "%s   /   %d S" % [label, ceili(4.0 - _crossing)]
	if _crossing >= 4.0 and _crossing < 14.0:
		return traction_label()
	return ""


func traction_label() -> String:
	var loss := roundi((1.0 - grip) * 100.0)
	return "%s   /   GRIP −%d %%" % [label, loss] if loss > 0 else label


var _tunnel := 0.0
var _last_lux := -1.0

func adapt_to_roof(seconds: float, shelter: float) -> void:
	if _reduced or not _env: return
	var target := clampf(shelter,0,1)
	var dt := seconds-_last_lux
	_last_lux = seconds
	if dt<0 or dt>0.45: _tunnel = target
	else: _tunnel = lerpf(_tunnel,target,1.0-exp(-dt*(3.4 if target>_tunnel else 6.0)))
	# _light writes the baseline once every frame, including replay seeks.
	_env.tonemap_exposure *= 1.0+_tunnel*0.13
	_env.fog_density *= 1.0-_tunnel*0.53


func present(seconds: float) -> void:
	var level := clampi(int(_view.get_meta(&"weather_quality", 1)), 0, 2)
	if quality != level:
		quality = level
		_sky.set_shader_parameter("quality", quality)
		_road.set_shader_parameter("detail", quality)
		if _plants: _plants.set_level(quality)
	var clock := 0.0 if _reduced else seconds
	var drift: Vector2 = _profile[5]
	_sky.set_shader_parameter("seconds", clock)
	_sky.set_shader_parameter("drift", drift * clock * 0.008)
	_sky.set_shader_parameter("front", strength)
	_sky.set_shader_parameter("flash", burst)
	_road.set_shader_parameter("wetness", wetness)
	_road.set_shader_parameter("seconds", clock)
	_road.set_shader_parameter("front", strength)
	_road.set_shader_parameter("deposit", strength * (0.53 if id == "glacier" else 1.0) if _dust else 0.0)
	_light(clock, drift * clock * 0.008)


func _light(clock: float, wind: Vector2) -> void:
	# A tilted stellar orbit. The secondary serves as moonlight below
	# the horizon. Both directions advance smoothly across twilight.
	var angle := float(PHASES.get(phase, 0.38 + TAU * fposmod(clock, ORBIT_SECONDS) / ORBIT_SECONDS))
	var stellar := Vector3(-0.48, 0.68, 0.68).normalized()
	var tangent := Vector3.UP.cross(stellar).normalized()
	sun = stellar*cos(angle) + tangent*sin(angle)
	solar_height = sun.y
	var day := smoothstep(-0.23,0.28,solar_height)
	var dusk := (1.0 - smoothstep(0.01,0.36,absf(solar_height))) if id not in ["abyss", "orbital"] else 0.0
	var clear := 1.0 - 0.60 * strength
	var amber := Color("ff9358") if id != "glacier" else Color("ffaf95")
	var sun_color := Color("89adff").lerp(_main_color,day).lerp(amber,dusk*clear)
	var fog_tint := _fog.lerp(_sky_tint, 0.15 + strength * 0.72)
	_env.fog_light_color = Color("192449").lerp(fog_tint,0.28+0.72*day).lerp(amber,0.36*dusk*clear)
	_env.fog_density = _density + strength * float(_profile[6])
	_env.fog_sky_affect = 0.03 + 0.28 * strength
	_env.background_energy_multiplier = 0.24 + 0.76*day
	_env.tonemap_exposure = 1.11 - 0.11*day - 0.08*burst
	if _territory:
		_env.tonemap_exposure *= 0.88
		# Retain a readable silhouette on the long valley views. The weather
		# profile is authored for a much shorter circuit viewing distance.
		_env.fog_density = _density + strength * float(_profile[6])*0.255
		_env.fog_light_color = _env.fog_light_color.darkened(0.18)
		_env.fog_sky_affect = 0.052 + 0.46*strength
	_env.tonemap_white = 5.4
	var lamp := Vector3(sun.x, maxf(0.155,absf(solar_height)), sun.z).normalized()
	_key.basis = Basis.looking_at(-lamp)
	_key.light_energy = (0.50+0.77*day) * (1.0-0.42*strength) + 0.78*burst
	_key.light_color = sun_color.lerp(_sky_tint, 0.33*strength)
	# Diffuse sky + reflected ground illumination on the underside.
	_rim.basis = Basis.looking_at(Vector3(lamp.x, -0.21, lamp.z).normalized())
	_rim.light_color = Color("7898fc").lerp(_sky_tint, 0.38).lerp(amber,dusk*0.25)
	_rim.light_energy = 0.44 + 0.14*strength + 0.34*burst
	_env.ambient_light_color = Color("90afff").lerp(_ambient,day).lerp(_sky_tint,0.14+strength*0.1)
	_env.ambient_light_energy = 0.64 + 0.23*day - 0.12*strength + 0.20*burst
	for material: ShaderMaterial in [_sky, _road]:
		material.set_shader_parameter("sun", sun)
		material.set_shader_parameter("solar_tint", sun_color)
		material.set_shader_parameter("day", day)
	_road.set_shader_parameter("wind", wind)
	if _plants:
		_plants.coat.set_shader_parameter("sun",sun)
		_plants.coat.set_shader_parameter("storm",strength)
	_sky.set_shader_parameter("dusk", dusk)
	for finish: ShaderMaterial in _coatings:
		finish.set_shader_parameter("illumination", Vector4(lamp.x, lamp.y, lamp.z, day))
		finish.set_shader_parameter("sun_color", _key.light_color)
		finish.set_shader_parameter("atmosphere", _env.fog_light_color)
		finish.set_shader_parameter("front", strength)
		finish.set_shader_parameter("flash", burst)
