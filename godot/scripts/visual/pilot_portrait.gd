extends "res://scripts/visual/garage_fabrication.gd"

## Reuse face geometry across classes. Alpha is a region index for eyelids,
## irises, jaw and brows. City faces share the opaque suit transition.
const SKIN := ["a8664a", "eab086", "49bca9", "cd593f", "b67bd6", "91c6ee"]
const DARK := Color("121c2d")
const ALLOY := Color("8193a6")
const BONE := Color("ece2c9")
const HEAD := preload("res://scripts/visual/pilot_portrait.gdshader")
# Horizontal sections in millimetres. Height, half width, front and nape.
# Keep the eye line at the cockpit anchor. Samples concentrate around the
# mouth, nose and orbits, leaving the occipital bone relatively simple.
const PROFILE := [
	Vector4(-111,8,83,-60),Vector4(-108,23,91,-35),Vector4(-101,36,95,-5),
	Vector4(-91,49,94,13),Vector4(-81,59,90,25),Vector4(-74,63,92,36),
	Vector4(-67,66,93,42),Vector4(-59,68,93,53),Vector4(-51,70,91,60),
	Vector4(-46,71,90,65),Vector4(-42,72,90,69),Vector4(-37,73,90,74),
	Vector4(-32,74,90,78),Vector4(-24,75,90,85),Vector4(-15,77,89,92),
	Vector4(-8,77,88,97),Vector4(0,77,88,102),Vector4(7,76,88,106),
	Vector4(14,76,89,108),Vector4(22,76,91,109),Vector4(30,77,90,110),
	Vector4(44,79,89,110),Vector4(60,79,87,108),Vector4(74,76,83,104),
	Vector4(87,69,76,99),Vector4(100,58,66,87),Vector4(110,43,51,70),
	Vector4(118,26,32,49),Vector4(122,7,5,21),Vector4(122.5,0.2,-7,8)
]
const IRIS := ["a87042","65a78e","ffbd46","fcad34","fdeab1","31cedd"]
var _index := 0
var _skin: Color
static var _faces := {}
static var _balls := {}
var _small := false


static func install(holder: Node3D, species: int, visor: bool, trim: Color, offset: float, compact := false) -> MeshInstance3D:
	var choice := clampi(species, 0, SKIN.size() - 1)
	var key := choice + (10 if visor or compact else 0)
	if not _faces.has(key):
		var face := new()
		face._small = visor or compact
		face._model(choice)
		_faces[key] = face._tool.commit()
	var mesh := MeshInstance3D.new()
	mesh.name = "Headset"
	mesh.mesh = _faces[key]
	mesh.scale = Vector3.ONE*1.44 if visor else Vector3(1.08,1.04,1.04)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = HEAD
	material.set_shader_parameter("tint", trim)
	material.set_shader_parameter("skin",Color(SKIN[choice]))
	material.set_shader_parameter("species",choice)
	material.set_shader_parameter("phase", offset + 0.67 * choice)
	material.set_shader_parameter("onboard", visor)
	mesh.material_override = material
	holder.add_child(mesh)
	return mesh


static func animate(holder: Node3D, active: bool) -> void:
	var head := holder.get_node_or_null("Helmet/Headset") as MeshInstance3D
	if head:
		(head.material_override as ShaderMaterial).set_shader_parameter("active", active)


func _oval(pos: Vector3, radii: Vector3, col: Color, angles := Vector3.ZERO) -> void:
	var slices := 6 if _small else 14
	if not _balls.has(slices):
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 2.0
		ball.radial_segments = slices
		ball.rings = 2 if _small else 5
		_balls[slices] = ball.get_mesh_arrays()
	_append(_balls[slices], pos, col, angles, radii)


func _model(index: int) -> void:
	_index = index
	_skin = Color(SKIN[index])
	_skull()
	_oval(Vector3(0,-0.089,0.016),Vector3(0.047,0.057,0.052),_skin.darkened(0.25))
	_lips()
	for side: float in [-1,1]:
		_eye(side)
		_headset(side)
		if index<2:
			_oval(Vector3(side*0.0085,-0.043,-0.101),Vector3(0.0040,0.0024,0.0036),Color("422225"),Vector3(0.20,0,-0.22*side))
		else:
			_crest(side)
	if index<2: _hair()
	if index==4: _eye(0.0)
	if _small: _harness()


# One indexed surface. Clockwise quads follow each open or wrapped row.
func _sample(p: Vector3,n: Vector3,col: Color,coord: Vector2,step: int,stitch: bool) -> void:
	_tool.set_color(col)
	_tool.set_normal(n.normalized())
	_tool.set_uv(coord)
	_tool.add_vertex(p*0.001)
	if stitch:
		var b := _count-step
		for k: int in [b-1,b,_count,b-1,_count,_count-1]: _tool.add_index(k)
	_count+=1


