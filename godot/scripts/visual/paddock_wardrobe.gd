extends RefCounted

## Shared by the two working mechanics, the pilot and the podium. Each
## articulated head uses one surface. Hands, tools and pivots stay in place.
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const Kit := preload("res://scripts/visual/paddock_kit.gd")
const Grip := preload("res://scripts/visual/paddock_grip.gd")
const NAVY := Color("102032")
const STEEL := Color("526273")
const IVORY := Color("ccbfab")
const Portrait := preload("res://scripts/visual/pilot_portrait.gd")
const COATS := ["1f3341", "4b555e", "593d2e", "302c3f"]
const TRIM := ["4693a0", "b89547", "cd743b", "856fa0"]
const SHOULDER := Vector3(0.215,1.485,0)
const HIP := Vector3(0.102,0.98,0)


# Display the whole articulated animal at floor level. This presentation
# shares the pilot's rig with the promenade, without the walk controller.
class Exhibit extends Node3D:
	const Form := preload("res://scripts/visual/xeno_form.gd")
	var form := Form.new()
	var clock := 0.0
	var active := true

	func _init(species: int, suit: int, paint: Color) -> void:
		name = "Pilot"
		rotation.y = PI
		add_child(form)
		form.build(species,suit,paint)
		form.pose(0.0,0.0,0.0,0.0)

	# animate() may be called before the display enters its SubViewport.
	func _ready() -> void:
		set_process(active)

	func _process(dt: float) -> void:
		if not is_visible_in_tree(): return
		clock += dt
		form.pose(clock,0.0,0.0,0.0)


static func pilot(style: Dictionary, paint: Color) -> Node3D:
	var species := int(style.get("pilot", 0))
	if species >= 6:
		return Exhibit.new(species,int(style.get("suit",0)),paint)
	var actor := Node3D.new()
	actor.name = "Pilot"
	var helmet := Node3D.new()
	helmet.name = "Helmet"
	helmet.position.y = 1.77
	actor.add_child(helmet)
	dress(actor, species, int(style.get("suit", 0)), paint, true)
	actor.rotation.y = PI
	return actor


static func palette(cloth: Color, tint: Color) -> Array[Color]:
	return [cloth,tint.darkened(0.19),Color("181d22"),Color("72797b"),tint.lightened(0.18),IVORY,
			NAVY,STEEL,cloth.darkened(0.4).lerp(Color("252931"),0.36)]


# Preserve the digit tags through assembly so a single draw covers the
# moving fingers and the tool. The palm sits in the forearm frame.
static func sleeve(batch: Batch, side: float, cloth: Color, tint: Color, pitch: float, bend: float, deck := false) -> void:
	var cut := "Deck" if deck else ""
	var dyes := palette(cloth,tint)
	Kit.sew(batch,cut+"Sleeve",dyes,Vector3.ZERO,side,pitch)
	var elbow := Vector3.DOWN.rotated(Vector3.RIGHT,pitch)*0.33
	Kit.sew(batch,cut+"Gauntlet",dyes,elbow,side,pitch+bend)


static func dress(actor: Node3D, species: int, outfit: int, accent: Color, is_pilot: bool, deck := false) -> void:
	var head := actor.get_node("Helmet") as Node3D
	for piece: Node in [actor.get_node_or_null("PressureSuit"), head.get_node_or_null("Headset")]:
		if piece != null:
			piece.free()
	var tint := Color(TRIM[outfit]).lerp(accent, 0.55)
	var cloth := Color(COATS[outfit])
	Portrait.install(head, species, false, tint, 0.0 if is_pilot else (1.42 if actor.name == &"NexusInspector" else 2.61),deck)
	actor.set_meta("species", species)
	actor.set_meta("outfit", outfit)
	var shell := Batch.new()
	var cut := "Deck" if deck else ""
	var dyes := palette(cloth,tint)
	Kit.sew(shell,cut+"Torso",dyes)
	Kit.sew(shell,cut+"Pack",dyes)
	for side: float in [-1, 1]:
		var hip := Vector3(side*HIP.x,HIP.y,side*0.041)
		var knee := Vector3(side*HIP.x,0.54,side*0.082)
		Kit.sew(shell,cut+"Thigh",dyes,hip,side,-0.093*side)
		Kit.sew(shell,cut+"Calf",dyes,knee,side)
		Kit.sew(shell,cut+"Boot",dyes,knee-Vector3.UP*0.415,side)
		if is_pilot:
			var socket := Vector3(side*SHOULDER.x,SHOULDER.y,0)
			var pitch := -side*0.08
			Kit.sew(shell,cut+"Sleeve",dyes,socket,side,pitch)
			Kit.sew(shell,cut+"Gauntlet",dyes,socket+Vector3.DOWN.rotated(Vector3.RIGHT,pitch)*0.33,side,pitch+0.29)
		# Livery, respirators, pocket tools and officer's braid.
		match outfit:
			0:
				shell.box(Vector3(side*0.11,1.338,-0.154),Vector3(0.018,0.128,0.01),IVORY,Vector3(0,0,-side*0.15))
			1:
				shell.piston(Vector3(0.145*side,1.26,0.191),0.041,0.29,tint)
				shell.piston(Vector3(0.145*side,1.38,0.191),0.043,0.033,STEEL)
			2:
				for n in 3:
					shell.piston(Vector3(side*(0.101+0.025*n),1.032,-0.121+n*0.009),0.011,0.092,tint)
			3:
				for n in 3:
					shell.box(Vector3(0.122*side,1.467-0.017*n,-0.125-n*0.008),Vector3(0.052,0.009,0.011),IVORY)
	shell.mount(actor, "PressureSuit", Batch.coating()).material_override = Grip.cloth()


static func animate(actor: Node3D, enabled: bool) -> void:
	if actor is Exhibit:
		(actor as Exhibit).active = enabled
		actor.set_process(enabled)
		if not enabled: (actor as Exhibit).form.pose(0.0,0.0,0.0,0.0)
		return
	Portrait.animate(actor, enabled)
