extends Node3D
## Cosmetic work order for the last race. Only the dock advances the clock.
## The parked visual owns the crew, so changing chassis removes the entire job.
signal completed

const Worker := preload("res://scripts/world/dock_pilot.gd")
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const DURATION := 10.0
const FLOOR := 0.355
var done := false
var progress := 0.0
var _craft: RacerVisual
var _wear := Vector2.ZERO
var _hull := 0.0
var _crew: Array[Mechanic] = []
var _panel: MeshInstance3D
var _flanks: Dictionary[Vector3, MeshInstance3D] = {}
var _original: Material
var _skin: ShaderMaterial
var _area := ""


## Use remaining wear, never the loss record, which includes temporary heat
## and can stay high even after the driver repaired both units on the track.
static func capture(snapshot: Dictionary, config: Dictionary) -> Dictionary:
	var wear := Vector2.ZERO
	if config.get("drive_damage", false) and snapshot.get("drive_wear") is Vector2:
		wear = snapshot.drive_wear
	var armor: Variant = snapshot.get("armor_ratio", 1.0)
	if not (armor is int or armor is float):
		return {}
	return read({
		"craft": snapshot.get("chassis_id", config.get("category_chassis_id")),
		"track": config.get("track_id"),
		"left": wear.x, "right": wear.y, "hull": 1.0 - float(armor)
	})


static func read(value: Variant) -> Dictionary:
	if not value is Dictionary:
		return {}
	var report: Dictionary = value
	if not report.get("craft") is String or not GameDatabase.has_chassis(report.craft):
		return {}
	if not report.get("track") is String or not GameDatabase.has_track(report.track):
		return {}
	var clean := {"craft": report.craft, "track": report.track}
	for key: String in ["left", "right", "hull"]:
		var ratio: Variant = report.get(key)
		if not (ratio is int or ratio is float) or not is_finite(float(ratio)):
			return {}
		clean[key] = clampf(float(ratio), 0.0, 1.0)
	return clean if clean.left + clean.right + clean.hull > 0 else {}


func setup(parked: RacerVisual, report: Dictionary, quiet: bool) -> void:
	var ticket := read(report)
	if _craft or ticket.is_empty() or ticket.craft != parked.get_meta("chassis_id", ""):
		return
	_craft = parked
	_wear = Vector2(ticket.left, ticket.right)
	_hull = ticket.hull
	# Keep crew at human scale, standing on the platform in local chassis axes.
	scale = Vector3.ONE / parked.scale
	position.y = (FLOOR - parked.position.y) / parked.scale.y
	var bounds := _inspect()
	if _wear.x > 0.0:
		_staff(Vector3.LEFT, bounds, quiet)
		_area = "Flanc gauche"
	if _wear.y > 0.0:
		_staff(Vector3.RIGHT, bounds, quiet)
		_area = "Deux flancs" if _wear.x > 0.0 else "Flanc droit"
	if _crew.is_empty():
		_staff(Vector3.FORWARD, bounds, quiet)
		_area = "Blindage"
	_apply()


func status() -> String:
	if not _craft:
		return ""
	if done:
		return "Mécha remis en état"
	return "%s · Réparation %d %%" % [_area, int(progress * 100.0)]


func advance(dt: float) -> void:
	if not _craft or done or dt <= 0.0 or not is_finite(dt):
		return
	progress = minf(1.0, progress + dt / DURATION)
	done = is_equal_approx(progress, 1.0)
	if done:
		progress = 1.0
	_apply()
	if done:
		completed.emit()


func _apply() -> void:
	var remaining := 1.0 - smoothstep(0.1, 0.95, progress)
	_craft.set_drive_condition(_wear * remaining, Vector2.ZERO)
	# No new collision impulse for an old dent on a stationary vehicle.
	_craft.damage_ratio = _hull * remaining
	if _skin:
		var seam := progress if progress > 0.0 and not _craft.reduced_motion else -1.0
		_skin.set_shader_parameter("condition", Vector3(_craft.damage_ratio, 0, seam))
		if done:
			_panel.material_override = _original
	for tech in _crew:
		tech.service(progress, _craft.impact_rig.residue.exposure.w > 0.0)