static func _bell(a: float,b: float) -> float:
	return exp(-a*a-b*b)


func _skull() -> void:
	var slices := 20 if _small else 64
	var stride := 2 if _small else 1
	var grid := PackedVector3Array()
	var colors := PackedColorArray()
	for row in range(0,PROFILE.size(),stride):
		var r: Vector4 = PROFILE[row]
		var y := r.x
		var chin := 1.0-smoothstep(-95.0,-12.0,y)
		var width := r.y*(1.0+chin*(-0.12 if _index==1 else 0.14 if _index==3 else 0.0))
		for i in slices:
			var u := TAU*i/slices
			var a := u-0.49*sin(u)
			var x := sin(a)*width
			var c := cos(a)
			var z := (r.w-r.z)*0.5-(r.w+r.z)*0.5*c*(1.0+0.29*sin(a)*sin(a))
			var skin := _skin.darkened(0.24*chin*maxf(0.0,-c))
			if c>0.0:
				var dx := absf(x)
				var cheek := _bell((dx-42.0)/23.0,(y+17.0)/18.0)
				var socket := _bell((dx-32.0)/19.0,(y-6.0)/12.0)
				var brow := _bell((dx-30.0)/26.0,(y-20.0)/9.0)
				var bridge := _bell(dx/9.3,(y+16.0)/34.0)
				var tip := _bell(dx/10.5,(y+34.0)/8.6)
				var wing := _bell((dx-11.0)/6.7,(y+40.0)/5.8)
				var lip := _bell(dx/24.0,(y+63.0)/15.0)
				var nose := (14.8*bridge+15.2*tip+13.2*wing)*(1.0 if _index<2 else 0.36)
				var fold := _bell((dx-23.0+0.42*(y+60.0))/4.1,(y+57.0)/13.5)
				var philtrum := _bell(dx/3.5,(y+52.0)/9.0)
				var relief := nose-6.1*socket+6.6*cheek+5.4*brow+2.9*lip-1.42*fold-1.13*philtrum
				z -= relief*smoothstep(0.0,0.36,c)
				skin = skin.lerp(Color("bd4642"),cheek*(0.14 if _index<2 else 0.04))
				skin = skin.darkened(0.49*socket+0.27*_bell(dx/18.0,(y+46.0)/4.3)+0.05*lip+0.078*fold)
				if _index==0:
					# Short, contoured beard, following the lower jaw and philtrum.
					var beard := smoothstep(0.0,11.0,-y-77.0+maxf(0,dx-12)*0.92)
					var moustache := _bell((dx-13)/14.0,(y+54-0.29*dx)/6.7)
					skin = skin.lerp(Color("271c1c"),0.89*maxf(beard,moustache*0.68))
			grid.append(Vector3(x,y,z))
			colors.append(skin)
	# Tangents taken on the sculpt, shared at the seam.
	var rows := ceili(float(grid.size())/slices)
	for row in rows:
		for i in slices+1:
			var u := i%slices
			var k := row*slices+u
			var dx := grid[row*slices+(u+1)%slices]-grid[row*slices+posmod(u-1,slices)]
			var dy := grid[mini(row+1,rows-1)*slices+u]-grid[maxi(row-1,0)*slices+u]
			_sample(grid[k],dy.cross(dx),colors[k],Vector2(float(i)/slices,0),slices+1,row>0 and i>0)

	# Close the two end rings so low cockpit views cannot see through the chin.
	var top := _count-slices-1
	for i in range(1,slices-1):
		for k: int in [0,i+1,i,top,top+i,top+i+1]: _tool.add_index(k)


