extends "res://scripts/visual/scenery_fabrication.gd"
## Landmarks occupy rock footprints already protected by the simulation.
## Index order matches the six transmissions in the territory journal.
const RIDGES := {
	"kharis": [11,72,69,38,56,24],
	"nacre": [67,16,60,47,39,35],
	"vesper": [5,33,37,9,48,19],
	"silex": [15,71,29,33,72,32],
	"oree": [37,55,8,11,43,12],
	"ione": [38,34,18,37,48,65],
}
var _black := _metal(Color("1d2b38"))
var _body := _metal(Color("eee7db"))
var _dark := _metal(Color("4a5b74"))
var _signal := _light(Color("8bf7ff"))
var _hot := _light(Color("ffb543"))
var _paint: Color
const PITCH := Vector3(PI*0.5,0,0)
const ROLL := Vector3(0,0,PI*0.5)


func site(region: int, index: int, height: float, width: float, scale_factor: float) -> ArrayMesh:
	_paint = _metal([Color("dd6633"),Color("159e90"),Color("577acd"),Color("da4932"),Color("c58527"),Color("7550cb")][region])
	sides = 18
	rng.seed = 1101+index*72+region
	_base(region,index,height/scale_factor,width/scale_factor)
	match region:
		0: _kharis(index)
		1: _nacre(index)
		2: _vesper(index)
		3: _silex(index)
		4: _oree(index)
		5: _ione(index)
	return _tool.commit()


# The lower pylons stay inside the rock. Docks and parapets can overhang
# above the driving envelope. Each settlement has its own construction.
func _base(region: int, index: int, depth: float, width: float) -> void:
	var r := minf(12.3,width*0.68)
	var low := -depth*0.86
	var brace := Vector3.DOWN*minf(4.0,depth*0.24)
	var feet: int = [6,4,8,5,7,9][region]
	var sunken := index==0 or (region==1 and index==4) or (region==2 and index in [1,4]) or (region==3 and index==4)
	for j in feet:
		var step := TAU/feet
		var phi := step*(j+0.5)
		var aim := Vector3.FORWARD.rotated(Vector3.UP,phi)
		var next := aim.rotated(Vector3.UP,step)
		var end := aim*r
		var bottom := end*1.11+Vector3.UP*(low-5.0)
		var roof := end*0.88+brace
		_shoot(bottom,roof,1.35,0.89,_body,7)
		_shoot(roof,end,1.36,1.1,_paint)
		_shoot(roof,Vector3.UP*low*0.77+next*r,0.46,0.54,_dark)
		_shoot(end,aim*minf(r*0.84,8.0)+Vector3.UP*(low-1),0.94,1.23,_paint)
		_shoot(end,Vector3.UP*0.02+next*r,0.78,0.54,_dark)
		if region==3 or index==2:
			_shoot(roof,Vector3.UP*low*0.71+aim*r*1.05,0.24,0.55,_hot if j%2 else _dark)
	if sunken:
		# Fractured foundations merge with the existing geology. No pristine
		# launch deck under a wreck, a lava vent or a coral nursery.
		sides = 8
		_drum(Vector3.DOWN*(2.5+depth*0.13),r*0.85,depth*0.26+5.0,_dark,Vector3.ZERO,1.1)
		for j in 17:
			var phi := j*TAU/17.0
			var aim := Vector3.RIGHT.rotated(Vector3.UP,phi)
			var peak := aim*(r+2.2)+Vector3.UP*(1.67+2.3*sin(j*6.32+j*j*1.7))
			var tint := _metal([Color("be6233"),Color("479181"),Color("cbe8ff"),Color("84505a"),Color("c78232"),Color("57459a")][region])
			_shoot(aim*r*0.82+Vector3.UP*low*0.70,peak,3.8,0.13+float(j%3)*0.43,tint.darkened((j%6)*0.057),5)
			if j%4==0:
				box(peak+Vector3.UP*0.11,Vector3(1.3,1.7,1.86),_signal if region==2 else _hot,Vector3(0,phi,0))
		sides = 18
		return
	if region in [0,4,5] or (region==2 and index in [2,5]) or (region==3 and index==3):
		# Faceted maintenance gallery. Raised rails, recessed lip lights.
		sides = [12,16,8,10,14,12][region]
		_drum(Vector3.DOWN*1.88,10.6,3.3,_dark,Vector3.ZERO,1.4)
		_drum(Vector3.DOWN*0.89,14.4,0.52,_paint)
		_drum(Vector3.DOWN*0.32,15.2,0.69,_body)
		for j in sides:
			var phi := j*TAU/sides
			var ray := Vector3.BACK.rotated(Vector3.UP,phi)
			var next := ray.rotated(Vector3.UP,TAU/sides)
			_drum(ray*14.77+Vector3.UP*0.44,0.32,2.1,_paint)
			_shoot(ray*14.77+Vector3.UP*1.3,next*14.77+Vector3.UP*1.3,0.14,0.14,_body,4)
			var center := (ray+next)*7.3
			_shoot(center+ray*0.99-Vector3.UP*0.85,center+next*0.99-Vector3.UP*0.85,0.31,0.31,_hot if j%3 else _signal)
			_shoot(ray*7.4+Vector3.UP*low*0.52,ray*14.0-Vector3.UP*0.64,0.53,0.94,_body)
		sides = 18
	else:
		var x := 10.1 if index==5 else 18.1
		var z := 22.0 if index==5 else 11.6
		for j in 5:
			var pos := Vector3((j-2.0)*x*0.39,-0.65,0)
			box(pos,Vector3(x*0.378,1.33,z*2.0),_body if j%2 else _dark)
			for side: int in [-1,1]:
				box(pos+Vector3(0,-0.22,side*z),Vector3(x*0.28,0.57,0.3),_signal if region==1 else _hot)
		for side: int in [-1,1]:
			var rail := Vector3(0,-2.14,side*z*0.82)
			box(rail,Vector3(2*x,1.78,1.24),_paint)
			for k: int in [-1,1]:
				var seat := Vector3(k*x*0.84,0,0)+rail
				var foot := Vector3(k*r*0.64,low*0.6,side*r*0.63)
				_shoot(foot,seat,0.7,0.61,_body)
				_shoot(foot,Vector3(k*x*0.36,-1.7,side*z*0.85),0.34,0.29,_dark)
				box(seat,Vector3(1.9,1.93,2.07),_dark)
				box(seat+Vector3.BACK*side*1.06,Vector3(1.3,0.54,0.51),_hot)
			box(Vector3(side*x*0.94,-0.96,0),Vector3(1.33,2.1,z*1.92),_paint)


