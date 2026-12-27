extends RefCounted
## A natural arcade spans two existing obstacle footprints. Local x follows
## the lintel. Vehicles are free to enter from either mouth or the sides.
## The shelter factor is shared by the road mesh, tyres, visor and sound.
const CAVERNS := {
	"kharis": [[14,29,100,"Le Toit des Douze"],[30,61,62,"Portique de Sel"]],
	"nacre": [[13,56,52,"Grotte des méduses"],[58,59,80,"La Cathédrale"]],
	"vesper": [[51,62,90,"Nef de givre"],[46,58,44,"Sérac de l’écho"]],
	"silex": [[21,76,53,"Galerie des forges"],[38,57,60,"Salle de coulée"]],
	"oree": [[50,60,67,"La Racine creuse"],[32,54,82,"Le Toit des ruches"]],
	"ione": [[13,73,100,"Crypte de sel"],[0,72,103,"Voûte de l’écho"]],
}
const COLORS := ["ffb051","57ffd8","70bdff","ff5739","ffcb57","ca76ff"]
const ROCK := ["b65a32","2a695a","248acc","312738","583426","272046"]
const ACCENT := ["ee9562","6b9960","b9f4f7","554151","c98139","8371bc"]
const COLS := 46
const ROWS := 18
const Shapes := preload("res://scripts/visual/frontier_models.gd")

var name: String
var center: Vector2
var x_axis: Vector2
var z_axis: Vector2
var bounds: Rect2
var half: float
var width: float
var arch: int
var start: Vector3
var end: Vector3
var region: int
var _seed: float

func _init(pair: Array, rocks: PackedVector3Array, biome: int, index: int) -> void:
	start = rocks[pair[0]]
	end = rocks[pair[1]]
	var a := Vector2(start.x,start.y)
	var b := Vector2(end.x,end.y)
	half = a.distance_to(b)*0.5
	center = (a+b)*0.5
	x_axis = a.direction_to(b)
	z_axis = Vector2(-x_axis.y,x_axis.x)
	width = pair[2]
	name = pair[3]
	region = biome
	arch = index
	_seed = arch*2.7+region*1.41
	bounds = Rect2(a,b-a).abs().grow(width+16)


func point(x: float, z: float) -> Vector2:
	return center+x_axis*x+z_axis*z


func section(u: float) -> Vector2:
	var x := clampf(u,-1,1)
	var shift := width*(0.088*sin(5.3*x+_seed)+0.047*sin(12.1*x-1))*(1.0-x*x)
	var span := sqrt(maxf(0,1.0-x*x))
	var scallop := 0.912+0.042*sin(11.0*x+_seed)+0.032*cos(23.0*x+_seed)+0.022*sin(48*x)
	var rim := lerpf(start.z,end.z,x*0.5+0.5)*0.58
	return Vector2(shift,maxf(rim,width*span*scallop))


func cover(p: Vector2) -> float:
	if not bounds.has_point(p):
		return 0.0
	var delta := p-center
	var x := x_axis.dot(delta)
	if absf(x)>=half:
		return 0.0
	var slice := section(x/half)
	var margin := minf(half-absf(x),slice.y-absf(z_axis.dot(delta)-slice.x))
	return smoothstep(-1.0,12.0,margin)


func _bottom(elevation: Callable, u: float, t: float) -> Vector3:
	var slice := section(u)
	var z := slice.x+t*slice.y
	var p := point(u*half,z)
	var rise := 3.6*(1-u*u)+5.2*t*t
	var seam := 1.9*sin(7.4*u+_seed+1.35*t)+1.2*sin(31.3*u+1.82*t)+1.4*cos(t*9.0+_seed)
	return Vector3(p.x,float(elevation.call(p))+32.0+rise+seam,p.y)


