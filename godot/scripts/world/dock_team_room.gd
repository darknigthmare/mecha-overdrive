extends Node3D
## Service benches in the two recesses flanking the boarding ramp.
const Team := preload("res://scripts/data/dock_team.gd")
const Wardrobe := preload("res://scripts/visual/paddock_wardrobe.gd")
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const DARK := Color("17283a")
const PALE := Color("cfecff")
const STEEL := Color("73849e")
var _clock := 0.0
var _quiet := false
var _appearance: Array = []
var _arms: Array[Node3D] = []
var _heads: Array[Node3D] = []
var _tools: Array[String] = []


func setup(save: Node, quiet: bool) -> void:
	_quiet = quiet
	save.connect("profile_changed",_apply)
	save.connect("profile_loaded",_apply)
	_apply(save.get("profile"))


func _apply(profile: Dictionary) -> void:
	var team := Team.read(profile.get("team"))
	var place := int((team.awards as Dictionary).get(team.display,0))
	var next := [team.sign,team.active,team.display,place]
	if _appearance == next: return
	_appearance = next
	_arms.clear()
	_heads.clear()
	_tools.clear()
	for node in get_children(): node.free()
	var tint: Color = Team.COLORS[team.sign]
	var frame := Batch.new()
	var lit := Batch.new()
	_caption("Noor   /   Ingénieure",Vector3(2.10,2.44,0.3),PALE,0.0041)
	var sign := get_node("../Callsign") as Label3D
	sign.text = String(Team.SIGNS[team.sign]).to_upper()
	sign.modulate = tint
	for index in 2:
		var side := 1 if index==0 else -1
		var point := Vector3(2.30*side,0.04,3.54)
		var desk := point+Vector3(0,0.50,-0.73)
		frame.box(desk,Vector3(1.34,1.0,0.35),DARK)
		frame.box(desk+Vector3.UP*0.52,Vector3(1.40,0.095,0.51),STEEL)
		lit.box(desk+Vector3(0,0.4,0.185),Vector3(1.27,0.045,0.012),tint)
		var occupied := index<(team.active as Array).size()
		if occupied:
			var id := String(team.active[index])
			var specialist: Dictionary = Team.CREW[id]
			_station(id,specialist,point,tint)
			_caption(specialist.name,point+Vector3.UP*2.39,tint,0.0053)
			if specialist.tool=="wrench":
				frame.piston(desk+Vector3.UP*0.72,0.16,0.78,PALE,Vector3(0,0,PI/2))
				for k in 4:
					frame.piston(desk+Vector3(0.13*k-0.18,0.72,0),0.19,0.06,DARK,Vector3(0,0,PI/2))
			else:
				frame.box(desk+Vector3.UP*0.68,Vector3(0.89,0.23,0.37),STEEL)
				for k in 6:
					lit.box(desk+Vector3(-0.33+k*0.13,0.68,0.19),Vector3(0.07,0.08,0.02),tint if k<4 else PALE)
		else:
			_caption("Poste libre",desk+Vector3.UP*0.95,PALE,0.0041)
	# The pedestal stands on the starboard console, facing the captain's chair.
	var ledge := Vector3(2.4,1.39,-6.32)
	frame.piston(ledge,0.46,0.2,DARK)
	lit.piston(ledge+Vector3.UP*0.11,0.42,0.034,tint)
	if place:
		var metal: Color = Team.MEDALS[place]
		frame.piston(ledge+Vector3.UP*0.21,0.28,0.13,metal)
		frame.piston(ledge+Vector3.UP*0.40,0.093,0.45,metal)
		frame.piston(ledge+Vector3.UP*0.75,0.15,0.49,metal,Vector3.ZERO,2.35)
		for s: float in [-1,1]:
			frame.box(ledge+Vector3(s*0.335,0.76,0),Vector3(0.09,0.42,0.088),metal,Vector3(0,0,-0.56*s))
			frame.box(ledge+Vector3(s*0.36,0.94,0),Vector3(0.18,0.06,0.08),metal)
		lit.piston(ledge+Vector3.UP*1.01,0.35,0.053,metal)
		_caption(Team.award_name(team.display).split("   •   ")[0],ledge+Vector3.UP*1.27,metal,0.0039)
	else:
		_caption("Vitrine",ledge+Vector3.UP*0.42,tint,0.0049)
	frame.mount(self,"Établis",Batch.coating())
	lit.mount(self,"Témoins",Batch.coating(true))
	_pose(0.0)
	set_process(not _quiet and not _arms.is_empty())


