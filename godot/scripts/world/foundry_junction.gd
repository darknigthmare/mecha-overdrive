extends Node3D

## Both paths share the race's centreline clock. Signed lane selects the
## road, so a replay, ghost or camera can reconstruct it without extra state.
const ENTRY := 256.0
const SPLIT := 272.0
const MERGE := 344.0
const APPROACH := 76.0
const LIFT := 3.5
const EARLY := 282.0
const LATE := 311.0
const CENTRE := 0.56
const INNER_EDGE := 2.4
const OUTER_EDGE := 0.7
const SAFETY := 0.8
const Safety := preload("res://scripts/world/track_safety.gd")
const Collision := preload("res://scripts/race/race_collision_system.gd")
const Presentation := preload("res://scripts/visual/circuit_presentation.gd")
const Models := preload("res://scripts/visual/living_models.gd")
const MINT := Color("40ffe0")
const GOLD := Color("ffac38")
const STEEL := Color("637790")
const DARK := Color("283344")
const LIGHT := Color("e6ffff")

var _length: float
var _scale: float
var _curve: Curve3D
var _inside: float
var _outside: float
var _early: Node3D
var _late: Node3D
var _sign: Label3D
var _deck_material: ShaderMaterial
var _batches := {}


static func enabled(config: Dictionary) -> bool:
	return config.get("track_id") == "foundry" and not config.has("k17_id")


static func charge_at(distance: float, length: float) -> float:
	return EARLY if floori(distance / length) % 2 == 0 else LATE


static func deck_height(offset: float) -> float:
	if offset <= SPLIT or offset >= MERGE:
		return 0.0
	return LIFT * (1.0 - cos(TAU * (offset - SPLIT) / (MERGE - SPLIT))) * 0.5


static func on_bridge(pose: Transform3D, offset: float) -> Transform3D:
	pose.origin += Vector3.UP * deck_height(offset)
	var slope := (deck_height(offset + 0.5) - deck_height(offset - 0.5))
	pose.basis = pose.basis.rotated(pose.basis.x.normalized(), atan(slope))
	return pose


func install(track: Node3D) -> void:
	name = "FoundryJunction"
	track.add_child(self)
	_length = float(track.get_meta("length"))
	_scale = float(track.get_meta("width")) * Safety.LANE_SCALE
	_curve = track.get_meta("curve")
	_inside = _travel_ratio(CENTRE)
	_outside = _travel_ratio(-CENTRE)
	_build_bridge(track)
	_build_tunnel()
	_dock()
	_early = _plate(EARLY)
	_late = _plate(LATE)
	_sign = _label(-9.0, "CHARGE  /  ENTRÉE", MINT)
	_label(9.8, "TUNNEL  /  64 M", GOLD)
	_flush()
	present(0.0)


func _point(offset: float, lane: float) -> Vector3:
	var pose := _curve.sample_baked_with_rotation(offset, true, true)
	var point := pose.origin + pose.basis.x.normalized() * lane * _scale
	return point + Vector3.UP * deck_height(offset) if lane < 0.0 else point


func _travel_ratio(lane: float) -> float:
	var previous := _point(SPLIT, lane)
	var length := 0.0
	for step in range(1, int(MERGE - SPLIT) + 1):
		var point := _point(SPLIT + step, lane)
		length += previous.distance_to(point)
		previous = point
	return (MERGE - SPLIT) / length


func reset_lane(checkpoint: float, lane: float) -> float:
	var offset := fposmod(checkpoint, _length)
	if offset < ENTRY or offset >= MERGE + 5.0:
		return 0.0
	return -CENTRE if lane < 0.0 else CENTRE


func separated(first: Dictionary, second: Dictionary) -> bool:
	if (float(first.lane) < 0.0) == (float(second.lane) < 0.0):
		return false
	var a := fposmod(float(first.distance), _length)
	var b := fposmod(float(second.distance), _length)
	return a >= SPLIT and a < MERGE and b >= SPLIT and b < MERGE


