extends RefCounted

## Shared by the two working mechanics, the pilot and the podium. Each
## articulated head uses one surface. Hands, tools and pivots stay in place.
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const Kit := preload("res://scripts/visual/paddock_kit.gd")
const NAVY := Color("102032")
const STEEL := Color("526273")
const IVORY := Color("ccbfab")
const Portrait := preload("res://scripts/visual/pilot_portrait.gd")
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
	Portrait.install(head, species, false, tint, 0.0 if is_pilot else (1.42 if actor.name == &"NexusInspector" else 2.61))
	actor.set_meta("species", species)
	actor.set_meta("outfit", outfit)
	var shell := Batch.new()
	# Bake the fitted modules into the existing one-surface podium costume.
	# Mechanics already have moving sleeves with tool-specific pivots.
	var palette: Array[Color] = [cloth,tint,NAVY,Color("748b9e"),accent.lightened(0.39),IVORY]
	Kit.sew(shell,"Torso",palette)
	Kit.sew(shell,"Pack",palette)
	for side: float in [-1, 1]:
		Kit.sew(shell,"Thigh",palette,Vector3(side*0.145,0.98,side*0.041),side,-0.093*side)
		Kit.sew(shell,"Calf",palette,Vector3(side*0.145,0.54,side*0.082),side)
		Kit.sew(shell,"Boot",palette,Vector3(side*0.145,0.125,side*0.082),side)
		if is_pilot:
			Kit.sew(shell,"Sleeve",palette,Vector3(side*0.35,1.465,0),side)
			Kit.sew(shell,"Gauntlet",palette,Vector3(side*0.35,1.135,0),side,0.56)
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
	var fabric := ShaderMaterial.new()
	fabric.shader = preload("res://scripts/visual/paddock_fabric.gdshader")
	fabric.set_shader_parameter("weave", preload("res://assets/textures/openai/garage_crew.png"))
	shell.mount(actor, "PressureSuit", enamel).material_override = fabric
	for sleeve: Node in actor.find_children("ArticulatedSleeve", "MeshInstance3D", true, false):
		(sleeve as MeshInstance3D).material_override = fabric


static func animate(actor: Node3D, enabled: bool) -> void:
	Portrait.animate(actor, enabled)
