class_name GaragePitCrew
extends Node3D

## Lightweight procedural pit crew for the full-screen garage. The silhouettes,
## roles and animation language are original to the Nexus racing paddock.

const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const CREW_TEXTURE: Texture2D = preload("res://assets/textures/openai/garage_crew.png")

const CYAN := Color("61E7FF")
const ORANGE := Color("FF8A48")
const YELLOW := Color("FFD95A")
const NAVY := Color("172838")
const STEEL := Color("667988")
const VISOR := Color("9AF4FF")

var _chassis_mat := Batch.coating()
var _light_mat := Batch.coating(true)
var _heads: Array[Node3D] = []
var reduced_motion := false
var _phase := 0.0
var _inspection_arm: Node3D
var _engineer_arm: Node3D
var _robot_arm: Node3D
var _drone: Node3D
var _scan_disc: MeshInstance3D
var _inspector: Node3D
var _engineer: Node3D
var _service_bot: Node3D
var _toolbox: Node3D
var _sparks: Array[MeshInstance3D] = []
var _drone_base_y := 2.25

var _suit_cyan: StandardMaterial3D
var _suit_orange: StandardMaterial3D
var _tool_material: StandardMaterial3D
var _dark_material: StandardMaterial3D
var _steel_material: StandardMaterial3D
var _cyan_glow: StandardMaterial3D
var _yellow_glow: StandardMaterial3D


func _ready() -> void:
	_build_materials()
	_build_crew()
	set_meta(&"pit_crew_actor_count", 4)
	set_meta(&"web_lightweight", true)
	set_reduced_motion(reduced_motion)


func _process(delta: float) -> void:
	if reduced_motion:
		return
	_phase += delta
	var reach := smoothstep(-0.2, 0.7, sin(_phase * 1.35))
	_apply_pivot_wave(_inspection_arm, reach * 0.36, Vector3.RIGHT)
	for i in _heads.size():
		_heads[i].rotation = Vector3(-0.11 - reach * 0.25, sin(_phase + i) * 0.32, 0)
	_apply_pivot_wave(_engineer_arm, sin(_phase * 2.8 + 0.8) * 0.26, Vector3.RIGHT)
	_apply_pivot_wave(_robot_arm, sin(_phase * 1.55 + 1.4) * 0.22, Vector3.FORWARD)
	if is_instance_valid(_drone):
		_drone.position.y = _drone_base_y + sin(_phase * 1.7) * 0.12
		_drone.rotation.y = 0.34 + sin(_phase * 1.12) * 0.49
		_drone.rotation.z = sin(_phase * 1.7) * 0.08
	if is_instance_valid(_scan_disc):
		var scan_scale := 0.72 + (sin(_phase * 2.2) * 0.5 + 0.5) * 0.34
		_scan_disc.scale = Vector3(scan_scale, 1.0, scan_scale)
	for index in range(_sparks.size()):
		var spark := _sparks[index]
		var pulse := fmod(_phase * 1.9 + float(index) * 0.21, 1.0)
		spark.visible = pulse < 0.24
		spark.position = Vector3((float(index) - 1.0) * pulse * 0.64, 0.93 + pulse * 0.71, -pulse * 0.6)
		spark.scale = Vector3.ONE * (0.7 + pulse * 0.8)


func set_reduced_motion(enabled: bool) -> void:
	reduced_motion = enabled
	set_process(not reduced_motion)
	_restore_rest_pose()
	for spark: MeshInstance3D in _sparks:
		spark.visible = false


