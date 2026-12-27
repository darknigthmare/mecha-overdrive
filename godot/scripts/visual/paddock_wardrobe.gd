extends RefCounted

## Shared by the two working mechanics, the pilot and the podium. Each
## articulated head uses one surface. Hands, tools and pivots stay in place.
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const NAVY := Color("102032")
const STEEL := Color("526273")
const IVORY := Color("ccbfab")
const SKIN := ["aa573a", "efad81", "39beb2", "cd593f", "b67bd6", "91c6ee"]
const COATS := ["15354b", "637c91", "74422d", "242241"]
const TRIM := ["5be3fd", "e1b244", "ff843d", "bf99ff"]


static func pilot(style: Dictionary, paint: Color) -> Node3D:
	var actor := Node3D.new()
	actor.name = "Pilot"
	var helmet := Node3D.new()
	helmet.name = "Helmet"
	helmet.position.y = 1.78
	actor.add_child(helmet)
	dress(actor, int(style.get("pilot", 0)), int(style.get("suit", 0)), paint, true)
	actor.rotation.y = PI
	return actor


static func dress(actor: Node3D, species: int, outfit: int, accent: Color, is_pilot: bool) -> void:
	var head := actor.get_node("Helmet") as Node3D
	for piece: Node in [actor.get_node_or_null("PressureSuit"), head.get_node_or_null("Headset")]:
		if piece != null:
			piece.free()
	var tint := Color(TRIM[outfit]).lerp(accent, 0.55)
	var cloth := Color(COATS[outfit])
	var enamel := Batch.coating()
	enamel.albedo_color = Color("bababa")
	enamel.metallic = 0.24
	enamel.roughness = 0.59
	var face := Batch.new()
	_portrait(face, species, tint)
	face.mount(head, "Headset", enamel)
	actor.set_meta("species", species)
	actor.set_meta("outfit", outfit)
	var shell := Batch.new()
	# Fitted suit, harness and separate joint guards. Only the helmet and
	# arms need their own transform; boots stay planted on the deck.
	shell.piston(Vector3(0, 1.22, 0), 0.22, 0.56, cloth, Vector3.ZERO, 1.38)
	shell.piston(Vector3(0, 1.02, 0), 0.25, 0.09, STEEL)
	shell.piston(Vector3(0, 1.47, 0), 0.31, 0.14, tint, Vector3.ZERO, 0.78)
	shell.piston(Vector3(0, 1.57, 0), 0.17, 0.15, STEEL)
	shell.box(Vector3(0, 1.29, 0.25), Vector3(0.34, 0.47, 0.26), STEEL)
	for side: float in [-1.0, 1.0]:
		var x := side * 0.151
		var z := side * 0.082
		shell.box(Vector3(x, 1.39, -0.212), Vector3(0.075, 0.31, 0.07), STEEL, Vector3(0, 0, side * -0.2))
		shell.piston(Vector3(x, 0.77, z * 0.5), 0.106, 0.46, cloth, Vector3(side * -0.17, 0, 0), 1.23)
		shell.piston(Vector3(x, 0.35, z), 0.129, 0.42, cloth, Vector3.ZERO, 0.78)
		shell.piston(Vector3(x, 0.44, z), 0.124, 0.06, tint)
		shell.box(Vector3(x, 0.56, z - 0.072), Vector3(0.179, 0.164, 0.149), STEEL)
		shell.box(Vector3(x, 0.115, z - 0.045), Vector3(0.218, 0.172, 0.397), NAVY)
		shell.box(Vector3(x, 0.032, z - 0.045), Vector3(0.232, 0.06, 0.412), STEEL)
	for side: float in [-1, 1]:
		var x := 0.32 * side
		# Distinct shoulder cuts, respirators, protective aprons and lapels.
		match outfit:
			0:
				shell.box(Vector3(side * 0.13, 1.28, -0.216), Vector3(0.048, 0.41, 0.065), IVORY, Vector3(0, 0, -side * 0.35))
				shell.box(Vector3(side * 0.216, 1.02, -0.11), Vector3(0.116, 0.127, 0.148), tint)
			1:
				shell.piston(Vector3(0.24 * side, 1.26, 0.23), 0.11, 0.51, tint)
				shell.piston(Vector3(0.24 * side, 1.38, 0.23), 0.115, 0.10, STEEL)
				shell.dome(Vector3(x, 1.49, 0), Vector3(0.18, 0.17, 0.195), cloth)
				shell.piston(Vector3(0, 1.55, 0), 0.266, 0.055, NAVY)
			2:
				shell.box(Vector3(0.114 * side, 1.08, -0.264), Vector3(0.22, 0.76, 0.048), cloth, Vector3(0, 0, side * 0.09))
				for n in 3:
					shell.piston(Vector3(side * (0.068 + 0.061 * n), 1.04, -0.31), 0.027, 0.15, tint)
				shell.box(Vector3(x, 1.52, 0), Vector3(0.25, 0.11, 0.36), STEEL, Vector3(0, 0, -side * 0.36))
			3:
				shell.box(Vector3(x, 1.59, 0), Vector3(0.235, 0.047, 0.27), Color("ffc062"))
				shell.box(Vector3(0.112 * side, 1.32, -0.24), Vector3(0.104, 0.46, 0.052), tint, Vector3(0, 0, -side * 0.37))
				for n in 3:
					shell.box(Vector3(0.16 * side, 1.41 - 0.048 * n, -0.277), Vector3(0.11, 0.021, 0.021), IVORY)
		if is_pilot:
			shell.dome(Vector3(x, 1.47, 0), Vector3(0.134, 0.138, 0.151), accent)
			shell.piston(Vector3(x * 1.14, 1.29, 0.02), 0.099, 0.39, cloth, Vector3(0, 0, side * 0.19), 1.25)
			shell.dome(Vector3(x * 1.24, 1.096, 0.02), Vector3.ONE * 0.11, NAVY)
			shell.piston(Vector3(x * 1.14, 0.96, -0.068), 0.087, 0.35, accent, Vector3(0.50, 0, -side * 0.25), 1.28)
			shell.dome(Vector3(x, 0.786, -0.165), Vector3(0.089, 0.123, 0.111), NAVY)
			shell.box(Vector3(side * 0.058, 1.32, -0.274), Vector3(0.088, 0.187, 0.036), accent)
		# Knee hinges, boot laces, shin piping and belt hardware.
		var shin := side * 0.151
		var forward := side * 0.082
		shell.piston(Vector3(shin, 0.553, forward - 0.081), 0.084, 0.188, NAVY, Vector3(PI / 2, 0, 0), 0.9)
		shell.box(Vector3(shin + side * 0.067, 0.327, forward - 0.077), Vector3(0.029, 0.174, 0.058), tint)
		shell.box(Vector3(shin, 0.116, forward - 0.245), Vector3(0.20, 0.063, 0.034), STEEL)
		for n in 3:
			shell.box(Vector3(shin, 0.207, forward - 0.092 - n * 0.045), Vector3(0.149, 0.017, 0.024), STEEL)
		shell.box(Vector3(0.211 * side, 1.013, -0.176), Vector3(0.101, 0.183, 0.106), NAVY)
		shell.box(Vector3(0.211 * side, 1.033, -0.238), Vector3(0.088, 0.069, 0.019), STEEL)
		if is_pilot:
			shell.piston(Vector3(x * 1.14, 1.282, 0.02), 0.116, 0.044, tint, Vector3(0, 0, side * 0.19))
			shell.piston(Vector3(x * 1.06, 0.869, -0.121), 0.107, 0.054, STEEL, Vector3(0.50, 0, -side * 0.25))
			for finger in 4:
				shell.dome(Vector3(x + side * 0.058, 0.765, -0.235 + finger * 0.05), Vector3(0.036, 0.073, 0.028), STEEL)
	shell.box(Vector3(0, 1.015, -0.268), Vector3(0.171, 0.102, 0.088), NAVY)
	shell.box(Vector3(0, 1.015, -0.317), Vector3(0.088, 0.041, 0.023), tint)
	var fabric := ShaderMaterial.new()
	fabric.shader = preload("res://scripts/visual/paddock_fabric.gdshader")
	fabric.set_shader_parameter("weave", preload("res://assets/textures/openai/garage_crew.png"))
	shell.mount(actor, "PressureSuit", enamel).material_override = fabric
	for sleeve: Node in actor.find_children("ArticulatedSleeve", "MeshInstance3D", true, false):
		(sleeve as MeshInstance3D).material_override = fabric


