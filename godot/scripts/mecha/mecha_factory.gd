class_name MechaFactory
extends RefCounted

## Procedural factory for the ten original racing architectures. Every model is
## assembled from cached airframe sections and animated mechanical parts.

const CockpitVisualsType := preload("res://scripts/visual/cockpit_visuals.gd")
const AeroMesh := preload("res://scripts/visual/aero_mesh.gd")

const HERO_DETAIL_PART_LIMIT := 46
const RACE_DETAIL_PART_LIMIT := 28
const HERO_CHASSIS_DETAIL_TRIANGLE_BUDGET := 18000
const RACE_CHASSIS_DETAIL_TRIANGLE_BUDGET := 10500
const HERO_VISUAL_TRIANGLE_BUDGET := 70000
const RACE_VISUAL_TRIANGLE_BUDGET := 50000
const HERO_WEB_MESH_BUDGET := 200
const RACE_WEB_MESH_BUDGET := 140
const RADIAL_SEGMENTS := 20
const SPHERE_RINGS := 10
const TORUS_RINGS := 24
const TORUS_SEGMENTS := 10
static var _vents: Dictionary = {}


static func build(chassis: Dictionary, paint: Color, is_player: bool = false, customization: Dictionary = {}) -> RacerVisual:
	var root := RacerVisual.new()
	root.name = "Mecha_%s" % String(chassis.get("id", "unknown"))
	root.set_meta("chassis_id", chassis.get("id", "biped"))
	root.set_meta("works_paint", paint)
	root.style = customization.get("style", {}) if customization.get("style") is Dictionary else {}
	root.impact_rig.graphics.configure(root)
	var chassis_id := String(chassis.get("id", "biped"))
	var detail_tier := 2 if is_player else 1
	root.set_meta("visual_detail_tier", detail_tier)
	root.set_meta("visual_detail_part_budget", HERO_DETAIL_PART_LIMIT if is_player else RACE_DETAIL_PART_LIMIT)
	root.set_meta("chassis_detail_triangle_budget", HERO_CHASSIS_DETAIL_TRIANGLE_BUDGET if is_player else RACE_CHASSIS_DETAIL_TRIANGLE_BUDGET)
	root.set_meta("visual_triangle_budget", HERO_VISUAL_TRIANGLE_BUDGET if is_player else RACE_VISUAL_TRIANGLE_BUDGET)
	var native_locomotion := _native_locomotion_holder(root, chassis_id)

	var primary := MaterialLibrary.mecha_for(chassis, paint, "primary")
	primary.set_meta("paintwork", true)
	var enamel := MaterialLibrary.enamel(paint)
	enamel.set_meta("paintwork", true)
	var dark := MaterialLibrary.mecha_for(chassis, paint.darkened(0.64), "secondary")
	var detail_surface := MaterialLibrary.mecha_detail(paint.lerp(Color.WHITE, 0.35), 1.0)
	var joint := MaterialLibrary.actuator()
	var cockpit := MaterialLibrary.visor()
	var glow_color := Color("64ebff") if is_player else Color(String(chassis.get("glow", "ff9c55")))
	var glow := MaterialLibrary.status_lens(glow_color)

	match chassis_id:
		"tripod": _radial(root, native_locomotion, 3, 2.35, primary, dark, glow, 0.0)
		"quadruped": _quadruped(root, native_locomotion, primary, dark, joint, glow)
		"hexapod": _radial(root, native_locomotion, 6, 2.7, primary, dark, glow, PI / 6.0)
		"octopod": _radial(root, native_locomotion, 8, 3.1, primary, dark, glow, PI / 8.0)
		"hover": _hover(root, native_locomotion, primary, dark, glow)
		"tracked": _tracked(root, native_locomotion, primary, dark, joint, glow)
		"monowheel": _monowheel(root, native_locomotion, primary, dark, joint, glow)
		"orb": _orb(root, native_locomotion, primary, dark, glow)
		"centurion": _centurion(root, native_locomotion, primary, dark, joint, glow)
		_: _biped(root, native_locomotion, primary, dark, joint, glow)
	_bodywork(root, chassis_id, enamel, MaterialLibrary.trim(), cockpit, MaterialLibrary.heat_shield(), glow, is_player)
	_fit_burners(root, chassis_id, is_player)
	var detail_holder := _detail_holder(root, chassis_id, is_player)
	_architecture_details(detail_holder, chassis_id, primary, detail_surface, dark, joint, cockpit, glow, detail_tier)
	root.set_meta("procedural_detail_parts", detail_holder.get_child_count())


	_mark_native_locomotion_parts(native_locomotion)
	_mark_chassis_body(root, native_locomotion)

	CockpitVisualsType.install(root, chassis, is_player, primary, dark, cockpit, glow)
	MechaVisualModules.install(root, chassis, customization, primary, dark, joint, glow)
	LocomotionVisuals.install(root, chassis, customization, primary, dark, joint, glow)
	var detail_mesh_count := _count_mesh_instances(detail_holder)
	var visual_mesh_count := _count_mesh_instances(root)
	var chassis_detail_triangle_count := _count_mesh_triangles(detail_holder)
	var visual_triangle_count := _count_mesh_triangles(root)
	var web_mesh_budget := HERO_WEB_MESH_BUDGET if is_player else RACE_WEB_MESH_BUDGET
	var visual_triangle_budget := HERO_VISUAL_TRIANGLE_BUDGET if is_player else RACE_VISUAL_TRIANGLE_BUDGET
	root.set_meta("detail_mesh_count", detail_mesh_count)
	root.set_meta("visual_mesh_count", visual_mesh_count)
	root.set_meta("chassis_detail_triangle_count", chassis_detail_triangle_count)
	root.set_meta("visual_triangle_count", visual_triangle_count)
	root.set_meta("web_mesh_budget", web_mesh_budget)
	root.set_meta("web_mesh_budget_ok", visual_mesh_count <= web_mesh_budget)
	root.set_meta("visual_triangle_budget_ok", visual_triangle_count <= visual_triangle_budget)
	detail_holder.set_meta("triangle_count", chassis_detail_triangle_count)
	detail_holder.set_meta("triangle_budget_ok", chassis_detail_triangle_count <= int(detail_holder.get_meta("triangle_budget", 0)))
	root.scale = Vector3.ONE * float(chassis.get("visual_scale", 1.0))
	return root


