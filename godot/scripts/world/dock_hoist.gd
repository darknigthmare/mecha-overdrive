extends Node3D
## A short runway over each ramp. The powered bridge moves in Z, its trolley
## in X and the twin falls pay out together from the grooved drum.
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const INK := Color("142336")
const STEEL := Color("5e758c")
const ALLOY := Color("c5d6e0")
const AMBER := Color("ffaf32")
const AXLE := Vector3(0,0,PI*0.5)
const WIDTH := 6.6
const END := 4.12
const DRUM := 4.70
const RADIUS := 0.19
const GRIP := 1.15
const BASE := 0.51
const RECEIVER := 2.64
const CLEAR := 3.11
const CYCLE := 30.0
const START := Vector3(-END,BASE,-1.30)
const STOP := Vector3(END,RECEIVER,-2.05)

var bridge := Node3D.new()
var trolley := Node3D.new()
var load_frame := Node3D.new()
var cable := Node3D.new()
var drum := Node3D.new()
var lamp: OmniLight3D
var _offset := 0.0
var _stationary := false
var clock := 0.0

func install(x: float, index: int, tint: Color, shell: Batch, light: Batch, stationary: bool) -> void:
	name = "Palan%d"%(index+1)
	position.x = x
	_stationary = stationary
	_offset = index*CYCLE/4.0
	_installation(shell,light,tint)
	add_child(bridge)
	bridge.add_child(trolley)
	trolley.add_child(drum)
	trolley.add_child(load_frame)
	trolley.add_child(cable)
	var beam := Batch.new()
	var rack := beam if stationary else Batch.new()
	var drive := beam if stationary else Batch.new()
	var spindle := beam if stationary else Batch.new()
	var lines := beam if stationary else Batch.new()
	var load_unit := beam if stationary else Batch.new()
	# Reduced motion and fixed Eco bake a parked lift onto one surface.
	var motor_at := Vector3(-END,DRUM,0) if stationary else Vector3.ZERO
	var bed := Vector3(-END,BASE,0) if stationary else Vector3.ZERO
	var length := DRUM-BASE-GRIP if stationary else 1.0
	_receiver(rack,STOP+Vector3.FORWARD*START.z if stationary else STOP,tint)
	_girder(beam,tint)
	_motor(drive,spindle,motor_at,tint)
	for z: float in [-RADIUS,RADIUS]:
		for side: int in [-1,1]:
			lines.piston(motor_at+Vector3(side*0.32,-length*0.5,z),0.025,length,STEEL)
	_container(load_unit,bed,tint)
	var metal := Batch.coating()
	beam.mount(bridge,"Traverse",metal)
	if not stationary:
		rack.mount(self,"Réception",metal)
		drive.mount(trolley,"Chariot",metal)
		spindle.mount(drum,"Treuil",metal)
		lines.mount(cable,"Brins",metal)
		load_unit.mount(load_frame,"Berceau",metal)
		lamp = OmniLight3D.new()
		lamp.position = Vector3(0,0.10,0.66)
		lamp.light_color = tint.lerp(Color.WHITE,0.39)
		lamp.light_specular = 0.41
		lamp.omni_range = 4.12
		lamp.omni_attenuation = 0.80
		load_frame.add_child(lamp)
	_pose(0.0 if stationary else _offset)

func _installation(shell: Batch, light: Batch, tint: Color) -> void:
	# Foundations stay inside the existing exhibit and freight footprints.
	var base := position+Vector3(START.x,0,START.z)
	shell.box(base+Vector3.UP*0.23,Vector3(1.30,0.46,1.18),INK)
	shell.box(base+Vector3.UP*0.475,Vector3(1.29,0.07,1.18),ALLOY)
	for i in 5:
		shell.box(base+Vector3(-0.49+i*0.24,0.22,0.60),Vector3(0.10,0.31,0.025),AMBER,Vector3(0,0,-0.36))
	for side: int in [-1,1]:
		var post := position+Vector3(side*WIDTH,0,-1.70)
		# Four open corners frame the local exhibit and carry the rail.
		for u: int in [-1,1]:
			for v: int in [-1,1]:
				var foot := post+Vector3(0.86*u,0,0.86*v)
				shell.box(foot+Vector3.UP*2.50,Vector3(0.19,5.0,0.21),STEEL)
				shell.box(foot+Vector3.UP*0.34,Vector3(0.39,0.68,0.39),INK)
				shell.box(foot+Vector3.UP*0.64,Vector3(0.42,0.12,0.42),ALLOY)
				if v==1:
					light.box(foot+Vector3(0,2.1,0.115),Vector3(0.078,2.47,0.04),tint)
					shell.box(foot+Vector3(0,3.98,0.14),Vector3(0.24,0.79,0.13),AMBER)
			shell.box(post+Vector3(0,4.76,u*0.86),Vector3(2.07,0.24,0.28),STEEL)
			shell.box(post+Vector3(0,4.55,u*0.86),Vector3(1.76,0.18,0.23),INK)
			light.box(post+Vector3(0,4.47,u*0.86),Vector3(1.4,0.068,0.26),ALLOY)
			shell.box(post+Vector3(0,5.24,u*1.07),Vector3(0.79,0.53,0.22),AMBER)
		shell.box(post+Vector3.UP*4.98,Vector3(0.74,0.25,2.37),INK)
		shell.box(post+Vector3.UP*5.15,Vector3(0.21,0.11,2.24),ALLOY)
		var track := position+Vector3(side*4.98,0.02,0.54)
		shell.box(track,Vector3(6.34,0.028,0.40),INK)
		for j in 17:
			shell.box(track+Vector3(-2.87+j*0.36,0.021,0),Vector3(0.15,0.02,0.36),tint if j%5==0 else STEEL,Vector3(0,side*0.43,0))
		for j in 3:
			light.box(position+Vector3(1.63*side,0.045,-0.21-j*0.35),Vector3(0.46,0.038,0.084),tint)

