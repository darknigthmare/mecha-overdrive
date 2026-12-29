extends TextureRect

## One transparent viewport for the three official machines. Once the reveal
## finishes its final frame is reused, including when the leaderboard changes.
const Factory := preload("res://scripts/mecha/mecha_factory.gd")
const MEDALS := [Color("ffac46"), Color("d9e1e4"), Color("dba17f")]
const DECK := preload("res://assets/textures/openai/race_ceremonial.png")

@onready var _viewport := SubViewport.new()
@onready var _camera := Camera3D.new()
@onready var _platforms := Node3D.new()
var _reveal: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_viewport.size = Vector2i(1050, 420)
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	texture = _viewport.get_texture()
	_viewport.add_child(_platforms)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = 6.0
	_camera.position = Vector3(0, 6.1, 21.0)
	_viewport.add_child(_camera)
	_camera.look_at(Vector3(0, 1.65, 0))
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#6788ac")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# Studio reflections on metals without a second viewport or dynamic probe.
	var cyclorama := ProceduralSkyMaterial.new()
	cyclorama.sky_top_color = Color("57606b")
	cyclorama.sky_horizon_color = Color("d0c4aa")
	cyclorama.ground_horizon_color = Color("414448")
	cyclorama.ground_bottom_color = Color("191b1d")
	cyclorama.sun_angle_max = 0
	environment.sky = Sky.new()
	environment.sky.sky_material = cyclorama
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_white = 3.8
	environment.ambient_light_color = Color("dce5eb")
	environment.ambient_light_energy = 0.70
	_camera.environment = environment
	_light(Vector3(-33, 38, 0), Color("ffecd1"), 1.45)
	_light(Vector3(-23, -138, 0), Color("c0daed"), 1.86)


func _light(angles: Vector3, tint: Color, power: float) -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = angles
	light.light_color = tint
	light.light_energy = power
	_viewport.add_child(light)


func present(entries: Array[Dictionary], reduced: bool) -> void:
	_platforms.process_mode = Node.PROCESS_MODE_DISABLED if reduced else Node.PROCESS_MODE_INHERIT
	if _reveal != null:
		_reveal.kill()
	_fan = null
	_camera.size = 6.0
	_camera.position = Vector3(0, 6.1, 21.0)
	_camera.look_at(Vector3(0, 1.65, 0))
	for prior in _platforms.get_children():
		prior.free()
	visible = not entries.is_empty()
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if not visible or DisplayServer.get_name() == "headless":
		return
	var animated := not reduced
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if animated else SubViewport.UPDATE_ONCE
	if animated:
		_reveal = create_tween().set_parallel(true)
		_reveal.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var original_grid: Array = []
	var session := get_node_or_null("/root/GameSession")
	if session != null:
		var config: Dictionary = session.call("current_config")
		original_grid = config.get("roster", [])
	for entry: Dictionary in entries:
		var rank := int(entry.position)
		var spec := entry
		for entrant: Dictionary in original_grid:
			if entrant.get("id", "") == entry.get("racer_id") and entrant.get("chassis_id") == entry.get("chassis_id"):
				spec = entrant
				break
		var base := Node3D.new()
		_platforms.add_child(base)
		var offset := 0.0 if rank == 1 else (-5.0 if rank == 2 else 5.0)
		if entries.size() == 2:
			offset = -3.75 if rank == 2 else 3.75
		elif entries.size() == 1:
			offset = 0.0
		var height := 1.0 if rank == 1 else (0.53 if rank == 2 else 0.30)
		base.position = Vector3(offset, height, 0.0)
		var color: Color = MEDALS[rank - 1]
		_disc(base, 2.29, -1.32, 2.4, Color("222527"))
		_disc(base, 2.31, -0.58, 0.035, color)
		_disc(base, 2.32, -0.19, 0.10, color)
		_disc(base, 2.32, -0.07, 0.14, Color.WHITE, true)
		_disc(base, 1.7, 0.008, 0.012, Color("141618"))
		var number := Label3D.new()
		number.text = "%02d" % rank
		number.position = Vector3(0, -0.87, 2.34)
		number.modulate = color
		number.font = MechaUITheme.SPEED
		number.font_size = 122
		number.outline_size = 6
		number.pixel_size = 0.0058
		base.add_child(number)
		var machine := _add_machine(base, entry, spec)
		if animated:
			var delay := (3 - rank) * 0.18
			_reveal.tween_property(base, "position:y", height, 0.72).from(height - 3.0).set_delay(delay)
			if machine != null:
				var yaw := machine.rotation.y
				_reveal.tween_property(machine, "rotation:y", yaw, 1.45).from(yaw + 0.68).set_delay(delay)
	if animated:
		_confetti()
		_reveal.tween_method(_ceremony, 0.0, 1.0, 3.8).set_trans(Tween.TRANS_LINEAR)
		_reveal.chain().tween_callback(_freeze)


func _freeze() -> void:
	_platforms.process_mode = Node.PROCESS_MODE_DISABLED
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


