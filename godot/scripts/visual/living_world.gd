extends Node3D
## Race-only set dressing. Each population uses one opaque instanced pass.
## Transforms follow absolute replay time so pausing or seeking needs no reset.

const Models := preload("res://scripts/visual/living_models.gd")
const Terrain := preload("res://scripts/visual/scenery_fabrication.gd")
const Circuits := preload("res://scripts/visual/circuit_presentation.gd")
const ACTOR := preload("res://scripts/visual/living_world.gdshader")
const EVENT := preload("res://scripts/visual/living_front.gdshader")
const EVENTS := ["SlagVents", "DustDevils", "Icefall", "OrbitalFragments", "LeafStorm", "TransformerSparks", "PlanktonBloom", "LavaFountains"]
const TINT := ["ff641f","e0a568","99dfff","ff7740","bbe957","86dfff","59f9ec","ff4313"]
const FAUNA := {
	"dunes": ["Voiliers", "f89c45", 1.04],
	"glacier": ["Sternes", "81dcff", 0.83],
	"canopy": ["Drakes", "80f065", 1.23],
	"abyss": ["Mantas", "26dfff", 1.72],
}
const JERSEYS := ["ff612c", "ffca47", "43e9ff", "ecedff", "ac77f6", "ec4079"]

var _curve: Curve3D
var _length: float
var _reduced: bool
var _crowd: MultiMeshInstance3D
var _ships: MultiMeshInstance3D
var _flock: MultiMeshInstance3D
var _event: MultiMeshInstance3D
var _quality := -1
var _species_size := 1.0
var _last := -1.0
var _key: DirectionalLight3D


func setup(track: Node3D, id: String, reduced: bool, quality: int) -> void:
	name = "LivingWorld"
	_reduced = reduced
	_curve = track.get_meta("curve")
	_length = _curve.get_baked_length()
	_key = track.get_node("KeyLight")
	_crowd = _batch("Fans", Models.new().spectator(), 96, 0)
	_crowd.visibility_range_end = 198.0
	_crowd.extra_cull_margin = 1.0
	_mount_crowd(track.get_meta("start_complex"))
	if id in ["canopy", "abyss"] and track.has_node("Scenery") and not track.has_node("RootShelves"):
		_root_stands(track, id == "abyss")
	if not _reduced:
		_ships = _batch("Marshals", Models.new().shuttle(), 8, 1)
		for index in 8:
			var paint := Color(JERSEYS[index % JERSEYS.size()])
			_ships.multimesh.set_instance_custom_data(index, Color(paint, float(index) / 8.0))
		if FAUNA.has(id):
			var species: Array = FAUNA[id]
			_species_size = species[2]
			_flock = _batch(species[0], Models.new().glider(id == "abyss", id in ["abyss", "canopy"]), 16, 2)
			_flock.extra_cull_margin = 4.0
			for i in 16:
				_flock.multimesh.set_instance_custom_data(i, Color(Color(species[1]).lightened(0.06 * (i % 5)), fposmod(i * 0.317, 1.0)))
		_mount_incident(float(track.get_meta("width")), Circuits.WORLDS.find(id))
	present(0.0, 0.0, quality)


func _root_stands(track: Node3D, reef: bool) -> void:
	# Trackside trees are aligned to the elevated circuit. Connect their bases
	# to the valley floor without extending their bounds across another bend.
	var ground := (track.get_node("Ground") as Node3D).position.y - 0.5
	var anchors: Array[Transform3D] = []
	var route := _curve.get_baked_points()
	var half := float(track.get_meta("width")) * 0.5
	var coating: Material
	for group: String in ["MidfieldProps", "CornerLandmarks"]:
		for anchor: Node3D in track.get_node("Scenery/" + group).get_children():
			var body := anchor.get_child(0) as MeshInstance3D
			var pose := anchor.transform * body.transform
			var foot := pose.origin
			if group == "MidfieldProps":
				coating = body.material_override
				foot = pose * (Vector3.UP * body.mesh.get_aabb().position.y)
			var reach := minf(6.7, maxf(2.4, (foot.y - ground) * 0.32))
			var room := INF
			for point in route:
				var gap := point - foot
				room = minf(room, gap.x * gap.x + gap.z * gap.z)
			room = sqrt(room) - half - 2.0
			reach = minf(reach, room * 0.64)
			if reach > 0.0 and foot.y > ground:
				anchors.append(Transform3D(Basis.from_scale(Vector3(reach, foot.y - ground, reach)), foot))
	var rocks := MultiMesh.new()
	rocks.transform_format = MultiMesh.TRANSFORM_3D
	rocks.mesh = Terrain.new().escarpment(reef)
	rocks.instance_count = anchors.size()
	for i in anchors.size():
		rocks.set_instance_transform(i, anchors[i])
	var shelf := MultiMeshInstance3D.new()
	shelf.name = "RootShelves"
	shelf.multimesh = rocks
	shelf.material_override = coating
	shelf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	track.add_child(shelf)


func _batch(label: String, mesh: Mesh, count: int, role: int) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var mat := ShaderMaterial.new()
	mat.shader = EVENT if role == 3 else ACTOR
	if role != 3:
		mat.set_shader_parameter("role", role)
	node.material_override = mat
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.use_custom_data = true
	batch.mesh = mesh
	batch.instance_count = count
	for index in count:
		batch.set_instance_color(index, Color.WHITE)
	node.multimesh = batch
	add_child(node)
	return node