static func _biped(root: Node3D, native_locomotion: Node3D, primary: Material, dark: Material, joint: Material, glow: Material) -> void:
	_shell(root, "RaptorKeel", "deck", Vector3(2.8, 1.18, 3.6), Vector3(0, 2.36, 0.15), primary)
	for index in range(2):
		var x := -0.92 if index == 0 else 0.92
		var hip := Vector3(x, 2.1, 0.2)
		var knee := Vector3(x * 1.12, 1.0, 0.25)
		var foot := Vector3(x * 1.18, 0.12, -0.15)
		_limb(native_locomotion, hip, knee, 0.24, dark, index * PI)
		_limb(native_locomotion, knee, foot, 0.29, joint, index * PI + 0.4)
		_box(native_locomotion, Vector3(0.8, 0.3, 1.55), foot + Vector3(0, 0.04, -0.42), primary)
	_reactor(root, Vector3(0, 2.5, 1.8), Vector3(1.7, 0.45, 0.2), glow)


static func _quadruped(root: Node3D, native_locomotion: Node3D, primary: Material, dark: Material, joint: Material, glow: Material) -> void:
	_shell(root, "FenrirKeel", "deck", Vector3(3.35, 1.17, 4.5), Vector3(0, 1.75, 0), primary)
	var anchors := [Vector3(-1.25, 1.55, -1.5), Vector3(1.25, 1.55, -1.5), Vector3(-1.25, 1.55, 1.4), Vector3(1.25, 1.55, 1.4)]
	for index in range(anchors.size()):
		var hip: Vector3 = anchors[index]
		var knee := hip + Vector3(signf(hip.x) * 0.7, -0.65, 0.18)
		var foot := knee + Vector3(signf(hip.x) * 0.45, -0.78, -0.18)
		_limb(native_locomotion, hip, knee, 0.2, dark, index * PI * 0.5)
		_limb(native_locomotion, knee, foot, 0.23, joint, index * PI * 0.5 + 0.5)
		_sphere(native_locomotion, 0.32, foot, primary, Vector3(1.35, 0.55, 1.0))
	_reactor(root, Vector3(0, 1.85, 2.15), Vector3(2.2, 0.34, 0.22), glow)


static func _radial(root: RacerVisual, native_locomotion: Node3D, count: int, radius: float, primary: Material, dark: Material, glow: Material, offset: float) -> void:
	var body_radius := 1.55 + count * 0.08
	var skirt := _cylinder(root, body_radius, 0.75, Vector3(0, 1.9, 0), primary)
	root.impact_rig.print_panel(skirt, root.style_index("livery", 8))
	_sphere(root, body_radius * 0.72, Vector3(0, 2.25, -0.15), dark, Vector3(1.0, 0.55, 1.15))
	for index in range(count):
		var angle := TAU * float(index) / float(count) + offset
		var direction := Vector3(cos(angle), 0, sin(angle))
		# LocomotionVisuals supplies every actual leg, including the stock
		# configuration. Keep native contact markers without a second rig.
		var foot := Marker3D.new()
		foot.name = "Foot_%02d" % index
		foot.position = direction * (radius + 0.65) + Vector3.UP * 0.1
		native_locomotion.add_child(foot)
	_reactor(root, Vector3(0, 1.95, body_radius * 0.9), Vector3(body_radius * 1.15, 0.3, 0.2), glow)


static func _hover(root: Node3D, native_locomotion: Node3D, primary: Material, dark: Material, glow: Material) -> void:
	_shell(root, "WraithKeel", "fairing", Vector3(4.2, 1.02, 5.4), Vector3(0, 1.35, 0), primary)
	_shell(root, "WraithAirbox", "deck", Vector3(2.5, 0.75, 3.5), Vector3(0, 1.9, -0.25), dark)
	for x: float in [-1.75, 1.75]:
		for z: float in [-1.55, 1.55]:
			_cylinder(native_locomotion, 0.52, 1.35, Vector3(x, 0.72, z), dark, Vector3(PI / 2.0, 0, 0))
			_sphere(native_locomotion, 0.34, Vector3(x, 0.55, z + 0.3), glow)
	_reactor(root, Vector3(0, 1.25, 2.74), Vector3(3.4, 0.22, 0.18), glow)


static func _tracked(root: Node3D, _native_locomotion: Node3D, primary: Material, dark: Material, joint: Material, glow: Material) -> void:
	# Aether Lance is a light central pilot cell carried between two external
	# propulsion pods installed by LocomotionVisuals, never a tracked tank.
	var pilot_cell := _shell(root, "AetherCell", "deck", Vector3(1.72, 0.86, 3.78), Vector3(0, 1.72, -0.02), primary)
	pilot_cell.rotation.x = -0.035
	_sphere(root, 0.72, Vector3(0, 2.02, -0.64), dark, Vector3(0.88, 0.56, 1.48))
	var nose := _shell(root, "AetherSplitter", "fairing", Vector3(1.26, 0.42, 1.62), Vector3(0, 1.58, -2.25), dark)
	nose.rotation.x = -0.14
	for side: float in [-1.0, 1.0]:
		var pylon := _box(root, Vector3(1.42, 0.14, 0.22), Vector3(side * 1.02, 1.56, 0.22), joint)
		pylon.rotation.z = side * 0.09
		_cylinder(root, 0.18, 0.54, Vector3(side * 1.62, 1.56, 0.22), dark, Vector3(0, 0, PI / 2.0))
	_reactor(root, Vector3(0, 1.68, 2.02), Vector3(1.24, 0.22, 0.20), glow)


static func _monowheel(root: Node3D, native_locomotion: Node3D, primary: Material, dark: Material, joint: Material, glow: Material) -> void:
	var wheel := TorusMesh.new()
	wheel.inner_radius = 1.25
	wheel.outer_radius = 2.05
	var wheel_node := MeshInstance3D.new()
	wheel.rings = TORUS_RINGS
	wheel.ring_segments = TORUS_SEGMENTS
	wheel_node.name = "GyroWheel"
	wheel_node.mesh = wheel
	wheel_node.material_override = dark
	wheel_node.rotation_degrees = Vector3(90, 0, 0)
	wheel_node.position = Vector3(0, 1.72, 0)
	wheel_node.add_to_group("mecha_limb")
	wheel_node.set_meta("phase", 0.0)
	native_locomotion.add_child(wheel_node)
	_shell(root, "ValkyrFlywheelCase", "fairing", Vector3(1.28, 1.46, 3.30), Vector3(0, 2.12, 0), primary)
	_sphere(root, 0.65, Vector3(0, 1.8, 0.2), joint)
	_reactor(root, Vector3(0, 1.75, 1.35), Vector3(1.0, 0.25, 0.18), glow)