## One draw for both cannons. The skybox is transparent, so the two arcs
## stay inside the stage and settle before the final still is retained.
var _fan: MultiMesh


func _confetti() -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.055, 0.14, 0.008)
	var foil := StandardMaterial3D.new()
	foil.vertex_color_use_as_albedo = true
	foil.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = foil
	_fan = MultiMesh.new()
	_fan.transform_format = MultiMesh.TRANSFORM_3D
	_fan.use_colors = true
	_fan.mesh = mesh
	_fan.instance_count = 132
	for i in _fan.instance_count:
		_fan.set_instance_color(i, MEDALS[i % 3])
	var spray := MultiMeshInstance3D.new()
	spray.multimesh = _fan
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_platforms.add_child(spray)


func _ceremony(t: float) -> void:
	var easing := 1.0 - smoothstep(0.0, 0.9, t)
	_camera.position = Vector3(-3.1 * easing, 6.1 + 1.7 * easing, 21.0)
	_camera.look_at(Vector3(0, 1.65, 0))
	_camera.size = 6.0 + easing * 0.9
	for i in _fan.instance_count:
		var phase := float(i) * 2.39996
		var age := (t - 0.21 - 0.095 * sin(phase)) * 1.45
		var side := -1.0 if i % 2 else 1.0
		var path := Vector3(side * (6.7 - age * (5.0 + 2.6 * cos(phase))),
				-1.6 + 4.0 * age * (1.0 - age) * (5.9 + 1.25 * sin(phase * 2.0)),
				2.45 * sin(phase * 0.65))
		_fan.set_instance_transform(i, Transform3D(Basis(Vector3(0.6, 0.8, 0), phase + age * 20.0), path))


func _add_machine(base: Node3D, entry: Dictionary, spec: Dictionary) -> Node3D:
	var chassis_id := String(entry.get("chassis_id", ""))
	if not GameDatabase.has_chassis(chassis_id):
		return null
	var racer_id := String(entry.get("racer_id", ""))
	if not (entry.get("appearance", {}) as Dictionary).is_empty():
		spec = entry.appearance
	var chassis := GameDatabase.get_chassis(chassis_id)
	var pilot := GameDatabase.get_pilot(racer_id)
	var paint := Color.from_string(String(spec.get("paint", pilot.get("paint", chassis.get("paint", "#63eeff")))), Color.WHITE)
	var modules: Dictionary = Dictionary(spec.get("loadout", {})).duplicate(true)
	if spec.has("locomotion_id"):
		modules["locomotion_id"] = spec.locomotion_id
	var pivot := Node3D.new()
	base.add_child(pivot)
	const Styles := preload("res://scripts/data/workshop_style.gd")
	var identity: Variant = spec.get("occupied_style",spec.get("style",spec.get("identity")))
	if identity == null and racer_id != "player":
		identity = Styles.rival(racer_id)
	modules["style"] = Styles.sanitize(identity)
	const Wardrobe := preload("res://scripts/visual/paddock_wardrobe.gd")
	var driver := Wardrobe.pilot(modules.style, paint)
	Wardrobe.animate(driver, _viewport.render_target_update_mode == SubViewport.UPDATE_ALWAYS)
	driver.position = Vector3(-1.27 if base.position.x <= 0 else 1.27, 0.01, 1.53)
	driver.scale = Vector3.ONE * 0.69
	driver.rotation.y += -0.21 if base.position.x >= 0 else 0.21
	base.add_child(driver)
	var model := Factory.build(chassis, paint, racer_id == "player", modules)
	pivot.add_child(model)
	model.set_accessibility(true)
	model.set_motion(0.0, 0.0, false, 0.0)
	model.set_camera_mode("tps")
	if model.has_node("CockpitCanopy/Headset"):
		(model.get_node("CockpitCanopy/Headset") as MeshInstance3D).hide()
	model.process_mode = Node.PROCESS_MODE_DISABLED
	var bounds := AABB()
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if not part.is_visible_in_tree() or part.mesh == null:
			continue
		var box := (pivot.global_transform.affine_inverse() * part.global_transform) * part.get_aabb()
		bounds = bounds.merge(box) if bounds.has_volume() else box
	var center := bounds.get_center()
	model.position -= Vector3(center.x, bounds.position.y, center.z)
	var factor := minf(3.12 / maxf(0.5, bounds.size.y), 4.1 / maxf(0.5, maxf(bounds.size.x, bounds.size.z)))
	pivot.scale = Vector3.ONE * factor
	pivot.rotation.y = PI + (0.53 if base.position.x > 0 else -0.53)
	return pivot


func _disc(base: Node3D, radius: float, y: float, elevation: float, tint: Color, deck := false) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = elevation
	mesh.radial_segments = 48
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	if deck:
		material.albedo_texture = DECK
	else:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	var disc := MeshInstance3D.new()
	disc.mesh = mesh
	disc.position.y = y
	base.add_child(disc)