func _quad(shape: Shapes, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	shape._facet(a,b,c,tint)
	shape._facet(a,c,d,tint)


func _vault(elevation: Callable, shape: Shapes) -> void:
	var dark := Color(ROCK[region]).srgb_to_linear()
	var light := Color(ACCENT[region]).srgb_to_linear()
	var last := PackedVector3Array()
	var back := PackedVector3Array()
	for i in COLS+1:
		var u := i*2.0/COLS-1
		var floor_ring := PackedVector3Array()
		var crest := PackedVector3Array()
		for j in ROWS+1:
			var t := j*2.0/ROWS-1
			var v := _bottom(elevation,u,t)
			var crown := 1.0-t*t
			var rib := 0.5+0.5*cos(u*18+_seed+sin(t*3.4))
			var y := (1.0-u*u)*(7.0+crown*15+rib*5.7)
			var upper := v+Vector3.UP*(6.3+y+shape.rng.randf_range(0.5,4))
			upper -= Vector3(z_axis.x,0,z_axis.y)*t*(2.5+sin(u*32))
			floor_ring.append(v)
			crest.append(upper)
			if i and j:
				var tint := dark.lerp(light,0.27*shape.rng.randf()+rib*0.2)
				_quad(shape,last[j-1],last[j],v,floor_ring[j-1],tint.darkened(0.55))
				_quad(shape,back[j-1],crest[j-1],upper,back[j],tint)
			if i and j in [0,ROWS]:
				# Three chipped ledges break up the two outside lips.
				var a := last[j]
				var b := v
				for k in range(1,5):
					var amount := k*0.25
					var n := Vector3(z_axis.x,0,z_axis.y)*t*float([0.0,3.8,1.5,3.3,0.0][k])
					var c := v.lerp(upper,amount)+n
					var d := last[j].lerp(back[j],amount)+n
					var face := dark.lerp(light,amount*0.86)
					if t<0:
						_quad(shape,a,b,c,d,face)
					else:
						_quad(shape,b,a,d,c,face)
					a=d
					b=c
			if j and i in [0,COLS]:
				_quad(shape,floor_ring[j-1],v,upper,crest[j-1],dark)
		last = floor_ring
		back = crest
	for side: int in [-1,1]:
		var anchor := start if side<0 else end
		var foot := Vector3(anchor.x, float(elevation.call(Vector2(anchor.x,anchor.y))), anchor.y)
		var r := anchor.z*0.74
		shape._shoot(foot-Vector3.UP*7,foot+Vector3.UP*25,r,r*0.8,dark,13)
		shape._shoot(foot+Vector3.UP*23,foot+Vector3.UP*44,r*0.79,r*1.67,dark,13)
		shape._crown(foot+Vector3.UP*43,r*1.72,r*1.15,light,4.2)
		for i in 12:
			var axis := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12)
			shape._shoot(foot+axis*r*0.83,foot+Vector3.UP*40+axis*r*1.47,r*0.145,r*0.29,dark.lerp(light,shape.rng.randf()),5)