## Keeps the crew outside the selected frame, including the widest locomotion
## modules, while preserving the centre sightline to the mecha.
func arrange_around(vehicle_radius: float) -> void:
	var spread := clampf(vehicle_radius + 1.14, 3.86, 4.62)
	# The camera approaches from +X/+Z. Distribute actors along its image plane
	# so every silhouette stays human-sized instead of looming in the foreground.
	if is_instance_valid(_inspector):
		_inspector.position = Vector3(-spread * 0.81, 0.0, spread * 0.60)
		_face_stage(_inspector)
		_inspector.rotate_y(-0.32)
	if is_instance_valid(_engineer):
		_engineer.position = Vector3(spread * 0.92, 0.0, -spread * 0.44)
		_face_stage(_engineer)
		_engineer.rotate_y(0.39)
	if is_instance_valid(_service_bot):
		_service_bot.position = Vector3(-spread * 1.06, 0.0, -spread * 0.185)
		_face_stage(_service_bot)
	if is_instance_valid(_drone):
		_drone.position.x = spread * 0.60
		_drone.position.z = -spread * 0.98
	if is_instance_valid(_toolbox):
		_toolbox.position = Vector3(spread * 0.91, 0.34, -spread * 0.02)


func actor_count() -> int:
	return get_tree().get_nodes_in_group(&"garage_pit_crew_actor").filter(
		func(actor: Node) -> bool: return is_ancestor_of(actor)
	).size()


func _build_materials() -> void:
	_suit_cyan = _material(Color("46C8D8"), CYAN, 0.45, 0.42, true)
	_suit_orange = _material(Color("E8793C"), ORANGE, 0.38, 0.48, true)
	_tool_material = _material(Color("8A98A1"), Color.TRANSPARENT, 0.72, 0.28, true)
	_dark_material = _material(NAVY, Color.TRANSPARENT, 0.65, 0.32)
	_steel_material = _material(STEEL, Color.TRANSPARENT, 0.72, 0.4)
	_cyan_glow = _material(Color("1C5663"), CYAN, 0.3, 0.25)
	_yellow_glow = _material(Color("6A5220"), YELLOW, 0.2, 0.3)


func _build_crew() -> void:
	_inspector = _build_humanoid(
		"NexusInspector", Vector3(-3.0, 0.0, 0.35), _suit_cyan, "inspection", true
	)
	_engineer = _build_humanoid(
		"VectorEngineer", Vector3(3.0, 0.0, -1.65), _suit_orange, "tool_calibration", false
	)
	_service_bot = _build_service_bot()
	_drone = _build_diagnostic_drone()
	_toolbox = Node3D.new()
	_toolbox.name = "OpenAIToolCrate"
	add_child(_toolbox)
	_part(_toolbox, "Crate", _box(Vector3(1.1, 0.62, 0.62)), _tool_material)
	_part(_toolbox, "CrateLatch", _box(Vector3(0.34, 0.08, 0.66)), _yellow_glow, Vector3(0.0, 0.08, 0.0))
	var latches := Batch.new()
	for side: float in [-1.0, 1.0]:
		latches.box(Vector3(side * 0.4, 0, 0), Vector3(0.07, 0.65, 0.65), STEEL)
		latches.box(Vector3(side * 0.4, 0.1, 0.34), Vector3(0.10, 0.11, 0.04), ORANGE)
	latches.box(Vector3(0, 0.34, 0), Vector3(0.31, 0.07, 0.09), STEEL)
	latches.mount(_toolbox, "Fasteners", _chassis_mat)
	arrange_around(2.2)


