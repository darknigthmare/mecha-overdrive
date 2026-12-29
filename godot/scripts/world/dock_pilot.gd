extends Node3D
## Shoulder anchors stay compatible with hand tools in the hangar and ship.
const Form := preload("res://scripts/visual/xeno_form.gd")
var xeno: Form
var _far_form: Form
var _xeno_cut := 0
var _xeno_color := Color.WHITE
var _walking_phase := 0.0
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const Portrait := preload("res://scripts/visual/pilot_portrait.gd")
const Wardrobe := preload("res://scripts/visual/paddock_wardrobe.gd")
const Kit := preload("res://scripts/visual/paddock_kit.gd")
const Grip := Wardrobe.Grip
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
var gloves: Array[ShaderMaterial] = []
var wrist_roll := Vector2.ZERO
var _case: MeshInstance3D
var _face: ShaderMaterial
var _distant: MeshInstance3D
var _simple: ShaderMaterial
var _detail := 1.0


func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	pivot.position = at
	return pivot


func fit(species: int, suit: int, paint: Color, quiet: bool, cargo := false, compact := false) -> void:
	reduced = quiet
	add_child(body)
	body.add_child(_jacket)
	_offset = species*1.17+suit*0.79
	var shadow := Batch.new()
	var radius := 0.26 if species<6 else 0.46
	shadow.dome(Vector3(0,0.026,0),Vector3(radius,0.012,radius*0.825),Color("142236"))
	shadow.mount(self,"Appui",Batch.coating(true))
	if species>=6:
		_xeno_cut = suit
		_xeno_color = paint
		xeno = Form.new()
		xeno.build(species,suit,paint,compact)
		body.add_child(xeno)
		if compact: _far_form = xeno
		if cargo:
			var clamp_kit := Grip.cloth()
			clamp_kit.set_shader_parameter("cloth",Color(Wardrobe.COATS[suit]))
			clamp_kit.set_shader_parameter("accent",paint)
			_case = Kit.piece(self,"Case",clamp_kit)
			_case.position = Vector3(0,xeno.bounds().get_center().y-1.185,xeno.bounds().end.z+0.69)
			set_meta("cargo",true)
		set_meta("species",species)
		set_meta("outfit",suit)
		pose(Vector2.ZERO,0,0)
		return
	var cloth := Color(Wardrobe.COATS[suit]).lerp(paint, 0.072)
	var accent := Color(Wardrobe.TRIM[suit]).lerp(paint, 0.48)
	head = _joint(body, Vector3(0, 1.77, 0))
	head.name = "Helmet"
	_face = Portrait.install(head, species, false, accent, species * 1.17).material_override
	Portrait.animate(body, not quiet)
	_fabric.shader = Kit.FABRIC
	_fabric.set_shader_parameter("weave",Grip.WEAVE)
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
		var glove := _fabric.duplicate() as ShaderMaterial
		glove.set_shader_parameter("wrist_roll",0.0)
		gloves.append(glove)
		Kit.piece(elbow,"Gauntlet",glove).extra_cull_margin = 0.09
	if cargo:
		_case = Kit.piece(self,"Case",_fabric.duplicate())
		set_meta("cargo", true)
	pose(Vector2.ZERO,0,0)


# Only the city has a long sight line. Allocate the proxy at first use and
# keep the parent visible so shop visibility and delivery cases still work.
func set_distance(metres: float) -> void:
	if xeno:
		if _far_form==xeno: return
		# Hysteresis prevents switching every frame at the range boundary.
		if metres>23.0 and xeno.visible:
			if not _far_form:
				_far_form = Form.new()
				_far_form.build(xeno.species,_xeno_cut,_xeno_color,true)
				body.add_child(_far_form)
			xeno.hide()
			_far_form.show()
		elif metres<19.0 and not xeno.visible:
			xeno.show()
			_far_form.hide()
		return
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
	for material: ShaderMaterial in [_fabric,_face,_simple,gloves[0],gloves[1]]:
		material.set_shader_parameter("detail",weight)