func segments() -> ArrayMesh:
	_paint = _metal(Color("d94527"))
	for i in range(-4,5):
		for j in range(-2,3):
			var pos := Vector3(3*i,3*j,-0.88*j+0.12*i*i)
			var tint := _metal([Color("acd7e9"),Color("4889a0"),Color("f7c180")][posmod(i+j*3,3)])
			box(pos,Vector3(2.91,3.06,0.6),tint,Vector3(-0.3,-0.067*i,0))
			if j==2:
				box(pos+Vector3.UP*1.56,Vector3(3,0.18,0.7),_hot)
	for j in 3:
		box(Vector3(0,(j-1)*6,-1.2+1.86*(1-j)),Vector3(25.3,0.44,0.73),_dark)
	return _tool.commit()


func _kharis(index: int) -> void:
	match index:
		0:
			# Fractured skiff, exposed power cells and ejected canopy.
			for i in 9:
				var p := Vector3(i*3-12,9-i*0.84,-0.4)
				var w := 8.5 if i<6 else 8.5-(i-6)*1.6
				box(p,Vector3(3.2,4.7,w),_paint if i%4 else _body,Vector3(0.13,0,-0.29))
				box(p+Vector3.BACK*w*0.52,Vector3(2.4,2.1,0.49),_black,Vector3(0,0,-0.29))
			dome(Vector3(4,6,0),Vector3(5,3.8,3.6),_metal(Color("317294")))
			for side: int in [-1,1]:
				var unit := Vector3(-10,8.7,5.6*side)
				_drum(unit,2.45,8,_dark,Vector3(0,0,1.17))
				_drum(unit+Vector3(-3.9,1.7,0),1.82,1,_hot,Vector3(0,0,1.17))
				box(unit+Vector3(-2,3.9,0.6*side),Vector3(4.5,7.8,0.6),_paint,Vector3(0,0,0.58))
			for j in 4:
				_drum(Vector3(-7+j*3.1,2.4,8),1.32,4.5,_hot,Vector3(0,0,0.18))
		1:
			_drum(Vector3.UP*10,3.7,20,_dark,Vector3.ZERO,0.63)
			for side: int in [-1,1]:
				_shoot(Vector3(side*11,0,0),Vector3(side*8,20,0),0.9,0.55,_paint)
		2:
			_arch(_body,true)
			for j in 8:
				var center := Vector3(-1+j*2.7,17-j*0.85,2+j*3.0)
				var ring := TorusMesh.new()
				ring.inner_radius = 1.65
				ring.outer_radius = 2.92
				ring.rings = 16
				ring.ring_segments = 8
				part(ring,center,_paint if j%2 else _black,Vector3(0,-0.89,j%2*PI/2))
		3:
			_dish(Vector3.ZERO,1.55)
			_dish(Vector3(10,0,5),0.63)
		4: _kiln(false)
		5:
			for i in 6:
				var pos := Vector3((i%3-1)*7,2.6,-7.0+floori(i/3.0)*9.1)
				box(pos,Vector3(6.6,4.8,7.0),_body)
				for s: int in [-1,1]:
					box(pos+Vector3(s*1.81,3.1,0),Vector3(4.6,0.42,8.2),_metal(Color("226899")),Vector3(0,0,-s*0.55))
				box(pos+Vector3(0,0,3.6),Vector3(3.1,4.15,0.31),_hot)
			_start_tower(-8,8,2)
			_start_tower(8,8,2)


