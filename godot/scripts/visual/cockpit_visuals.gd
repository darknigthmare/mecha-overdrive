class_name CockpitVisuals
extends RefCounted

## Data-driven first-person presentation. Crewed chassis receive an authored
## physical interior; remotely operated racing bodies expose a sensor origin
## and leave instrumentation to the full-screen Sensorium HUD.

const HERO_INTERIOR_MESH_LIMIT := 24
const HERO_INTERIOR_TRIANGLE_LIMIT := 3500
const AeroMesh := preload("res://scripts/visual/aero_mesh.gd")
const SPHERE_SEGMENTS := 16
const SPHERE_RINGS := 8


static func install(
	root: RacerVisual,
	chassis: Dictionary,
	is_player: bool,
	primary: Material,
	dark: Material,
	cockpit: Material,
	glow: Material
) -> void:
	var spec: Dictionary = chassis.get("first_person", {}) if chassis.get("first_person", {}) is Dictionary else {}
	var mode := String(spec.get("mode", "cockpit"))
	var profile := String(spec.get("profile", "command_canopy"))
	var operator_presence := String(spec.get("operator_presence", "onboard"))
	root.set_meta("first_person_mode", mode)
	root.set_meta("first_person_profile", profile)
	root.set_meta("first_person_label", String(spec.get("label", "COCKPIT TACTIQUE")))
	root.set_meta("first_person_fov", float(spec.get("fov", 79.0)))
	root.set_meta("operator_presence", operator_presence)

	var cockpit_offset: Vector3 = chassis.get("cockpit_offset", Vector3(0.0, 2.65, 0.10))
	if mode == "sensorium":
		_build_sensor_array(root, cockpit_offset, profile, dark, glow)
		var sensor_origin := Marker3D.new()
		sensor_origin.name = "SensorOrigin"
		sensor_origin.position = cockpit_offset + Vector3(spec.get("eye_offset", Vector3(0.0, 0.1, -0.5)))
		sensor_origin.add_to_group("mecha_sensor_origin")
		root.add_child(sensor_origin)
		root.set_meta("cockpit_interior_mesh_count", 0)
		root.set_meta("cockpit_interior_triangle_count", 0)
		root.set_meta("cockpit_interior_budget_ok", true)
		return

	_build_crewed_shell(root, cockpit_offset, profile, primary, dark, cockpit, glow)
	if not is_player:
		root.set_meta("cockpit_interior_mesh_count", 0)
		root.set_meta("cockpit_interior_triangle_count", 0)
		root.set_meta("cockpit_interior_budget_ok", true)
		return
	var eye_offset: Vector3 = spec.get("eye_offset", Vector3(0.0, 0.0, -1.12))
	var holder := _build_crewed_interior(root, cockpit_offset, eye_offset, profile, dark, glow)
	# Keep the aperture consistent across the seven authored lens angles.
	var cone := tan(deg_to_rad(float(spec.get("fov", 79.0)) * 0.5))
	holder.scale = Vector3(cone, cone, 1.0)
	var mesh_count := _mesh_count(holder)
	var triangle_count := _triangle_count(holder)
	holder.set_meta("mesh_count", mesh_count)
	holder.set_meta("triangle_count", triangle_count)
	holder.set_meta("mesh_limit", HERO_INTERIOR_MESH_LIMIT)
	holder.set_meta("triangle_limit", HERO_INTERIOR_TRIANGLE_LIMIT)
	root.set_meta("cockpit_interior_mesh_count", mesh_count)
	root.set_meta("cockpit_interior_triangle_count", triangle_count)
	root.set_meta("cockpit_interior_budget_ok", mesh_count <= HERO_INTERIOR_MESH_LIMIT and triangle_count <= HERO_INTERIOR_TRIANGLE_LIMIT)


