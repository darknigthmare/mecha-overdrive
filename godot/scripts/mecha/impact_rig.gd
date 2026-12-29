extends RefCounted

## Chassis-local exterior damage. Every part is still owned by its original
## animation channel. The visual pass runs after suspension and before the jets.
const SkinShader := preload("res://scripts/mecha/impact_skin.gdshader")
const Breakaway := preload("res://scripts/mecha/breakaway_panel.gd")
const Exhaust := preload("res://scripts/mecha/exhaust_stream.gd")
const SHELLS := ["Carapace", "Petal", "Fin", "Tank", "HubShield"]
const SERVICE_SECONDS := 0.96
const HINGES := ["Gauntlet", "Intercooler", "Carapace", "Petal", "Crest", "Fin", "Chine", "RacingFlash", "Tank", "CycleInlay", "HubShield", "OrbitScale", "SponsorPlate"]
const EXCHANGERS := ["Exchanger", "Diffuser", "CycleExhaust", "CoolingPort", "Axle"]

class Plate:
	var part: MeshInstance3D
	var original: Material
	var surface: ShaderMaterial
	var hinged: bool

class FlankState:
	var plates: Array[Plate] = []
	var skins: Dictionary = {}
	var remaining := 0.0
	var initial := 0.0
	var active := false
	var previous := Vector3(-1, -1, -1)
	var cover: Plate
	var trim: Plate
	var panel: Breakaway
	var critical := false

var sides: Array[FlankState] = [FlankState.new(), FlankState.new()]
var dent := Vector2.ZERO
var _hero := false
var _bound := false
var graphics := preload("res://scripts/mecha/livery_graphics.gd").new()
var residue := preload("res://scripts/mecha/armor_residue.gd").new()
var _prints := {}


## Equal stencils on the same coat can share a material across both sides.
## Impact shaders are copied on first contact, preserving the original print.
func print_panel(part: MeshInstance3D, livery: int) -> void:
	var coat := part.material_override as StandardMaterial3D
	var area := graphics.mount(part)
	var wrap := part.mesh is PrimitiveMesh
	# Record rest height once. Suspension, bank and hinge motion then carry
	# the same marks with the panel instead of resampling a world plane.
	var level := clampi(roundi(part.position.y), 1, 3)
	var key := [coat, area, wrap, level]
	if not _prints.has(key):
		var print_material := _finish(coat)
		print_material.set_shader_parameter("level", level * 0.25)
		print_material.set_shader_parameter("livery", livery)
		print_material.set_shader_parameter("wrap", wrap)
		graphics.apply(print_material, area)
		residue.bind(print_material)
		_prints[key] = print_material
	part.material_override = _prints[key]


func close_up(enabled: bool) -> void:
	for panel: ShaderMaterial in _prints.values():
		panel.set_shader_parameter("detailed", enabled)


func fit_supports(holder: Node3D, dark: Material) -> void:
	_hero = bool(holder.get_meta("hero"))
	close_up(_hero)
	# Small, unlettered parts share a single finish per source.
	var supports := {}
	for part: MeshInstance3D in holder.find_children("*", "MeshInstance3D", true, false):
		var coat := part.material_override as StandardMaterial3D
		var role := String(part.get_meta("segment_role", ""))
		if not coat or (coat != dark and role != "lower" and not part.is_in_group("mecha_locomotion_contact")):
			continue
		if role == "upper" or part.get_parent().is_in_group("mecha_vector_nozzle"):
			continue
		if not supports.has(coat):
			var plate := _finish(coat)
			plate.set_shader_parameter("level", 0.23 if role == "lower" else 0.09)
			residue.bind(plate)
			supports[coat] = plate
		part.material_override = supports[coat]


func _finish(coat: StandardMaterial3D) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SkinShader
	material.set_shader_parameter("coat", coat.albedo_texture)
	material.set_shader_parameter("paint", coat.albedo_color)
	material.set_shader_parameter("metal", coat.metallic)
	material.set_shader_parameter("polish", coat.roughness)
	material.set_shader_parameter("engraving", MaterialLibrary.ArmorAtlas.normal)
	material.set_shader_parameter("orm", MaterialLibrary.ArmorAtlas.orm)
	material.set_shader_parameter("emboss", coat.normal_scale if coat.normal_enabled else 0.55)
	return material


## Keep the zero-damage path allocation free. Reuse one shader material per
## side and source finish, never mutate the shared livery or the ghost shader.
func _bind(root: Node3D, pods: Array[Node3D]) -> void:
	_bound = true
	_hero = int(root.get_meta("visual_detail_tier", 1)) == 2
	for child in root.get_children():
		if not child.is_in_group("mecha_bodywork"):
			continue
		var part := child as MeshInstance3D
		var side := signf(part.position.x)
		if absf(part.position.x) < 0.05:
			continue
		var label := String(part.name).get_slice("_", 0)
		if label in HINGES:
			_add(part, side, true)
		elif label in EXCHANGERS:
			_add(part, side, false)
	for pod in pods:
		var side := float(pod.get_meta("side"))
		for child in pod.get_children():
			var part := child as MeshInstance3D
			if part != null and part.mesh is ArrayMesh:
				if part.name == &"Nacelle" or part.mesh.resource_name.begins_with("fairing"):
					_add(part, side, false)
			elif child.is_in_group("mecha_vector_nozzle"):
				_add(child.get_child(0) as MeshInstance3D, side, false)
		var cable := pod.get_parent().get_node_or_null("Feed_" + String(pod.name)) as MeshInstance3D
		if cable != null:
			_add(cable, side, false)