func _eye(side: float) -> void:
	var human := _index<2
	var third := is_zero_approx(side)
	var radius := 13.9 if human else (12.8 if third else 20.0)
	var steps := 8 if _small else 20
	var height := 4.9 if human else 9.0
	var center := side*(31.0 if human else 33.0)
	var slices := 4 if _small else 8
	# Eyelids, cornea and pupil share this curved, almond-shaped aperture.
	# Signed UVs are the distance from the iris centre in units of eye radius.
	for row in slices+1:
		var v := (2.0*row/slices-1.0)*1.58
		for i in steps+1:
			var u := 2.0*i/steps-1.0
			var arc := pow(maxf(0.001,1.0-u*u),0.73)
			var x := center+radius*u
			var y := (50.0 if third else 5.0)+u*side*(2.1 if human else 5.2)+(v+0.08)*height*arc
			var z := -91.5 if third else -86.7+side*u*(3.7 if human else 5.4)
			z += 0.88*v*v*arc-3.1*arc
			var normal := Vector3((x-center)/21.0+side*0.19,v*0.3,-1)
			var uv := Vector2(u,(v+0.08)*arc)
			_sample(Vector3(x,y,z),normal,Color(Color(IRIS[_index]),0.55 if human else 0.61),uv,steps+1,row>0 and i>0)
	if third: return
	var dark := Color("261d21") if _index==0 else Color("603227") if human else _skin.darkened(0.62)
	for row in 2:
		for i in steps+1:
			var u := float(i)/steps
			var t := u if side>0 else 1.0-u
			var x := side*(11.2+t*(42.0 if human else 46.0))
			var y := (17.1 if human else 24.0)+5.5*sin(t*PI*0.83)+t*2.7
			y += (row-0.5)*(7.7 if _index==0 else 5.8)*(1.0-t*t)*smoothstep(-0.02,0.15,t)+0.42*row
			var z := -97.0+10.8*t*t
			_sample(Vector3(x,y,z),Vector3(x/150.0,0,-1),Color(dark,0.42),Vector2(t,row),steps+1,row>0 and i>0)


func _lips() -> void:
	var steps := 8 if _small else 22
	var flush := _skin.lerp(Color("a43a40"),0.46 if _index<2 else 0.14)
	var weights := [-0.95,-0.54,-0.10,0.06,0.52,0.88]
	for row in weights.size():
		var v: float = weights[row]
		for i in steps+1:
			var u := float(i)*2.0/steps-1.0
			var arc := 1.0-u*u
			var bow := 1.9*_bell((absf(u)-0.25)/0.19,0.0)
			var y := -66.0 + u*u*1.16-0.48*cos(u*PI*2.1)+v*arc*((5.8 if _index==0 else 6.8)+bow)
			var z := -96.6+u*u*5.2-(1.0-absf(v))*arc*2.7
			var color := flush.lightened(0.14) if row<2 else (Color("361b1f") if row<=3 else flush.darkened(0.14))
			_sample(Vector3(u*25,y,z),Vector3(u*0.40,v*0.72,-1),Color(color,0.30),Vector2(u,v),steps+1,row>0 and i>0)


# Swept, tapered sections for locks, horn sheaths, fins and the radio boom.
# Radii are measured in the plane perpendicular to the local tangent.
func _sweep(a: Vector3,b: Vector3,c: Vector3,r: Vector2,col: Color,end := 0.035) -> void:
	var n := 5 if _small else 9
	var steps := 3 if _small else 7
	var axis := (c-a).normalized()
	var across := axis.cross(Vector3.UP if absf(axis.y)<0.92 else Vector3.FORWARD).normalized()
	for row in steps+1:
		var t := float(row)/steps
		var centre := a.bezier_interpolate(a.lerp(b,0.67),b.lerp(c,0.33),c,t)
		var tangent := (b-a).lerp(c-b,t).normalized()
		var second := across.cross(tangent).normalized()
		var first := tangent.cross(second).normalized()
		var scale := lerpf(1.0,end,t*t)
		for j in n+1:
			var angle := TAU*j/n
			var spoke := cos(angle)*first*r.x+sin(angle)*second*r.y
			var normal := cos(angle)*first*r.y+sin(angle)*second*r.x+tangent*t*0.2*r.x
			_sample(centre+spoke*scale,normal,col,Vector2(float(j)/n,t),n+1,row>0 and j>0)