func _build_humanoid(
	actor_name: String,
	actor_position: Vector3,
	suit_material: StandardMaterial3D,
	role: String,
	is_inspector: bool
) -> Node3D:
	var actor := Node3D.new()
	actor.name = actor_name
	actor.position = actor_position
	actor.scale = Vector3.ONE * 0.88
	actor.add_to_group(&"garage_pit_crew_actor")
	actor.set_meta(&"actor_kind", "humanoid")
	actor.set_meta(&"pit_role", role)
	add_child(actor)
	_face_stage(actor)

	var accent := Color("3299b0") if is_inspector else Color("da6829")
	var shell := Batch.new()
	# Fitted suit, harness and separate joint guards. Only the helmet and
	# arms need their own transform; boots stay planted on the deck.
	shell.piston(Vector3(0, 1.22, 0), 0.22, 0.56, NAVY, Vector3.ZERO, 1.38)
	shell.piston(Vector3(0, 1.02, 0), 0.25, 0.09, STEEL)
	shell.piston(Vector3(0, 1.47, 0), 0.31, 0.14, accent, Vector3.ZERO, 0.78)
	shell.piston(Vector3(0, 1.57, 0), 0.17, 0.15, STEEL)
	shell.box(Vector3(0, 1.29, 0.25), Vector3(0.34, 0.47, 0.26), STEEL)
	for side: float in [-1.0, 1.0]:
		var x := side * 0.151
		var z := side * 0.082
		shell.box(Vector3(x, 1.39, -0.212), Vector3(0.075, 0.31, 0.07), STEEL, Vector3(0, 0, side * -0.2))
		shell.piston(Vector3(x, 0.77, z * 0.5), 0.106, 0.46, STEEL, Vector3(side * -0.17, 0, 0), 1.23)
		shell.piston(Vector3(x, 0.35, z), 0.129, 0.42, NAVY, Vector3.ZERO, 0.78)
		shell.piston(Vector3(x, 0.44, z), 0.124, 0.06, accent)
		shell.box(Vector3(x, 0.56, z - 0.072), Vector3(0.179, 0.164, 0.149), STEEL)
		shell.box(Vector3(x, 0.115, z - 0.045), Vector3(0.218, 0.172, 0.397), NAVY)
		shell.box(Vector3(x, 0.032, z - 0.045), Vector3(0.232, 0.06, 0.412), STEEL)
	shell.mount(actor, "PressureSuit", _chassis_mat)
	_part(actor, "ChestGuard", _box(Vector3(0.22, 0.21, 0.13)), suit_material, Vector3(0, 1.35, -0.217))
	var head := Node3D.new()
	head.name = "Helmet"
	head.position = Vector3(0, 1.78, 0)
	actor.add_child(head)
	_heads.append(head)
	var helmet := Batch.new()
	helmet.dome(Vector3.ZERO, Vector3(0.238, 0.249, 0.243), accent)
	helmet.dome(Vector3(0, 0, -0.116), Vector3(0.229, 0.155, 0.188), NAVY)
	for side: float in [-1.0, 1.0]:
		helmet.piston(Vector3(side * 0.236, 0.004, 0), 0.099, 0.063, STEEL, Vector3(0, 0, PI / 2))
		helmet.piston(Vector3(side * 0.273, 0.004, 0), 0.056, 0.029, NAVY, Vector3(0, 0, PI / 2))
	helmet.mount(head,"Headset", _chassis_mat)
	var lens := Batch.new()
	lens.dome(Vector3(0, 0.034, -0.185), Vector3(0.192, 0.045, 0.132), VISOR)
	lens.mount(head, "Lens", _light_mat)
	var left_arm := _arm(actor, "InspectionArm" if is_inspector else "SupportArm", -0.321, -0.06)
	var right_arm := _arm(actor, "TabletArm" if is_inspector else "ToolArm", 0.321, 0.06)
	if is_inspector:
		_inspection_arm = left_arm
		_part(right_arm, "DiagnosticTablet", _box(Vector3(0.34, 0.08, 0.46)), _tool_material, Vector3(-0.08, -0.61, -0.47), Vector3(0.68, 0.0, 0.0))
		_part(right_arm, "TabletScreen", _box(Vector3(0.25, 0.025, 0.32)), _cyan_glow, Vector3(-0.08, -0.55, -0.47), Vector3(0.68, 0.0, 0.0))
	else:
		_engineer_arm = right_arm
		_part(right_arm, "VectorWrench", _cylinder(0.055, 0.56), _tool_material, Vector3(0.0, -0.53, -0.59), Vector3(PI * 0.5, 0.0, 0.0))
		_part(right_arm, "WrenchEmitter", _sphere(0.08), _yellow_glow, Vector3(0, -0.53, -0.89))
	return actor


