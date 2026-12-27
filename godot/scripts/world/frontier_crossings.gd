extends Node3D
## Shared landmarks. Two known rock footprints support each span. The
## supports only extend into terrain already blocked by the rock, so a
## pass never adds invisible walls or narrows the available driving area.
const Course := preload("res://scripts/world/frontier_course.gd")
const Models := preload("res://scripts/visual/frontier_models.gd")
const STREAM := preload("res://scripts/visual/frontier_stream.gdshader")
const SPANS := {
	"kharis": [[6,35],[36,60],[5,68],[17,77],[13,22],[25,64]],
	"nacre": [[25,45],[57,68],[50,73],[32,75],[10,77]],
	"vesper": [[14,36],[59,60],[30,63],[4,7],[2,75]],
	"silex": [[0,25],[19,75],[9,63],[26,73],[24,34]],
	"oree": [[65,68],[34,40],[49,56],[52,59],[9,61]],
	"ione": [[45,56],[39,67],[10,55],[2,25],[7,62]],
}
const FLOOR := [44.0,34.0,35.0,36.0,49.0,39.0]
var _cars: Array[Node3D] = []
var _electrodes: Array[Node3D] = []
var _mist: ShaderMaterial
var _freight: Array[Node3D] = []
var _shells: Array[Node3D] = []
var _hoists: Array[Node3D] = []


