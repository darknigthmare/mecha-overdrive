extends Node3D
## The head and suit colours follow the workshop. Legs articulate at hip and knee
## instead of sliding a static showroom pose along the floor.
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const Portrait := preload("res://scripts/visual/pilot_portrait.gd")
const Wardrobe := preload("res://scripts/visual/paddock_wardrobe.gd")
const DARK := Color("102035")
const STEEL := Color("748b9e")
var body := Node3D.new()
var thighs: Array[Node3D] = []
var shins: Array[Node3D] = []
var arms: Array[Node3D] = []
var head: Node3D
var phase := 0.0
var reduced := false

func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	pivot.position = at
	return pivot

func fit(species: int, suit: int, paint: Color, quiet: bool, cargo := false) -> void:
	reduced = quiet
	add_child(body)
	var shadow := Batch.new()
	shadow.dome(Vector3(0,0.026,0),Vector3(0.4,0.016,0.29),Color("142236"))
	shadow.mount(self,"Appui",Batch.coating(true))
	var cloth := Color(Wardrobe.COATS[suit]).lerp(paint, 0.14)
	var accent := Color(Wardrobe.TRIM[suit]).lerp(paint, 0.72)
	head = _joint(body, Vector3(0, 1.77, 0))
	head.name = "Helmet"
	Portrait.install(head, species, false, accent, species * 1.17)
	Portrait.animate(body, not quiet)
	var jacket := Batch.new()
	var mat := Batch.coating()
	mat.metallic = 0.18
	jacket.piston(Vector3(0, 1.22, 0), 0.22, 0.54, cloth, Vector3.ZERO, 1.32)
	jacket.piston(Vector3(0, 1.00, 0), 0.25, 0.1, DARK)
	jacket.piston(Vector3(0, 1.45, 0), 0.315, 0.12, accent, Vector3.ZERO, 0.8)
	jacket.piston(Vector3(0, 1.55, 0), 0.19, 0.14, DARK)
	jacket.box(Vector3(0, 1.29, 0.245), Vector3(0.39, 0.43, 0.17), DARK)
	jacket.box(Vector3(0, 1.27, 0.338), Vector3(0.28, 0.32, 0.038), STEEL)
	for y in 3:
		jacket.box(Vector3(0, 1.35 - y * 0.064, 0.365), Vector3(0.21, 0.032, 0.02), accent)
	for sign_x: float in [-1, 1]:
		jacket.box(Vector3(sign_x * 0.134, 1.27, -0.205), Vector3(0.074, 0.38, 0.09), STEEL, Vector3(0, 0, -0.32 * sign_x))
		var thigh := _joint(body, Vector3(0.145 * sign_x, 0.98, 0))
		thighs.append(thigh)
		var upper := Batch.new()
		upper.piston(Vector3(0, -0.22, 0), 0.118, 0.44, cloth, Vector3.ZERO, 1.1)
		upper.box(Vector3(0.092 * sign_x, -0.24, 0), Vector3(0.084, 0.23, 0.17), accent)
		upper.mount(thigh, "Cuissard", mat)
		var shin := _joint(thigh, Vector3(0, -0.44, 0))
		shins.append(shin)
		var boot := Batch.new()
		boot.dome(Vector3(0, 0, -0.047), Vector3(0.138, 0.13, 0.14), STEEL)
		boot.piston(Vector3(0, -0.22, 0), 0.109, 0.405, cloth)
		boot.piston(Vector3(0, -0.17, 0), 0.118, 0.064, accent)
		boot.box(Vector3(0, -0.432, -0.06), Vector3(0.238, 0.178, 0.412), DARK)
		boot.box(Vector3(0, -0.489, -0.06), Vector3(0.244, 0.054, 0.42), STEEL)
		boot.mount(shin, "Botte", mat)
		var arm := _joint(body, Vector3(0.35 * sign_x, 1.465, 0))
		arms.append(arm)
		var sleeve := Batch.new()
		sleeve.dome(Vector3.ZERO, Vector3(0.152, 0.138, 0.17), accent)
		sleeve.piston(Vector3(0, -0.183, 0), 0.104, 0.318, cloth)
		sleeve.piston(Vector3(0, -0.43, -0.08), 0.094, 0.32, STEEL, Vector3(0.55, 0, 0))
		sleeve.dome(Vector3(0, -0.601, -0.17), Vector3(0.096, 0.136, 0.096), DARK)
		sleeve.mount(arm, "Manche", mat)
	if cargo:
		jacket.box(Vector3(0, 1.18, -0.52), Vector3(0.67, 0.47, 0.48), STEEL)
		jacket.box(Vector3(0, 1.21, -0.52), Vector3(0.69, 0.09, 0.49), accent)
		set_meta("cargo", true)
	jacket.mount(body, "Combinaison", mat)

func pose(direction: Vector2, distance: float, t: float, working := false) -> void:
	var moving := distance > 0.0001
	if moving:
		rotation.y = atan2(-direction.x, -direction.y)
		phase += distance * 3.65
	var swing := sin(phase) * 0.58 if moving else 0.0
	body.position.y = -0.022 - 0.054 * absf(swing) if moving else 0.0
	head.rotation.y = 0.0 if moving or reduced else 0.28 * sin(t * 0.89)
	for i in 2:
		var step := swing if i == 0 else -swing
		thighs[i].rotation.x = step
		shins[i].rotation.x = -maxf(0.0, -step * 0.88)
		arms[i].rotation.x = 0.98 if has_meta("cargo") else -step * 0.83
		if working and not reduced:
			arms[i].rotation.x = 0.67 + 0.37 * sin(2.4 * t + 2.5 * i)
			head.rotation.x = -0.21