func _dish(pos: Vector3, factor: float) -> void:
	_drum(pos+Vector3.UP*(6*factor),2.6*factor,12*factor,_dark,Vector3.ZERO,0.37)
	var base := pos+Vector3.UP*12.0*factor
	var normal := Vector3(0,0.58,0.815)
	for i in 12:
		var aim := Vector3.RIGHT.rotated(normal,TAU*i/12.0)
		var rim := base+factor*(8.4*aim+normal*2.32)
		var next := base+factor*(8.4*aim.rotated(normal,TAU/12)+normal*2.32)
		_facet(base,rim,next,_body if i%3 else _paint)
		_shoot(rim,next,0.14*factor,0.14*factor,_signal,4)
		if i%4==0:
			_shoot(rim,base+normal*7*factor,0.15*factor,0.09*factor,_dark,4)
	dome(base+normal*7.0*factor,Vector3.ONE*0.82*factor,_hot)


func _start_tower(x: float, z: float, count: int) -> void:
	for s: int in [-1,1]:
		_drum(Vector3(x+s,8,z),0.38,16,_body)
	box(Vector3(x,12,z),Vector3(3.7,8,2),_black)
	for i in count:
		_drum(Vector3(x,10.0+2.35*i,z+1.0),1,0.77,_hot if i else _signal,PITCH)
	_drum(Vector3(x,18,z),0.2,4,_dark)
	dome(Vector3(x,20,z),Vector3.ONE*0.47,_hot)


func _arch(frame: Color, complete: bool) -> void:
	for i in 20:
		if not complete and i>=3 and i<=9:
			continue
		var phi := i*TAU/20
		var anchor := Vector3.UP*12+Vector3.RIGHT.rotated(Vector3.BACK,phi)*10.7
		box(anchor,Vector3(3.6,3.45,5.2),frame if i%4 else _paint,Vector3(0,0,phi))
		box(anchor+Vector3.BACK*2.65,Vector3(0.51,2.63,0.67),_signal if complete else _hot,Vector3(0,0,phi))
	for side: int in [-1,1]:
		box(Vector3(side*9,4,0),Vector3(5,8,9),_dark)
		box(Vector3(side*9,8,0),Vector3(5.2,1.4,9.3),_paint)


func _kiln(glass: bool) -> void:
	_drum(Vector3.UP*8,9.0,16,_black,Vector3.ZERO,0.8)
	for i in 16:
		var phi := i*TAU/16
		var pos := Vector3.BACK.rotated(Vector3.UP,phi)*8.55
		box(pos+Vector3.UP*8,Vector3(2.04,10.25,1.06),_hot if i%3 else _light(Color("ff6930")),Vector3(0,phi,0))
	_drum(Vector3.UP*16.5,10,3.6,_body)
	for i in 3:
		var base := Vector3((i-1)*6.0,25,-2.0)
		_drum(base,2.16,15,_paint,Vector3.ZERO,0.77)
		_drum(base+Vector3.UP*7,2.0,1.26,_signal if glass else _hot)
	if glass:
		for i in 6:
			box(Vector3(-10,1.1+i,6.8),Vector3(6,0.86,5),_signal if i%3 else _dark)
	else:
		for s: int in [-1,1]:
			box(Vector3(9*s,13,-8),Vector3(8,14,0.74),_metal(Color("c1ecff")),Vector3(-0.3,-s*0.58,0))


static func axis(i: int) -> Vector3:
	return Vector3((i-1)*13.2,15+4*sin(1.5*i),0)


func impeller() -> ArrayMesh:
	_drum(Vector3.ZERO,1.58,2,_light(Color("ffb64b")),PITCH)
	for i in 3:
		var az := TAU*i/3.0
		for j in 6:
			var phi := az+j*0.10
			var aim := Vector3.RIGHT.rotated(Vector3.BACK,phi)
			var pitch := Vector3(0.13+j*0.069,0,phi+0.29)
			var p := aim*(1.56+0.73*j)
			box(p,Vector3(1.17,0.83+0.18*j,0.42),_metal(Color("23ab9c")) if j!=4 else _body,pitch)
			box(p+Vector3.BACK*0.41,Vector3(1.22,0.19,0.14),_signal,pitch)
	return _tool.commit()


