extends MultiMeshInstance3D

## A single camera-local cloud, depth tested against the track and vehicles.
## The two clocks are race time (wind) and travelled metres (parallax).
## Tint, count, radius, crosswind, vertical speed, streak length, opacity.
const WORLDS := {
	"foundry": ["ffab54", 215, 0.045, 1.8, 2.2, 0.10, 0.84],
	"dunes": ["ffdd92", 315, 0.065, 6.7, -0.75, 0.05, 0.48],
	"glacier": ["e3faff", 450, 0.068, -2.6, -2.2, 0.04, 0.83],
	"orbital": ["a7dfff", 185, 0.034, 0.0, 0.0, 0.12, 0.86],
	"canopy": ["e5ff78", 265, 0.060, -1.95, 0.9, 0.02, 0.88],
	"tempest": ["bbdeff", 680, 0.033, 5.0, -19.0, 0.62, 0.67],
	"abyss": ["70ffe9", 310, 0.075, 0.65, 1.6, 0.0, 0.74],
	"caldera": ["ff6930", 365, 0.057, -3.4, 3.9, 0.15, 0.92],
}

var _material: ShaderMaterial
var _canopy := false
var _last_time := 0.0
var _rain_duration := 0.0


func configure(world: String, mobile: bool) -> void:
	var profile: Array = WORLDS.get(world, WORLDS.foundry)
	_canopy = world == "canopy"
	name = "TrackAtmosphere"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-32, -19, -48), Vector3(64, 38, 49))
	_material = ShaderMaterial.new()
	_material.shader = preload("res://scripts/visual/race_atmosphere.gdshader")
	_material.set_shader_parameter("tint", Color(profile[0]))
	_material.set_shader_parameter("wind", Vector2(profile[3], profile[4]))
	_material.set_shader_parameter("shape", Vector3(profile[2], profile[5], profile[6]))
	_material.set_shader_parameter("bubble", world == "abyss")
	material_override = _material
	var cloud := MultiMesh.new()
	cloud.transform_format = MultiMesh.TRANSFORM_3D
	cloud.use_custom_data = true
	cloud.mesh = QuadMesh.new()
	cloud.instance_count = roundi(int(profile[1]) * (0.55 if mobile else 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = world.hash()
	for i in cloud.instance_count:
		cloud.set_instance_transform(i, Transform3D.IDENTITY)
		cloud.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	multimesh = cloud
	visible = false


func present(elapsed: float, state: Dictionary, cockpit: bool, front := 0.0, quality := 2, shelter := 0.0) -> void:
	visible = shelter<0.999
	front *= 1.0-shelter
	var budget := 0.42 if quality == 0 else 0.75 if quality == 1 else 1.0
	multimesh.visible_instance_count = roundi(multimesh.instance_count * budget * (0.50 + front * 0.50) * (1.0-shelter))
	_material.set_shader_parameter("squall", front)
	if _canopy:
		_rain_duration += clampf(elapsed - _last_time, 0.0, 0.1) * front
		_last_time = elapsed
		_material.set_shader_parameter("monsoon", front)
		_material.set_shader_parameter("rain_duration", _rain_duration)
	var rush := 1.0 if state.get("boosting", false) else (0.48 if state.get("drafting", false) else 0.0)
	_material.set_shader_parameter("flight", Vector4(elapsed, float(state.distance), float(state.speed), rush))
	_material.set_shader_parameter("exposure_scale", 0.56 if cockpit else 1.0)