static func _portrait(face: Batch, species: int, trim: Color) -> void:
	var skin := Color(SKIN[species])
	var alien := species >= 2
	var jaw := 0.185 if species == 3 else 0.136
	face.dome(Vector3(0, 0.035, 0), Vector3(0.177, 0.207, 0.17), skin)
	face.dome(Vector3(0, -0.062, -0.036), Vector3(jaw, 0.133, 0.147), skin)
	face.dome(Vector3(0, -0.096, -0.172), Vector3(0.046, 0.009, 0.008), NAVY)
	if not alien:
		face.dome(Vector3(0, -0.031, -0.174), Vector3(0.03, 0.044, 0.03), skin)
		var hair := Color("211822") if species == 0 else Color("8c3520")
		face.dome(Vector3(0, 0.146, 0.027), Vector3(0.195, 0.119, 0.189), hair)
		for n in 7:
			face.dome(Vector3(n * 0.044 - 0.132, 0.142 + 0.026 * sin(n), -0.096), Vector3(0.058, 0.07, 0.065), hair)
		if species == 1:
			face.dome(Vector3(0, 0.136, 0.204), Vector3.ONE * 0.126, hair)
	face.piston(Vector3(-0.15, -0.069, -0.13), 0.011, 0.294, NAVY, Vector3(1.33, -0.45, 0))
	face.dome(Vector3(-0.085, -0.1, -0.245), Vector3(0.04, 0.018, 0.021), STEEL)
	if species == 4:
		face.dome(Vector3(0, 0.126, -0.154), Vector3(0.048, 0.054, 0.025), IVORY)
		face.dome(Vector3(0, 0.131, -0.177), Vector3.ONE * 0.022, NAVY)
	for side: float in [-1, 1]:
		var x := side * 0.077
		var eye := Vector3(0.063, 0.063, 0.032) if alien else Vector3(0.043, 0.026, 0.021)
		face.dome(Vector3(x, 0.02, -0.156), eye, NAVY if alien else IVORY)
		face.dome(Vector3(x, 0.022, -0.176), Vector3(0.018, 0.022, 0.018), trim if alien else NAVY)
		face.dome(Vector3(x - 0.007, 0.034, -0.195), Vector3.ONE * 0.007, Color.WHITE)
		face.box(Vector3(x, 0.086 if alien else 0.065, -0.156), Vector3(0.095, 0.016, 0.029), NAVY, Vector3(0, 0, side * 0.15))
		match species:
			2: # Veyri, swept fins
				for n in 3:
					face.piston(Vector3(side * 0.165, 0.17 - n * 0.04, 0.049 + n * 0.049), 0.062, 0.34 - n * 0.041, skin.lightened(n * 0.17), Vector3(0.52, 0, -side * 0.77), 0.04)
			3: # Korr, horn plates and tusks
				face.piston(Vector3(side * 0.131, 0.205, 0.018), 0.089, 0.26, IVORY, Vector3(0.24, 0, -side * 0.46), 0.1)
				face.piston(Vector3(side * 0.081, -0.08, -0.185), 0.031, 0.115, IVORY, Vector3.ZERO, 0.08)
			4: # Orris, radial crown
				for n in 3:
					face.dome(Vector3(side * (0.056 + n * 0.058), 0.238 - n * 0.028, 0.045), Vector3(0.059, 0.149 - n * 0.031, 0.084), skin.lightened(n * 0.13))
			5: # Sélène, sensory filaments
				face.piston(Vector3(side * 0.142, 0.223, 0), 0.016, 0.252, STEEL, Vector3(0, 0, -side * 0.36))
				face.dome(Vector3(side * 0.187, 0.342, 0), Vector3.ONE * 0.045, Color("ffc94c"))
		face.piston(Vector3(side * 0.176, -0.017, 0.023), 0.076, 0.067, NAVY, Vector3(0, 0, PI / 2))
		face.piston(Vector3(side * 0.211, -0.017, 0.023), 0.052, 0.019, trim, Vector3(0, 0, PI / 2))