func _nacre(index: int) -> void:
	match index:
		0,4:
			if index==0:
				for i in 12:
					box(Vector3(i*2-11,4.0+0.33*i,0),Vector3(2.1,7.8,11),_paint if i%4 else _body,Vector3(0,0,0.15))
				box(Vector3(6,11,0),Vector3(7,7,9),_body)
				box(Vector3(6,13,0),Vector3(8,1.9,10),_dark)
			for i in 7:
				var pos := Vector3((i-3)*3.3,1.7,7.0 if index==0 else rng.randf_range(-6,6))
				var top := pos+Vector3(rng.randf_range(-3,3),rng.randf_range(8,19),-3)
				var tint := _metal(Color("fb7f84") if index==0 else Color("519367"))
				_shoot(pos,top,1.4,0.63,tint)
				for k in 4:
					var v := top+Vector3(rng.randf_range(-3,3),rng.randf_range(0,5),rng.randf_range(-3,3))
					_shoot(top-Vector3.UP*4,v,0.83,0.25,tint)
					dome(v,Vector3(1.7,1.1,1.7),_light(Color("ffaba5")) if index==0 else _metal(Color("a7dd57")))
				if index==4:
					_shoot(pos+Vector3.UP*6,Vector3(pos.x*1.12,-6.5,9),1,0.26,_paint)
		1:
			for i in 3:
				var anchor := axis(i)
				_shoot(Vector3(anchor.x,0,0),anchor,2.38,1.21,_body)
				_drum(anchor,1.7,4,_paint,PITCH)
				for j in 18:
					var phi := TAU*j/18.0
					var aim := Vector3.RIGHT.rotated(Vector3.BACK,phi)
					box(anchor+aim*6.23,Vector3(0.61,2.26,1.75),_body if j%6 else _hot,Vector3(0,0,phi))
					if j%3==0:
						box(anchor+aim*3.6+Vector3.FORWARD,Vector3(5.36,0.3,0.31),_dark,Vector3(0,0,phi))
		2:
			for s: int in [-1,1]:
				box(Vector3(s*10,8,0),Vector3(4.5,16.0,8.5),_body)
				_shoot(Vector3(s*9,2,2),Vector3(s*15,18,0),0.94,1.1,_paint)
			box(Vector3(0,18,0),Vector3(44,4,11),_dark)
			box(Vector3(0,18,5.75),Vector3(44,1.2,0.38),_signal)
			box(Vector3(0,18,6.2),Vector3(17,2,1.12),_black)
			box(Vector3(0,17.1,6.69),Vector3(16,0.59,0.82),_signal)
		3:
			for i in 3:
				var p := Vector3((i-1)*11,0,-6+11*sin(i*1.65))
				_drum(p+Vector3.UP*1.8,5.74,2.7,_paint)
				_drum(p+Vector3.UP*5,4.66,6.98,_body)
				dome(p+Vector3.UP*8.27,Vector3(4.66,3.8,4.66),_body)
				box(p+Vector3(0,5,4.1),Vector3(5,4.8,1.32),_dark)
				box(p+Vector3(0,5,4.8),Vector3(4.51,3.8,0.24),_hot)
			_dish(Vector3(-3,0,-7),0.84)
		5:
			box(Vector3(0,3,-4),Vector3(8.7,3.4,40),_paint)
			for i in 4:
				box(Vector3(0,4.96,i*9.5-18),Vector3(7,0.62,6.4),_body)
				for side: int in [-1,1]:
					_start_tower(side*4.68,i*9.5-18,3)