func _hair() -> void:
	var auburn := _index==1
	var base := Color("6c2919") if auburn else Color("21191b")
	var n := 14 if _small else 48
	var steps := 6 if _small else 14
	for row in steps+1:
		var v := float(row)/steps
		for i in n+1:
			var u := float(i)/n
			var a := TAU*u
			var front := smoothstep(0.08,0.77,cos(a))
			var rim := lerpf(1.81+0.83*maxf(0.0,-cos(a)),1.16+0.04*sin(3.0*a),front)
			var arc := rim*(1.0-v)+0.001
			var crown := maxf(0.0,cos(arc))
			var p := Vector3(85.0*sin(arc)*sin(a)*(1.0+0.12*crown),21.0+112.0*cos(arc),10.0-109.0*sin(arc)*cos(a)*(1.0+0.28*sin(a)*sin(a)+0.09*crown))
			var normal := Vector3(p.x,p.y-21.0,p.z-10.0)
			_sample(p,normal,Color(base,0.83),Vector2(u*5.0,v),n+1,row>0 and i>0)
	var locks := 4 if _small else 14
	for j in locks:
		var u := 2.0*j/(locks-1)-1.0
		var x := u*58.0
		var gust := sin(7.5*u+0.4)*4.0
		var a := Vector3(x,66-11.0*u*u+u*6,-68+31*u*u)
		var b := Vector3(x+44.0+gust,181.0-51*u*u+10*u+gust,-131+36*u*u)
		var c := Vector3(x*0.87-23,97-44*u*u,67.0)
		if auburn:
			a=Vector3(x,65.0-10*u*u,-70+35*u*u)
			b=Vector3(x-51+gust,162.0-43*u*u-17*u+gust,-135+42*u*u)
			c=Vector3(x*0.66+23,106-24*u*u,76.0)
		_sweep(a,b,c,Vector2(14 if _small else 11.0+gust*0.34,8.5),Color(base.lightened(0.012*posmod(j*7,4)),0.83))
	if not _small:
		for j in 4:
			var dir := 1 if auburn else -1
			var a := Vector3(-dir*21,97+j*4,-47)
			var b := Vector3(dir*(20+j*11),76+j*8,-140+j*8)
			var c := Vector3(dir*(64+j*3),40+j*7,-66+j*7)
			_sweep(a,b,c,Vector2(7.3,7.8),Color(base.lightened(0.017*j),0.83))
	if auburn:
		_oval(Vector3(0,0.069,0.108),Vector3(0.047,0.045,0.052),Color(base,0.83))
		for side: float in [-1,1]:
			_sweep(Vector3(49*side,65,-32),Vector3(86*side,17,-68),Vector3(61*side,-34,-43),Vector2(10,9),Color(base,0.83))


func _crest(side: float) -> void:
	match _index:
		2: # Veyri. The leading edge is thicker than the fin.
			for i in 3:
				_sweep(Vector3(54*side,58-i*13,14+i*18),Vector3(90*side,100-i*15,52+i*12),Vector3((134-i*9)*side,129-i*26,137+i*17),Vector2(12,23-i*2),_skin.lightened(i*0.11))
		3: # Korr. Antlers and projecting canines.
			_sweep(Vector3(45*side,77,0),Vector3(105*side,134,18),Vector3(88*side,179,73),Vector2(25,27),BONE)
			_sweep(Vector3(32*side,-71,-85),Vector3(35*side,-56,-101),Vector3(32*side,-34,-104),Vector2(7,8),BONE)
		4: # Orris. Folded sensory lobes, swept clear of the median eye.
			for i in 3:
				var root := Vector3(side*(18+i*19),89-i*12,2+i*5)
				_sweep(root,root+Vector3(side*13,108-i*22,33),root+Vector3(4*side,35,111),Vector2(17,26),_skin.lightened(i*0.10))
		5: # Sélène. Flexible feelers over the temple.
			var tip := Vector3(side*97,174,17)
			_sweep(Vector3(58*side,72,-14),Vector3(71*side,157,-15),tip,Vector2(5,6),ALLOY,0.5)
			_oval(tip*0.001,Vector3(0.012,0.016,0.012),Color("ffc94c"))


func _headset(side: float) -> void:
	var turn := Vector3(0,0,PI*0.5)
	var at := Vector3(side*0.078,-0.005,0.006)
	for i in 3:
		piston(at+Vector3.RIGHT*side*i*0.009,0.033-i*0.005,0.013,[DARK,ALLOY,Color(Color.WHITE,0.1)][i],turn)
	if not _small:
		piston(at+Vector3.RIGHT*side*0.025,0.019,0.004,DARK,turn)
		for j in 3:
			box(at+Vector3(side*0.027,0.006*(j-1),0),Vector3(0.002,0.002,0.023-j*0.004),ALLOY)
	if side<0:
		_sweep(Vector3(-94,-18,-7),Vector3(-92,-48,-100),Vector3(-42,-68,-110),Vector2(2.4,2.4),DARK,1.0)
		_oval(Vector3(-0.041,-0.068,-0.11),Vector3(0.011,0.0056,0.0065),ALLOY)


func _harness() -> void:
	# The external cockpit proxy includes shoulders and a pair of stick grips.
	box(Vector3(0,-0.232,0),Vector3(0.29,0.202,0.18),DARK)
	for side: float in [-1,1]:
		_oval(Vector3(side*0.131,-0.205,0.018),Vector3(0.081,0.093,0.104),Color(Color.WHITE,0.1))
		box(Vector3(side*0.086,-0.232,-0.094),Vector3(0.032,0.207,0.016),BONE,Vector3(0,0,-side*0.27))
		piston(Vector3(side*0.145,-0.195,-0.09),0.048,0.194,DARK,Vector3(1.31,0,0))
		_oval(Vector3(side*0.145,-0.185,-0.184),Vector3(0.051,0.043,0.063),ALLOY)
		piston(Vector3(side*0.145,-0.212,-0.197),0.018,0.12,DARK)