func _strata(elevation: Callable, shape: Shapes) -> void:
	var dark := Color(ROCK[region]).srgb_to_linear()
	var light := Color(ACCENT[region]).srgb_to_linear()
	var signal_color := shape._light(Color(COLORS[region]))
	var normal := Vector3(z_axis.x,0,z_axis.y)
	var axis := Vector3(x_axis.x,0,x_axis.y)
	# Geological ridges grow along the broken top. Their roots are
	# buried in the vault, clear of the driving envelope and camera.
	for i in 39:
		var u := shape.rng.randf_range(-0.96,0.96)
		var t := shape.rng.randf_range(-0.84,0.84)
		var pos := _bottom(elevation,u,t)+Vector3.UP*5
		var height := shape.rng.randf_range(24,62)*(1.0-0.44*absf(t))
		var radius := shape.rng.randf_range(5.8,17.0)
		var tint := dark.lerp(light,shape.rng.randf_range(0,0.72))
		var crown := pos + Vector3.UP*height+axis*height*(0.39 if region==2 else 0.09)
		if region==0:
			crown.y = floorf(crown.y/9.3)*9.3
			shape._shoot(pos,crown,radius,radius*0.64,tint,10)
			shape._crown(crown,radius*0.87,radius*0.76,light,1.42)
		elif region==1:
			shape._shoot(pos,crown,radius*0.73,radius,tint,9)
			shape._crown(crown,radius*1.14,radius*0.86,light,1.9)
			shape._fronds(crown+Vector3.UP*1.7,radius*1.18,shape._metal(Color("5da744")),7,0.53)
		elif region==2:
			shape._shoot(pos,crown,radius,0.17,tint,5)
		else:
			shape._shoot(pos,crown,radius,radius*0.96,tint,6)
			shape._crown(crown,radius*0.97,radius*0.89,light,1.0)
	# Glowing teardrops, salt, crystals or thermal veins. All geometry
	# shares a single surface and a fixed seed, even during tape scrubs.
	for i in 155:
		var u := shape.rng.randf_range(-0.92,0.92)
		var side := -1.0 if i%2==0 else 1.0
		var t := side*shape.rng.randf_range(0.13,0.99)
		var v := _bottom(elevation,u,t)
		var r := shape.rng.randf_range(0.8,4.2)
		var tip := v + Vector3.DOWN*r*1.32
		var hue := dark.lerp(light,shape.rng.randf())
		if region==1:
			if i%3==0:
				var bell := tip - Vector3.UP*0.8
				shape._shoot(v+Vector3.UP*2,bell,0.31,0.12,hue,5)
				shape._crown(bell,r*0.71,r*0.19,signal_color,r*0.26)
				for strand in 4:
					var v0 := bell + Vector3.RIGHT.rotated(Vector3.UP,strand*PI*0.5)*r*0.48
					shape._shoot(v0,v0+Vector3.DOWN*(2.3+sin(i+strand))+normal*0.47,0.115,0.02,shape._light(Color("3ccab8")),3)
			else:
				shape._shoot(v+Vector3.UP*2,tip,r*0.43,r*0.08,hue,6)
		elif region==3:
			shape._shoot(v+Vector3.UP*2,tip,r,r*0.63,hue,6)
			shape._crown(tip,r*0.59,r*0.57,signal_color if i%5==1 else hue,0.15)
		else:
			shape._shoot(v+Vector3.UP*2,tip,r,r*0.033 if region==2 else r*0.43,hue,6)
			if i%6==0:
				shape._shoot(tip+Vector3.UP*1.7,tip-Vector3.UP*0.5,r*0.42,0.12,signal_color,5)


func _lights(elevation: Callable, rail: Shapes) -> void:
	var bright := rail._light(Color(COLORS[region]))
	var frame := rail._metal(Color("183747"))
	for side: int in [-1,1]:
		var previous := Vector3.ZERO
		for i in 30:
			var u := i*1.80/29.0-0.90
			var t := side*0.94
			var top := _bottom(elevation,u,t)
			var p := top - Vector3.UP*6.6
			if i:
				rail._shoot(previous,p,0.23,0.23,frame,5)
				rail._shoot(previous-Vector3.UP*0.36,p-Vector3.UP*0.36,0.195,0.195,bright,5)
			if i%2==0 or i==29:
				rail._shoot(top+Vector3.UP*2,p,0.46,0.26,frame)
				rail._drum(p,1.13,1.7,frame)
				rail._drum(p-Vector3.UP*0.9,0.96,0.47,bright)
			previous = p


func mount(elevation: Callable, parent: Node3D, stone: Material, trim: Material) -> void:
	var shape := Shapes.new()
	shape.rng.seed = 98752 + arch*239 + region*41
	_vault(elevation,shape)
	_strata(elevation,shape)
	var rail := Shapes.new()
	_lights(elevation,rail)
	var shell := MeshInstance3D.new()
	shell.name = "Vault%d"%arch
	shell.mesh = shape._tool.commit()
	shell.material_override = stone
	parent.add_child(shell)
	var glow := MeshInstance3D.new()
	glow.name = "Cable"
	glow.mesh = rail._tool.commit()
	glow.material_override = trim
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.visibility_range_end = 545.0
	glow.visibility_range_end_margin = 42.0
	shell.add_child(glow)