## Lamps share the same sampled values as the HUD. Only the player's
## interior owns these five materials. Leave the external lighting alone.
static func drive_instruments(root: RacerVisual, modules: Dictionary) -> void:
	if not root.first_person or not root.has_meta("cockpit_lamps"):
		return
	var lamps: Array = root.get_meta("cockpit_lamps")
	for i in 2:
		var thrust := clampf(float(modules.get("left" if i == 0 else "right", 0.0)), 0.0, 1.0)
		var hit := float(modules.get("hit_left" if i == 0 else "hit_right", 0.0))
		var guide := lamps[i * 2] as StandardMaterial3D
		var display := lamps[i * 2 + 1] as StandardMaterial3D
		guide.emission = Color("ff713a") if hit > 0.04 else Color("58deff")
		guide.emission_energy_multiplier = 0.08 + thrust * 0.97 if hit <= 0.04 else 1.2
		display.emission_energy_multiplier = 0.08 + clampf(float(modules.get("mobility" if i == 0 else "utility", 0.0)), 0.0, 1.0)
	var overhead := lamps[4] as StandardMaterial3D
	overhead.emission_energy_multiplier = 0.08 + clampf(float(modules.get("core", 0.0)), 0.0, 1.0)


static func _build_crewed_shell(
	root: Node3D,
	origin: Vector3,
	profile: String,
	primary: Material,
	dark: Material,
	cockpit: Material,
	glow: Material
) -> void:
	var dimensions := _profile_dimensions(profile)
	var canopy_scale: Vector3 = dimensions.get("canopy_scale", Vector3(1.2, 0.65, 1.6))
	var canopy := _exterior_sphere(root, "CockpitCanopy", 0.72, origin + Vector3(0.0, 0.20, -0.45), cockpit, canopy_scale)
	canopy.set_meta("cockpit_profile", profile)
	var width := float(dimensions.get("width", 1.55))
	_exterior_box(root, "CockpitVisor", Vector3(width * 0.66, 0.16, 0.54), origin + Vector3(0.0, 0.24, -1.22), glow)
	_exterior_box(root, "CockpitArmorLeft", Vector3(0.16, 0.58, 1.22), origin + Vector3(-width * 0.48, -0.10, -0.60), primary)
	_exterior_box(root, "CockpitArmorRight", Vector3(0.16, 0.58, 1.22), origin + Vector3(width * 0.48, -0.10, -0.60), dark)


static func _build_sensor_array(root: Node3D, origin: Vector3, profile: String, dark: Material, glow: Material) -> void:
	var width := 1.45
	var height := 0.72
	if profile == "inertial_omniscan":
		width = 1.18
		height = 0.92
	elif profile == "distributed_command":
		width = 1.82
		height = 0.62
	var core := _exterior_sphere(root, "SensorArray", 0.38, origin + Vector3(0.0, 0.16, -0.48), dark, Vector3(width, height, 1.18))
	core.add_to_group("mecha_sensor_array")
	core.set_meta("sensor_profile", profile)
	var lens := _exterior_sphere(root, "SensorLens", 0.22, origin + Vector3(0.0, 0.18, -0.92), glow, Vector3(1.2, 0.72, 0.38))
	lens.add_to_group("mecha_sensor_array")
	for side: float in [-1.0, 1.0]:
		var band := _exterior_box(root, "SensorBandLeft" if side < 0.0 else "SensorBandRight", Vector3(0.44, 0.12, 0.22), origin + Vector3(side * width * 0.44, 0.14, -0.62), glow)
		band.add_to_group("mecha_sensor_array")