func _shape(parent: Node3D, id: String, mesh: Mesh, surface: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = id
	part.mesh = mesh
	part.material_override = surface
	parent.add_child(part)
	return part


func build(course: Course, geology: Material, metal: Material) -> void:
	name = "Crossings"
	var region := course.climate_index
	_mist = ShaderMaterial.new()
	_mist.shader = STREAM
	_mist.set_shader_parameter("spray",preload("res://assets/textures/openai/na_strand.png"))
	var order := 0
	var coach := _coach() if region==2 else null
	var blade := _shutter() if region==0 else null
	var cabin := _carriage() if region==4 else null
	var rotor := _electrode() if region==5 else null
	for pair: Array in SPANS[course.zone]:
		var a := course.obstacles[pair[0]]
		var b := course.obstacles[pair[1]]
		var left := Vector2(a.x,a.y)
		var right := Vector2(b.x,b.y)
		var center := (left+right)*0.5
		var distance := left.distance_to(right)
		# +X follows the span, cars can pass underneath from either side.
		var frame := Node3D.new()
		frame.name = "Span%02d" % (order+1)
		frame.transform = Transform3D(Basis(Vector3.UP,-left.angle_to_point(right)),Vector3(center.x,0,center.y))
		add_child(frame)
		var level: float = FLOOR[region]+(order%3)*4.0
		var supports := Models.new()
		supports.sides = 10
		for side: int in [-1,1]:
			var pos := Vector3(side*distance*0.5,0,0)
			var radius: float = (a.z if side<0 else b.z) * 0.69
			var base: float = course.height(left if side<0 else right) - 7
			if region==0:
				supports.rng.seed = 89+order*789+side*7
				var tones := ["502821","793928","ad492b","cb6a3d","f6ac6a","eea166"]
				supports._stack(0,16,pos+Vector3.UP*base,Vector2(radius,radius),level-base+18.0,1,tones,false)
				# Use absolute vertical offsets at the crown rather than a
				# shortened profile when the cliff sits high in the dunes.
			else:
				var skin := supports._metal(Color("dddcc6" if region==1 else "273543"))
				var tint := supports._light(Color("75ecff" if region==1 else "ffab33"))
				var height: float = level-base+5
				supports._drum(pos+Vector3.UP*(base+height*0.5),radius*0.73,height,skin,Vector3.ZERO,0.68)
				for k in 6:
					var v := Vector3.FORWARD.rotated(Vector3.UP,k*PI/3.0)*radius*0.52
					supports._shoot(pos+v+Vector3.UP*base,pos+v*0.78+Vector3.UP*(level+6),1.32,0.60,skin)
				for k in 3:
					supports._drum(pos+Vector3.UP*(level+3.33*k),radius*0.73,2.1,skin)
					supports._drum(pos+Vector3.UP*(level+3.33*k-1.42),radius*0.72,0.71,tint)
		_shape(frame,"Abutments",supports._tool.commit(),geology if region==0 else metal)
		match region:
			0: _arch(frame,distance,level,order,geology,metal,blade)
			1: _aqueduct(frame,distance,level,order,metal)
			2: _viaduct(frame,distance,level,order,metal,coach)
			3: _gantry(frame,distance,level,order,metal)
			4: _lift(frame,distance,level,metal,cabin)
			5: _induction(frame,distance,level,metal,rotor)
		order += 1


func _arch(frame: Node3D, d: float, y: float, id: int, stone: Material, alloy: Material, blade: Mesh) -> void:
	var shape := Models.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 45614+id*705
	var tones := ["843825","ce7043","aa4526","d37945","ba5533","ed9654","b96431","ffd48a"]
	var last := PackedVector3Array()
	var crest := 0.0
	var rise := 7.0 + d*(0.075+0.013*(id%3))
	const SECTIONS := 32
	for i in SECTIONS+1:
		var t := float(i)/SECTIONS
		var u := t*2.0-1.0
		var arch := 1.0-u*u
		var lift := y + rise*arch + 0.91*sin(t*19+id)
		var depth := 12.0+15.0*(1.0-arch)+rng.randf_range(-1,1)
		var width := 9.0+4.0*cos(t*7.7+id)+rng.randf_range(0,2.8)
		if i==16:
			crest = lift+depth
		var cross := PackedVector3Array()
		for q in 2:
			var side := 1.0 if q==0 else -1.0
			for r in 8:
				var k := r if q==0 else 7-r
				var w := width*(0.89 if k%3==1 else 1.0) + rng.randf_range(-0.88,0.88)
				var height: float = lift + depth*k/7.0 + rng.randf_range(-0.39,0.39)
				cross.append(Vector3(u*d*0.5,height,w*side+sin(t*5+id)*3.1))
		if i>0:
			for j in 16:
				var b := (j+1)%16
				var band := j if j<8 else 15-j
				var c := Color(tones[band]).srgb_to_linear().darkened(0.38 if band==0 else rng.randf_range(0.01,0.13))
				shape._facet(last[j],cross[j],last[b],c)
				shape._facet(cross[j],cross[b],last[b],c)
		last = cross
	_shape(frame,"WindArch",shape._tool.commit(),stone)
	var braces := Models.new()
	var dark := braces._metal(Models.INK)
	var light := braces._light(Color("ffb044"))
	for i in 9:
		var t := (i-4.0)*0.14
		var p := Vector3(t*d*0.5,crest-rise*t*t,0)
		braces.box(p-Vector3.UP*2.0,Vector3(1.63,16,1.63),dark)
		braces.box(p+Vector3.UP*6,Vector3(2.6,1.31,2.6),light)
		var mirror := _shape(frame,"SolarVane",blade,alloy)
		mirror.position = p + Vector3.UP*10.0
		_shells.append(mirror)
	_shape(frame,"MirrorRacks",braces._tool.commit(),alloy)


func _shutter() -> Mesh:
	var part := Models.new()
	part.box(Vector3.ZERO,Vector3(11.25,8.4,1.06),part._metal(Color("244c74")))
	for k in 4:
		part.box(Vector3(0,k*2.6-3.9,0),Vector3(11.53,0.27,1.37),part._metal(Models.BONE))
	part.box(Vector3(0,4.52,0),Vector3(11.25,0.63,0.86),part._light(Color("ffae35")))
	return part._tool.commit()


func _aqueduct(frame: Node3D, d: float, y: float, id: int, metal: Material) -> void:
	var shape := Models.new()
	var chalk := shape._metal(Color("faf6da"))
	var deep := shape._metal(Color("205669"))
	var halo := shape._light(Color("79ffef"))
	var steps := ceili(d/16.0)
	var pitch := d/steps
	for i in steps:
		var x := pitch*(i+0.5)-d*0.5
		var p := Vector3(x,y+5,0)
		shape.box(p,Vector3(pitch,4,10),chalk)
		shape.box(p+Vector3.UP*2.1,Vector3(pitch+0.2,0.86,7.3),halo)
		for side: int in [-1,1]:
			shape.box(p+Vector3(0,-1.7,side*5.2),Vector3(pitch*1.04,2.31,0.94),deep)
			shape.box(p+Vector3(0,0.50,side*5.2),Vector3(pitch*0.93,0.84,0.83),halo)
			shape.box(p+Vector3(-pitch*0.49,-0.5,5.1*side),Vector3(1.7,9,2.1),chalk)
			shape._shoot(p+Vector3(0,1,side*4.9),p+Vector3(0,5,side*9.2),1.2,0.22,chalk)
		if i%6==1:
			shape._drum(p+Vector3.UP*6.2,7.7,10.6,deep,Vector3.ZERO,0.37)
			shape._drum(p+Vector3.UP*11.7,3.8,1.3,halo)
	_shape(frame,"Aqueduct",shape._tool.commit(),metal)
	for side: int in [-1,1]:
		var spill := Vector3(side*(d*0.5-24.0-id*2.5),y+5.0,side*5.4)
		waterfall(frame,spill,Vector2(19+id*3,y+6.6),false)
		waterfall(frame,spill,Vector2(14+id*2,y+7.6),true)


func waterfall(frame: Node3D, p: Vector3, extent: Vector2, perpendicular: bool) -> void:
	var fabric := QuadMesh.new()
	fabric.size = extent
	fabric.subdivide_width = 9
	fabric.subdivide_depth = 8
	var spray := _shape(frame,"Falls",fabric,_mist)
	spray.position = p - Vector3.UP*extent.y*0.5
	spray.rotation.y = PI*0.49 if perpendicular else 0
	spray.extra_cull_margin = 6.0
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _viaduct(frame: Node3D, d: float, y: float, id: int, alloy: Material, coach: Mesh) -> void:
	var parts := Models.new()
	var shell := parts._metal(Color("667ca1"))
	var spine := parts._metal(Color("161e30"))
	var rail := parts._light(Color("ffae47"))
	var box := Vector3(0,y+3,0)
	parts.box(box,Vector3(d+14,3.3,9),spine)
	for side: int in [-1,1]:
		parts.box(box+Vector3(0,1.94,side*2.2),Vector3(d,0.67,1),rail)
		var previous := Vector3(-d*0.5,y,side*5.6)
		for i in range(1,21):
			var t := i/20.0
			var point := Vector3(d*(t-0.5),y+sin(t*PI)*d*0.146,side*5.6)
			parts._shoot(previous,point,1.64,1.64,shell,7)
			parts._shoot(previous+Vector3.UP*1.87,point+Vector3.UP*1.87,0.32,0.32,rail,5)
			if i%2==0:
				parts._shoot(point,Vector3(point.x,y+0.44,point.z),0.42,0.45,shell)
			if i%4==0:
				parts.box(point+Vector3.UP*2,Vector3(1.2,2.1,1.2),rail)
			previous = point
	_shape(frame,"Viaduct",parts._tool.commit(),alloy)
	var train := Node3D.new()
	frame.add_child(train)
	train.name = "Convoy%02d" % id
	train.position.y = y+8.28
	train.set_meta("reach",0.5*d-29.0)
	for i in 4:
		_shape(train,"Car",coach,alloy).position.x = (i-1.5)*13.2
	_freight.append(train)


func _coach() -> Mesh:
	var part := Models.new()
	part.box(Vector3.ZERO,Vector3(12.6,5.6,6),part._metal(Models.BONE))
	for side: int in [-1,1]:
		part.box(Vector3(0,0.73,side*3.1),Vector3(11.8,1.53,0.24),part._metal(Models.INK))
		for j in 5:
			part.box(Vector3(j*2.2-4.4,0.73,side*3.26),Vector3(1.82,1.12,0.2),part._light(Color("ffb45c")))
		part.box(Vector3(0,-1.32,side*3.1),Vector3(12.14,0.8,0.55),part._metal(Models.OXIDE))
	part.box(Vector3.DOWN*3.1,Vector3(11.4,0.84,5.25),part._metal(Models.INK))
	return part._tool.commit()


func _gantry(frame: Node3D, d: float, y: float, id: int, alloy: Material) -> void:
	var steel := Models.new()
	var offwhite := steel._metal(Models.WHITE)
	var body := steel._metal(Models.INK)
	var paint := steel._metal(Models.OXIDE)
	var light := steel._light(Color("ff9734"))
	var led := steel._light(Color("65f2fb"))
	var ceiling := y+30
	var steps := ceili(d/16)
	var pitch := d/steps
	for side: int in [-1,1]:
		var a := Vector3(side*d*0.5,y,0)
		steel.box(a+Vector3.UP*17,Vector3(10,36,13),body)
		for s: int in [-1,1]:
			steel.box(a+Vector3(0,20,s*6.6),Vector3(3.1,38,1.3),paint)
			steel.box(a+Vector3(0,18,s*7.4),Vector3(0.9,21,0.59),light)
		steel.box(a+Vector3.UP*42,Vector3(15,9,16),offwhite)
		steel._drum(a+Vector3.UP*48,6.6,4.2,paint)
		steel._drum(a+Vector3.UP*51.1,5,1.8,light)
		var bar := Vector3(0,ceiling,side*5.2)
		steel.box(bar,Vector3(d+14,3.8,3.2),body)
		steel.box(bar+Vector3.UP*11,Vector3(d+11,2.4,2.5),offwhite)
		for j in steps:
			var foot := bar + Vector3.RIGHT*(pitch*j - d*0.5)
			steel.box(foot,Vector3(2.5,2.5,13),paint)
			steel.box(foot+Vector3(pitch*0.5,0,side*1.7),Vector3(pitch-2.7,0.92,0.77),light if j%5==1 else led)
			var dir := 1 if j%2==0 else -1
			steel._shoot(foot+Vector3.UP*(0 if dir==1 else 11),foot+Vector3(pitch,11 if dir==1 else 0,0),1.2,0.87,body)
	_shape(frame,"DockCrane",steel._tool.commit(),alloy)
	var crane := Models.new()
	crane.box(Vector3.ZERO,Vector3(24,7,17),paint)
	for side: int in [-1,1]:
		crane.box(Vector3(0,0,side*8.6),Vector3(21,3.3,1),body)
		crane.box(Vector3(0,0,side*9.3),Vector3(12.6,0.99,0.55),led)
		crane._drum(Vector3(side*7,-10,0),0.67,16.0,offwhite)
		crane.box(Vector3(side*11,-20,0),Vector3(2.5,10,9),body)
		crane.box(Vector3(side*12.3,-20,0),Vector3(1.4,5,9),light)
	crane.box(Vector3(0,-20,0),Vector3(21,8.5,7.9),offwhite)
	for k in 6:
		crane.box(Vector3(k*3.35-8.37,-20,0),Vector3(2.57,7.68,8.64),paint if k!=id else body)
	var car := _shape(frame,"OreLift",crane._tool.commit(),alloy)
	car.set_meta("reach",0.5*d-30)
	car.position.y = ceiling-5.0
	_hoists.append(car)


# Two counterweighted cable cars per span. The catenary and the motion
# share the same parameter, so both wheel assemblies sit on their wire
# even on rewind. The lowest cabin floor remains above the race envelope.
func _wire(d: float, y: float, t: float, side: int) -> Vector3:
	return Vector3((t-0.5)*d,y+32.0-7.6*(1.0-pow(2.0*t-1.0,2.0)),side*7.7)


func _lift(frame: Node3D, d: float, y: float, metal: Material, carriage: Mesh) -> void:
	var shape := Models.new()
	var copper := shape._metal(Color("c46e25"))
	var dark := shape._metal(Color("322331"))
	var yellow := shape._light(Color("ffc14c"))
	for side: int in [-1,1]:
		var hub := Vector3(side*d*0.5,y,0.0)
		shape._drum(hub+Vector3.UP*18,6.1,28.0,copper,Vector3.ZERO,0.58)
		for tier in 3:
			shape._drum(hub+Vector3.UP*(22.0+tier*5.0),11.5-tier,0.71,yellow if tier==2 else dark)
		for line: int in [-1,1]:
			var axle := hub+Vector3(0,30,line*7.7)
			shape._drum(axle,3.8,1.8,dark,Vector3(PI*0.5,0,0))
			shape._drum(axle,2.8,1.95,copper,Vector3(PI*0.5,0,0))
			shape._shoot(hub+Vector3.UP*13,axle,1.05,0.67,copper)
		for i in 28:
			var a := _wire(d,y,i/28.0,side)
			var b := _wire(d,y,(i+1)/28.0,side)
			shape._shoot(a,b,0.32,0.32,dark,5)
			if i%4==2:
				shape.box(a+Vector3.UP*0.66,Vector3(0.73,1.15,0.72),yellow)
		var car := _shape(frame,"Gondola",carriage,metal)
		car.set_meta("line",Vector3(d,y,side))
		_cars.append(car)
	_shape(frame,"CableWorks",shape._tool.commit(),metal)


func _carriage() -> Mesh:
	var body := Models.new()
	var black := body._metal(Color("18142a"))
	var shell := body._metal(Color("cc7125"))
	var glass := body._metal(Color("1d5258"))
	var lens := body._light(Color("ffe586"))
	body.box(Vector3.DOWN*0.4,Vector3(6,0.82,1.1),black)
	body._shoot(Vector3.ZERO,Vector3.DOWN*5.0,0.44,0.75,black)
	body.box(Vector3.DOWN*8.14,Vector3(13.7,6.1,7.37),glass)
	for y: float in [-5.0,-11.2]:
		body.box(Vector3.UP*y,Vector3(15.7,1.14,8.52),shell)
		body.box(Vector3.UP*(y-0.43),Vector3(15.84,0.23,8.65),lens)
	for side: int in [-1,1]:
		body.piston(Vector3(side*2.7,0,0),0.88,1.2,black,Vector3(PI*0.5,0,0))
		for i in 5:
			body.box(Vector3((i-2)*3.49,-8.12,3.72*side),Vector3(0.44,5.22,0.44),shell)
		for i in 3:
			body.box(Vector3(side*6.86,-8.12,(i-1)*3.32),Vector3(0.4,5.92,0.24),shell)
		body.box(Vector3(side*7.09,-10,0),Vector3(0.19,0.48,5.9),lens)
	return body._tool.commit()


# A suspended induction collector. The outer coils and their split bus
# stay fixed. Only the inner electrode rotor turns, in its own local frame.
func _induction(frame: Node3D, d: float, y: float, metal: Material, core: Mesh) -> void:
	var housing := Models.new()
	var casing := housing._metal(Color("c6bef3"))
	var liner := housing._metal(Color("20254c"))
	var glow := housing._light(Color("b36aff"))
	var axis := Vector3(0,y+26,0)
	for side: int in [-1,1]:
		var base := Vector3(side*d*0.5,y,0)
		housing._drum(base+Vector3.UP*14.5,4.0,29,liner)
		for i in 8:
			housing._drum(base+Vector3.UP*(9.0+2.7*i),6.8-0.33*i,1.24,casing if i%2 else glow)
		for track: int in [-1,1]:
			var p := base+Vector3(0,20,track*5)
			var end := axis+Vector3(19*side,-4,track*4)
			housing._shoot(p,end,1.8,1.2,liner,8)
			housing._shoot(p+Vector3.UP*1.52,end+Vector3.UP*1.1,0.37,0.27,glow)
			for brace in 7:
				var p0 := p.lerp(end,(brace+0.12)/7.0)
				var peak := p.lerp(end,(brace+0.56)/7.0)+Vector3.UP*4.8
				housing._shoot(p0,peak,0.51,0.35,casing)
				housing._shoot(peak,p.lerp(end,(brace+1.0)/7.0),0.35,0.51,casing)
	for i in 32:
		var alpha := TAU*i/32.0
		var radial := Vector3.UP.rotated(Vector3.BACK,alpha)
		housing.box(axis+radial*20.0,Vector3(3.69,3.7,9),casing if i%4 else liner,Vector3(0,0,alpha))
		housing.box(axis+radial*18.0,Vector3(3.2,0.57,9.3),glow,Vector3(0,0,alpha))
		if i%4==0:
			housing._shoot(axis+radial*21.0,axis+radial*(39 if i%8==0 and i!=16 else 24),1.3,0.25,casing)
	_shape(frame,"LightningBridge",housing._tool.commit(),metal)
	var spin := _shape(frame,"Electrode",core,metal)
	spin.position = axis
	_electrodes.append(spin)


func _electrode() -> Mesh:
	var rim := Models.new()
	var blue := rim._light(Color("85dfff"))
	var violet := rim._light(Color("ac7bff"))
	var shell := rim._metal(Color("4a4b83"))
	for j in 18:
		var alpha := TAU*j/18.0
		var ray := Vector3.UP.rotated(Vector3.BACK,alpha)
		rim.box(ray*13.9,Vector3(4.4,3.1,3.2),shell,Vector3(0,0,alpha))
		rim.box(ray*11.88,Vector3(3.84,0.68,3.37),violet,Vector3(0,0,alpha))
		if j%3==0:
			rim._shoot(ray*11.9,ray*4.56,1.25,0.45,blue)
	for edge: int in [-1,1]:
		rim._shoot(Vector3.ZERO,Vector3.UP*edge*5,2.4,0.21,blue,7)
	return rim._tool.commit()


func present(seconds: float) -> void:
	for i in _cars.size():
		var car := _cars[i]
		var line: Vector3 = car.get_meta("line")
		var t := 0.5+0.38*line.z*sin(seconds*0.17+floori(i*0.5)*1.62)
		car.position = _wire(line.x,line.y,t,int(line.z))
		car.rotation.z = 0.044*sin(seconds*0.72+i*3.1)
	for i in _electrodes.size():
		_electrodes[i].rotation.z = i*0.29+seconds*(0.39+0.053*i)
	for i in _hoists.size():
		var loader := _hoists[i]
		loader.position.x = sin(seconds*0.19+i*2.85)*float(loader.get_meta("reach"))
	if not _freight.is_empty():
		for i in _freight.size():
			var train := _freight[i]
			train.position.x = sin(seconds*(0.26+0.013*i)+2.36*i)*float(train.get_meta("reach"))
	elif not _shells.is_empty():
		for i in _shells.size():
			_shells[i].rotation = Vector3(0.38+0.26*sin(seconds*0.35+i*0.37),0.6*sin(i*0.39+seconds*0.31),0)
	else:
		_mist.set_shader_parameter("clock",seconds)