func _vesper(index: int) -> void:
	match index:
		0:
			_arch(_body,true)
			_drum(Vector3(1,12,-2.8),9.35,1.32,_signal,PITCH)
			_drum(Vector3(-3,12,-1),8.83,1.29,_dark,PITCH)
			_drum(Vector3(-3,12,-0.1),3.12,2.73,_paint,PITCH)
		1:
			for s: int in [-1,1]:
				box(Vector3(0,1.32,s*3),Vector3(34,1.16,0.61),_body)
			for j in 3:
				var cab := Vector3(11-j*11,5.8,0)
				box(cab,Vector3(10.73,6.5,7.84),_dark if j%2 else _paint)
				box(cab+Vector3.UP*3.1,Vector3(11,1.33,8.53),_body)
				for side: int in [-1,1]:
					box(cab+Vector3(0,1.53,side*4.0),Vector3(9.52,2.2,0.76),_black)
					for k in 4:
						box(cab+Vector3(k*2.19-3.32,1.59,side*4.44),Vector3(1.93,1.49,0.28),_hot if j==2 else _signal)
						box(cab+Vector3(k*2.19-3.32,-1.34,side*4.03),Vector3(1.68,0.4,0.38),_body)
					for k: int in [-1,1]:
						_drum(cab+Vector3(k*3.4,-3.39,side*3.04),1.46,1.43,_black,PITCH)
						_drum(cab+Vector3(k*3.4,-3.39,side*3.81),0.91,0.31,_body,PITCH)
			_drum(Vector3(-14,6,0),3.63,9.5,_black,ROLL)
			_drum(Vector3(-18.75,6,0),2.3,0.8,_hot,ROLL)
			for s: int in [-1,1]:
				_shoot(Vector3(5,0,-8+s*1.5),Vector3(12,16,-11+s*3),2.82,0.04,_metal(Color("98edfe")))
		2:
			_drum(Vector3.UP*17,6.83,34,_body,Vector3.ZERO,0.51)
			_drum(Vector3.UP*29,5.4,2.15,_paint)
			_drum(Vector3.UP*35,6.12,2.22,_dark)
			_drum(Vector3.UP*39,4.41,6,_hot)
			_drum(Vector3.UP*44,6,4,_paint,Vector3.ZERO,0.14)
			for j in 8:
				var v := Vector3.BACK.rotated(Vector3.UP,TAU*j/8.0)
				_drum(v*4.68+Vector3.UP*38.0,0.24,8,_dark)
		3:
			box(Vector3(0,6,0),Vector3(19,12,16),_paint)
			for s: int in [-1,1]:
				box(Vector3(s*5.45,14,0),Vector3(13.5,1.4,20),_body,Vector3(0,0,-0.51*s))
			for j in 4:
				box(Vector3(j*4.3-6.46,7,8),Vector3(3.21,6.71,0.9),_hot)
				_drum(Vector3((j-2.0)*4.8,10,-7),1.25,24,_body)
				_drum(Vector3((j-2.0)*4.8,22,-7),1.3,0.8,_hot)
			_dish(Vector3(6,14,-3),0.61)
		4:
			_start_tower(-10,6,3)
			_start_tower(10,6,3)
			box(Vector3(0,17,6),Vector3(23,1.74,1.8),_body)
			for j in 10:
				var h := rng.randf_range(11,36)
				_shoot(Vector3(j*2.7-12,0,-4),Vector3(j*2.7-1,h,-11),3.25,0.06,_metal(Color("a7dbfd") if j%2 else Color("479ac9")))
		5:
			_dish(Vector3(0,0,-5),1.91)
			for s: int in [-1,1]:
				_dish(Vector3(10*s,0,6),0.74)


func cargo(crucible: bool) -> ArrayMesh:
	# Two sliding halves of the winch overlap even at full extension.
	_paint = _metal(Color("e54d32"))
	for side: int in [-1,1]:
		_drum(Vector3(1.26*side,7,0),0.23,11.5,_body)
		box(Vector3(side*3.94,1.29,0),Vector3(0.79,4.88,1.21),_dark)
	box(Vector3.UP*3.71,Vector3(10,1.67,2.4),_paint)
	if crucible:
		_drum(Vector3.ZERO,3.13,5.51,_black,Vector3.ZERO,1.33)
		_drum(Vector3.UP*2.85,3.99,0.43,_hot)
		for j in 3:
			_drum(Vector3.UP*(j*1.1-1.6),3.80+j*0.17,0.5,_hot)
		_drum(Vector3.DOWN*2.78,1.53,0.92,_light(Color("ff591c")))
	else:
		box(Vector3.ZERO,Vector3(8,6,5),_body)
		for side: int in [-1,1]:
			box(Vector3.BACK*side*2.6,Vector3(7.5,3.1,0.7),_dark)
			for j in 4:
				box(Vector3(j*1.77-2.57,0.31,side*2.98),Vector3(1.33,1.93,0.19),_hot)
		box(Vector3.UP*3.0,Vector3(9.4,1.18,7.35),_paint)
		box(Vector3.DOWN*2.93,Vector3(9.14,1.14,6.75),_black)
	return _tool.commit()


