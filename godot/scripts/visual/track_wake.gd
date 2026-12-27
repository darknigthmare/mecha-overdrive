extends MultiMeshInstance3D

## One draw for all tyre plumes. Reusing the displayed poses also places
## reflections correctly when the broadcast director scrubs through a finish.
const Front := preload("res://scripts/visual/weather_front.gd")
const CAPACITY := 8
const PARTICLES := 84
const TINT := {"tempest":"c8e4ff", "canopy":"d2eee8", "glacier":"eef8ff",
	"abyss":"63efef", "dunes":"ffa368", "caldera":"b399a0"}

var territory := false
var _units: Array[Node3D] = []
var _colors := PackedVector4Array()
var _centres := PackedVector4Array()
var _side := PackedVector4Array()
var _back := PackedVector4Array()
var _spray: ShaderMaterial
var _mirrors := false
var _reduced := false


func setup(weather: Front, reduced: bool) -> void:
	name = "TrackWake"
	visible = false
	_reduced = reduced
	_mirrors = (territory and weather.id == "glacier") or weather.id in ["tempest","canopy","abyss"]
	for data: PackedVector4Array in [_centres, _colors, _side, _back]:
		data.resize(CAPACITY)
	if reduced:
		return
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-1050,-150,-1050), Vector3(2100,420,2100))
	_spray = ShaderMaterial.new()
	_spray.shader = preload("res://scripts/visual/track_wake.gdshader")
	_spray.set_shader_parameter("tint", Color(TINT[weather.id]))
	_spray.set_shader_parameter("water", _mirrors)
	material_override = _spray
	var cloud := MultiMesh.new()
	cloud.transform_format = MultiMesh.TRANSFORM_3D
	cloud.use_custom_data = true
	cloud.mesh = QuadMesh.new()
	cloud.instance_count = CAPACITY * PARTICLES
	var rng := RandomNumberGenerator.new()
	rng.seed = 92119
	for i in cloud.instance_count:
		cloud.set_instance_transform(i, Transform3D.IDENTITY)
		cloud.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	multimesh = cloud


func register(unit: Node3D, paint: Color) -> void:
	if _units.size() >= CAPACITY:
		return
	_colors[_units.size()] = Vector4(paint.r, paint.g, paint.b, 0.0)
	_units.append(unit)


func present(seconds: float, front: Front, racers: Array[RefCounted], replay: Dictionary = {}) -> void:
	var count := mini(_units.size(), racers.size())
	var mirror := _mirrors and front.quality > 0
	var amount := front.wetness if _mirrors else front.strength
	if territory:
		amount = maxf(amount,0.64)
	var airborne := not _reduced and amount > 0.08
	if not mirror and not airborne:
		front._road.set_shader_parameter("mirrors", 0)
		visible = false
		return
	var moving := false
	for i in count:
		var unit := _units[i]
		var car := racers[i] as RacerState
		var frame := unit.transform
		var speed := car.speed
		var lift := car.frontier.lift if car.frontier else 0.0
		var high := car.frontier!=null and car.frontier.deck>=0
		if replay.has(car.racer_id):
			var sample: Dictionary = replay[car.racer_id]
			speed = float(sample.get("speed", speed))
			lift = float(sample.get("lift",0))
			high = int(sample.get("deck",-1))>=0
		var pace := smoothstep(5.0, 60.0, speed) if unit.visible and not high else 0.0
		pace *= 1.0-smoothstep(0.0,1.4,lift)
		moving = moving or pace > 0.001
		var p := frame.origin
		_centres[i] = Vector4(p.x,p.y,p.z,car.vehicle_width if unit.visible and not high else 0.0)
		var rear := frame.basis.z
		var side := frame.basis.x
		_side[i] = Vector4(side.x,side.y,side.z,car.vehicle_length)
		_back[i] = Vector4(rear.x,rear.y,rear.z,pace)
		var color := _colors[i]
		color.w = car.vehicle_height
		_colors[i] = color
	front._road.set_shader_parameter("mirrors", count if mirror else 0)
	if mirror:
		front._road.set_shader_parameter("units", _centres)
		front._road.set_shader_parameter("paints", _colors)
	visible = airborne and moving
	if not visible:
		return
	multimesh.visible_instance_count = count * [16, 44, PARTICLES][front.quality]
	_spray.set_shader_parameter("fleet", count)
	_spray.set_shader_parameter("centres", _centres)
	_spray.set_shader_parameter("sides", _side)
	_spray.set_shader_parameter("backs", _back)
	_spray.set_shader_parameter("storm", Vector2(seconds, amount))