## The central shell has no lateral damage channel. Give only this instance
## the same crease and weld as a race panel, preserving its original livery.
func _inspect() -> AABB:
	var inverse := global_transform.affine_inverse()
	var bounds := AABB()
	var largest := 0.0
	var distance := {Vector3.LEFT: 0.0, Vector3.RIGHT: 0.0}
	for child: Node in _craft.find_children("*", "MeshInstance3D", true, false):
		var part := child as MeshInstance3D
		if not part.visible or not part.mesh:
			continue
		var box := (inverse * part.global_transform) * part.get_aabb()
		bounds = bounds.merge(box)
		if part.is_in_group("mecha_bodywork") or part.name == &"Nacelle":
			var center := box.get_center()
			var normal := Vector3.RIGHT if center.x > 0 else Vector3.LEFT
			# Prefer an exposed panel close to the middle of the flank.
			var reach := absf(center.x) + 0.4 * box.size.x - 0.2 * absf(center.z)
			if absf(center.x) > 0.05 and reach > distance[normal]:
				distance[normal] = reach
				_flanks[normal] = part
		if _hull <= 0.0 or part.get_parent() != _craft or absf(part.position.x) > 0.01:
			continue
		var coat := part.material_override
		if not coat or not (coat.has_meta("paintwork") or coat is ShaderMaterial):
			continue
		# Prefer an exterior shell over the underlying core. The Orb uses
		# its central sphere directly as its painted surface.
		if part.is_in_group("mecha_bodywork"):
			var area := box.size.x * box.size.y
			if area > largest:
				largest = area
				_panel = part
		elif not _panel:
			_panel = part
	if _panel:
		_original = _panel.material_override
		if _original is ShaderMaterial:
			_skin = _original.duplicate() as ShaderMaterial
		else:
			_skin = _craft.impact_rig._finish(_original as StandardMaterial3D)
		_craft.impact_rig.residue.bind(_skin)
		_panel.material_override = _skin
	return bounds


func _staff(normal: Vector3, bounds: AABB, quiet: bool) -> void:
	var front := normal == Vector3.FORWARD
	var pos := normal * (normal.dot(bounds.get_support(normal)) + 1.05)
	var panel: MeshInstance3D = _panel if front else _flanks.get(normal)
	if not panel:
		return
	# Aim at the exterior of the selected plate in its own local frame.
	var box := panel.get_aabb()
	var ray := panel.global_basis.inverse() * global_basis * normal
	var ratio := (ray / box.size).abs()
	var target := box.get_center() + 0.48 * ray / ratio[ratio.max_axis_index()]
	if not front:
		pos.z = to_local(panel.to_global(target)).z
	if pos.length() > 4.20:
		pos.y = -FLOOR
	var tech := Mechanic.new()
	add_child(tech)
	tech.position = pos
	tech.rotation.y = PI if front else normal.x * PI * 0.5
	tech.equip(panel, target, quiet, 2 if normal == Vector3.RIGHT else 0)
	_crew.append(tech)