func _silex(index: int) -> void:
	match index:
		0:
			_arch(_black,false)
			for s: int in [-1,1]:
				_shoot(Vector3(s*10,0,-3),Vector3(s*14,31,-5),5.24,0.84,_dark,7)
				_shoot(Vector3(s*12,6,4),Vector3(s*14,25,-1),0.61,0.13,_hot,5)
		1,2:
			var end := Vector3(22,33,1)
			box(Vector3(-7,12,0),Vector3(6.7,25,7),_dark)
			_shoot(Vector3(-11,21,0),end,1.58,1.28,_paint)
			_shoot(Vector3(-17,26,0),end,0.74,0.38,_body)
			for i in 11:
				var a := Vector3(-11,21,0).lerp(end,i/11.0)
				var b := Vector3(-17,26,0).lerp(end,(i+0.48)/11.0)
				_shoot(a,b,0.46,0.46,_dark)
			for side: int in [-1,1]:
				box(Vector3(side*3.71-7.0,12,0),Vector3(0.68,25,6.6),_paint)
				for k in 6:
					box(Vector3(-7,k*3.75+1,side*3.54),Vector3(6.6,0.47,0.57),_body)
					box(Vector3(-7,k*3.75+2.9,side*3.54),Vector3(7.5,0.53,0.43),_dark,Vector3(0,0,(1-k%2*2)*0.46))
			for j in 6:
				box(Vector3(-13.7+1.48*j,25,4.4),Vector3(0.28,3.0,0.43),_black)
			_drum(Vector3(14,31,0),1.36,2.1,_dark,PITCH)
			_drum(Vector3(14,31,1.2),0.73,0.34,_hot,PITCH)
			if index==2:
				box(Vector3(1,4,7),Vector3(26,6,9),_paint)
				for j in 7:
					var contact := Vector3(j*3.45-9,3.8,11.51)
					box(contact,Vector3(3.2,4.68,0.81),_black)
					box(contact+Vector3.BACK*0.43,Vector3(2.42,0.52,0.38),_hot)
			for side: int in [-1,1]:
				_drum(Vector3(14.0+side*1.26,26.86,0),0.34,9.98,_dark)
		3: _kiln(true)
		4:
			_drum(Vector3.UP*5,12,10,_black,Vector3.ZERO,0.78)
			_drum(Vector3.UP*10,7.2,1.0,_hot)
			for j in 9:
				var phi := TAU*j/9
				var p := Vector3.BACK.rotated(Vector3.UP,phi)*9.4
				box(p+Vector3.UP*7.7,Vector3(2.4,11.0,1.52),_paint,Vector3(-0.15,phi,0))
				box(p+Vector3.UP*11.0,Vector3(1.32,2.16,1.33),_hot,Vector3(-0.15,phi,0))
			_start_tower(-10,6,3)
		5:
			for s: int in [-1,1]:
				box(Vector3(s*10,11,0),Vector3(3.4,22,4),_body)
				box(Vector3(s*10,11,2.2),Vector3(1.37,13,0.6),_hot)
			box(Vector3.UP*22,Vector3(25,4,5),_paint)
			for s: int in [-1,1]:
				_drum(Vector3(s*3,18,0),0.63,9,_dark)
			_drum(Vector3.UP*10,6.33,16,_dark,PITCH)
			for j in 5:
				_drum(Vector3(0,10,(j-2)*3),6.74,1.05,_body if j%2 else _paint,PITCH)
			_drum(Vector3(0,10,8.4),5.7,0.9,_hot,PITCH)
			_drum(Vector3(0,10,9.0),3.3,0.6,_black,PITCH)


# Orée's seed vault opens between the ribs of an amber fruit. The sun
# catchers and the flower at its centre are separate animated assemblies.
func seed() -> ArrayMesh:
	var gold := _light(Color("ffc858"))
	var husk := _metal(Color("b96a1d"))
	var leaf := _metal(Color("6eae36"))
	dome(Vector3.ZERO,Vector3(3.9,5.1,3.9),gold)
	for i in 12:
		var yaw := i*TAU/12
		var aim := Vector3.RIGHT.rotated(Vector3.UP,yaw)
		var outside := aim*4.86+Vector3.UP*0.68
		var tip := aim.rotated(Vector3.UP,0.31)*1.57+Vector3.UP*(7.2+1.6*sin(i*1.63))
		_shoot(Vector3.DOWN*5.7,outside,0.46,0.98,husk,6)
		_shoot(outside,tip,0.99,0.14,leaf if i%2 else husk,6)
		_shoot(tip,tip*1.12,0.14,0.043,gold,5)
	return _tool.commit()


