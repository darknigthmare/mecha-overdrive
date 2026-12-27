extends SceneTree

const Wardrobe := preload("res://scripts/visual/paddock_wardrobe.gd")
const PAINT := Color("ea7c3e")
var _errors := 0
var _camera: Camera3D
var _capture := false

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_capture = "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	_camera = Camera3D.new()
	root.add_child(_camera)
	if _capture:
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color("233141")
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color("bacee7")
		env.ambient_light_energy = 1.24
		_camera.environment = env
		for i in 2:
			var key := DirectionalLight3D.new()
			key.light_energy = 1.25
			key.rotation_degrees = Vector3(-38, 34 + i * 180, 0)
			root.add_child(key)
	for i in 6:
		var actor := Wardrobe.pilot({"pilot": i, "suit": i % 4}, PAINT)
		root.add_child(actor)
		var head := actor.get_node("Helmet/Headset") as MeshInstance3D
		_check(head.mesh.get_surface_count() == 1, "portrait batch")
		Wardrobe.animate(actor, false)
		_check(not (head.material_override as ShaderMaterial).get_shader_parameter("active"), "rest portrait")
		Wardrobe.animate(actor, true)
		_check((head.material_override as ShaderMaterial).get_shader_parameter("active"), "animated portrait")
		_camera.position = Vector3(0.18, 1.77, 1.16)
		_camera.look_at(Vector3(0, 1.70, 0))
		_camera.fov = 43
		await _save("portrait_%d" % i)
		actor.free()
	var count := 0
	for c: Dictionary in GameDatabase.CHASSIS:
		var modules: Dictionary = (c.default_loadout as Dictionary).duplicate(true)
		modules.style = {"pilot": count % 6, "suit": count % 4}
		var model := MechaFactory.build(c, PAINT, true, modules)
		root.add_child(model)
		if model.get_meta("operator_presence") == "remote":
			_check(not model.has_node("CockpitCanopy") and not model.has_meta("pilot_controls"), c.id)
			model.free()
			continue
		count += 1
		model.set_camera_mode("tps")
		var head := model.get_node("CockpitCanopy/Headset") as MeshInstance3D
		_check(head.is_visible_in_tree() and model.onboard_face != null, c.id)
		_check(model.get_meta("web_mesh_budget_ok") and model.get_meta("visual_triangle_budget_ok"), c.id)
		_check(model.get_meta("cockpit_interior_budget_ok"), c.id)
		model.set_accessibility(true)
		_check(not model.onboard_face.get_shader_parameter("active"), "rest " + String(c.id))
		model.set_accessibility(false)
		model.set_motion(0.7, 0.6, false, 0.0)
		model._process(0.04)
		_check(float(model.onboard_face.get_shader_parameter("steering")) > 0.0, "heading " + String(c.id))
		_camera.position = head.global_position + Vector3(1.35, 0.66, -3.0)
		_camera.look_at(head.global_position - Vector3(0, 0.21, 0))
		_camera.fov = 39
		await _save("cockpit_" + String(c.id))
		model.set_camera_mode("fps")
		_check(not head.is_visible_in_tree(), "external occlusion " + String(c.id))
		var glove := model.get_node("FPSInteriorRoot/PilotGloveR") as MeshInstance3D
		var rest := glove.position
		CockpitVisuals.drive_instruments(model, {})
		_check(glove.is_visible_in_tree() and glove.position != rest, "control " + String(c.id))
		_camera.global_transform = model.camera_anchor("fps").global_transform
		_camera.fov = model.get_meta("first_person_fov")
		await _save("gloves_" + String(c.id))
		model.set_accessibility(true)
		CockpitVisuals.drive_instruments(model, {})
		_check(glove.position == rest, "rest " + String(c.id))
		model.set_camera_mode("tps")
		_check(not glove.is_visible_in_tree() and head.is_visible_in_tree(), "swap " + String(c.id))
		model.free()
		var rival := MechaFactory.build(c, PAINT, false, modules)
		_check(rival.has_node("CockpitCanopy/Headset") and not rival.has_meta("pilot_controls"), "rival " + String(c.id))
		_check(rival.get_meta("web_mesh_budget_ok") and rival.get_meta("visual_triangle_budget_ok"), c.id)
		rival.free()
	_check(count == 7, "onboard count")
	# Keep the UI viewport isolated from the standalone GPU photo session.
	await _team_switch()
	await process_frame
	if _errors == 0:
		print("PILOT PRESENCE PASS | 6 portraits, 7 crewed chassis, 3 remote, reduced motion, budgets")
	quit(0 if _errors == 0 else 1)


func _team_switch() -> void:
	var showroom := load("res://scenes/components/garage_preview.tscn") as PackedScene
	var preview := showroom.instantiate() as GaragePreview
	root.add_child(preview)
	var chassis: Dictionary = GameDatabase.CHASSIS[0]
	preview.configure(chassis, "#5EE7FF", chassis.default_loadout)
	preview.show_team(true)
	_check(not (preview.current_visual().get_node("CockpitCanopy/Headset") as MeshInstance3D).visible, "lineup disembark")
	preview.configure(chassis, "#FFDE43", chassis.default_loadout)
	var driver := preview.current_visual().get_node("CockpitCanopy/Headset") as MeshInstance3D
	_check(not driver.visible, "lineup rebuild")
	preview.show_team(false)
	_check(driver.visible, "lineup return")
	await process_frame
	if _capture:
		await RenderingServer.frame_post_draw
	preview.queue_free()
	await process_frame
	if _capture:
		await RenderingServer.frame_post_draw


func _save(label: String) -> void:
	if not _capture:
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://../.tmp/pilot217/")
	DirAccess.make_dir_recursive_absolute(folder)
	_check(root.get_texture().get_image().save_jpg(folder + label + ".jpg", 0.94) == OK, label)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_errors += 1
		push_error("PILOT PRESENCE " + label)