func _add(part: MeshInstance3D, flank: float, hinged: bool) -> void:
	var coat := part.material_override
	if not (coat is StandardMaterial3D or (coat is ShaderMaterial and (coat as ShaderMaterial).shader == SkinShader)):
		return
	var piece := Plate.new()
	piece.part = part
	piece.original = coat
	piece.hinged = hinged
	var side := sides[0 if flank < 0.0 else 1]
	side.plates.append(piece)
	var label := String(part.name).get_slice("_", 0)
	if hinged and label in SHELLS and (side.cover == null or part.position.z > side.cover.part.position.z):
		side.cover = piece
		side.trim = null
	elif label in ["Crest", "CycleInlay"] and side.cover != null and part.position.distance_squared_to(side.cover.part.position) < 0.25:
		side.trim = piece
	elif not hinged and part.mesh.resource_name.begins_with("fairing"):
		# The twin-engine cover is carried by the moving nacelle.
		side.cover = piece
		side.trim = null


func _skin(piece: Plate, side: FlankState, sign_x: float) -> ShaderMaterial:
	var coat := piece.original
	if side.skins.has(coat):
		return side.skins[coat] as ShaderMaterial
	var material := (coat.duplicate() as ShaderMaterial) if coat is ShaderMaterial else _finish(coat)
	material.set_shader_parameter("flank", sign_x)
	material.set_shader_parameter("feed", String(piece.part.name).begins_with("Feed_"))
	if coat is StandardMaterial3D:
		material.set_shader_parameter("detailed", _hero)
	residue.bind(material)
	side.skins[coat] = material
	return material


func advance(root: Node3D, pods: Array[Node3D], dt: float, wear: Vector2, heat: Vector2, service: Vector2, reduced: bool) -> void:
	if not _bound:
		if wear == Vector2.ZERO and service == Vector2.ZERO:
			return
		_bind(root, pods)
	for i in 2:
		var side := sides[i]
		var sign_x := float(2 * i - 1)
		var sweep := -1.0
		var before := dent[i]
		# A hard strike crushes the sheet over several frames. Recovery is
		# bounded by the simulated wear, so coasting never leaves a false scar.
		dent[i] = wear[i] if reduced else minf(wear[i], dent[i] + dt * 13.0)
		# The workshop restores gameplay on contact. Its weld travels from
		# front to aft while the hinges return to their mounts. A new hit
		# interrupts the sequence on that side only.
		if reduced or wear[i] > 0.0:
			side.remaining = 0.0
		elif service[i] > 0.0:
			side.remaining = SERVICE_SECONDS
			side.initial = before
		if side.remaining > 0.0:
			side.remaining = maxf(0.0, side.remaining - dt)
			if side.remaining > 0.0:
				sweep = 1.0 - side.remaining / SERVICE_SECONDS
				dent[i] = side.initial * (1.0 - smoothstep(0.20, 0.93, sweep))
		var active := dent[i] > 0.002 or sweep >= 0.0
		if active != side.active:
			for plate in side.plates:
				if active and plate.surface == null:
					plate.surface = _skin(plate, side, sign_x)
				plate.part.material_override = plate.surface if active else plate.original
			side.active = active
		if not active:
			continue
		var params := Vector3(dent[i], heat[i], sweep).snapped(Vector3.ONE * (0.01 if _hero else 0.04))
		if params != side.previous:
			for material: ShaderMaterial in side.skins.values():
				material.set_shader_parameter("condition", params)
			side.previous = params
		if reduced:
			continue
		var amount := smoothstep(0.05, 0.88, dent[i])
		var turn := Basis.from_euler(Vector3(-0.31, sign_x * 0.10, -sign_x * 0.33) * amount)
		for plate in side.plates:
			if plate.hinged:
				# Keep the front pin fixed to the moving chassis. Apply the
				# rotation before nonuniform scale, preserving panel length.
				var pose := plate.part.transform
				var pivot := pose * Vector3(0, 0, -0.39)
				pose.basis = (pose.basis.orthonormalized() * turn).scaled_local(pose.basis.get_scale())
				pose.origin = pivot + pose.basis.z * 0.39
				plate.part.transform = pose


func sync_camera(hidden: bool, reduced: bool) -> void:
	for side in sides:
		if side.panel != null:
			if reduced:
				side.panel.stow(hidden)
			else:
				side.panel.sync_camera(hidden)


func advance_panels(root: Node3D, dt: float, road: Node3D, distance: float, speed: float,
		hidden: bool, reduced: bool, exhaust: Exhaust) -> void:
	if not _bound or not root.is_inside_tree():
		return
	for i in 2:
		var side := sides[i]
		if side.cover == null:
			continue
		var broken := dent[i] >= Breakaway.THRESHOLD and side.remaining <= 0.0
		if broken and not side.critical and not reduced:
			var compact := OS.has_feature("mobile") or DisplayServer.is_touchscreen_available() or int(root.get_tree().root.get_meta(&"weather_quality", 1)) == 0
			var other := sides[1 - i].panel
			# One panel per side replaces its mounted original. On compact
			# displays reserve flight simulation for one player panel only.
			if not compact or (_hero and (other == null or not other.detached)):
				if side.panel == null:
					side.panel = Breakaway.new()
					if side.trim != null:
						side.panel.trim = side.trim.part
						side.panel.trim_paint = side.trim.surface
				if not side.panel.detached:
					var sign_x := float(2 * i - 1)
					var part := side.cover.part
					side.panel.release(root, part, side.cover.surface, sign_x, road, distance, speed, hidden)
					if not hidden and exhaust != null:
						exhaust.strike(1.0, sign_x, root.to_local(part.global_position))
		side.critical = broken
		if side.panel != null:
			var sweep := 1.0 - side.remaining / SERVICE_SECONDS if side.remaining > 0 else -1.0
			side.panel.advance(dt, dent[i], sweep, hidden, reduced)