func prepare(context: Dictionary, state: Dictionary) -> void:
	var distance := float(state.distance)
	var offset := fposmod(distance, _length)
	if offset < ENTRY - APPROACH or offset > MERGE + 15.0:
		return
	var inner := float(state.lane) >= 0.0
	var gate := charge_at(distance, _length)
	if offset < ENTRY:
		# Drivers needing power favour the early plate. Otherwise spread the
		# field between the two lines, with a different choice on even laps.
		var needs_charge := float(state.boost_energy) < (0.32 if gate == EARLY else 0.16)
		inner = not needs_charge and posmod(String(state.racer_id).hash() + int(state.lap), 3) != 0
	context["junction_target"] = CENTRE if inner else -CENTRE
	if offset < ENTRY or offset >= MERGE + 5.0:
		return
	var radius := float(state.vehicle_width) * 0.5
	var edge := INNER_EDGE if inner else OUTER_EDGE
	# Finish steering away from the wedge before the nose crosses the split.
	var clearance := (edge + radius + SAFETY) / _scale
	context["median"] = (1.0 if inner else -1.0) * clearance * smoothstep(ENTRY, SPLIT - 5.0, offset)
	if offset >= SPLIT and offset < MERGE:
		context["speed_multiplier"] = float(context.speed_multiplier) * (_inside if inner else _outside)
		# The median breaks the slipstream and blocks overtaking across decks.
		var traffic: Array = []
		for rival: Dictionary in context.get("racers", []):
			if not separated(state, rival):
				traffic.append(rival)
		context["racers"] = traffic
		if inner:
			context["boost_isolated"] = true
		elif offset < gate:
			context["charge_distance"] = floorf(distance / _length) * _length + gate


func notice(distance: float, lane: float) -> String:
	var offset := fposmod(distance, _length)
	var gate := charge_at(distance, _length)
	if offset < ENTRY - APPROACH or offset > MERGE + 6.0:
		return ""
	if offset < ENTRY:
		return "← RECHARGE    /    RACCOURCI →"
	if offset > MERGE - 19.0:
		return "JONCTION   ·   GARDEZ VOTRE LIGNE"
	if lane >= 0.0:
		return "TUNNEL   ·   BOOST COUPÉ"
	return "PONT   ·   RECHARGE À %d M" % ceili((gate - offset) / _outside) if offset < gate else ""


func present(distance: float) -> void:
	var early := charge_at(distance, _length) == EARLY
	if early == _early.visible and early != _late.visible:
		return
	_early.visible = early
	_late.visible = not early
	_sign.text = "CHARGE  /  ENTRÉE" if early else "CHARGE  /  SOMMET"


func _build_bridge(track: Node3D) -> void:
	# The top of the viaduct has its own drivable surface, UVs and camera
	# collider. The other route stays on the main road, under the gantries.
	var deck := SurfaceTool.new()
	deck.begin(Mesh.PRIMITIVE_TRIANGLES)
	var barrier := PackedVector3Array()
	var half_width := float(track.get_meta("width")) * 0.5
	for step in range(int(SPLIT), int(MERGE), 2):
		var left := -half_width / _scale
		var right := -OUTER_EDGE / _scale
		var a := _point(step, left) + Vector3.UP * 0.05
		var b := _point(step, right) + Vector3.UP * 0.05
		var c := _point(step + 2, right) + Vector3.UP * 0.05
		var d := _point(step + 2, left) + Vector3.UP * 0.05
		var corners := [a, b, c, d]
		for i: int in [0, 2, 1, 0, 3, 2]:
			deck.set_uv(Vector2(0 if i in [0, 3] else 1, step if i < 2 else step + 2))
			deck.add_vertex(corners[i])
		var up := Vector3.UP * 2.8
		barrier.append_array(PackedVector3Array([a,d,d+up, a,d+up,a+up]))
		var e := _point(step, 0)
		var f := _point(step + 2, 0)
		up = Vector3.UP * 10.0
		barrier.append_array(PackedVector3Array([e,f,f+up, e,f+up,e+up]))
	deck.index()
	deck.generate_normals()
	var road := MeshInstance3D.new()
	road.name = "Viaduct"
	road.mesh = deck.commit()
	_deck_material = Presentation.road_for(track.get_meta("spec"), half_width - OUTER_EDGE, _length, DARK, MINT)
	_deck_material.set_shader_parameter("lap_meters", _length)
	road.material_override = _deck_material
	add_child(road)
	_collider("ViaductSurface", road.mesh.get_faces(), Collision.TRACK_SURFACE_LAYER)
	_collider("DividerAndRail", barrier, Collision.TRACK_BARRIER_LAYER)


func footprints(bodies: PackedVector4Array, count: int) -> void:
	# The viaduct uses its own UV centre. Keep the low-cost projected
	# silhouettes when the player has disabled shadow maps.
	var deck := bodies.duplicate()
	var centre := 0.5 * (_scale / (2 * Safety.LANE_SCALE) + OUTER_EDGE)
	for i in count:
		deck[i].x += centre
	_deck_material.set_shader_parameter("footprints", deck)
	_deck_material.set_shader_parameter("racers", count)