func _mount_crowd(gantry: Node3D) -> void:
	# Two occupied rows, with space beneath the canopy and an aisle in the centre.
	_crowd.transform = gantry.transform
	for side in 2:
		var stand := gantry.get_node("Grandstand_L" if side == 0 else "Grandstand_R") as MeshInstance3D
		var sign_x := -1.0 if side == 0 else 1.0
		for row in 2:
			for col in 24:
				# Interleave both sides before capping the number of instances.
				var i := row * 48 + col * 2 + side
				var z := float(col - 12) * 0.57 + (0.68 if col >= 12 else -0.12)
				var local := Vector3(-3.52 + row * 0.93, 0.0, z) * Vector3(sign_x, 1, 1)
				local.y = 1.68
				var scale_factor := 0.79 + 0.055 * sin(i * 3.75)
				var facing := Basis(Vector3.UP, sign_x * PI * 0.5).scaled(Vector3.ONE * scale_factor)
				var suit := Color(JERSEYS[(i * 5 + floori(col / 3.0) + row) % JERSEYS.size()])
				_crowd.multimesh.set_instance_transform(i, Transform3D(facing, stand.transform * local))
				_crowd.multimesh.set_instance_custom_data(i, Color(suit, fposmod(0.098 * col + 0.6 * side + 0.237 * row, 1.0)))


func _mount_incident(width: float, world: int) -> void:
	_event = _batch(EVENTS[world], Models.new().shard(world == 4), 576, 3)
	_event.extra_cull_margin = 53.0
	var mat := _event.material_override as ShaderMaterial
	mat.set_shader_parameter("world", world)
	mat.set_shader_parameter("tint", Color(TINT[world]))
	# Anchor each column on the outer side, beyond the wall. An inward bend
	# can approach the nominal outside, so test against the whole route.
	var anchors: Array[Transform3D] = []
	for i in 12:
		var pos := _curve.sample_baked((i + 0.6) * _length / 12.0, true)
		var outward := Vector3(pos.x, 0.0, pos.z).normalized()
		pos += outward * (width * 0.5 + 13.0)
		for attempt in 8:
			var delta := pos - _curve.get_closest_point(pos)
			if Vector2(delta.x, delta.z).length() > width * 0.5 + 11.0:
				break
			pos += outward * 4.0
		pos.y -= 3.2
		anchors.append(Transform3D(Basis.IDENTITY, pos))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5039 + world
	for k in _event.multimesh.instance_count:
		_event.multimesh.set_instance_transform(k, anchors[k % anchors.size()])
		_event.multimesh.set_instance_custom_data(k, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))


func present(seconds: float, strength: float, quality: int) -> void:
	var level := clampi(quality, 0, 2)
	var changed := _quality != level
	if changed:
		_quality = level
		_crowd.multimesh.visible_instance_count = 48 if level == 0 else 96
		if not _reduced:
			_ships.multimesh.visible_instance_count = [2, 5, 8][level]
			_event.multimesh.visible_instance_count = [96, 288, 576][level]
			if _flock:
				_flock.multimesh.visible_instance_count = [4, 10, 16][level]
	if _reduced:
		return
	_event.visible = strength > 0.005
	if _event.visible:
		(_event.material_override as ShaderMaterial).set_shader_parameter("seconds", seconds)
		(_event.material_override as ShaderMaterial).set_shader_parameter("front", strength)
	if _last == seconds and not changed:
		return
	_last = seconds
	(_crowd.material_override as ShaderMaterial).set_shader_parameter("seconds", seconds)
	(_ships.material_override as ShaderMaterial).set_shader_parameter("seconds", seconds)
	for i in _ships.multimesh.visible_instance_count:
		var along := 1.0 if i % 2 == 0 else -1.0
		var distance := (0.075 + float(i) * 0.382) * _length + along * seconds * (26.0 + 1.3 * i)
		var pose := _flight(distance, along, 24.0 + 6.0 * (i % 3) + strength * 3.0, 8.0 * along)
		_ships.multimesh.set_instance_transform(i, pose)
	if _flock:
		var mat := _flock.material_override as ShaderMaterial
		mat.set_shader_parameter("seconds", seconds)
		mat.set_shader_parameter("front", strength)
		mat.set_shader_parameter("sun", _key.transform.basis.z)
		for i in _flock.multimesh.visible_instance_count:
			var row := i % 4
			var group := floori(i / 4.0)
			var spread := 5.0 + 3.6 * row
			var distance := (0.105 + 0.25 * group) * _length - seconds * 11.0 + row * 7.0
			var high := 16.8 + 0.85 * row + sin(seconds * 1.7 + 1.3 * i) + strength * 3.0
			var pose := _flight(distance, -1.0, high, spread * (-1.0 if i % 2 == 0 else 1.0))
			pose.basis = pose.basis.scaled(Vector3.ONE * _species_size * (1.0 - 0.095 * row))
			_flock.multimesh.set_instance_transform(i, pose)


func _flight(distance: float, along: float, altitude: float, offset: float) -> Transform3D:
	var pose := _curve.sample_baked_with_rotation(fposmod(distance, _length), true, false)
	pose.origin += Vector3.UP * altitude + pose.basis.x * offset
	var incoming := _curve.sample_baked(fposmod(distance + along * 10.0, _length), true)
	var tangent := incoming - _curve.sample_baked(fposmod(distance, _length), true)
	var bank := clampf(tangent.dot(pose.basis.x) * -0.21 * along, -0.52, 0.52)
	pose.basis = pose.basis.rotated(pose.basis.z, bank)
	if along < 0.0:
		pose.basis = pose.basis.rotated(pose.basis.y, PI)
	return pose
