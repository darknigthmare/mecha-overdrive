extends Node3D

## An optional line through the second half of a lap. These four lateral
## anchors are shared by the road mesh, electrical field and driver planning.
const WIDTH := 0.19
const SERVICE_WIDTH := 0.23
const POWER := 0.14
const GOLD := Color("ffcd48")
const BLUE := Color("62e8ff")
const OFFSET := Vector4(0.601, 0.671, 0.726, 0.805)
const FINAL_OFFSET := Vector4(0.699, 0.737, 0.776, 0.818)
const PROFILES := {
	"foundry": {"name":"La cale", "path":Vector4(-0.43, 0.44, -0.07, -0.42), "aid":"CHARGE",
		"hint":"Sous le palan, suis les chevrons vers la droite. À gauche, la plaque bleue recharge le boost."},
	"dunes": {"name":"Les miroirs", "path":Vector4(-0.12, -0.48, -0.46, 0.49), "aid":"FROID",
		"hint":"Garde la gauche sous les miroirs puis traverse vers la droite. Le passage bleu à droite refroidit le réacteur."},
	"glacier": {"name":"Le dégel", "path":Vector4(0.43, -0.46, -0.12, 0.39), "aid":"FROID",
		"hint":"Entre à droite et anticipe le retour à gauche sur le givre. À droite, la plaque froide prépare une nouvelle poussée."},
	"orbital": {"name":"Les remorqueurs", "path":Vector4(-0.46, 0.46, -0.27, 0.46), "aid":"BOUCLIER",
		"hint":"Les anneaux indiquent un slalom gauche, droite, gauche, droite. Reste à gauche au portique pour un bouclier."},
	"canopy": {"name":"Le canal des racines", "path":Vector4(0.12, -0.43, -0.47, 0.41), "aid":"RÉPARATION",
		"hint":"Suis la rive gauche jusqu’au dernier coude. Le passage bleu à droite répare coque et moteurs."},
	"tempest": {"name":"Le dos des tours", "path":Vector4(0.49, -0.47, 0.00, -0.45), "aid":"CHARGE",
		"hint":"Coupe la chicane de droite à gauche et reviens au centre. Si le boost manque, reste à droite au portique."},
	"abyss": {"name":"Le puits de verre", "path":Vector4(-0.26, 0.45, -0.44, -0.39), "aid":"BOUCLIER",
		"hint":"Passe à droite du sas puis reviens à gauche avant la descente. Le sas de gauche protège des contacts."},
	"caldera": {"name":"Le fourneau", "path":Vector4(-0.49, -0.39, 0.46, 0.15), "aid":"FROID",
		"hint":"Après le Creuset, reste à gauche puis traverse vers la droite. La plaque froide à gauche prépare la lave."},
}

var profile: Dictionary
var line_start: float
var line_end: float
var plate: float
var service: float
var _length: float
var _anchors: Vector4
var _path: Vector4
var _world: String


static func briefing(track_id: String) -> String:
	return String(PROFILES[track_id].hint) if PROFILES.has(track_id) else ""


static func enabled(config: Dictionary) -> bool:
	return PROFILES.has(config.get("track_id", "")) and config.get("mode") != "time_trial" and not config.has("k17_id") and (not config.has("tape_sun") or config.get("route_version") == 2 or config.get("route_version") == 3)


func install(track: Node3D) -> void:
	name = "TrackLines"
	track.add_child(self)
	_world = String(track.get_meta("spec").id)
	profile = PROFILES[_world]
	_path = profile.path
	_length = TrackFactory.track_length(track)
	# The final circuit already has a junction at 60% of the lap.
	_anchors = (FINAL_OFFSET if _world == "caldera" else OFFSET) * _length
	line_start = _anchors.x
	line_end = _anchors.w
	plate = _anchors.z if _world == "caldera" else _anchors.y
	service = -signf(target(plate)) * 0.42
	_road(track)
	_landmark(track)


func target(offset: float) -> float:
	for i in 3:
		if offset <= _anchors[i + 1]:
			return lerpf(_path[i], _path[i + 1], smoothstep(_anchors[i], _anchors[i + 1], offset))
	return _path.w


func prepare(context: Dictionary, state: Dictionary) -> void:
	var distance := float(state.distance)
	var offset := fposmod(distance, _length)
	if offset < line_start - 48.0 or offset >= line_end:
		return
	var diff := absf(float(state.lane) - target(offset))
	if offset >= line_start and diff < WIDTH:
		context["induction"] = POWER * (1.0 - smoothstep(WIDTH * 0.74, WIDTH, diff))
	if plate - 4.0 <= offset and offset < plate and absf(float(state.lane) - service) <= SERVICE_WIDTH:
		context["charge_distance"] = floorf(distance / _length) * _length + plate
		context["charge_kind"] = profile.aid
	if state.is_player or context.has("junction_target"):
		return
	var take_service := float(state.boost_energy) < 0.32
	match profile.aid:
		"FROID": take_service = float(state.heat) > 0.47 or take_service
		"RÉPARATION": take_service = float(state.armor_ratio) < 0.80 or state.drive_output != Vector2.ONE
		"BOUCLIER": take_service = float(state.armor_ratio) < 0.75 and not state.shielded
	if take_service and offset < plate and plate - offset < 53.0:
		context["line_target"] = service
	elif not state.boosting:
		context["line_target"] = target(offset + clampf(float(state.speed) * 0.30, 7.0, 20.0))