func _collider(id: String, faces: PackedVector3Array, layer: int) -> void:
	var body := StaticBody3D.new()
	body.name = id
	body.collision_layer = layer
	body.collision_mask = 0
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body)


func _build_tunnel() -> void:
	var entry := _curve.sample_baked_with_rotation(SPLIT, true, true)
	_box(entry, Vector3(0, 11.6, 0), Vector3(38.5, 3.2, 1.2), DARK)
	_box(entry, Vector3(-18.6, 5.2, 0), Vector3(1.0, 11.6, 1.3), STEEL)
	_box(entry, Vector3(0, 13.25, 0), Vector3(38.7, 0.27, 1.7), STEEL)
	for side: int in [-1, 1]:
		var tint := MINT if side < 0 else GOLD
		for i in 4:
			_box(entry, Vector3(side * 18.52, 1.25 + 2.45 * i, 0.8), Vector3(0.52, 1.68, 0.12), tint)
			var angled := entry.rotated_local(Vector3.BACK, -side * 0.43)
			angled.origin = entry * Vector3(side * 18.52, 10.74 + 0.5 * i, 0.68)
			_box(angled, Vector3.ZERO, Vector3(1.0, 0.20, 0.14), tint)
		_box(entry, Vector3(side * 9.4, 10.2, 0.7), Vector3(16.2, 0.18, 0.15), tint)
		for i in 3:
			var start := _curve.sample_baked_with_rotation(ENTRY - 8 + 7 * i, true, true)
			_box(start, Vector3(side * (2.5 + 2 * i), 0.1, 0), Vector3(0.4, 0.05, 6), tint, -side * 0.28)
	for i in 12:
		var offset := SPLIT + 6.0 * i
		var frame := _curve.sample_baked_with_rotation(offset, true, true)
		var section := _curve.sample_baked_with_rotation(offset + 3.0, true, true)
		var raised := on_bridge(section, offset + 3.0)
		# The box lengths account for the difference between the two radii.
		_box(section, Vector3(0.82, 5, 0), Vector3(2.85, 10.8, 6.18), DARK)
		_box(section, Vector3(10, 10.5, 0), Vector3(18, 0.72, 6.22), DARK)
		_box(section, Vector3(18.45, 5, 0), Vector3(0.86, 10.5, 6.15), DARK)
		for x: float in [2.4, 17.9]:
			_box(frame, Vector3(x, 4.8, 0), Vector3(0.46, 9.8, 0.52), STEEL)
			if i % 2 == 1 and x < 10:
				for j in 3:
					# Chevrons repeat the bend direction between the ribs.
					for side: int in [-1, 1]:
						var plate := section.rotated_local(Vector3.RIGHT, side * 0.76)
						plate.origin = section * Vector3(x + 0.31, 4.9 + side * 0.49, 1.12 - 1.1 * j)
						_box(plate, Vector3.ZERO, Vector3(0.1, 1.48, 0.2), GOLD)
			_box(section, Vector3(x, 2.5, 0), Vector3(0.28, 0.16, 6.12), GOLD)
			_box(section, Vector3(x, 8.8, 0), Vector3(0.32, 0.1, 6.12), GOLD)
		_box(frame, Vector3(10.0, 9.8, 0), Vector3(16, 0.56, 0.65), STEEL)
		_box(frame, Vector3(10.0, 9.46, 0), Vector3(9.8, 0.12, 0.25), LIGHT)
		for x: float in [-18.1, -0.65]:
			_box(raised, Vector3(x, 0, 0), Vector3(0.44, 2.8, 8.1), STEEL)
			_box(raised, Vector3(x, 1.45, 0), Vector3(0.49, 0.16, 8.1), MINT)
			_box(raised, Vector3(x, 1.6, 0), Vector3(0.51, 2.5, 0.48), DARK)
		if i % 2 == 0:
			_box(raised, Vector3(-0.74, 5.6, 0), Vector3(0.26, 4.0, 0.22), MINT)
	for side: int in [-1, 1]:
		_box(entry, Vector3(0.8 + side * 0.72, 5.0, 0.35), Vector3(0.15, 9.8, 0.12), GOLD if side > 0 else MINT)