static func _orb(root: RacerVisual, native_locomotion: Node3D, primary: Material, dark: Material, glow: Material) -> void:
	var globe := _sphere(root, 1.75, Vector3(0, 1.8, 0), primary, Vector3(1.0, 1.0, 1.15))
	root.impact_rig.print_panel(globe, root.style_index("livery", 8))
	for axis in range(3):
		var ring := TorusMesh.new()
		ring.inner_radius = 1.78
		ring.outer_radius = 1.94
		var node := MeshInstance3D.new()
		ring.rings = TORUS_RINGS
		ring.ring_segments = TORUS_SEGMENTS
		node.mesh = ring
		node.material_override = dark
		node.position = Vector3(0, 1.8, 0)
		node.rotation = Vector3(PI / 2.0 if axis == 0 else 0.0, PI / 2.0 if axis == 1 else 0.0, PI / 2.0 if axis == 2 else 0.0)
		node.add_to_group("mecha_limb")
		node.set_meta("phase", axis * 1.8)
		native_locomotion.add_child(node)
	_reactor(root, Vector3(0, 1.8, 1.72), Vector3(1.5, 0.28, 0.18), glow)


static func _centurion(root: Node3D, _native_locomotion: Node3D, primary: Material, dark: Material, joint: Material, glow: Material) -> void:
	# Skimmer LS9 uses one rigid, low-slung ground-effect hull. Its selected
	# locomotion remains modular, but the canonical frame is not a myriapod.
	var hull := _shell(root, "SkimmerKeel", "deck", Vector3(3.34, 0.62, 5.56), Vector3(0, 1.28, 0.08), primary)
	hull.rotation.x = -0.025
	var nose := _shell(root, "SkimmerSplitter", "deck", Vector3(2.48, 0.36, 1.88), Vector3(0, 1.20, -2.78), dark)
	nose.rotation.x = -0.16
	_shell(root, "SkimmerTunnel", "fairing", Vector3(2.18, 0.48, 3.18), Vector3(0, 1.64, -0.12), dark)
	for side: float in [-1.0, 1.0]:
		var side_blade := _shell(root, "SkimmerBlade", "fairing", Vector3(0.56, 0.28, 4.68), Vector3(side * 1.73, 1.12, 0.18), primary)
		side_blade.rotation.z = side * 0.035
		_cylinder(root, 0.16, 0.52, Vector3(side * 1.56, 1.02, 1.92), joint, Vector3(0, 0, PI / 2.0))
	_reactor(root, Vector3(0, 1.30, 2.92), Vector3(2.34, 0.20, 0.18), glow)


static func _detail_holder(root: Node3D, chassis_id: String, hero_detail: bool) -> Node3D:
	var holder := Node3D.new()
	holder.name = "ChassisDetail_%s" % chassis_id
	holder.add_to_group("mecha_chassis_detail")
	holder.set_meta("detail_tier", 2 if hero_detail else 1)
	holder.set_meta("detail_part_limit", HERO_DETAIL_PART_LIMIT if hero_detail else RACE_DETAIL_PART_LIMIT)
	holder.set_meta("triangle_budget", HERO_CHASSIS_DETAIL_TRIANGLE_BUDGET if hero_detail else RACE_CHASSIS_DETAIL_TRIANGLE_BUDGET)
	root.add_child(holder)
	return holder


static func _architecture_details(
	root: Node3D,
	chassis_id: String,
	primary: Material,
	detail_surface: Material,
	dark: Material,
	joint: Material,
	cockpit: Material,
	glow: Material,
	detail_tier: int
) -> void:
	match chassis_id:
		"tripod":
			_radial_architecture_detail(root, 3, 1.72, detail_surface, dark, joint, cockpit, glow, detail_tier, 0.0)
		"quadruped":
			_quadruped_detail(root, detail_surface, dark, joint, cockpit, glow, detail_tier)
		"hexapod":
			_radial_architecture_detail(root, 6, 2.02, detail_surface, dark, joint, cockpit, glow, detail_tier, PI / 6.0)
		"octopod":
			_radial_architecture_detail(root, 8, 2.34, detail_surface, dark, joint, cockpit, glow, detail_tier, PI / 8.0)
		"hover":
			_hover_detail(root, detail_surface, dark, joint, cockpit, glow, detail_tier)
		"tracked":
			_tracked_detail(root, detail_surface, dark, joint, cockpit, glow, detail_tier)
		"monowheel":
			_monowheel_detail(root, detail_surface, dark, joint, cockpit, glow, detail_tier)
		"orb":
			_orb_detail(root, detail_surface, dark, joint, cockpit, glow, detail_tier)
		"centurion":
			_centurion_detail(root, detail_surface, dark, joint, cockpit, glow, detail_tier)
		_:
			_biped_detail(root, detail_surface, dark, joint, cockpit, glow, detail_tier)


static func _biped_detail(root: Node3D, panel: Material, dark: Material, joint: Material, cockpit: Material, glow: Material, detail_tier: int) -> void:
	_detail_box(root, Vector3(1.72, 0.22, 1.72), Vector3(0, 2.66, -0.48), panel, Vector3(-0.09, 0, 0), "ChestPlate")
	_detail_box(root, Vector3(1.18, 0.16, 1.34), Vector3(0, 2.83, -0.76), dark, Vector3(-0.16, 0, 0), "ChestInset")
	for side: float in [-1.0, 1.0]:
		_detail_box(root, Vector3(0.62, 0.62, 1.64), Vector3(side * 1.46, 2.66, 0.02), panel, Vector3(0, 0, side * 0.15), "ShoulderPauldron")
		_detail_sphere(root, 0.26, Vector3(side * 1.22, 2.26, 0.42), joint, Vector3(1.35, 0.82, 1.0), "HipBearing")
		_detail_piston(root, Vector3(side * 1.16, 2.46, 0.54), Vector3(side * 0.96, 1.76, 0.64), 0.09, dark, joint)
		_detail_box(root, Vector3(0.28, 0.42, 0.86), Vector3(side * 1.16, 2.18, -0.85), dark, Vector3(0.12, 0, side * 0.08), "TorsoLatch")
	for plate_index in range(3):
		_detail_box(root, Vector3(0.92 - plate_index * 0.12, 0.13, 0.34), Vector3(0, 2.48 + plate_index * 0.27, 1.78), panel, Vector3(0.18, 0, 0), "SpineArmor")
	_detail_vent_bank(root, Vector3(0, 2.35, 1.94), Vector3(0.36, 0, 0), Vector3(0.22, 0.12, 0.52), 5 if detail_tier > 1 else 3, dark)
	_detail_sensor_cluster(root, Vector3(0, 3.25, -1.32), cockpit, glow, 0.78)