func _oree(index: int) -> void:
	var copper := _metal(Color("a75316"))
	var leaves := _metal(Color("81a43d"))
	var pollen := _light(Color("ffdf67"))
	match index:
		0:
			_drum(Vector3.UP*3.1,7.3,4.27,copper,Vector3.ZERO,1.52)
			_drum(Vector3.UP*5.33,10.96,0.38,pollen)
			for i in 12:
				var axis := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12)
				var last := axis*10.8+Vector3.UP*5.3
				for j in range(1,11):
					var f := 0.1*j
					var aim := axis.rotated(Vector3.UP,f*0.36)
					var radius := 10.8*(1-f)+8.4*sin(f*PI)
					var end := aim*radius+Vector3.UP*(5.3+32.0*f)
					_shoot(last,end,0.92,0.87,copper,7)
					if j in [3,7]:
						_shoot(end,aim.rotated(Vector3.UP,PI/6)*radius+Vector3.UP*end.y,0.33,0.33,pollen)
					last = end
			_shoot(Vector3.UP*37,Vector3.UP*43,1.31,0.33,_hot)
		1:
			for side: int in [-1,1]:
				var axle := Vector3(9*side,22.0,0.0)
				for foot: int in [-1,1]:
					_shoot(Vector3(13.0*side,0,9.0*foot),axle,1.85,1.16,copper)
				_drum(axle,7.1,2.4,_black,PITCH)
				_drum(axle,6.37,2.7,_paint,PITCH)
				_drum(axle,5.92,2.91,_dark,PITCH)
				for j in 8:
					var yaw := TAU*j/8
					var tip := axle+Vector3.UP.rotated(Vector3.BACK,yaw)*5.97
					_shoot(axle+Vector3.BACK*1.57,tip+Vector3.BACK*1.57,0.44,0.33,pollen if j==0 else _body)
			box(Vector3(0,29,0),Vector3(36,1.2,3.4),copper)
			for i in 5:
				box(Vector3((i-2)*6.13,7.4,0),Vector3(5.47,13.39,12.7),_dark)
				box(Vector3((i-2)*6.13,11.3,6.42),Vector3(5.17,0.63,0.47),_hot)
		2:
			for k in 3:
				var origin := Vector3((k-1)*11.8,0,3.1 if k!=1 else -5.3)
				var h := 23.6 if k==1 else 12.5
				_drum(origin+Vector3.UP*h*0.5,4.42,h,_metal(Color("285e47")),Vector3.ZERO,0.78)
				for j in 10:
					var axis := Vector3.RIGHT.rotated(Vector3.UP,TAU*j/10)
					var rim := origin+axis*3.73+Vector3.UP*h
					_shoot(origin+axis*4.64,rim,0.31,0.23,_body)
					_shoot(rim,rim+axis*4.3+Vector3.UP*1.7,0.26,0.14,pollen,5)
				dome(origin+Vector3.UP*(h+2.09),Vector3(8.7,2.3,8.7),leaves if k==1 else _paint)
				_drum(origin+Vector3.UP*(h+0.93),7.83,0.45,_hot)
				for j in 3:
					_drum(origin+Vector3.UP*(h*(j+1)*0.27),4.77-j*0.17,0.31,pollen)
		3:
			_drum(Vector3.UP*19,6,38,_body,Vector3.ZERO,0.41)
			for i in 6:
				var axis := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/6.0)
				var floor := axis*11.4
				var rim := axis*13.47+Vector3.UP*28
				_shoot(floor,Vector3.UP*26,1.05,0.65,copper)
				_shoot(Vector3.UP*21,rim,1.61,0.95,_paint)
				_shoot(rim,rim.rotated(Vector3.UP,PI/3),0.46,0.56,pollen)
				_fronds(rim,5.05,leaves,9,2.18)
			_drum(Vector3.UP*31,9.44,1.16,copper)
			_drum(Vector3.UP*31.7,8.26,0.29,pollen)
		4:
			# An overgrown racing cradle and its two retired turbines.
			for i in 4:
				box(Vector3(0,1.05*i,-1.34*i),Vector3(28-i*2.7,1.13,22-i*2.06),_dark if i%2 else copper)
			for side: int in [-1,1]:
				var origin := Vector3(side*7.6,8.5,0)
				_drum(origin,4.7,18.3,_paint,PITCH,0.77)
				for j in 6:
					_drum(origin+Vector3.BACK*(8.4-j*3.2),4.23+j*0.17,0.58,_body if j%2 else _dark,PITCH)
				_drum(origin+Vector3.BACK*9.39,3.25,0.66,_black,PITCH)
				for j in 12:
					var aim := Vector3.RIGHT.rotated(Vector3.BACK,j*PI/6.0)
					_shoot(origin+Vector3.BACK*9.78+aim*0.8,origin+Vector3.BACK*9.67+aim.rotated(Vector3.BACK,0.34)*3.1,0.28,0.15,_hot if j%5==1 else copper)
					_fronds(origin+aim*4.1+Vector3.BACK*rng.randf_range(-6,7),3.12,leaves,5,1.44)
			dome(Vector3(0,8,-4),Vector3(3.13,2.6,4.2),_black)
		5:
			for i in 16:
				var axis := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/16.0)
				var tip := axis*10.6+Vector3.UP*31
				_shoot(axis*14,tip,1.38,0.62,copper,7)
				_shoot(tip,Vector3.UP*38.0,0.91,0.31,_body)
				for j in 4:
					var p := axis*(12.42-j*0.43)+Vector3.UP*(8.33*j+3.33)
					var lamp := p-axis*(2.76+sin(2.0*i+j)*1.59)
					_shoot(p,lamp,0.137,0.12,_dark)
					dome(lamp,Vector3(0.65,1.29,0.65),pollen if j%2==0 else _hot)
			for j in 3:
				_drum(Vector3.UP*(1.64+j*9.09),14.32-j*0.9,0.82,_paint)


func resonator() -> ArrayMesh:
	var skin := _metal(Color("5a49a3"))
	var edge := _light(Color("c9a2ff"))
	for side: int in [-1,1]:
		_shoot(Vector3.ZERO,Vector3.UP*side*9.5,4.17,0.12,skin,6)
		for j in 6:
			var a := Vector3.RIGHT.rotated(Vector3.UP,TAU*j/6)
			_shoot(a*4.12,Vector3.UP*side*9.47,0.12,0.05,edge,4)
	return _tool.commit()