class Mechanic extends Worker:
	var torch: MeshInstance3D
	var beam: MeshInstance3D
	var contact: MeshInstance3D
	var sparks: MultiMeshInstance3D
	var panel: MeshInstance3D
	var aim := Vector3.ZERO

	func equip(plate: MeshInstance3D, target: Vector3, quiet: bool, species: int) -> void:
		fit(species, 1, Color("ffae42"), quiet)
		panel = plate
		aim = target
		var handle := Batch.new()
		var palm := Grip.socket(1.0)
		handle.piston(palm,0.018,0.151,DARK,Vector3(0.56-PI/2,0,0))
		handle.mount(arms[1],"Poignée",Batch.coating())
		var tool := Batch.new()
		tool.box(Vector3.ZERO, Vector3(0.072,0.082,0.164),Color("c58527"))
		tool.piston(Vector3(0,0,-0.123),0.025,0.116,DARK,Vector3(PI/2,0,0))
		torch = tool.mount(arms[1], "Torche", Batch.coating())
		torch.position = palm-Vector3.BACK.rotated(Vector3.RIGHT,0.56)*0.067
		var ray := Batch.new()
		var light := Batch.coating(true)
		ray.box(Vector3(0, 0, -0.5), Vector3(0.025, 0.025, 1), Color("80faff"))
		beam = ray.mount(torch, "Faisceau", light)
		var pool := Batch.new()
		pool.dome(Vector3.ZERO, Vector3.ONE * 0.086, Color("fff3bf"))
		contact = pool.mount(self, "Soudure", light)

	func service(fraction: float, rinsing: bool) -> void:
		var t := DURATION * fraction
		# Keep the repair clock running but isolate the arc during the rinse.
		var working := not rinsing and fraction >= 0.08 and fraction <= 0.92
		pose(Vector2.ZERO, 0.0, t, true)
		set_grip(1,0.89,0.09 if working else -0.36)
		set_grip(0,0.21+0.18*sin(2.1*t) if not reduced else 0.21)
		contact.visible = working
		beam.visible = working
		if sparks and not working: sparks.hide()
		var reach := float(working) if reduced else smoothstep(0.0, 0.08, minf(fraction, 1.0 - fraction))
		if rinsing: reach *= .32
		var sweep := 0.0 if reduced else sin(3.2 * t)
		contact.position = to_local(panel.to_global(aim)) + Vector3(0.16 * sweep, 0.0, 0.0)
		var pitch := clampf(atan2(contact.position.y - head.position.y, -contact.position.z), -0.5, 0.6)
		head.rotation = Vector3(pitch * reach, 0, 0)
		arms[0].rotation.x *= reach
		arms[1].rotation.x = (1.04 + 0.65 * pitch + 0.14 * sweep) * reach
		torch.rotation = Vector3(-PI / 2, 0, 0)
		if working:
			torch.look_at(contact.global_position)
			beam.scale.z = torch.global_position.distance_to(contact.global_position)
			var tier := int(get_viewport().get_meta(&"weather_quality",1))
			if not reduced and tier > 0:
				_weld(t,tier)
			elif sparks:
				sparks.hide()


	func _weld(t: float, tier: int) -> void:
		# Each contact emits at most a dozen hot fragments in one draw.
		if not sparks:
			sparks = MultiMeshInstance3D.new()
			sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			contact.add_child(sparks)
			var pieces := MultiMesh.new()
			pieces.transform_format = MultiMesh.TRANSFORM_3D
			pieces.use_colors = true
			var dash := BoxMesh.new()
			dash.size = Vector3(.012,.012,.075)
			dash.material = Batch.coating(true)
			pieces.mesh = dash
			pieces.instance_count = 12
			sparks.multimesh = pieces
		sparks.show()
		var pieces := sparks.multimesh
		pieces.visible_instance_count = 6 if tier == 1 else 12
		for i in pieces.visible_instance_count:
			var u := fposmod(t*2.35+.618*i,1.0)
			var age := u*.425
			var speed := Vector3(1.42*sin(i*3.97),.9+.73*cos(i*4.86),.32+.51*absf(sin(i*1.72)))
			var p := speed*age + Vector3.DOWN*4.9*age*age
			var velocity := speed + Vector3.DOWN*9.8*age
			var axes := Basis.looking_at(velocity).scaled(Vector3.ONE*(1.0-.83*u))
			pieces.set_instance_transform(i,Transform3D(axes,p))
			pieces.set_instance_color(i,Color("ffe898").lerp(Color("f67225"),u))