func pose(direction: Vector2, distance: float, t: float, working := false) -> void:
	var moving := distance > 0.0001
	var cargo := has_meta("cargo")
	var busy := working and not moving and not cargo
	var dt := t-_last_time
	_last_time = t
	var speed := distance/dt if dt>0.00001 else 0.0
	if xeno:
		if moving: rotation.y = atan2(-direction.x,-direction.y)
		_walking_phase += distance*0.21 if moving else clampf(dt,0.0,0.12)
		var gait := clampf(speed/4.0,0.30,1.0) if moving else 0.0
		var active := xeno if xeno.visible else _far_form
		active.pose(0.0 if reduced and not moving else _walking_phase,gait,1.0 if busy else 0.0,0.0)
		return
	var run := smoothstep(3.2,7.2,speed) if moving and not cargo else 0.0
	var amplitude := 0.435+0.217*run
	if moving:
		rotation.y = atan2(-direction.x, -direction.y)
		# Two planted steps per cycle. Lengthen the stride under acceleration
		# rather than replaying a fixed walking clip at sprint speed.
		phase = fposmod(phase+distance*TAU/(4.0*0.855*sin(amplitude)),TAU)
	# A stance foot travels at constant speed opposite the root. The free
	# foot uses a cubic return, matching the stance speed at both contacts.
	var travel := asin(clampf(sin(phase),-1.0,1.0))*2.0/PI if moving else 0.0
	var swing := asin(sin(amplitude)*travel)
	var support := cos(phase) if moving else 0.0
	var clock := 0.0 if reduced else t
	var reach := sin(clock*2.4)
	var glance := 0.0 if reduced or moving else sin(clock*0.89+_offset)*cos(clock*0.31)
	var breath := 0.0 if reduced or moving else sin(2.07*clock+_offset)
	if _distant and _distant.visible:
		_simple.set_shader_parameter("stride",swing)
		_simple.set_shader_parameter("lift",0.86 if cargo else (0.57 if busy else 0.0))
		_simple.set_shader_parameter("sway",support)
		_simple.set_shader_parameter("yaw",glance*0.28)
		if not body.visible: return
	# Keep the torso rotation above the pelvis. Both shoulders, collar,
	# pack and tools move together and never tilt the supporting ankle.
	# A small amount of knee flexion at heel strike damps the hip motion.
	body.position.y = -0.855*(1.0-cos(swing))-(0.008+0.009*run if moving else 0.0)
	body.position.x = 0.018*support
	var lean := -0.041-0.125*run if moving else (-0.057 if busy else 0.0)
	var twist := -swing*0.22 if moving else glance*0.036
	if cargo:
		lean = -0.028
		twist = 0.0
	_jacket.rotation = Vector3(lean,twist,0.0 if cargo else 0.032*support)
	var belt := Vector3.UP*1.048
	_jacket.position = belt-_jacket.basis*belt + Vector3.UP*(0.005*breath)
	head.position = _jacket.transform*Vector3(0,1.77,0)
	head.rotation = Vector3(-0.25+reach*0.071 if busy else 0.0,glance*0.28,0)
	for i in 2:
		var side := 1.0 if i==0 else -1.0
		var step := swing*side
		var lift := maxf(0.0,support*side)
		# Solve the two-link leg against an explicit ankle trajectory. Bend
		# through the free step and keep the loaded sole exactly horizontal.
		var groove := travel*side
		if lift>0.0: groove *= 2.0-groove*groove
		var advance := 0.855*sin(amplitude)*groove
		var height := 0.855+body.position.y
		var clearance := lift*lift*(0.118+0.119*run)
		height -= clearance
		var knee := acos(clampf((height*height+advance*advance-0.44*0.44-0.415*0.415)/(2.0*0.44*0.415),-1.0,1.0))
		var hip := atan2(advance,height)+atan2(0.415*sin(knee),0.44+0.415*cos(knee))
		thighs[i].position.x = -side*Wardrobe.HIP.x-body.position.x*(1.0-lift*lift)
		thighs[i].rotation.x = hip
		shins[i].rotation.x = -knee
		boots[i].rotation.x = knee-hip-clearance*(0.68-0.97*groove)
		var shoulder := -step*(0.76+0.14*run) if moving else -0.107+breath*0.019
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
		arms[i].rotation = Vector3(shoulder,0.0,-side*(0.048 if cargo else (0.043 if busy else 0.112+0.011*breath)))
		elbows[i].rotation = Vector3(flex,0.0,0.0)
		var curl := 0.15+0.015*breath+0.047*side*glance
		if moving: curl = 0.20+0.25*run-0.067*step
		if busy: curl = 0.38+0.22*reach*side
		if arms[i].get_child_count()>1: curl = 0.89
		set_grip(i,0.94 if cargo else curl)
		_roll_wrist(i,0.0)
	if cargo:
		# A common frame prevents either hand sliding as the carrier steps.
		var grips := (grip_position(0)+grip_position(1))*0.5
		_case.position = grips-Vector3(0,1.185,-0.54)