func _caption(words: String, point: Vector3, color: Color, px: float) -> void:
	var label := Label3D.new()
	label.position = point
	label.text = words
	label.font_size = 40
	label.pixel_size = px
	label.outline_size = 10
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = color
	label.visibility_range_end = 12.5
	add_child(label)


func _station(id: String, spec: Dictionary, point: Vector3, tint: Color) -> void:
	var actor := Node3D.new()
	actor.name = id
	actor.position = point
	add_child(actor)
	var head := Node3D.new()
	head.name = "Helmet"
	head.position.y = 1.78
	actor.add_child(head)
	Wardrobe.dress(actor,spec.species,spec.suit,tint,false)
	Wardrobe.animate(actor,not _quiet)
	_heads.append(head)
	_tools.append(spec.tool)
	for s: int in [-1,1]:
		var arm := Batch.new()
		Wardrobe.sleeve(arm,s,STEEL,tint,0.41,1.10)
		var grip := Wardrobe.Grip.socket(s,0.41,1.10)
		if s==1:
			arm.piston(grip,0.017,0.138,DARK)
			match spec.tool:
				"wrench":
					arm.box(grip+Vector3(0,0.056,-0.12),Vector3(0.046,0.035,0.28),PALE)
					arm.piston(grip+Vector3(0,0.056,-0.26),0.064,0.055,STEEL)
				"tablet":
					arm.box(grip+Vector3(-0.186,0.04,-0.035),Vector3(0.372,0.25,0.027),DARK,Vector3(-0.61,0,0))
					arm.box(grip+Vector3(-0.186,0.053,-0.017),Vector3(0.337,0.21,0.01),tint,Vector3(-0.61,0,0))
				"gauge":
					arm.piston(grip+Vector3(0,0.10,0),0.074,0.043,PALE,Vector3(1.23,0,0))
					arm.box(grip+Vector3(0,0.109,0.026),Vector3(0.008,0.064,0.01),DARK,Vector3(0,0,-0.43))
		var limb := arm.mount(actor,"Manche",Batch.coating())
		limb.position = Vector3(s*Wardrobe.SHOULDER.x,Wardrobe.SHOULDER.y,0)
		Wardrobe.Grip.sleeve(limb,s,0.41,1.10,0.93 if s==1 else 0.22)
		_arms.append(limb)


func _pose(time: float) -> void:
	for i in _heads.size():
		var t := time+i*1.54
		var left := _arms[i*2]
		var right := _arms[i*2+1]
		var check := smoothstep(0.36,0.94,sin(1.23*t))
		_heads[i].rotation = Vector3(-0.22+check*0.13,sin(t*1.22)*0.20,0)
		var pointing := _tools[i]=="tablet"
		Wardrobe.Grip.close_hand((left as MeshInstance3D).material_override,0.62 if pointing else 0.26+check*0.39,-0.61 if pointing else 0.0)
		Wardrobe.Grip.close_hand((right as MeshInstance3D).material_override,0.91,-0.18*check)
		match _tools[i]:
			"wrench":
				right.rotation = Vector3(0.14+0.12*sin(5*t),0.23+0.18*sin(4*t),0)
				left.rotation.x = 0.25+check*0.28
			"tablet":
				left.rotation.x = 0.37+check*0.11
				right.rotation.x = left.rotation.x
			"gauge":
				right.rotation.x = 0.11+check*0.61
				left.rotation.y = -0.22*sin(2*t)


func _process(delta: float) -> void:
	_clock += minf(delta,0.12)
	_pose(_clock)