static func _quadruped_detail(root: Node3D, panel: Material, dark: Material, joint: Material, cockpit: Material, glow: Material, detail_tier: int) -> void:
	_detail_box(root, Vector3(2.34, 0.22, 1.42), Vector3(0, 2.23, -1.42), panel, Vector3(-0.16, 0, 0), "ForwardCarapace")
	_detail_box(root, Vector3(1.78, 0.18, 1.02), Vector3(0, 2.36, -2.04), dark, Vector3(-0.24, 0, 0), "ForwardInset")
	for z: float in [-1.34, 1.28]:
		for side: float in [-1.0, 1.0]:
			_detail_box(root, Vector3(0.48, 0.52, 1.12), Vector3(side * 1.68, 1.92, z), panel, Vector3(0, 0, side * 0.13), "ShoulderArmor")
			_detail_sphere(root, 0.22, Vector3(side * 1.44, 1.62, z), joint, Vector3(1.22, 0.82, 1.0), "ShoulderBearing")
	for plate_index in range(5 if detail_tier > 1 else 3):
		var z := (float(plate_index) - (2.0 if detail_tier > 1 else 1.0)) * 0.72
		_detail_box(root, Vector3(1.36, 0.14, 0.52), Vector3(0, 2.3, z), panel, Vector3(0.05, 0, 0), "SpinalPlate")
	_detail_piston(root, Vector3(-1.32, 1.48, -0.82), Vector3(1.32, 1.48, -0.82), 0.08, dark, joint)
	_detail_vent_bank(root, Vector3(0, 1.92, 2.26), Vector3(0.42, 0, 0), Vector3(0.24, 0.12, 0.48), 5 if detail_tier > 1 else 3, dark)
	_detail_sensor_cluster(root, Vector3(0, 2.44, -2.28), cockpit, glow, 0.68)


static func _radial_architecture_detail(
	root: Node3D,
	count: int,
	radius: float,
	panel: Material,
	dark: Material,
	joint: Material,
	cockpit: Material,
	glow: Material,
	detail_tier: int,
	offset: float
) -> void:
	var architecture_prefix := "Tripod" if count == 3 else ("Hexapod" if count == 6 else "Octopod")
	_detail_cylinder(root, 1.02 + count * 0.045, 0.18, Vector3(0, 2.64, -0.08), panel, Vector3.ZERO, "%sCrown" % architecture_prefix)
	_detail_torus(root, 0.72 + count * 0.04, 0.88 + count * 0.04, Vector3(0, 2.48, -0.08), dark, Vector3.ZERO, "%sCollar" % architecture_prefix)
	for index in range(count):
		var angle := TAU * float(index) / float(count) + offset
		var direction := Vector3(cos(angle), 0, sin(angle))
		var tangent := Vector3(-direction.z, 0, direction.x)
		_detail_box(
			root,
			Vector3(0.68 if count < 8 else 0.54, 0.24, 1.12),
			direction * radius + Vector3.UP * 2.22,
			panel,
			Vector3(0.08, -angle, tangent.x * 0.035),
			"%sRadialPlate" % architecture_prefix
		)
		_detail_sphere(root, 0.18, direction * (radius - 0.34) + Vector3.UP * 2.03, joint, Vector3(1.34, 0.72, 1.0), "%sBearing" % architecture_prefix)
		if count <= 6 or index % 2 == 0:
			_detail_box(root, Vector3(0.16, 0.3, 0.68), direction * (radius + 0.18) + Vector3.UP * 2.46, dark, Vector3(0, -angle, 0), "%sOuterRib" % architecture_prefix)
		if detail_tier > 1 and (count < 8 or index % 2 == 0):
			_detail_sphere(root, 0.09, direction * (radius + 0.28) + Vector3.UP * 2.58, glow, Vector3(1.0, 0.68, 1.0), "%sStatusNode" % architecture_prefix)
	_detail_sensor_cluster(root, Vector3(0, 3.0 + count * 0.035, -1.08 - count * 0.035), cockpit, glow, 0.58 + count * 0.025)
	_detail_vent_bank(root, Vector3(0, 2.24, 1.3 + count * 0.05), Vector3(0.3, 0, 0), Vector3(0.16, 0.11, 0.44), 5 if detail_tier > 1 else 3, dark)


static func _hover_detail(root: Node3D, panel: Material, dark: Material, joint: Material, cockpit: Material, glow: Material, detail_tier: int) -> void:
	_detail_box(root, Vector3(2.26, 0.18, 1.62), Vector3(0, 1.88, -1.68), panel, Vector3(-0.16, 0, 0), "HoverNoseArmor")
	_detail_box(root, Vector3(1.54, 0.13, 1.08), Vector3(0, 2.03, -2.18), dark, Vector3(-0.26, 0, 0), "HoverNoseInset")
	for side: float in [-1.0, 1.0]:
		_detail_box(root, Vector3(1.24, 0.18, 2.76), Vector3(side * 2.12, 1.38, 0.14), panel, Vector3(0, 0, side * 0.08), "HoverWingPanel")
		_detail_box(root, Vector3(0.18, 0.38, 2.3), Vector3(side * 2.58, 1.18, 0.42), dark, Vector3(0, 0, side * 0.18), "HoverEdgeVane")
		_detail_cylinder(root, 0.28, 0.62, Vector3(side * 1.64, 1.38, 2.44), joint, Vector3(PI / 2.0, 0, 0), "VectorGimbal")
		_detail_torus(root, 0.24, 0.36, Vector3(side * 1.64, 1.38, 2.76), glow, Vector3(PI / 2.0, 0, 0), "VectorNozzle")
	_detail_vent_bank(root, Vector3(0, 2.26, 0.82), Vector3(0.42, 0, 0), Vector3(0.24, 0.11, 0.82), 5 if detail_tier > 1 else 3, dark)
	_detail_sensor_cluster(root, Vector3(0, 2.42, -2.46), cockpit, glow, 0.62)


static func _tracked_detail(root: Node3D, panel: Material, dark: Material, joint: Material, cockpit: Material, glow: Material, detail_tier: int) -> void:
	_detail_box(root, Vector3(1.22, 0.16, 1.48), Vector3(0, 2.22, -0.82), panel, Vector3(-0.12, 0, 0), "AetherCockpitSpine")
	_detail_box(root, Vector3(0.92, 0.13, 1.22), Vector3(0, 1.82, -2.42), dark, Vector3(-0.18, 0, 0), "AetherNoseBlade")
	for side: float in [-1.0, 1.0]:
		_detail_box(root, Vector3(1.34, 0.18, 0.34), Vector3(side * 1.14, 1.82, 0.18), panel, Vector3(0, 0, side * 0.08), "AetherPylonFairing")
		_detail_cylinder(root, 0.22, 0.42, Vector3(side * 1.64, 1.62, 0.18), joint, Vector3(0, 0, PI / 2.0), "AetherFieldGimbal")
		_detail_torus(root, 0.23, 0.34, Vector3(side * 1.82, 1.62, 0.18), glow, Vector3(0, 0, PI / 2.0), "AetherVectorCollar")
		if detail_tier > 1:
			_detail_box(root, Vector3(0.16, 0.44, 0.82), Vector3(side * 1.42, 1.94, 0.74), dark, Vector3(0.04, 0, side * 0.16), "AetherTrimVane")
	_detail_sensor_cluster(root, Vector3(0, 2.46, -1.42), cockpit, glow, 0.48)
	_detail_vent_bank(root, Vector3(0, 1.98, 1.76), Vector3(0.26, 0, 0), Vector3(0.14, 0.10, 0.46), 5 if detail_tier > 1 else 3, dark)