func notice(distance: float, lane: float, accelerating := true) -> String:
	var offset := fposmod(distance, _length)
	if offset < line_start - 47.0 or offset > line_end:
		return ""
	if offset < line_start:
		return "%s   ·   CHEVRONS +14 %%" % String(profile.name).to_upper()
	if offset < plate and plate - offset < 58.0:
		return "← %s   /   VITESSE →" % profile.aid if service < 0 else "← VITESSE   /   %s →" % profile.aid
	if accelerating and absf(lane - target(offset)) < WIDTH * 0.74:
		return "INDUCTION   ·   POINTE +14 %"
	return ""


func _road(track: Node3D) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var row := 0
	for aid: bool in [false, true]:
		var start := plate - 4.0 if aid else line_start
		var end := plate + 4.0 if aid else line_end
		var spans := ceili((end - start) / 1.5)
		for index in spans + 1:
			var offset := lerpf(start, end, float(index) / spans)
			var centre := service if aid else target(offset)
			for side in 2:
				var lane := centre + (2 * side - 1) * (SERVICE_WIDTH if aid else WIDTH)
				var frame := TrackFactory.sample_pose(track, offset, lane)
				surface.set_uv(Vector2(side, offset - start))
				surface.set_uv2(Vector2(float(aid), 0.0))
				surface.add_vertex(frame.origin + Vector3.UP * 0.12)
			if index < spans:
				for corner: int in [0, 3, 1, 0, 2, 3]:
					surface.add_index(row + corner)
			row += 2
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/world/track_lines.gdshader")
	var ribbon := MeshInstance3D.new()
	ribbon.name = "Induction"
	ribbon.mesh = surface.commit()
	ribbon.material_override = material
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ribbon)


func _landmark(track: Node3D) -> void:
	var gantry := Node3D.new()
	gantry.name = "Beacon_" + _world
	gantry.transform = TrackFactory.sample_pose(track, plate)
	add_child(gantry)
	var half := float(track.get_meta("width")) * 0.5 + 2.0
	var scale_m := float(track.get_meta("width")) * TrackSafety.LANE_SCALE
	var frame: Array[Transform3D] = []
	for side: int in [-1, 1]:
		var x := half * side
		_piece(frame, Vector3(x, 5.5, 0), Vector3(1.6, 18, 2.4))
		_piece(frame, Vector3(x * 0.89, 11.8, 0), Vector3(1.2, 9.0, 2.0), side * 0.85)
		match _world:
			"foundry": # suspended hoist
				_piece(frame, Vector3(x * 0.32, 18, 0), Vector3(0.4, 8, 0.4))
				_piece(frame, Vector3(x * 0.54, 21, 0), Vector3(half * 1.1, 2.6, 3.5))
			"dunes": # solar collector banks
				for i in 4:
					_piece(frame, Vector3(x * 0.55, 17.0, -4.5 + i * 3), Vector3(half - 2, 0.6, 2.5), 0.25 * side)
			"glacier":
				for i in 5:
					_piece(frame, Vector3(x + side * (2.6 + i * 1.9), 12, 0), Vector3(1.5, 28.0 - 3.0*i, 1.5), -side * 0.17)
			"orbital", "abyss":
				for i in 3:
					var z := (i - 1) * (12.0 if _world == "orbital" else 7.0)
					_piece(frame, Vector3(x, 6, z), Vector3(1.1, 16, 1.3))
					_piece(frame, Vector3(x * 0.76, 16.0, z), Vector3(half * 0.59, 1.3, 1.5), -side * 0.51)
					_piece(frame, Vector3(x * 0.25, 18.5, z), Vector3(half * 0.54, 1.3, 1.4))
			"canopy":
				for i in 6:
					_piece(frame, Vector3(x * 0.66, 17.5, -6.0 + i * 2.4), Vector3(half, 0.8, 1.5), -0.45 * side)
			"tempest":
				for i in 4:
					_piece(frame, Vector3(x, 18 + i * 2, 0), Vector3(6.5 + i * 1.6, 0.8, 5))
			"caldera":
				_piece(frame, Vector3(x * 0.56, 19.5, 0), Vector3(half * 1.23, 2.1, 3), -side * 0.48)
	_piece(frame, Vector3(0, 14, 0), Vector3(half * 2.0, 2.2, 2.8))
	var box := BoxMesh.new()
	box.material = MaterialLibrary.infrastructure(Color(track.get_meta("spec").palette.primary).darkened(0.42), 1.0)
	var bars := MultiMesh.new()
	bars.transform_format = MultiMesh.TRANSFORM_3D
	bars.mesh = box
	bars.instance_count = frame.size()
	for i in frame.size():
		bars.set_instance_transform(i, frame[i])
	var structure := MultiMeshInstance3D.new()
	structure.multimesh = bars
	structure.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gantry.add_child(structure)
	for aid: bool in [false, true]:
		var label := Label3D.new()
		label.position = Vector3(scale_m * (service if aid else target(plate)), 11.65, 1.6)
		label.text = profile.aid if aid else "VITESSE"
		label.modulate = BLUE if aid else GOLD
		label.font_size = 82
		label.pixel_size = 0.02
		label.outline_size = 16
		gantry.add_child(label)


func _piece(frame: Array[Transform3D], point: Vector3, size: Vector3, angle := 0.0) -> void:
	frame.append(Transform3D(Basis(Vector3.BACK, angle).scaled_local(size), point))
