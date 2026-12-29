extends Node3D
## Shoulder anchors stay compatible with hand tools in the hangar and ship.
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const Portrait := preload("res://scripts/visual/pilot_portrait.gd")
const Wardrobe := preload("res://scripts/visual/paddock_wardrobe.gd")
const Kit := preload("res://scripts/visual/paddock_kit.gd")
const DARK := Color("102035")
const STEEL := Color("748b9e")
var body := Node3D.new()
var _jacket := Node3D.new()
var _last_time := 0.0
var _offset := 0.0
var thighs: Array[Node3D] = []
var shins: Array[Node3D] = []
var boots: Array[Node3D] = []
var arms: Array[Node3D] = []
var elbows: Array[Node3D] = []
var head: Node3D
var phase := 0.0
var reduced := false
var _fabric := ShaderMaterial.new()
var _face: ShaderMaterial
var _distant: MeshInstance3D
var _simple: ShaderMaterial
var _detail := 1.0


func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	pivot.position = at
	return pivot


func fit(species: int, suit: int, paint: Color, quiet: bool, cargo := false) -> void:
	reduced = quiet
	add_child(body)
	body.add_child(_jacket)
	_offset = species*1.17+suit*0.79
	var shadow := Batch.new()
	shadow.dome(Vector3(0,0.026,0),Vector3(0.26,0.012,0.215),Color("142236"))
	shadow.mount(self,"Appui",Batch.coating(true))
	var cloth := Color(Wardrobe.COATS[suit]).lerp(paint, 0.14)
	var accent := Color(Wardrobe.TRIM[suit]).lerp(paint, 0.72)
	head = _joint(body, Vector3(0, 1.77, 0))
	head.name = "Helmet"
	_face = Portrait.install(head, species, false, accent, species * 1.17).material_override
	Portrait.animate(body, not quiet)
	_fabric.shader = Kit.FABRIC
	_fabric.set_shader_parameter("cloth", cloth)
	_fabric.set_shader_parameter("cut", suit)
	_fabric.set_shader_parameter("accent", accent)
	_fabric.set_shader_parameter("skin", Color(Portrait.SKIN[clampi(species,0,5)]))
	Kit.piece(_jacket,"Torso",_fabric)
	Kit.piece(_jacket,"Pack",_fabric)
	for side: float in [-1,1]:
		var thigh := _joint(body,Vector3(Wardrobe.HIP.x*side,Wardrobe.HIP.y,0))
		thighs.append(thigh)
		Kit.piece(thigh,"Thigh",_fabric,side)
		var shin := _joint(thigh,Vector3(0,-0.44,0))
		shins.append(shin)
		Kit.piece(shin,"Calf",_fabric,side)
		var boot := Kit.piece(shin,"Boot",_fabric)
		boot.position.y = -0.415
		boots.append(boot)
		var arm := _joint(_jacket,Vector3(Wardrobe.SHOULDER.x*side,Wardrobe.SHOULDER.y,0))
		arms.append(arm)
		var sleeve := Kit.piece(arm,"Sleeve",_fabric,side)
		var elbow := _joint(sleeve,Vector3(0,-0.33,0))
		elbows.append(elbow)
		Kit.piece(elbow,"Gauntlet",_fabric)
	if cargo:
		Kit.piece(self,"Case",_fabric.duplicate())
		set_meta("cargo", true)
	pose(Vector2.ZERO,0,0)


# Only the city has a long sight line. Allocate the proxy at first use and
# keep the parent visible so shop visibility and delivery cases still work.
func set_distance(metres: float) -> void:
	var weight := 1.0 - smoothstep(18.0,29.0,metres)
	if weight == _detail: return
	if not _distant:
		_simple = _fabric.duplicate()
		_simple.set_shader_parameter("distant",true)
		_distant = Kit.piece(self,"Citizen",_simple)
		_distant.extra_cull_margin = 0.6
	_detail = weight
	body.visible = weight>0
	_distant.visible = weight<1
	for material: ShaderMaterial in [_fabric,_face,_simple]:
		material.set_shader_parameter("detail",weight)


func pose(direction: Vector2, distance: float, t: float, working := false) -> void:
	var moving := distance > 0.0001
	var cargo := has_meta("cargo")
	var busy := working and not moving and not cargo
	var dt := t-_last_time
	_last_time = t
	var speed := distance/dt if dt>0.00001 else 0.0
	var run := smoothstep(3.2,7.2,speed) if moving and not cargo else 0.0
	var amplitude := 0.435+0.217*run
	if moving:
		rotation.y = atan2(-direction.x, -direction.y)
		# Two planted steps per cycle. Lengthen the stride under acceleration
		# rather than replaying a fixed walking clip at sprint speed.
		phase = fposmod(phase+distance*TAU/(4.0*0.855*sin(amplitude)),TAU)
	var swing := asin(sin(phase)*0.97)*amplitude/asin(0.97) if moving else 0.0
	var support := cos(phase) if moving else 0.0
	var clock := 0.0 if reduced else t
	var reach := sin(clock*2.4)
	var glance := 0.0 if reduced or moving else sin(clock*0.89+_offset)
	var breath := 0.0 if reduced or moving else sin(2.07*clock+_offset)
	if _distant and _distant.visible:
		_simple.set_shader_parameter("stride",swing)
		_simple.set_shader_parameter("lift",0.86 if cargo else (0.57 if busy else 0.0))
		_simple.set_shader_parameter("sway",support)
		_simple.set_shader_parameter("yaw",glance*0.28)
		if not body.visible: return
	# Keep the torso rotation above the pelvis. Both shoulders, collar,
	# pack and tools move together and never tilt the supporting ankle.
	body.position.y = -0.855*(1.0-cos(swing))
	body.position.x = 0.024*support
	var lean := -0.13*run if moving else (-0.057 if busy else 0.0)
	var twist := -swing*0.29 if moving else glance*0.036
	_jacket.rotation = Vector3(lean,twist,0.038*support)
	var belt := Vector3.UP*1.048
	_jacket.position = belt-_jacket.basis*belt + Vector3.UP*(0.005*breath)
	head.position = _jacket.transform*Vector3(0,1.77,0)
	head.rotation = Vector3(-0.25+reach*0.071 if busy else 0.0,glance*0.28,0)
	for i in 2:
		var side := 1.0 if i==0 else -1.0
		var step := swing*side
		var lift := maxf(0.0,support*side)
		var knee := (0.93+run*0.48)*lift
		thighs[i].rotation.x = step+0.51*knee
		shins[i].rotation.x = -knee
		boots[i].rotation.x = -step+0.49*knee-0.09*lift
		var shoulder := -step*(0.83+0.14*run) if moving else -0.085+breath*0.022
		var flex := 0.56
		if cargo:
			shoulder = 0.62
			flex = 0.84
		elif busy:
			var extension := smoothstep(-0.86,0.78,side*reach)
			shoulder = 0.31+0.71*extension
			if arms[i].get_child_count()==1: flex = 1.16-0.68*extension
		elif moving and arms[i].get_child_count()==1:
			flex += 0.71*run-0.18*step
		arms[i].rotation.x = shoulder
		arms[i].rotation.z = -side*(0.04 if cargo else (0.034 if busy else 0.095+0.014*breath))
		elbows[i].rotation.x = flex