func _dock() -> void:
	# Meridian salvage shuttle cradled by the service truss above the fork.
	var frame := _curve.sample_baked_with_rotation(SPLIT + 10, true, true)
	var shuttle := MeshInstance3D.new()
	shuttle.name = "MeridianDrydock"
	shuttle.mesh = Models.new().shuttle()
	var coat := ShaderMaterial.new()
	coat.shader = preload("res://scripts/visual/living_world.gdshader")
	coat.set_shader_parameter("role", 1)
	shuttle.material_override = coat
	shuttle.transform = frame.translated_local(Vector3(0, 18.5, 0)).scaled_local(Vector3.ONE * 5.05)
	add_child(shuttle)
	# Exhaust clamps and circular radiator on the exposed aft bulkhead.
	var reactor := frame.translated_local(Vector3(0, 18.5, 13.72))
	for i in 24:
		var ray := reactor.rotated_local(Vector3.BACK, i * TAU / 24.0)
		_box(ray, Vector3(0, 4.8, 0), Vector3(1.37, 1.06, 1.58), STEEL)
		_box(ray, Vector3(0, 3.2, 0.18), Vector3(1.12, 2.92, 0.58), DARK)
		_box(ray, Vector3(0, 3.62, 0.51), Vector3(0.54, 0.27, 0.1), GOLD if i % 3 == 0 else LIGHT)
		_box(ray, Vector3(0, 1.7, 0.53), Vector3(0.48, 0.4, 0.27), MINT)
	_box(reactor, Vector3(0, 0, 0.27), Vector3(2.94, 2.94, 0.54), DARK)
	for bar in 3:
		_box(reactor, Vector3(0, (bar - 1) * 0.48, 0.72), Vector3(1.62, 0.22, 0.2), LIGHT)
	for side: int in [-1,1]:
		var x := 20.2 * side
		_box(frame, Vector3(x, 8.0, 0), Vector3(1.5, 25.0, 2.06), STEEL)
		_box(frame, Vector3(x, 18.8, 0), Vector3(2.2, 4.8, 3.6), DARK)
		_box(frame, Vector3(x, 18.8, 1.95), Vector3(0.65, 3.0, 0.18), GOLD)
		for z: float in [-2.7, 2.7]:
			_box(frame, Vector3(x * 0.81, 14.66, z), Vector3(9.5, 1.42, 1.15), STEEL)
			_box(frame, Vector3(x * 0.81, 14.72, z+0.65), Vector3(7.6, 0.16, 0.12), GOLD)
	_box(frame, Vector3(0, 13.14, 0), Vector3(42.4, 1.1, 5.42), DARK)


func _label(x: float, title: String, tint: Color) -> Label3D:
	var sign := Label3D.new()
	sign.transform = _curve.sample_baked_with_rotation(SPLIT, true, true).translated_local(Vector3(x, 11.72, 0.72))
	sign.font_size = 82
	sign.outline_size = 16
	sign.pixel_size = 0.02
	sign.modulate = tint
	sign.text = title
	add_child(sign)
	return sign


func _plate(offset: float) -> Node3D:
	var pad := MeshInstance3D.new()
	pad.name = "Charge%d" % int(offset)
	pad.transform = on_bridge(_curve.sample_baked_with_rotation(offset, true, true), offset)
	pad.position += pad.basis.x * (-CENTRE * _scale) + Vector3.UP * 0.17
	var slab := BoxMesh.new()
	slab.size = Vector3(13.5, 0.1, 5.0)
	pad.mesh = slab
	pad.material_override = Presentation.pad(MINT, false)
	pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pad)
	return pad


func _box(frame: Transform3D, centre: Vector3, size: Vector3, tint: Color, yaw := 0.0) -> void:
	if not _batches.has(tint):
		_batches[tint] = []
	var basis_local := Basis(Vector3.UP, yaw)
	var batch: Array = _batches[tint]
	batch.append(frame * Transform3D(basis_local.scaled_local(size), centre))


func _flush() -> void:
	# One instanced draw per finish, no per-frame movement on the structure.
	for tint: Color in _batches:
		var batch: Array = _batches[tint]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var box := BoxMesh.new()
		if tint in [STEEL, DARK]:
			box.material = MaterialLibrary.infrastructure(tint, 1.0)
		else:
			var glow := StandardMaterial3D.new()
			glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			glow.albedo_color = tint * 1.35
			box.material = glow
		mm.mesh = box
		mm.instance_count = batch.size()
		for i in batch.size():
			mm.set_instance_transform(i, batch[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	_batches.clear()