func _receiver(b: Batch, seat: Vector3, tint: Color) -> void:
	# Leave the top of the rack free for the gripper.
	b.box(seat+Vector3.DOWN*0.06,Vector3(1.69,0.12,1.36),INK)
	b.box(seat+Vector3(0,-0.06,0.69),Vector3(1.44,0.062,0.04),tint)
	for z: float in [-0.46,0.46]:
		b.box(seat+Vector3(0.85,-0.18,z),Vector3(3.43,0.21,0.17),STEEL)
		b.box(seat+Vector3(1.27,0.45,z),Vector3(1.66,0.12,0.15),STEEL,Vector3(0,0,0.84))
	b.box(seat+Vector3(WIDTH-END-0.8,0.96,0.35),Vector3(0.23,0.24,1.94),STEEL)

func _girder(b: Batch, tint: Color) -> void:
	for s: int in [-1,1]:
		for y: float in [5.08,5.81]:
			b.box(Vector3(0,y,s*0.36),Vector3(13.13,0.15,0.19),AMBER)
		for j in 18:
			b.box(Vector3((j-8.5)*0.71,5.45,s*0.36),Vector3(0.13,0.99,0.12),STEEL,Vector3(0,0,0.78 if j%2==0 else -0.78))
		var axle := Vector3(s*WIDTH,5.45,0)
		b.box(axle,Vector3(0.89,0.51,0.94),INK)
		for z: float in [-0.31,0.31]:
			b.piston(axle+Vector3(0,-0.06,z),0.185,0.96,STEEL,AXLE)
		b.box(axle+Vector3(0,0,0.48),Vector3(0.57,0.20,0.035),tint)
		b.box(Vector3(5.41*s,5.28,0),Vector3(0.16,0.65,0.95),INK)

func _motor(b: Batch, spindle: Batch, p: Vector3, tint: Color) -> void:
	b.box(p+Vector3.UP*0.275,Vector3(1.96,0.16,1.27),STEEL)
	for s: int in [-1,1]:
		b.box(p+Vector3(s*0.58,0,0),Vector3(0.19,0.58,0.64),AMBER)
		b.box(p+Vector3(0,0.55,s*0.56),Vector3(1.78,0.51,0.17),INK)
		b.box(p+Vector3(0,0.55,s*0.65),Vector3(1.21,0.13,0.03),tint)
		b.box(p+Vector3(s*0.32,0,-0.23),Vector3(0.095,0.47,0.09),INK)
		spindle.piston(p+Vector3(s*0.455,0,0),0.23,0.06,INK,AXLE)
	spindle.piston(p,RADIUS,0.91,STEEL,AXLE)
	for k in 6:
		var theta := k*TAU/6.0
		spindle.box(p+Vector3(0,cos(theta),sin(theta))*RADIUS,Vector3(0.50,0.025,0.044),ALLOY,Vector3(theta,0,0))
	b.piston(p+Vector3(0.81,0,0),0.24,0.44,INK,AXLE)

func _container(b: Batch, p: Vector3, tint: Color) -> void:
	b.box(p+Vector3.UP*0.47,Vector3(1.28,0.94,1.12),INK)
	b.box(p+Vector3.UP*0.49,Vector3(1.29,0.69,1.14),STEEL)
	for s: int in [-1,1]:
		b.box(p+Vector3(s*0.48,0.48,0),Vector3(0.098,0.98,1.17),tint)
		b.box(p+Vector3(s*0.54,0.96,0),Vector3(0.16,0.18,0.87),AMBER)
		b.piston(p+Vector3(s*0.32,GRIP,0),RADIUS,0.105,INK,AXLE)
		b.piston(p+Vector3(s*0.32,GRIP,0),0.075,0.12,ALLOY,AXLE)
	b.box(p+Vector3.UP*1.05,Vector3(1.19,0.16,0.54),STEEL)
	b.box(p+Vector3(0,0.11,0.58),Vector3(0.86,0.068,0.055),tint.lightened(0.4))
	b.box(p+Vector3(0,0.51,0.582),Vector3(0.65,0.36,0.036),INK)
	for i in 4:
		b.box(p+Vector3(i*0.13-0.2,0.51,0.61),Vector3(0.062,0.21,0.028),AMBER,Vector3(0,0,-0.26))

func _pose(seconds: float) -> void:
	var t := 15.0-absf(15.0-fposmod(seconds,CYCLE))
	var travel := smoothstep(5.0,11.0,t)
	var height := lerpf(BASE,CLEAR,smoothstep(1.0,4.75,t))
	height = lerpf(height,RECEIVER,smoothstep(11.25,12.65,t))
	bridge.position.z = lerpf(START.z,STOP.z,travel)
	trolley.position = Vector3(lerpf(START.x,STOP.x,travel),DRUM,0)
	load_frame.position.y = height-DRUM
	cable.scale.y = DRUM-height-GRIP
	drum.rotation.x = (height-BASE)*2.0/RADIUS

func advance(dt: float, player: Vector2, tier: int) -> void:
	var side := absf(player.x-position.x)
	# Cut away the overhead structure as the pilot steps under it.
	visible = side<33.0 and player.y>=-11 and not (player.y<0.25 and side<9.5)
	if _stationary: return
	lamp.visible = visible and tier>0 and side<11.0 and player.y<12.0
	lamp.light_energy = 1.44*(1.0-smoothstep(7.5,11.0,side))*(1.0-smoothstep(8.0,12.0,player.y))
	if tier==0 or dt<=0 or not visible: return
	clock = fposmod(clock+dt,CYCLE)
	_pose(clock+_offset)
