extends SceneTree

## Exercise the same factory and live damage sequence as the hangar and race.
## Pass -- --all-mounts to measure every drive with the heaviest fittings.
var failures := 0
var max_meshes := 0
var max_triangles := 0
var models := 0
var shared := {}


func _initialize() -> void:
	call_deferred("_test")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _test() -> void:
	var all_mounts := "--all-mounts" in OS.get_cmdline_user_args()
	for chassis: Dictionary in GameDatabase.CHASSIS:
		for hero: bool in [true, false]:
			var hulls := {}
			for cut in 4:
				var number := cut + (0 if hero else 4)
				var style := {"hull":cut, "core":cut, "mobility":cut, "utility":cut, "livery":number, "vfx":number%6}
				var frame := MechaFactory.build(chassis, Color("eeab14"), hero, {"style":style})
				_budget(frame)
				_inspect(frame, style, hulls)
				frame.free()
			_check(hulls.size() == 4, String(chassis.id)+" four distinct hulls")
			if all_mounts:
				for config: Dictionary in LocomotionCatalog.get_configurations_for_family(String(chassis.id)):
					var style := {"hull":3,"core":1,"mobility":2,"utility":2,"livery":2,"vfx":1}
					var model := MechaFactory.build(chassis, Color.WHITE, hero, {"locomotion_id":config.id,"style":style})
					_budget(model)
					model.free()
	_check(shared.size() == 9, "each slot has three custom fitting meshes")
	if failures == 0:
		print("WORKS PASS ", models, " builds, 9 reusable fittings, 4 moulds, 8 prints, 6 jets, damage and repair, peak visible ", max_meshes, " meshes / ",max_triangles," triangles")
	quit(0 if failures == 0 else 1)


func _budget(frame: RacerVisual) -> void:
	models += 1
	var meshes := int(frame.get_meta("render_mesh_count"))
	var triangles := int(frame.get_meta("render_triangle_count"))
	max_meshes = maxi(max_meshes, meshes)
	max_triangles = maxi(max_triangles, triangles)
	_check(meshes <= 140 and triangles <= 50000, "%s visible %d/%d" % [frame.name, meshes, triangles])
	_check(bool(frame.get_meta("web_mesh_budget_ok")) and bool(frame.get_meta("visual_triangle_budget_ok")), String(frame.name)+" overall budget")


func _tick(frame: RacerVisual, count: int) -> void:
	for i in count:
		frame._process(1.0/60.0)


func _inspect(frame: RacerVisual, style: Dictionary, hulls: Dictionary) -> void:
	var label := String(frame.name) + " " + str(style)
	var print_count := 0
	var silhouette := []
	for child in frame.get_children():
		if not child.is_in_group("mecha_bodywork"):
			continue
		var panel := child as MeshInstance3D
		silhouette.append(panel.mesh.get_aabb())
		var mat := panel.material_override as ShaderMaterial
		if mat != null and mat.shader == frame.impact_rig.SkinShader:
			_check(mat.get_shader_parameter("livery") == style.livery, label+" selected print")
			print_count += 1
	hulls[silhouette] = true
	_check((print_count > 0) == (int(style.livery) > 0), label+" printable surfaces")
	var exhaust := frame.exhaust.material_override as ShaderMaterial
	_check(exhaust.get_shader_parameter("jet_type") == style.vfx, label+" jet profile")
	frame.set_drive_condition(Vector2.ZERO,Vector2.ZERO)
	frame.set_module_inputs(0.9,0.87,true,0.8)
	frame.set_motion(0.91,0.74,true,0.0,0.0)
	_tick(frame,10)
	frame.set_drive_condition(Vector2(0.68,0),Vector2(0.88,0))
	_tick(frame,10)
	for side in frame.impact_rig.sides:
		for plate in side.plates:
			if side.active and plate.original is ShaderMaterial:
				_check(plate.surface.get_shader_parameter("livery") == style.livery, label+" paint retained through impact")
	for rack in frame.module_dynamics._racks:
		var detail := rack.node.get_node("ManufacturingDetail")
		_check(bool(detail.get_meta("triangle_budget_ok")), label+" slot budget "+rack.slot+" "+str(detail.get_meta("triangle_count")))
		_check(rack.fittings.size() == (0 if style[rack.slot] == 0 else 2), label+" paired "+rack.slot)
		for mount in rack.fittings:
			var part := mount.node as MeshInstance3D
			if not shared.has(mount.role):
				shared[mount.role] = part.mesh
			_check(shared[mount.role] == part.mesh, label+" mesh reuse")
			_check(mount.node.transform.is_finite(), label+" finite pose")
			_check((mount.last_state.z > 0.6) == (mount.side < 0), label+" isolated wear")
	frame.set_drive_condition(Vector2.ZERO,Vector2.ZERO,true)
	_tick(frame,64)
	for side in frame.impact_rig.sides:
		for plate in side.plates:
			_check(plate.original == plate.part.material_override, label+" repaired paint")
	frame.set_camera_mode("fps")
	frame.set_accessibility(true)
	_tick(frame,1)
	_check(not frame.exhaust.visible, label+" suppressed effects")
	for rack in frame.module_dynamics._racks:
		for mount in rack.fittings:
			_check(mount.last_state.z == 0.0 and not mount.node.visible and mount.node.transform.is_equal_approx(mount.rest),label+" repaired fitting and reduced motion")