static func _monowheel_detail(root: Node3D, panel: Material, dark: Material, joint: Material, cockpit: Material, glow: Material, detail_tier: int) -> void:
	for side: float in [-1.0, 1.0]:
		var spindle := Vector3(side * 0.78, 1.69, 0.14)
		_detail_box(root, Vector3(0.18, 0.28, 1.89), spindle + Vector3.UP * 0.16, panel, Vector3(-0.25, 0, 0), "GyroFork")
		_detail_torus(root, 0.34, 0.47, spindle, joint, Vector3(0, 0, PI / 2.0), "HubCollar")
		_detail_cylinder(root, 0.31, 0.52, Vector3(side * 0.69, 1.69, 0.14), dark, Vector3(0, 0, PI / 2.0), "HubActuator")
		var segments := 6 if detail_tier > 1 else 4
		for index in range(segments):
			var angle := TAU * float(index) / segments
			var offset := Vector3(0, cos(angle), sin(angle)) * 0.46
			_detail_box(root, Vector3(0.24, 0.12, 0.29), spindle + offset, panel, Vector3(angle, 0, 0), "HubArmor")
	_detail_sensor_cluster(root, Vector3(0, 2.92, -1.06), cockpit, glow, 0.55)
	_detail_vent_bank(root, Vector3(0, 1.66, 1.34), Vector3(0.3, 0, 0), Vector3(0.16, 0.12, 0.4), 3, dark)


static func _orb_detail(root: Node3D, panel: Material, dark: Material, joint: Material, cockpit: Material, glow: Material, detail_tier: int) -> void:
	var shell_count := 8 if detail_tier > 1 else 6
	for index in range(shell_count):
		var angle := TAU * float(index) / float(shell_count)
		var direction := Vector3(cos(angle), 0, sin(angle))
		_detail_box(root, Vector3(0.58, 0.13, 0.86), direction * 1.62 + Vector3.UP * 1.8, panel, Vector3(0, -angle, direction.x * 0.08), "OrbShellPlate")
		if index % 2 == 0:
			_detail_sphere(root, 0.1, direction * 1.78 + Vector3.UP * 1.8, glow, Vector3(1.0, 0.7, 1.0), "OrbPhaseNode")
	for side: float in [-1.0, 1.0]:
		_detail_cylinder(root, 0.42, 0.42, Vector3(side * 1.86, 1.8, 0), joint, Vector3(0, 0, PI / 2.0), "OrbAxisHub")
		_detail_torus(root, 0.38, 0.52, Vector3(side * 1.98, 1.8, 0), dark, Vector3(0, 0, PI / 2.0), "OrbAxisCollar")
	_detail_sensor_cluster(root, Vector3(0, 2.54, -1.45), cockpit, glow, 0.5)
	_detail_vent_bank(root, Vector3(0, 2.6, 0.76), Vector3(0.28, 0, 0), Vector3(0.14, 0.1, 0.36), 3, dark)


static func _centurion_detail(root: Node3D, panel: Material, dark: Material, joint: Material, cockpit: Material, glow: Material, detail_tier: int) -> void:
	_detail_box(root, Vector3(2.16, 0.14, 2.42), Vector3(0, 1.88, -0.32), panel, Vector3(-0.05, 0, 0), "SkimmerDorsalDeck")
	_detail_box(root, Vector3(1.72, 0.11, 1.46), Vector3(0, 1.54, -2.72), dark, Vector3(-0.18, 0, 0), "SkimmerNoseBlade")
	for side: float in [-1.0, 1.0]:
		_detail_box(root, Vector3(0.42, 0.18, 3.82), Vector3(side * 1.66, 1.42, 0.12), panel, Vector3(0, 0, side * 0.06), "SkimmerSideFairing")
		_detail_box(root, Vector3(0.12, 0.28, 2.72), Vector3(side * 1.94, 1.06, 0.32), dark, Vector3(0, 0, side * 0.12), "SkimmerGroundEffectVane")
		for z: float in [-1.62, 1.62]:
			_detail_torus(root, 0.18, 0.29, Vector3(side * 1.66, 0.96, z), glow, Vector3(PI / 2.0, 0, 0), "SkimmerFieldProjector")
		if detail_tier > 1:
			_detail_sphere(root, 0.09, Vector3(side * 1.72, 1.62, -1.74), glow, Vector3(1.0, 0.62, 1.0), "SkimmerRangeNode")
	_detail_sensor_cluster(root, Vector3(0, 2.02, -2.42), cockpit, glow, 0.64)
	_detail_piston(root, Vector3(-0.74, 1.48, 2.34), Vector3(0.74, 1.48, 2.78), 0.07, dark, joint)
	_detail_vent_bank(root, Vector3(0, 1.70, 2.62), Vector3(0.32, 0, 0), Vector3(0.18, 0.10, 0.44), 5 if detail_tier > 1 else 3, dark)


