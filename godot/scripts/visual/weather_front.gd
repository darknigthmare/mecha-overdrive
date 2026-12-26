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
var _density: float
var _key: DirectionalLight3D
var _rim: DirectionalLight3D
var _main_color: Color
var _sky: ShaderMaterial
var _road: ShaderMaterial
var _view: Viewport
var _crossing := 0.0
var _water := false
var _dust := false
var _sky_tint: Color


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


func attach(track: Node3D, viewport: Viewport) -> void:
	_view = viewport
	_env = (track.get_node("WorldEnvironment") as WorldEnvironment).environment
	_key = track.get_node("KeyLight") as DirectionalLight3D
	_rim = track.get_node("SkyRim") as DirectionalLight3D
	_road = (track.get_node("Road") as MeshInstance3D).material_override as ShaderMaterial
	_density = _env.fog_density
	_fog = _env.fog_light_color
	_main_color = _key.light_color
	var shell := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 900.0
	sphere.height = 1800.0
	sphere.radial_segments = 32
	sphere.rings = 16
	shell.name = "WeatherVolume"
	shell.mesh = sphere
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shell.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_sky = ShaderMaterial.new()
	_sky.shader = VOLUME
	_sky.render_priority = -100
	_sky.set_shader_parameter("field", FIELD)
	_sky.set_shader_parameter("world", CIRCUITS.WORLDS.find(id))
	_sky.set_shader_parameter("sun", Vector3(-0.51, 0.59, 0.79).normalized())
	_sky.set_shader_parameter("cover", _profile[4])
	_sky.set_shader_parameter("underside", Color(_profile[1]))
	_sky.set_shader_parameter("rim", Color(_profile[2]))
	shell.material_override = _sky
	track.add_child(shell)
	_road.set_shader_parameter("sky_tint", _sky_tint)
	_road.set_shader_parameter("rain", _water)
	if _water:
		var panorama := _env.sky.sky_material as ShaderMaterial
		_road.set_shader_parameter("horizon", panorama.get_shader_parameter("panorama"))
		_road.set_shader_parameter("row", panorama.get_shader_parameter("sector"))
	_road.set_shader_parameter("dust_color", Color("dbefff") if id == "glacier" else Color("ddb183") if id == "dunes" else Color("625667"))
	advance(0.0)
	present(0.0)


func advance(seconds: float) -> void:
	_crossing = fposmod(seconds, _period)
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


func present(seconds: float) -> void:
	var level := clampi(int(_view.get_meta(&"weather_quality", 1)), 0, 2)
	if quality != level:
		quality = level
		_sky.set_shader_parameter("quality", quality)
		_road.set_shader_parameter("detail", quality)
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
	_env.fog_light_color = _fog.lerp(_sky_tint, 0.15 + strength * 0.72)
	_env.fog_density = _density + strength * float(_profile[6])
	_env.fog_sky_affect = 0.03 + 0.28 * strength
	_key.light_energy = 1.27 - 0.52 * strength + 0.78 * burst
	_key.light_color = _main_color.lerp(_sky_tint, 0.33 * strength)
	_rim.light_energy = 0.48 + 0.22 * strength + 0.34 * burst
	_env.ambient_light_energy = 0.86 - 0.17 * strength + 0.20 * burst