func grip_position(index: int) -> Vector3:
	if xeno:
		var side := -1.0 if index==0 else 1.0
		return xeno.focus+Vector3(side*0.18,-0.09,-0.12)
	# Compute in actor space, including when previewing outside a scene tree.
	var sleeve := elbows[index].get_parent() as Node3D
	var wrist := sleeve.transform*elbows[index].transform*Grip.GRIP.rotated(Vector3.UP,wrist_roll[index])
	return body.transform*_jacket.transform*arms[index].transform*wrist


func set_grip(index: int, amount: float, trigger := 0.0) -> void:
	if xeno:
		xeno.pose(0.0 if reduced else _walking_phase,0.0,amount,0.0)
		return
	Grip.close_hand(gloves[index],amount,trigger)


func _roll_wrist(index: int, angle: float) -> void:
	if wrist_roll[index]==angle: return
	wrist_roll[index] = angle
	gloves[index].set_shader_parameter("wrist_roll",angle)


func inspect_hands(amount: float, t: float) -> void:
	if xeno:
		xeno.pose(0.0 if reduced else t,0.0,amount,0.0)
		return
	# Apply after pose(). Rotate each arm as the wearer checks the flexible
	# knuckles, then close the hand gradually from the little finger inwards.
	var blend := smoothstep(0.0,1.0,amount)
	if blend==0.0 or has_meta("cargo"): return
	var clock := 0.0 if reduced else t
	var roll := sin(1.83*clock)
	var twist := smoothstep(2.45,3.04,clock)
	for i in 2:
		var side := -1.0 if i==0 else 1.0
		var pulse := smoothstep(-0.72,0.68,sin(2.42*clock+0.61*side))
		var raise_arm := Vector3(0.76+0.055*side,side*0.11,side*0.08)
		var fold := Vector3(1.69+side*0.12+0.06*roll,0.16+0.11*roll,0.0)
		arms[i].rotation = arms[i].rotation.lerp(raise_arm,blend)
		elbows[i].rotation = elbows[i].rotation.lerp(fold,blend)
		var close := lerpf(0.06+0.92*pulse,0.18+0.09*pulse,twist)
		set_grip(i,lerpf(0.16,close,blend),-0.13*(1.0-pulse)*blend)
		_roll_wrist(i,blend*twist*(0.39+0.96*sin(2.74*(clock-2.64)+side*0.39)))
	head.rotation = head.rotation.lerp(Vector3(-0.24,0.15*roll,0.042*roll),blend)


func touch_panel(world_point: Vector3, weight: float) -> void:
	if xeno:
		xeno.pose(0.0 if reduced else _walking_phase,0.0,weight,0.0)
		return
	# Two-link reach with the extended index as the endpoint. Keep a little
	# flexion at full extension and leave the other fingers clear of the glass.
	var mix_in := clampf(weight,0.0,1.0)
	if mix_in<=0.0: return
	var target := _jacket.to_local(world_point)-arms[0].position
	var hand := Vector3(-0.006,-0.426,-0.035)
	var radius := maxf(0.01,Vector2(target.x,target.z).length())
	var yaw := atan2(-target.x,-target.z)+asin(hand.x/radius)
	var depth := sqrt(radius*radius-hand.x*hand.x)
	var a := Grip.FOREARM
	var b := Vector2(hand.y,hand.z).length()
	var reach := clampf(Vector2(depth,target.y).length(),0.18,a+b-0.002)
	var elbow_angle := acos(clampf((reach*reach-a*a-b*b)/(2.0*a*b),-1.0,1.0))
	var pitch := atan2(depth,-target.y)-atan2(b*sin(elbow_angle),a+b*cos(elbow_angle))
	var toward := Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)
	arms[0].basis = arms[0].basis.slerp(toward,mix_in)
	elbows[0].rotation.x = lerpf(elbows[0].rotation.x,elbow_angle-atan2(-hand.z,-hand.y),mix_in)
	set_grip(0,0.47,-0.47*mix_in)