func _arm(actor: Node3D, arm_name: String, x_position: float, rest_z: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = arm_name
	pivot.position = Vector3(x_position, 1.51, 0.0)
	pivot.rotation = Vector3(0.43 if arm_name == "ToolArm" else 0.10, 0.0, rest_z)
	pivot.set_meta(&"rest_rotation", pivot.rotation)
	actor.add_child(pivot)
	var arm := Batch.new()
	arm.piston(Vector3(0, -0.19, 0), 0.093, 0.35, STEEL, Vector3.ZERO, 1.16)
	arm.dome(Vector3(0, -0.048, 0), Vector3(0.143, 0.136, 0.136), Color("93a8b7"))
	arm.piston(Vector3(0, -0.185, 0), 0.112, 0.043, ORANGE)
	arm.piston(Vector3(0, -0.36, 0), 0.094, 0.204, NAVY, Vector3(0, 0, PI / 2))
	arm.piston(Vector3(0, -0.447, -0.17), 0.097, 0.36, STEEL, Vector3(1.05, 0, 0), 1.11)
	arm.piston(Vector3(0, -0.49, -0.259), 0.106, 0.063, NAVY, Vector3(1.05, 0, 0))
	arm.dome(Vector3(0, -0.54, -0.34), Vector3(0.091, 0.091, 0.121), NAVY)
	arm.mount(pivot, "ArticulatedSleeve", _chassis_mat)
	return pivot


func _build_service_bot() -> Node3D:
	var actor := Node3D.new()
	actor.name = "TorqueServiceBot"
	actor.position = Vector3(-2.2, 0.0, -2.7)
	actor.add_to_group(&"garage_pit_crew_actor")
	actor.set_meta(&"actor_kind", "robot")
	actor.set_meta(&"pit_role", "reactor_service")
	add_child(actor)
	_face_stage(actor)
	var body := Batch.new()
	body.box(Vector3(0, 0.28, 0), Vector3(0.82, 0.27, 0.69), NAVY)
	body.piston(Vector3(0, 0.47, 0), 0.38, 0.28, STEEL, Vector3.ZERO, 0.58)
	body.piston(Vector3(0, 0.71, 0), 0.23, 0.29, NAVY)
	body.piston(Vector3(0, 0.93, 0), 0.35, 0.24, Color("d25f22"), Vector3.ZERO, 0.91)
	body.dome(Vector3(0, 1.03, 0), Vector3(0.3, 0.17, 0.3), STEEL)
	body.box(Vector3(0, 0.96, -0.29), Vector3(0.44, 0.17, 0.14), NAVY)
	for side: float in [-1.0, 1.0]:
		for z: float in [-0.225, 0.225]:
			var axle := Vector3(0, 0, PI / 2)
			body.piston(Vector3(side * 0.407, 0.21, z), 0.21, 0.14, NAVY, axle)
			body.piston(Vector3(side * 0.487, 0.21, z), 0.12, 0.034, STEEL, axle)
			body.piston(Vector3(side * 0.515, 0.21, z), 0.05, 0.025, ORANGE, axle)
	body.mount(actor,"ServiceBody", _chassis_mat)
	_part(actor, "StatusEye", _box(Vector3(0.29, 0.067, 0.04)), _cyan_glow, Vector3(0.0, 0.96, -0.37))
	_robot_arm = Node3D.new()
	_robot_arm.name = "ArticulatedToolArm"
	_robot_arm.position = Vector3(-0.30, 0.94, -0.08)
	_robot_arm.rotation = Vector3(-0.96, 0.0, 0.48)
	_robot_arm.set_meta(&"rest_rotation", _robot_arm.rotation)
	actor.add_child(_robot_arm)
	_part(_robot_arm, "ArmRail", _cylinder(0.075, 0.72), _steel_material, Vector3(0.0, 0.32, 0.0))
	_part(_robot_arm, "FusionTool", _box(Vector3(0.18, 0.28, 0.18)), _tool_material, Vector3(0.0, 0.73, 0.0))
	_part(_robot_arm, "ToolGlow", _sphere(0.09), _yellow_glow, Vector3(0.0, 0.9, 0.0))
	for spark_index in range(3):
		var spark := _part(_robot_arm, "ServiceSpark%d" % spark_index, _box(Vector3(0.035, 0.12, 0.035)), _yellow_glow)
		spark.add_to_group(&"garage_pit_crew_spark")
		spark.visible = false
		_sparks.append(spark)
	return actor


func _build_diagnostic_drone() -> Node3D:
	var actor := Node3D.new()
	actor.name = "HaloDiagnosticDrone"
	actor.position = Vector3(1.75, _drone_base_y, -2.75)
	actor.add_to_group(&"garage_pit_crew_actor")
	actor.set_meta(&"actor_kind", "robot")
	actor.set_meta(&"pit_role", "aero_diagnostic")
	add_child(actor)
	var shell := Batch.new()
	var optics := Batch.new()
	shell.dome(Vector3.ZERO, Vector3(0.34, 0.205, 0.31), NAVY)
	shell.piston(Vector3(0, 0.15, 0), 0.258, 0.143, Color("95abbe"), Vector3.ZERO, 0.61)
	shell.piston(Vector3(0, 0, 0.284), 0.149, 0.128, STEEL, Vector3(PI / 2, 0, 0))
	optics.piston(Vector3(0, 0, 0.354), 0.099, 0.024, VISOR, Vector3(PI / 2, 0, 0))
	for side: float in [-1.0, 1.0]:
		shell.box(Vector3(side * 0.39, 0, 0), Vector3(0.37, 0.075, 0.126), STEEL)
		shell.piston(Vector3(side * 0.48, 0, 0), 0.166, 0.138, ORANGE, Vector3.ZERO, 1.27)
		shell.piston(Vector3(side * 0.48, 0.076, 0), 0.136, 0.023, NAVY)
		optics.piston(Vector3(side * 0.48, -0.077, 0), 0.123, 0.047, CYAN)
	shell.mount(actor, "DroneCore", _chassis_mat)
	optics.mount(actor, "FlightOptics", _light_mat)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.381
	ring.outer_radius = 0.396
	ring.rings = 32
	ring.ring_segments = 6
	_scan_disc = _part(actor, "DiagnosticScan", ring, _cyan_glow, Vector3(0, -0.37, 0))
	return actor


func _restore_rest_pose() -> void:
	for head: Node3D in _heads:
		head.rotation = Vector3(-0.09, 0, 0)
	if is_instance_valid(_drone):
		_drone.rotation = Vector3(0, 0.34, 0)
	for pivot: Node3D in [_inspection_arm, _engineer_arm, _robot_arm]:
		if is_instance_valid(pivot):
			pivot.rotation = pivot.get_meta(&"rest_rotation", Vector3.ZERO)
	if is_instance_valid(_drone):
		_drone.position.y = _drone_base_y
	if is_instance_valid(_scan_disc):
		_scan_disc.scale = Vector3(0.82, 1.0, 0.82)


func _apply_pivot_wave(pivot: Node3D, amount: float, axis: Vector3) -> void:
	if not is_instance_valid(pivot):
		return
	var rest: Vector3 = pivot.get_meta(&"rest_rotation", Vector3.ZERO)
	pivot.rotation = rest + axis * amount


func _face_stage(actor: Node3D) -> void:
	if is_instance_valid(actor) and actor.position.length_squared() > 0.001:
		actor.look_at(Vector3(0.0, actor.position.y, 0.0), Vector3.UP)


func _part(
	parent: Node3D,
	part_name: String,
	mesh: Mesh,
	material: Material,
	part_position: Vector3 = Vector3.ZERO,
	part_rotation: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = part_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = part_position
	instance.rotation = part_rotation
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance


func _material(
	color: Color,
	emission_color: Color = Color.TRANSPARENT,
	metallic: float = 0.0,
	roughness: float = 0.5,
	use_crew_texture: bool = false
) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	if use_crew_texture:
		material.albedo_texture = CREW_TEXTURE
		material.uv1_scale = Vector3(1.6, 1.6, 1.0)
	if emission_color.a > 0.0:
		material.emission_enabled = true
		material.emission = emission_color
		material.emission_energy_multiplier = 0.045 if use_crew_texture else 0.65
	return material


func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


func _cylinder(radius: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	return mesh


func _sphere(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	return mesh