func _ione(index: int) -> void:
	var violet := _light(Color("b476ff"))
	var azure := _light(Color("5ccfff"))
	var plate := _metal(Color("5a5493"))
	var crystal := _metal(Color("9bacf2"))
	match index:
		0:
			_drum(Vector3.UP*4.5,9.3,5.61,_black,Vector3.ZERO,0.78)
			_drum(Vector3.UP*7.44,7.71,0.59,azure)
			for side: int in [-1,1]:
				var elbow := Vector3(side*10,13,0)
				var tip := Vector3(side*11.77,39,0)
				_shoot(Vector3.UP*6,elbow,4.07,2.4,_body,9)
				_shoot(elbow,tip,2.36,1.33,plate,9)
				_shoot(elbow+Vector3.BACK*2.4,tip+Vector3.BACK*1.38,0.47,0.33,violet,7)
				for j in 4:
					_drum(tip+Vector3.DOWN*j*1.98,2.06,0.69,crystal if j%2 else violet)
		1:
			_dish(Vector3(-7.3,0,-1),1.81)
			_dish(Vector3(8.8,0,2.18),0.84)
			for i in 4:
				box(Vector3(9.4,1.7,-8.6+i*2.17),Vector3(10,3.54,1.87),_dark)
				box(Vector3(9.4,3.64,-8.6+i*2.17),Vector3(9.9,0.17,0.34),violet)
		2:
			for i in 11:
				var h := 12.0+15.0*(0.5+0.5*cos(3.2*i))
				var r := 2.45+0.92*sin(i*1.33)
				var top := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/11)*10.6+Vector3.UP*h
				var lens := azure if i%2 else violet
				dome(top,Vector3(r,r*0.58,r),crystal)
				_drum(top-Vector3.UP*0.51,r*0.95,0.51,lens)
				for k in 6:
					var arm := top+Vector3.RIGHT.rotated(Vector3.UP,TAU*k/6)*r*0.79
					var joint := arm+Vector3.DOWN*(2.71+0.61*sin(i+2*k))
					_shoot(arm,joint,0.113,0.078,lens,4)
					_shoot(joint,joint+Vector3(0.65*cos(i+k),-r*1.42,0.67),0.075,0.024,lens,4)
				_shoot(top,Vector3(top.x,0,top.z),0.14,0.21,plate,5)
		3:
			for i in 4:
				var base := Vector3((i-1.5)*8.66,0,-2.14)
				var h := 20.48+10.5*sin(PI*i/3.0)
				_drum(base+Vector3.UP*h*0.5,2.71,h,_black)
				for j in 13:
					var p := base+Vector3.UP*h*(j+1)/14
					_drum(p,3.74,0.95,_body if j%2 else violet)
				_drum(base+Vector3.UP*h,4.02,1.86,plate)
				_shoot(base+Vector3.UP*h,base+Vector3.UP*(h+6.32),1.41,0.22,azure)
			box(Vector3(0,6.1,7.4),Vector3(28.0,12.41,6.3),plate)
			for i in 9:
				box(Vector3((i-4)*3.1,9.91,10.6),Vector3(2.62,1.16,0.24),azure)
		4:
			for i in 15:
				var dir := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/15.0)
				var height := 9+16*pow(cos(i*1.61),2.0)
				var tip := dir*13.4+Vector3.UP*height
				_shoot(dir*8.46,tip,3.23,0.12,plate if i%2 else _dark,5)
			_shoot(Vector3.ZERO,Vector3.UP*26,8.6,2.95,crystal,6)
			_drum(Vector3.UP*34.8,0.35,20,_body)
			var red := _light(Color("ff3526"))
			for i in 8:
				box(Vector3(i*1.27+0.59,42.33-0.09*i,0.71*sin(i*0.95)),Vector3(1.38,4.27-i*0.25,0.41),red,Vector3(0,-0.43*cos(i*0.95),0))
		5:
			for i in range(-10,11):
				var origin := Vector3(i*1.88,0,-1.7+0.081*i*i)
				var h := 10.1+20.0*cos(i*0.14)+7.3*absf(sin(i*0.72))
				_drum(origin+Vector3.UP*h*0.5,0.86,h,_body)
				_drum(origin+Vector3.UP*h,1.12,2.3,plate,Vector3.ZERO,1.33)
				_drum(origin+Vector3.UP*(h+1.06),1.5,0.33,azure)
				box(origin+Vector3(0,h*0.47,0.85),Vector3(0.52,h*0.8,0.22),violet if i%3==0 else azure)
			for j in 4:
				_drum(Vector3.UP*(0.54+j*0.86),14.7-j*2.21,1.24,_paint if j%2 else _dark)
