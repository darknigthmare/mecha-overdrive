class_name CockpitVisuals
extends RefCounted

## Data-driven first-person presentation. Crewed chassis receive an authored
## physical interior; remotely operated racing bodies expose a sensor origin
## and leave instrumentation to the full-screen Sensorium HUD.

const HERO_INTERIOR_MESH_LIMIT := 24
const HERO_INTERIOR_TRIANGLE_LIMIT := 3500
const FlightDeck := preload("res://scripts/visual/flightdeck.gd")
const AeroMesh := preload("res://scripts/visual/aero_mesh.gd")
const SPHERE_SEGMENTS := 16
const SPHERE_RINGS := 8


static func install(
	root: RacerVisual,
	chassis: Dictionary,
	is_player: bool,
	primary: Material,
	dark: Material,
	_cockpit: Material,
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

	_build_crewed_shell(root, profile, primary, dark)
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
	_pose_controls(root.get_meta("pilot_controls"), 0.0 if root.reduced_motion else root._smoothed_steering, root.boosting and not root.reduced_motion)
	var panel := root.get_meta("cockpit_live_mfd") as ShaderMaterial
	panel.set_shader_parameter("readings",Vector3(clampf(root.speed_ratio,0,1),clampf(root._heat,0,1),1.0 if root.boosting else 0.0))
	var lamps: Array = root.get_meta("cockpit_lamps")
	for i in 2:
		var thrust := clampf(float(modules.get("left" if i == 0 else "right", 0.0)), 0.0, 1.0)
		var hit := float(modules.get("hit_left" if i == 0 else "hit_right", 0.0))
		if root.onboard_form:
			var port: MeshInstance3D = root.get_meta("pilot_controls")[i]
			var steer := clampf(root._smoothed_steering * (-1.0 if i==0 else 1.0),0.0,1.0)
			(port.material_override as ShaderMaterial).set_shader_parameter("readings",Vector3(steer,thrust,hit))
		var guide := lamps[i * 2] as StandardMaterial3D
		var display := lamps[i * 2 + 1] as StandardMaterial3D
		guide.emission = Color("ff713a") if hit > 0.04 else Color("58deff")
		guide.emission_energy_multiplier = 0.08 + thrust * 0.97 if hit <= 0.04 else 1.2
		display.emission_energy_multiplier = 0.08 + clampf(float(modules.get("mobility" if i == 0 else "utility", 0.0)), 0.0, 1.0)
	var overhead := lamps[4] as StandardMaterial3D
	overhead.emission_energy_multiplier = 0.08 + clampf(float(modules.get("core", 0.0)), 0.0, 1.0)


const Wardrobe := preload("res://scripts/visual/paddock_wardrobe.gd")
# Top deck centre on each frame. Physical camera anchors remain independent of
# this outer shell so the view keeps the calibrated clearances of every lens.
const PILOT_EYES := {
	"biped": Vector3(0, 3.93, -1.02), "quadruped": Vector3(0, 3.25, -1.79),
	"tripod": Vector3(0, 4.25, -1.19), "octopod": Vector3(0, 3.80, -1.19),
	"hover": Vector3(0, 2.96, -1.41), "tracked": Vector3(0, 2.99, -0.92),
	"monowheel": Vector3(0, 3.40, -0.94)
}
const XenoSeat := preload("res://scripts/visual/xeno_seat.gd")
const Workshop := preload("res://scripts/data/workshop_style.gd")
const Portrait := preload("res://scripts/visual/pilot_portrait.gd")
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
static var _glass: StandardMaterial3D


static func _build_crewed_shell(root: RacerVisual, profile: String, primary: Material, dark: Material) -> void:
	var canopy := Node3D.new()
	canopy.name = "CockpitCanopy"
	canopy.position = PILOT_EYES.get(root.get_meta("chassis_id"), PILOT_EYES.biped)
	canopy.add_to_group("mecha_chassis_body")
	canopy.add_to_group("mecha_fps_occluder")
	canopy.set_meta("cockpit_profile", profile)
	root.add_child(canopy)
	var species := root.style_index("pilot", Workshop.choice_count("pilot"))
	if species >= 6:
		root.onboard_form = XenoSeat.new()
		root.onboard_form.fit(species,root.style_index("suit"),root.get_meta("works_paint",Color.WHITE))
		canopy.add_child(root.onboard_form)
	else:
		var pilot := Portrait.install(canopy, species, true, _accent(root), 0.0)
		root.onboard_face = pilot.material_override as ShaderMaterial
	if not _glass:
		_glass = StandardMaterial3D.new()
		_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glass.albedo_color = Color(0.12, 0.44, 0.72, 0.23)
		_glass.metallic = 0.22
		_glass.roughness = 0.22
	var bubble := _exterior_sphere(canopy, "FlightGlass", 0.52, Vector3(0, -0.05, 0), _glass, Vector3(1.05, 1.07, 1.45))
	bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bubble.remove_from_group("mecha_damage_part")
	_exterior_sphere(canopy, "CockpitCradle", 0.53, Vector3(0, -0.51, 0), dark, Vector3(1.09, 0.36, 1.42))
	for side: float in [-1, 1]:
		var sill := _exterior_box(canopy, "SillLeft" if side < 0 else "SillRight", Vector3(0.14, 0.24, 1.18), Vector3(side * 0.47, -0.35, 0), primary)
		sill.rotation.x = -0.20
	_build_rollbar(canopy)


# The opaque rear arch, its fasteners and seat remain with the empty vehicle
# when the driver leaves it for the podium.
static var _arch: ArrayMesh
static var _frame_material: StandardMaterial3D


static func _build_rollbar(canopy: Node3D) -> void:
	if not _arch:
		var frame := Batch.new()
		var leather := Color("162130")
		var metal := Color("788e9d")
		frame.box(Vector3(0,-0.175,0.22), Vector3(0.54,0.63,0.13),leather,Vector3(0.13,0,0))
		for i in 14:
			var a := PI * (float(i)+0.5)/14
			var x := 0.484 * cos(a)
			var y := 0.499 * sin(a) - 0.096
			frame.box(Vector3(x,y,0.33),Vector3(0.123,0.069,0.077),metal,Vector3(0,0,a-PI/2))
			frame.box(Vector3(x,y,0.37),Vector3(0.111,0.079,0.052),leather,Vector3(0,0,a-PI/2))
		for side: float in [-1,1]:
			frame.box(Vector3(side * 0.48,-0.20,0.33),Vector3(0.077,0.26,0.091),metal)
			frame.piston(Vector3(side * 0.48,-0.24,0.33),0.065,0.19,leather,Vector3(0,0,PI/2))
			frame.box(Vector3(side * 0.447,-0.30,-0.18),Vector3(0.068,0.061,0.69),metal,Vector3(-0.2,0,0))
			frame.box(Vector3(side * 0.368,-0.32,-0.45),Vector3(0.077,0.054,0.37),leather,Vector3(-0.18,-side*0.52,0))
		frame.box(Vector3(0,-0.32,-0.49),Vector3(0.59,0.112,0.197),leather,Vector3(0.27,0,0))
		_arch = frame._tool.commit()
		_frame_material = Batch.coating()
	var piece := MeshInstance3D.new()
	piece.name = "Rollbar"
	piece.mesh = _arch
	piece.material_override = _frame_material
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	canopy.add_child(piece)


static func _accent(root: RacerVisual) -> Color:
	var paint: Color = root.get_meta("works_paint", Color.WHITE)
	return Color(Wardrobe.TRIM[root.style_index("suit")]).lerp(paint, 0.55)


# One surface per forearm, independent of dashboard and status strips.
static func _controls(root: RacerVisual, holder: Node3D) -> void:
	var controls: Array[MeshInstance3D] = []
	var accent := _accent(root)
	var fabric := Color(Wardrobe.COATS[root.style_index("suit")])
	var species := root.style_index("pilot", Workshop.choice_count("pilot"))
	var mat := FlightDeck.finish(0,accent)
	for side: float in [-1, 1]:
		var glove := MeshInstance3D.new()
		if species >= 6:
			glove.name = "ContactPortL" if side < 0 else "ContactPortR"
			glove.mesh = XenoSeat.control(species,side,accent)
			# Independent pressure readings for the left and right receivers.
			glove.material_override = mat if side < 0 else mat.duplicate()
		else:
			glove.name = "PilotGloveL" if side < 0 else "PilotGloveR"
			glove.mesh = FlightDeck.new().grip(side,fabric,accent)
			glove.material_override = mat
		glove.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(glove)
		glove.add_to_group("mecha_cockpit_interior")
		glove.add_to_group("mecha_pilot_cockpit")
		controls.append(glove)
	root.set_meta("pilot_controls", controls)
	_pose_controls(controls, 0.0, false)


static func _pose_controls(controls: Array, turn: float, boost: bool) -> void:
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var glove := controls[i] as MeshInstance3D
		glove.position = Vector3(side*0.46+turn*0.039,-0.481-side*turn*0.041,-0.70-(0.033 if boost else 0.0)+0.029*turn*side)
		glove.rotation = Vector3(-0.15-(0.09 if boost else 0.0), -side*0.22 + turn*0.16, -turn*0.24+side*0.12)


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


static func _build_crewed_interior(root: RacerVisual, origin: Vector3, eye_offset: Vector3, profile: String, _dark: Material, glow: Material) -> Node3D:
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
	var accent := _accent(root)
	var dark := FlightDeck.finish(1,accent,2.0)
	var strut := FlightDeck.finish(2,accent)
	var cap := FlightDeck.finish(1,accent)
	var trim := FlightDeck.finish(3,accent,4.0)
	var seam := FlightDeck.finish(3,accent)
	var console := FlightDeck.finish(4,accent)
	var display := FlightDeck.finish(5,accent)
	root.set_meta("cockpit_live_mfd",display)
	var lamps: Array[StandardMaterial3D] = []
	var top := 0.936 + (height - 0.74) * 0.44
	var crown := 0.86 + width * 0.12
	var post := 1.068 + width * 0.19
	var base := post - 0.19
	_interior_plate(holder, "CockpitTopFrame", Vector3(crown * 2.13, 0.15, 0.135), Vector3(0, top, -1), dark)
	_interior_plate(holder, "CockpitOverheadStatus", Vector3(crown * 1.7, 0.046, 0.048), Vector3(0, top - 0.041, -0.914), trim)
	_interior_plate(holder, "CockpitDashboard", Vector3(3.88, 0.28, 0.58), Vector3(0, dashboard_y, -0.88), trim)
	_interior_plate(holder, "CockpitDisplay", Vector3(1.18, 0.24, 0.19), Vector3(0, dashboard_y + 0.102, -1.08), dark)
	_interior_plate(holder, "CockpitScreen", Vector3(1.02, 0.144, 0.048), Vector3(0, dashboard_y + 0.149, -0.932), display).rotation.x = -0.41
	for side: float in [-1.0, 1.0]:
		var suffix := "Left" if side < 0.0 else "Right"
		var apex := Vector3(side * crown, top, -1.0)
		var elbow := Vector3(side * post, top - 0.33, -1.0)
		var foot := Vector3(side * base, dashboard_y + 0.06, -1.0)
		var support_width := 0.105 if profile == "armored_core" else 0.077
		_brace(holder, "CockpitShoulder" + suffix, apex, elbow, 0.108, 0.108, cap)
		_brace(holder, "CockpitFrame" + suffix, elbow, foot, support_width, 0.091, strut)
		_brace(holder, "CockpitBezel" + suffix, elbow, foot, 0.016, 0.022, seam).position += Vector3(side*0.042,0,0.043)
		var rail := _lamp(lamps, glow, Color("58deff"))
		var strip := _brace(holder, "CockpitStatusRail" + suffix, elbow.lerp(foot, 0.13), elbow.lerp(foot, 0.40), 0.012, 0.012, rail)
		strip.position += Vector3(side*0.03,0,0.057)
		strip.add_to_group("mecha_cockpit_instrument")
		_interior_plate(holder, "CockpitLatch" + suffix, Vector3(0.105, 0.051, 0.103), elbow.lerp(foot, 0.095), dark)
		_interior_plate(holder, "CockpitMFD" + suffix, Vector3(0.79, 0.234, 0.21), Vector3(side * 0.956, dashboard_y + 0.139, -1.013), dark).rotation.z = side * 0.16
		_interior_plate(holder, "CockpitInset" + suffix, Vector3(0.72, 0.182, 0.04), Vector3(side * 0.956, dashboard_y + 0.151, -0.876), console).rotation.z = side * 0.16
		var light := _lamp(lamps, glow, Color("60e3ff") if side < 0 else Color("86ffb5"))
		_interior_plate(holder, "CockpitLight" + suffix, Vector3(0.46, 0.012, 0.02), Vector3(side * 0.941, dashboard_y + 0.249, -0.856), light).rotation.z = side * 0.16
	var core := _lamp(lamps, glow, Color("ffda50"))
	_interior_plate(holder, "CockpitCore", Vector3(crown * 0.89, 0.009, 0.012), Vector3(0, top - 0.052, -0.886), core)
	_controls(root as RacerVisual, holder)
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
	# Small signal strips and the recessed screen have flat faces.
	node.mesh = BoxMesh.new() if node_name.begins_with("CockpitStatusRail") or node_name.begins_with("CockpitLight") or node_name.begins_with("CockpitInset") or node_name in ["CockpitCore","CockpitScreen"] else AeroMesh.build("plate", false)
	node.scale = size
	node.position = position
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
