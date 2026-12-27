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
	"silex": [[0,25],[19,75],[9,63],[26,73],[24,34]]
}
const FLOOR := [44.0,34.0,35.0,36.0]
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


func present(seconds: float) -> void:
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
