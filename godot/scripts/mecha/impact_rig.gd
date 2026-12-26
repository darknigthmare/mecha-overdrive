extends RefCounted

## Chassis-local exterior damage. Every part is still owned by its original
## animation channel. The visual pass runs after suspension and before the jets.
const SkinShader := preload("res://scripts/mecha/impact_skin.gdshader")
const SERVICE_SECONDS := 0.96
const HINGES := ["Gauntlet", "Intercooler", "Carapace", "Petal", "Crest", "Fin", "Chine", "RacingFlash", "Tank", "CycleInlay", "HubShield", "OrbitScale"]
const EXCHANGERS := ["Exchanger", "Diffuser", "CycleExhaust", "CoolingPort", "Axle"]

class Plate:
	var part: MeshInstance3D
	var original: StandardMaterial3D
	var surface: ShaderMaterial
	var hinged: bool

class FlankState:
	var plates: Array[Plate] = []
	var skins: Dictionary = {}
	var remaining := 0.0
	var initial := 0.0
	var active := false
	var previous := Vector3(-1, -1, -1)

var sides: Array[FlankState] = [FlankState.new(), FlankState.new()]
var dent := Vector2.ZERO
var _hero := false
var _bound := false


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
	var coat := part.material_override as StandardMaterial3D
	if coat == null:
		return
	var piece := Plate.new()
	piece.part = part
	piece.original = coat
	piece.hinged = hinged
	sides[0 if flank < 0.0 else 1].plates.append(piece)


func _skin(piece: Plate, side: FlankState, sign_x: float) -> ShaderMaterial:
	var coat := piece.original
	if side.skins.has(coat):
		return side.skins[coat] as ShaderMaterial
	var material := ShaderMaterial.new()
	material.shader = SkinShader
	material.set_shader_parameter("coat", coat.albedo_texture)
	material.set_shader_parameter("paint", coat.albedo_color)
	material.set_shader_parameter("metal", coat.metallic)
	material.set_shader_parameter("polish", coat.roughness)
	material.set_shader_parameter("flank", sign_x)
	material.set_shader_parameter("feed", String(piece.part.name).begins_with("Feed_"))
	material.set_shader_parameter("detailed", _hero)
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