static func _build_crewed_interior(root: Node3D, origin: Vector3, eye_offset: Vector3, profile: String, dark: Material, glow: Material) -> Node3D:
	var dimensions := _profile_dimensions(profile)
	var width := float(dimensions.get("width", 1.55))
	var height := float(dimensions.get("height", 0.78))
	var dashboard_y := float(dimensions.get("dashboard_y", -0.58)) - 0.35
	var holder := Node3D.new()
	holder.name = "FPSInteriorRoot"
	holder.position = origin + eye_offset
	holder.add_to_group("mecha_cockpit_interior")
	holder.add_to_group("mecha_pilot_cockpit")
	holder.set_meta("cockpit_profile", profile)
	holder.visible = false
	root.add_child(holder)

	# One continuous shell around the windscreen. The supports share end
	# points so banking the machine cannot open gaps between the uprights.
	var trim := MaterialLibrary.cockpit(Color("96aabc"))
	var seam := MaterialLibrary.trim()
	var lamps: Array[StandardMaterial3D] = []
	var top := 0.85 + (height - 0.74) * 0.44
	var crown := 0.73 + width * 0.12
	var post := 0.99 + width * 0.19
	var base := post - 0.11
	_interior_plate(holder, "CockpitTopFrame", Vector3(crown * 2.25, 0.17, 0.18), Vector3(0, top, -1), dark)
	_interior_plate(holder, "CockpitOverheadStatus", Vector3(crown * 1.7, 0.046, 0.048), Vector3(0, top - 0.041, -0.914), trim)
	_interior_plate(holder, "CockpitDashboard", Vector3(3.88, 0.33, 0.58), Vector3(0, dashboard_y, -0.88), dark)
	_interior_plate(holder, "CockpitDisplay", Vector3(1.40, 0.26, 0.23), Vector3(0, dashboard_y + 0.077, -0.99), trim)
	_interior_plate(holder, "CockpitScreen", Vector3(1.32, 0.22, 0.054), Vector3(0, dashboard_y + 0.078, -0.873), dark)
	for side: float in [-1.0, 1.0]:
		var suffix := "Left" if side < 0.0 else "Right"
		var apex := Vector3(side * crown, top, -1.0)
		var elbow := Vector3(side * post, top - 0.25, -1.0)
		var foot := Vector3(side * base, dashboard_y + 0.06, -1.0)
		var support_width := 0.105 if profile == "armored_core" else 0.077
		_brace(holder, "CockpitShoulder" + suffix, apex, elbow, 0.126, 0.15, dark)
		_brace(holder, "CockpitFrame" + suffix, elbow, foot, support_width, 0.115, dark)
		_brace(holder, "CockpitBezel" + suffix, elbow, foot, 0.024, 0.022, trim).position.z += 0.056
		var rail := _lamp(lamps, glow, Color("58deff"))
		var strip := _brace(holder, "CockpitStatusRail" + suffix, elbow.lerp(foot, 0.13), elbow.lerp(foot, 0.40), 0.012, 0.012, rail)
		strip.position.z += 0.073
		strip.add_to_group("mecha_cockpit_instrument")
		_interior_plate(holder, "CockpitLatch" + suffix, Vector3(0.115, 0.064, 0.14), elbow.lerp(foot, 0.095), seam)
		_interior_plate(holder, "CockpitMFD" + suffix, Vector3(0.70, 0.19, 0.25), Vector3(side * 0.934, dashboard_y + 0.14, -0.96), trim).rotation.z = side * 0.16
		_interior_plate(holder, "CockpitInset" + suffix, Vector3(0.61, 0.14, 0.028), Vector3(side * 0.934, dashboard_y + 0.14, -0.833), dark).rotation.z = side * 0.16
		var light := _lamp(lamps, glow, Color("60e3ff") if side < 0 else Color("86ffb5"))
		_interior_plate(holder, "CockpitLight" + suffix, Vector3(0.33, 0.012, 0.02), Vector3(side * 0.934, dashboard_y + 0.169, -0.816), light).rotation.z = side * 0.16
	var core := _lamp(lamps, glow, Color("ffda50"))
	_interior_plate(holder, "CockpitCore", Vector3(crown * 0.89, 0.009, 0.012), Vector3(0, top - 0.052, -0.886), core)
	root.set_meta("cockpit_lamps", lamps)
	return holder