static func _shell(root: RacerVisual, label: String, profile: String, size: Vector3, position: Vector3, material: Material, rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var painted := material.has_meta("paintwork")
	# Flush number mounts keep a planar face even when the hull is scalloped.
	var cut := root.style_index("hull") if painted and label not in ["SponsorPlate", "SensorNeck"] else 0
	node.mesh = AeroMesh.build(profile, int(root.get_meta("visual_detail_tier", 1)) == 2, cut)
	node.name = label + "_%02d" % root.get_child_count()
	node.position = position
	node.rotation = rotation
	node.scale = size
	node.material_override = material
	node.add_to_group("mecha_damage_part")
	node.add_to_group("mecha_fps_occluder")
	node.add_to_group("mecha_bodywork")
	if painted:
		root.impact_rig.print_panel(node, root.style_index("livery", 8))
	root.add_child(node)
	return node


## Front glazing, lateral armour and heat rejection are separate pieces. Pairs
## share one loft; only the silhouette, mounting angle and paint are varied.
static func _bodywork(root: RacerVisual, id: String, enamel: Material, trim: Material, glass: Material, heat: Material, glow: Material, hero: bool) -> void:
	# Low sills disappear behind the selectable propulsion units. Fit a
	# slim raised plate over the forebody when a driver enters a marking.
	if root.impact_rig.graphics.has_marks and id in ["hover", "centurion", "monowheel"]:
		var seat := Vector3(2.49, 1.79, -1.12)
		if id == "centurion":
			seat = Vector3(1.80, 1.70, -1.03)
		elif id == "monowheel":
			seat = Vector3(0.86, 2.24, -0.69)
		for side: float in [-1, 1]:
			var anchor := Vector3(side * seat.x, seat.y, seat.z)
			_shell(root, "SponsorPlate", "plate", Vector3(0.25, 0.69, 1.67), anchor, enamel, Vector3(0, 0, side * 0.08))
	match id:
		"hover", "centurion", "tracked":
			_glider_shell(root, id, enamel, trim, glass, heat, glow, hero)
		"biped", "quadruped":
			var biped := id == "biped"
			var eye := Vector3(0, 3.12, -1.02) if biped else Vector3(0, 2.45, -1.79)
			_shell(root, "Neck", "plate", Vector3(1.47, 0.6, 1.53), eye + Vector3(0, -0.36, 0.08), enamel)
			_shell(root, "Visor", "canopy", Vector3(1.36, 0.85, 1.51), eye, glass)
			_shell(root, "Brow", "deck", Vector3(1.51, 0.23, 1.38), eye + Vector3(0, 0.33, -0.06), trim)
			for side: float in [-1, 1]:
				var shoulder := Vector3(side * 1.47, 2.79, -0.43) if biped else Vector3(side * 1.76, 2.18, -1.34)
				_shell(root, "Gauntlet", "deck", Vector3(0.96, 0.88, 2.1), shoulder, enamel, Vector3(-0.15, side * 0.18, side * -0.15))
				_shell(root, "Carapace", "fairing", Vector3(0.66, 0.25, 2.04), shoulder + Vector3(0, 0.39, 0), trim, Vector3(-0.15, side * 0.18, 0))
				var exhaust := Vector3(side * 0.98, 2.53 if biped else 1.98, 1.44)
				_shell(root, "Exchanger", "turbine", Vector3(0.71, 0.8, 1.84), exhaust, heat)
				_shell(root, "Intercooler", "fairing", Vector3(0.76, 0.34, 1.58), exhaust + Vector3(0, 0.30, -0.14), enamel)
				if hero:
					_shell(root, "Daylight", "plate", Vector3(0.55, 0.064, 0.12), shoulder + Vector3(-side * 0.18, -0.22, -1.04), glow)
					_shell(root, "Temple", "plate", Vector3(0.21, 0.57, 0.78), eye + Vector3(side * 0.65, 0.04, 0.02), enamel)
		"monowheel":
			_shell(root, "WindDeflector", "canopy", Vector3(0.88, 1.06, 1.85), Vector3(0, 2.51, -0.94), glass, Vector3(-0.32, 0, 0))
			_shell(root, "CycleNose", "fairing", Vector3(1.45, 0.69, 1.77), Vector3(0, 2.07, -1.15), enamel)
			_shell(root, "Tail", "deck", Vector3(1.14, 0.47, 1.88), Vector3(0, 2.36, 1.29), trim, Vector3(-0.18, 0, 0))
			for side: float in [-1, 1]:
				_shell(root, "CycleExhaust", "turbine", Vector3(0.34, 0.34, 2.18), Vector3(side * 0.68, 1.93, 0.74), heat, Vector3(-0.24, 0, 0))
				_shell(root, "Tank", "fairing", Vector3(0.52, 0.81, 2.45), Vector3(side * 0.57, 2.15, -0.26), enamel)
				if hero:
					_shell(root, "CycleInlay", "fairing", Vector3(0.19, 0.14, 2.0), Vector3(side * 0.71, 2.47, -0.29), trim)
		"orb":
			_shell(root, "OrbitGlass", "canopy", Vector3(1.65, 0.9, 1.23), Vector3(0, 2.53, -1.45), glass)
			for side: float in [-1, 1]:
				_shell(root, "HubShield", "canopy", Vector3(1.36, 0.42, 1.8), Vector3(side * 1.64, 1.81, 0), enamel, Vector3(0, 0, -side * PI / 2))
				_shell(root, "Axle", "turbine", Vector3(0.58, 0.58, 0.75), Vector3(side * 1.83, 1.8, 0), heat, Vector3(0, side * PI / 2, 0))
				for n in range(6 if hero else 4):
					var a := TAU * float(n) / (6 if hero else 4)
					_shell(root, "OrbitScale", "plate", Vector3(0.63, 0.32, 1.05), Vector3(side * 0.92, 1.8 + cos(a) * 1.34, sin(a) * 1.65), trim if n % 3 == 0 else enamel, Vector3(a, 0, 0))
		_:
			var count := 3 if id == "tripod" else (6 if id == "hexapod" else 8)
			var radius := 1.55 + count * 0.08
			var rise := 0.35 if count == 3 else 0.0
			# The visor and leg mountings flank this shell. A flat cheek keeps
			# the number outside the glass even on the deep-cut Spectre hull.
			var neck_width := 2.18 if count == 3 else (3.18 if count == 6 else 3.64)
			_shell(root, "SensorNeck", "plate", Vector3(neck_width, 0.76 + rise, 1.80), Vector3(0, 2.91 + rise * 0.5, -1.10), enamel)
			var width := 1.60 if count == 3 else (1.83 if count == 6 else 2.38)
			_shell(root, "CompoundVisor", "canopy", Vector3(width, 0.81 + rise * 0.6, 1.7), Vector3(0, 3.0 + rise, -1.19), glass)
			_shell(root, "Corona", "fairing", Vector3(width + 0.21, 0.28, 1.92), Vector3(0, 3.28 + rise, -1.25), trim)
			for n in range(count):
				var a := TAU * float(n) / count + (0.0 if count == 3 else PI / count)
				var position := Vector3(sin(a) * radius, 2.03, cos(a) * radius)
				_shell(root, "Petal", "fairing", Vector3(0.98, 0.55, 1.52), position, enamel, Vector3(0.25, a, 0))
				if hero:
					_shell(root, "Crest", "deck", Vector3(0.25, 0.20, 1.32), position + Vector3.UP * 0.25, trim, Vector3(0.25, a, 0))
			for side: float in [-1, 1]:
				_shell(root, "CoolingPort", "turbine", Vector3(0.52, 0.52, 1.23), Vector3(side * 0.61, 2.39, radius - 0.26), heat)


static func _glider_shell(root: Node3D, id: String, enamel: Material, trim: Material, glass: Material, heat: Material, glow: Material, hero: bool) -> void:
	var is_pod := id == "tracked"
	var is_hover := id == "hover"
	var canopy_center := Vector3(0, 2.20, -0.92) if is_pod else (Vector3(0, 2.16, -1.41) if is_hover else Vector3(0, 1.83, -1.56))
	var width := 1.1 if is_pod else (1.83 if is_hover else 1.55)
	_shell(root, "CanopyRim", "fairing", Vector3(width + 0.24, 0.57, 3.07), canopy_center - Vector3.UP * 0.23, trim)
	_shell(root, "PilotGlass", "canopy", Vector3(width, 0.83, 2.86), canopy_center, glass, Vector3(-0.12, 0, 0))
	_shell(root, "CockpitSpine", "deck", Vector3(width * 0.67, 0.32, 2.3), canopy_center + Vector3(0, 0.14, 1.04), enamel)
	for side: float in [-1, 1]:
		var x := 0.60 if is_pod else (1.69 if is_hover else 1.39)
		var y := 1.80 if is_pod else (1.58 if is_hover else 1.41)
		var z := 1.53 if is_pod else (2.03 if is_hover else 2.16)
		var root_position := Vector3(x * side, y, z)
		var beam := 0.35 if is_pod else 0.77
		var slope := -0.12 if is_pod else (-0.31 if is_hover else -0.05)
		var blade := Vector3(0, slope * side, -side * 0.18)
		var length := 3.23 if is_pod else (4.38 if is_hover else 5.79)
		var flank := Vector3(x * side, y, -0.37)
		_shell(root, "Chine", "fairing", Vector3(beam, 0.65, length), flank, enamel, blade)
		_shell(root, "RacingFlash", "fairing", Vector3(beam * 0.32, 0.13, length * 0.8), flank + Vector3(0, 0.29, 0.15), trim, blade)
		_shell(root, "Diffuser", "turbine", Vector3(beam, beam, z * 0.87), root_position, heat)
		_shell(root, "Fin", "fairing", Vector3(0.16, 0.66 if is_pod else 0.99, 1.48), root_position + Vector3(0, 0.42, -0.33), enamel, Vector3(-0.29, 0, -side * (0.68 if is_hover else 0.26)))
		if hero:
			_shell(root, "RunningLight", "plate", Vector3(0.10, 0.08, length * 0.36), flank + Vector3(0.12 * side, 0.16, -length * 0.21), glow, blade)
			_shell(root, "CanopyBrace", "plate", Vector3(0.075, 0.55, 0.22), canopy_center + Vector3(side * width * 0.5, 0, -0.12), trim, Vector3(0.47, 0, side * 0.12))
			for n in range(4):
				_shell(root, "CoolingVane", "plate", Vector3(beam * 0.71, 0.13, 0.075), root_position + Vector3(0.08 * side, beam * 0.47, n * 0.13 - 0.1), heat, Vector3(-0.45, 0, 0))


static func _detail_sensor_cluster(root: Node3D, position: Vector3, cockpit: Material, glow: Material, width: float) -> void:
	_detail_box(root, Vector3(width, 0.28, 0.36), position, cockpit, Vector3(-0.08, 0, 0), "SensorBrow")
	for side: float in [-1.0, 1.0]:
		_detail_sphere(root, 0.1, position + Vector3(side * width * 0.28, -0.02, -0.2), glow, Vector3(1.25, 0.72, 0.58), "SensorLens")


static func _detail_vent_bank(
	root: Node3D,
	center: Vector3,
	spacing_axis: Vector3,
	slat_size: Vector3,
	count: int,
	material: Material
) -> void:
	if not _detail_slot_available(root):
		return
	# Static heat fins share one draw, preserving room for the exhaust pass.
	var bank := _detail_box(root, Vector3.ONE, center, material, Vector3.ZERO, "HeatVent")
	var hero := int(root.get_meta("detail_tier", 1)) == 2
	var key := str(spacing_axis, slat_size, count, hero)
	if not _vents.has(key):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var midpoint := float(count - 1) * 0.5
		var rotation := Basis(Vector3.RIGHT, -0.12)
		for index in range(count):
			var pose := Transform3D(rotation, spacing_axis * (float(index) - midpoint))
			surface.append_from(AeroMesh.build("plate", hero), 0, pose.scaled_local(slat_size))
		_vents[key] = surface.commit()
	bank.mesh = _vents[key]


static func _detail_piston(root: Node3D, start: Vector3, finish: Vector3, radius: float, sleeve: Material, rod: Material) -> void:
	var direction := finish - start
	if direction.length_squared() <= 0.0001:
		return
	var sleeve_end := start.lerp(finish, 0.56)
	var rod_start := start.lerp(finish, 0.42)
	var sleeve_node := _detail_cylinder(root, radius * 1.35, start.distance_to(sleeve_end), start.lerp(sleeve_end, 0.5), sleeve, Vector3.ZERO, "ActuatorSleeve")
	var rod_node := _detail_cylinder(root, radius * 0.72, rod_start.distance_to(finish), rod_start.lerp(finish, 0.5), rod, Vector3.ZERO, "ActuatorRod")
	for node: MeshInstance3D in [sleeve_node, rod_node]:
		if node != null:
			node.quaternion = Quaternion(Vector3.UP, direction.normalized())
			node.add_to_group("mecha_actuator")
			node.set_meta("mechanical_axis", direction.normalized())


static func _detail_slot_available(root: Node3D) -> bool:
	return root.get_child_count() < int(root.get_meta("detail_part_limit", RACE_DETAIL_PART_LIMIT))


static func _tag_detail(root: Node3D, node: MeshInstance3D, kind: String) -> MeshInstance3D:
	node.name = "%s_%02d" % [kind, root.get_child_count()]
	node.add_to_group("mecha_chassis_detail_part")
	node.set_meta("detail_kind", kind)
	node.set_meta("detail_lod", int(root.get_meta("detail_tier", 1)))
	return node


static func _detail_box(
	root: Node3D,
	size: Vector3,
	position: Vector3,
	material: Material,
	rotation: Vector3 = Vector3.ZERO,
	kind: String = "ArmorPanel"
) -> MeshInstance3D:
	if not _detail_slot_available(root):
		return null
	var node := _box(root, size, position, material)
	node.rotation = rotation
	return _tag_detail(root, node, kind)


static func _detail_sphere(
	root: Node3D,
	radius: float,
	position: Vector3,
	material: Material,
	scale_value: Vector3 = Vector3.ONE,
	kind: String = "Joint"
) -> MeshInstance3D:
	if not _detail_slot_available(root):
		return null
	return _tag_detail(root, _sphere(root, radius, position, material, scale_value), kind)


static func _detail_cylinder(
	root: Node3D,
	radius: float,
	height: float,
	position: Vector3,
	material: Material,
	rotation: Vector3 = Vector3.ZERO,
	kind: String = "MechanicalCollar"
) -> MeshInstance3D:
	if not _detail_slot_available(root):
		return null
	return _tag_detail(root, _cylinder(root, radius, height, position, material, rotation), kind)


static func _detail_torus(
	root: Node3D,
	inner_radius: float,
	outer_radius: float,
	position: Vector3,
	material: Material,
	rotation: Vector3 = Vector3.ZERO,
	kind: String = "ServiceRing"
) -> MeshInstance3D:
	if not _detail_slot_available(root):
		return null
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner_radius
	mesh.outer_radius = outer_radius
	mesh.rings = TORUS_RINGS
	mesh.ring_segments = TORUS_SEGMENTS
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = position
	node.rotation = rotation
	node.material_override = material
	node.add_to_group("mecha_damage_part")
	node.add_to_group("mecha_fps_occluder")
	root.add_child(node)
	return _tag_detail(root, node, kind)


static func _native_locomotion_holder(root: RacerVisual, chassis_id: String) -> Node3D:
	var holder := Node3D.new()
	holder.name = "NativeLocomotion_%s" % chassis_id
	holder.add_to_group("mecha_native_locomotion")
	holder.set_meta("native_locomotion", true)
	holder.set_meta("family_id", chassis_id)
	root.add_child(holder)
	return holder


static func _mark_native_locomotion_parts(holder: Node) -> void:
	for child: Node in holder.get_children():
		child.add_to_group("mecha_native_locomotion_part")
		child.set_meta("native_locomotion", true)
		if child.get_child_count() > 0:
			_mark_native_locomotion_parts(child)


static func _mark_chassis_body(root: RacerVisual, native_locomotion: Node3D) -> void:
	for child: Node in root.get_children():
		if child == native_locomotion:
			continue
		child.add_to_group("mecha_chassis_body")
		child.set_meta("chassis_body", true)


static func _reactor(root: Node3D, position: Vector3, size: Vector3, _material: Material) -> void:
	var id := String(root.get_meta("chassis_id"))
	var count := 3
	match id:
		"biped": position = Vector3(0, 2.71, 2.04); size = Vector3(1.18, 0.15, 0.18)
		"quadruped": position = Vector3(0, 2.08, 2.35); size = Vector3(1.35, 0.16, 0.18)
		"tripod":
			position = Vector3(0, 1.94, 1.82)
			size = Vector3(2.42, 0.16, 0.71)
			count = 2
		"hexapod", "octopod":
			position.y = 2.06
			position.z += 0.71
			size = Vector3(size.x, 0.16, 0.42)
			count = 4
		"orb": position = Vector3(0, 2.47, 2.19); size = Vector3(1.48, 0.16, 0.42)
		"monowheel": position = Vector3(0, 2.48, 2.23); size.y = 0.15; count = 2
		"hover", "centurion": size.x *= 0.70; size.y = 0.15; count = 5
		"tracked": position.y = 1.79; size = Vector3(1.07, 0.15, 0.12); count = 2
	var node := _box(root, size, position, (root as RacerVisual).tail_lights)
	node.mesh = AeroMesh.tail_array(count)
	node.name = "TailLights"
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_to_group("mecha_brake_light")


## Match the rear face of the physical heat exchanger for each architecture.
## The active drive can change independently of this fixed pair of boosters.
static func _fit_burners(root: RacerVisual, id: String, hero: bool) -> void:
	var port: Vector3
	var diameter := 0.53
	match id:
		"biped": port = Vector3(0.98, 2.53, 2.365)
		"quadruped": port = Vector3(0.98, 1.98, 2.395)
		"monowheel": port = Vector3(0.68, 2.19, 1.805); diameter = 0.26
		"tracked": port = Vector3(0.60, 1.8, 2.20); diameter = 0.26
		"hover": port = Vector3(1.69, 1.58, 2.92); diameter = 0.56
		"centurion": port = Vector3(1.39, 1.41, 3.105); diameter = 0.56
		"orb": return # The gyroscopic shell carries its engines on the mobility rack.
		_:
			var count := 3 if id == "tripod" else (6 if id == "hexapod" else 8)
			port = Vector3(0.61, 2.39, 1.91 + count * 0.08)
			diameter = 0.39
	for side: float in [-1, 1]:
		var node := _box(root, Vector3.ONE * diameter, port * Vector3(side, 1, 1), root.engine_lights)
		node.mesh = AeroMesh.afterburner(hero)
		node.name = "BurnerLeft" if side < 0 else "BurnerRight"
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_to_group("mecha_glow")
		node.add_to_group("mecha_burner")


static func _box(root: Node3D, size: Vector3, position: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = AeroMesh.build("plate", int(root.get_meta("detail_tier", 1)) == 2)
	node.scale = size
	node.position = position
	node.material_override = material
	node.add_to_group("mecha_damage_part")
	node.add_to_group("mecha_fps_occluder")
	root.add_child(node)
	return node


static func _sphere(root: Node3D, radius: float, position: Vector3, material: Material, scale_value: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var node := MeshInstance3D.new()
	node.mesh = mesh
	mesh.radial_segments = RADIAL_SEGMENTS
	mesh.rings = SPHERE_RINGS
	node.position = position
	node.scale = scale_value
	node.material_override = material
	node.add_to_group("mecha_damage_part")
	node.add_to_group("mecha_fps_occluder")
	root.add_child(node)
	return node


static func _cylinder(root: Node3D, radius: float, height: float, position: Vector3, material: Material, rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = position
	mesh.radial_segments = RADIAL_SEGMENTS
	node.rotation = rotation
	node.material_override = material
	node.add_to_group("mecha_damage_part")
	node.add_to_group("mecha_fps_occluder")
	root.add_child(node)
	return node


static func _limb(root: Node3D, start: Vector3, finish: Vector3, radius: float, material: Material, phase: float) -> void:
	var direction := finish - start
	var node := _cylinder(root, radius, direction.length(), (start + finish) * 0.5, material)
	if direction.length_squared() > 0.0001:
		node.quaternion = Quaternion(Vector3.UP, direction.normalized())
	node.add_to_group("mecha_limb")
	node.set_meta("phase", phase)


static func _count_mesh_instances(node: Node) -> int:
	var count := 1 if node is MeshInstance3D else 0
	for child: Node in node.get_children():
		count += _count_mesh_instances(child)
	return count

static func _count_mesh_triangles(node: Node) -> int:
	var count := 0
	if node is MeshInstance3D:
		var mesh := (node as MeshInstance3D).mesh
		if mesh != null:
			count += MaterialLibrary.part_triangles(mesh)
	for child: Node in node.get_children():
		count += _count_mesh_triangles(child)
	return count



static func _material(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material


static func _emissive(color: Color, energy: float) -> StandardMaterial3D:
	var material := _material(color, 0.65, 0.22)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material