static func _lamp(lamps: Array[StandardMaterial3D], glow: Material, tint: Color) -> StandardMaterial3D:
	var lamp := glow.duplicate() as StandardMaterial3D
	lamp.emission_enabled = true
	lamp.emission = tint
	lamp.emission_energy_multiplier = 0.08
	lamp.albedo_color = Color("10222b")
	lamps.append(lamp)
	return lamp


static func _brace(holder: Node3D, label: String, a: Vector3, b: Vector3, width: float, depth: float, material: Material) -> MeshInstance3D:
	var delta := b - a
	var part := _interior_plate(holder, label, Vector3(width, delta.length() + 0.072, depth), (a + b) * 0.5, material)
	part.rotation.z = atan2(-delta.x, delta.y)
	return part


static func _profile_dimensions(profile: String) -> Dictionary:
	match profile:
		"tri_vector_harness":
			return {"width": 1.42, "height": 0.88, "dashboard_y": -0.54, "canopy_scale": Vector3(1.05, 0.76, 1.48)}
		"predator_cradle":
			return {"width": 1.70, "height": 0.66, "dashboard_y": -0.48, "canopy_scale": Vector3(1.30, 0.55, 1.78)}
		"armored_core":
			return {"width": 1.50, "height": 0.72, "dashboard_y": -0.55, "canopy_scale": Vector3(1.18, 0.62, 1.35)}
		"aether_flightdeck":
			return {"width": 1.82, "height": 0.63, "dashboard_y": -0.46, "canopy_scale": Vector3(1.42, 0.50, 1.95)}
		"siege_cab":
			return {"width": 1.36, "height": 0.72, "dashboard_y": -0.50, "canopy_scale": Vector3(1.05, 0.62, 1.28)}
		"gyro_capsule":
			return {"width": 1.22, "height": 0.90, "dashboard_y": -0.55, "canopy_scale": Vector3(0.94, 0.82, 1.12)}
		_:
			return {"width": 1.55, "height": 0.78, "dashboard_y": -0.58, "canopy_scale": Vector3(1.20, 0.65, 1.60)}


static func _exterior_box(root: Node3D, node_name: String, size: Vector3, position: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.name = node_name
	node.mesh = mesh
	node.position = position
	node.material_override = material
	node.add_to_group("mecha_damage_part")
	node.add_to_group("mecha_fps_occluder")
	node.add_to_group("mecha_chassis_body")
	root.add_child(node)
	return node


static func _exterior_sphere(root: Node3D, node_name: String, radius: float, position: Vector3, material: Material, scale_value: Vector3) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = SPHERE_SEGMENTS
	mesh.rings = SPHERE_RINGS
	var node := MeshInstance3D.new()
	node.name = node_name
	node.mesh = mesh
	node.position = position
	node.scale = scale_value
	node.material_override = material
	node.add_to_group("mecha_damage_part")
	node.add_to_group("mecha_fps_occluder")
	node.add_to_group("mecha_chassis_body")
	root.add_child(node)
	return node


static func _interior_plate(root: Node3D, node_name: String, size: Vector3, position: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = node_name
	node.mesh = AeroMesh.build("plate", size.length() >= 0.72)
	node.scale = size
	node.position = position
	node.material_override = material
	node.add_to_group("mecha_cockpit_interior")
	node.add_to_group("mecha_pilot_cockpit")
	root.add_child(node)
	return node


static func _mesh_count(node: Node) -> int:
	var count := 1 if node is MeshInstance3D else 0
	for child: Node in node.get_children():
		count += _mesh_count(child)
	return count


static func _triangle_count(node: Node) -> int:
	var count := 0
	if node is MeshInstance3D:
		var mesh := (node as MeshInstance3D).mesh
		if mesh != null:
			count += MaterialLibrary.part_triangles(mesh)
	for child: Node in node.get_children():
		count += _triangle_count(child)
	return count
