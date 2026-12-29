extends "res://scripts/visual/garage_fabrication.gd"

## Reuse face geometry across classes. Alpha is a region index for eyelids,
## irises, jaw and brows. City faces share the opaque suit transition.
const SKIN := ["a56e58", "d69e81", "628887", "a45949", "a27b96", "8c9fb4"]
const DARK := Color("1c2125",0.17)
const ALLOY := Color("88949c",0.22)
const BONE := Color("cbb693",0.74)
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
const IRIS := ["815539","718878","c3904a","cf914c","c9a260","92b3c5"]
var _index := 0
var _skin: Color
static var _faces := {}
static var _balls := {}
var _small := false
var _close := false


# The preview swaps just the indexed surface. Per-pilot material, speech,
# head tracking and the original city/deck LOD survive the camera change.
static func inspection(head: MeshInstance3D, enabled: bool = true) -> void:
	var material := head.material_override as ShaderMaterial
	if not material or material.shader != HEAD or material.get_shader_parameter("onboard"):
		return
	var choice := int(material.get_shader_parameter("species"))
	var compact := bool(head.get_meta("compact", false))
	head.mesh = _geometry(choice,compact and not enabled,enabled)
	material.set_shader_parameter("inspection",enabled)


static func _geometry(choice: int, small: bool, close: bool) -> ArrayMesh:
	var key := choice + (20 if close else 10 if small else 0)
	if not _faces.has(key):
		var face := new()
		face._small = small
		face._close = close
		face._model(choice)
		_faces[key] = face._tool.commit()
	return _faces[key]


static func install(holder: Node3D, species: int, visor: bool, trim: Color, offset: float, compact := false) -> MeshInstance3D:
	var choice := clampi(species, 0, SKIN.size() - 1)
	var mesh := MeshInstance3D.new()
	mesh.name = "Headset"
	mesh.mesh = _geometry(choice,visor or compact,false)
	mesh.set_meta("compact",compact)
	mesh.scale = Vector3.ONE*1.44 if visor else Vector3(1.08,1.04,1.04)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = HEAD
	material.set_shader_parameter("tint", trim)
	material.set_shader_parameter("skin",Color(SKIN[choice]))
	material.set_shader_parameter("species",choice)
	material.set_shader_parameter("phase", offset + 0.67 * choice)
	material.set_shader_parameter("onboard", visor)
	material.set_shader_parameter("inspection", false)
	material.set_shader_parameter("speech", 0.0)
	material.set_shader_parameter("rounding", 0.0)
	mesh.material_override = material
	holder.add_child(mesh)
	return mesh


static func animate(holder: Node3D, active: bool) -> void:
	var head := holder.get_node_or_null("Helmet/Headset") as MeshInstance3D
	if head:
		(head.material_override as ShaderMaterial).set_shader_parameter("active", active)


func _oval(pos: Vector3, radii: Vector3, col: Color, angles := Vector3.ZERO) -> void:
	var slices := 6 if _small else 18 if _close else 12
	if not _balls.has(slices):
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 2.0
		ball.radial_segments = slices
		ball.rings = 2 if _small else 8 if _close else 4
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
			_naris(side)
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


# The same relief function places both the skin and the eyelid margins.
# The z component of the result is reserved for local occlusion.
func _relief(x: float, y: float) -> Vector3:
	var d := absf(x)
	var human := _index < 2
	var cheek := _bell((d-43.0)/21.0,(y+18.0)/17.0)
	var buccal := _bell((d-47.0)/19.0,(y+53.0)/24.0)
	var socket := _bell((d-31.0)/19.0,(y-4.0)/12.6)
	var brow := _bell((d-27.0)/23.0,(y-18.0-0.09*d)/7.6)
	var root := _bell(d/13.8,(y+3.0)/27.0)
	var bridge := _bell(d/(9.4-0.04*y),(y+21.0)/24.0)
	var tip := _bell(d/10.2,(y+34.0)/9.3)
	var wing := _bell((d-12.0)/6.7,(y+38.5)/6.6)
	var septum := _bell(d/3.8,(y+43.5)/5.6)
	var nasal_fold := _bell((d-17.8+0.22*(y+39.0))/2.7,(y+38.0)/6.8)
	var nose := 7.6*root+14.2*bridge+17.6*tip+14.6*wing+6.6*septum-2.4*nasal_fold
	nose *= 1.0 if _index==0 else 0.91 if _index==1 else 0.49
	var fold := _bell((d-24.3+0.45*(y+58.0))/3.3,(y+56.0)/14.5)
	var lip := _bell(d/22.0,(y+62.0)/15.0)
	var channel := _bell(d/3.4,(y+52.0)/7.8)
	var chin := _bell(d/19.0,(y+94.0)/9.0)
	var furrow := _bell(d/17.0,(y+79.0)/4.2)
	var z := nose+6.6*cheek-3.1*buccal-7.3*socket+6.3*brow
	z += 3.0*lip-1.42*fold-1.6*channel+2.7*chin-2.4*furrow
	var shadow := 0.35*socket+0.094*buccal+0.10*fold+0.14*furrow
	shadow += 0.15*nasal_fold+0.25*_bell(d/16.0,(y+45.5)/4.1)
	var blush := 0.15*cheek+0.11*tip+0.09*wing if human else 0.0
	return Vector3(z,blush,shadow)


func _skull() -> void:
	var slices := 20 if _small else 120 if _close else 64
	var stride := 2 if _small else 1
	var grid := PackedVector3Array()
	var colors := PackedColorArray()
	# Interpolate section radii through the facial features in close-up.
	var sections: Array[Vector4] = []
	for row in range(0,PROFILE.size(),stride):
		var p: Vector4 = PROFILE[row]
		sections.append(p)
		if _close and row>0 and row<PROFILE.size()-2:
			var prev: Vector4 = PROFILE[row-1]
			var next: Vector4 = PROFILE[row+1]
			var after: Vector4 = PROFILE[row+2]
			for j in 2:
				var t := float(j+1)/3.0
				sections.append(p.lerp(next,t)+t*(1.0-t)*0.5*((p-prev-next+p)*(1.0-t)+(next-p-after+next)*t))
	for r in sections:
		var y := r.x
		var chin := 1.0-smoothstep(-95.0,-12.0,y)
		var width := r.y*(1.0+chin*(-0.106 if _index==1 else 0.14 if _index==3 else 0.0))
		width *= 1.0-0.035*_bell((y+46.0)/20.0,0.0)
		for i in slices:
			var u := TAU*i/slices
			var a := u-0.49*sin(u)
			var x := sin(a)*width
			var c := cos(a)
			var z := (r.w-r.z)*0.5-(r.w+r.z)*0.5*c*(1.0+0.238*sin(a)*sin(a))
			var skin := _skin.darkened(0.30*chin*maxf(0.0,-c))
			if c>0.0:
				var sculpt := _relief(x,y)
				z -= sculpt.x*smoothstep(0.0,0.36,c)
				skin = skin.lerp(Color("b74343"),sculpt.y).darkened(sculpt.z)
			grid.append(Vector3(x,y,z))
			colors.append(skin)
	for row in sections.size():
		for i in slices+1:
			var u := i%slices
			var k := row*slices+u
			var dx := grid[row*slices+(u+1)%slices]-grid[row*slices+posmod(u-1,slices)]
			var dy := grid[mini(row+1,sections.size()-1)*slices+u]-grid[maxi(row-1,0)*slices+u]
			_sample(grid[k],dy.cross(dx),colors[k],Vector2(float(i)/slices,0),slices+1,row>0 and i>0)
	var top := _count-slices-1
	for i in range(1,slices-1):
		for k: int in [0,i+1,i,top,top+i,top+i+1]: _tool.add_index(k)


func _naris(side: float) -> void:
	# Concave nostril below the alar wing, with a rolled rim in close-up.
	var width := 1.0 if _index==0 else 0.91
	var n := 6 if _small else 20 if _close else 10
	var rows := 4 if _close else 2
	for row in rows+1:
		var t := maxf(0.02,float(row)/rows)
		for i in n+1:
			var angle := -side*TAU*i/n
			var x := 8.6+cos(angle)*5.0*t
			var y := -42.95+1.94*t*sin(angle)+0.13*(x-8.6)
			var z := -90.0-width*(13.9+3.9*sin(angle)*t-0.40*(x-8.6)+2.4*sin(t*PI))
			var c := Color("291515").lerp(_skin.darkened(0.15),smoothstep(0.56,0.92,t))
			var normal := Vector3(side*cos(angle)*0.42,-0.87+0.44*sin(angle),-0.66)
			_sample(Vector3(side*x,y,z),normal,c,Vector2(t,0),n+1,i>0 and row>0)


func _eye(side: float) -> void:
	var human := _index<2
	var third := is_zero_approx(side)
	var radius := 14.7 if human else 11.6 if third else 17.4
	var steps := 8 if _small else 38 if _close else 18
	var height := (4.72 if _index==0 else 5.12) if human else 7.3
	var center := side*(31.0 if human else 33.0)
	var rows := 4 if _small else 18 if _close else 8
	for row in rows+1:
		var v := 4.0*row/rows-2.0
		for i in steps+1:
			var u := 2.0*i/steps-1.0
			var arc := pow(maxf(0.002,1.0-u*u),0.73)
			var x := center+radius*u
			var y := (50.0 if third else 4.3)+u*side*(1.35 if human else 3.45)+v*height*arc
			var z := -88.0+0.00415*x*x+0.00000072*x*x*x*x-_relief(x,y).x
			var surface := -88.5+side*u*(3.45 if human else 4.5)+1.4*v*v*arc-1.5*arc
			if third:
				z = -88.2+0.005*x*x
				surface = -90.9+1.6*v*v*arc
			var join := smoothstep(0.99,2.0,absf(v)) + smoothstep(0.84,1.0,absf(u))
			var roll := _bell((absf(v)-1.21)/0.28,0.0)
			z = minf(z-0.58,lerpf(surface,z,clampf(join,0.0,1.0)))-roll*arc
			# Bury the lip of each lid in the orbit, tapering to the outer
			# canthus where the temple recedes from the cornea.
			z += 2.0*smoothstep(1.32,1.87,absf(v))*(1.0-smoothstep(0.84,1.0,absf(u)))
			var normal := Vector3(u*0.63+0.23*side,(v-0.72*signf(v)*roll)*0.32,-1.0)
			normal = normal.lerp(Vector3(0.34*side,0.08,-1.0),smoothstep(1.0,1.71,absf(v)))
			var tint := Color(Color(IRIS[_index]),0.55 if human else 0.61)
			_sample(Vector3(x,y,z),normal,tint,Vector2(u,v),steps+1,row>0 and i>0)
	if third: return
	var dark := Color("352423") if _index==0 else Color("573827") if human else _skin.darkened(0.52)
	var brow_rows := 4 if _close else 1
	for row in brow_rows+1:
		var v := float(row)/brow_rows
		for i in steps+1:
			var u := float(i)/steps
			var t := u if side>0 else 1.0-u
			var x := side*(11.2+t*(43.0 if human else 46.0))
			var y := (16.6 if human else 21.0)+5.0*sin(t*PI*0.89)+t*1.6-2.4*t*t*t
			y += (v-0.5)*(8.3 if _index==0 else 6.1)*(1.0-t*t)*smoothstep(-0.02,0.12,t)+0.24*v
			y += sin(t*31.0+v*1.9+side)*0.31+side*0.49
			var z := -91.1+0.00435*x*x+0.00000074*x*x*x*x-_relief(x,y).x
			_sample(Vector3(x,y,z),Vector3(x/110.0,(v-0.5)*0.32,-1),Color(dark,0.42),Vector2(t,v),steps+1,row>0 and i>0)


func _lips() -> void:
	var steps := 8 if _small else 44 if _close else 22
	var flush := _skin.lerp(Color("9a4345"),0.43 if _index<2 else 0.20)
	var rows := 5 if _small else 13 if _close else 7
	for row in rows+1:
		var v := float(row)*2.0/rows-1.0
		for i in steps+1:
			var u := float(i)*2.0/steps-1.0
			var d := absf(u)
			var arc := pow(1.0-u*u,0.86)
			var bow := 1.7*_bell((d-0.24)/0.17,0.0) if v>0 else 0.32
			var y := -65.2 + u*u*1.52-0.52*cos(u*PI*2.0)+u*0.34
			y += v*arc*((5.7 if _index==0 else 6.6)+bow)
			var roll := sin(PI*absf(v))
			var z := -97.0+u*u*5.9-arc*(0.87+2.23*roll-3.45*pow(absf(v),2.0))
			var color := flush.lerp(_skin,smoothstep(0.65,1.0,absf(v))*0.9)
			var normal := Vector3(u*0.38,signf(v)*(1.5*absf(v)-0.54)*(1.0-smoothstep(0.64,1.0,absf(v))),-1)
			_sample(Vector3(u*25.7,y,z),normal,Color(color,0.30),Vector2(u,v),steps+1,row>0 and i>0)


# Swept, tapered sections for locks, horn sheaths, fins and the radio boom.
# Radii are measured in the plane perpendicular to the local tangent.
func _sweep(a: Vector3,b: Vector3,c: Vector3,r: Vector2,col: Color,end := 0.035) -> void:
	var n := 5 if _small else 14 if _close else 8
	var steps := 3 if _small else 12 if _close else 6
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


# The hairline runs up at the temples and dips behind the ear cup. Locks
# follow the scalp, bending toward the part rather than converging radially.
func _scalp(a: float, v: float, lift: float) -> Vector3:
	var auburn := _index==1
	var front := smoothstep(0.01,0.65,cos(a))
	var shape := 1.11+0.12*absf(sin(a))+0.031*cos(6.0*a)+0.007*sin(14.0*a+0.15)
	var edge := lerpf(1.92+0.66*maxf(0.0,-cos(a)),shape,front)
	var arc := edge*(1.0-v)+0.001
	var wave := sin(v*PI)*(0.48+0.52*front)
	a += wave*(-0.55 if auburn else 0.63)
	var crown := maxf(0.0,cos(arc))
	var x := 85.8*sin(arc)*sin(a)*(1.0+0.13*crown)
	var y := 20.0+(109.4+3.0*front*(1.0-v))*cos(arc)
	var z := 10.0-109.3*sin(arc)*cos(a)*(1.0+0.235*sin(a)*sin(a)+0.065*crown)
	var p := Vector3(x,y,z)
	var normal := Vector3(x,y-20.0,z-10.0).normalized()
	return p+normal*(lift+wave*6.8)


func _hair() -> void:
	var auburn := _index==1
	var base := Color("502c20") if auburn else Color("1e191a")
	var n := 14 if _small else 78 if _close else 48
	var steps := 6 if _small else 22 if _close else 14
	for row in steps+1:
		var v := float(row)/steps
		for i in n+1:
			var u := float(i)/n
			var p := _scalp(TAU*u,v,0.5)
			var normal := Vector3(p.x,p.y-21.0,p.z-10.0)
			_sample(p,normal,Color(base,0.83),Vector2(u*5.0,v),n+1,row>0 and i>0)
	if not _small:
		# Tapered ribbons share the scalp's flow. Vary width, curvature
		# and root angle deterministically so variants do not pop on reload.
		var count := 228 if _close else 42
		var spans := 14 if _close else 9
		for j in count:
			var u := float(j)/count
			var seed := sin(j*291.17)
			var hair := base.lightened(0.045+0.04*sin(44.23*j))
			var strand := _close and j%4!=0
			var w := 0.0039 if strand else 0.073
			var alpha := 0.86 if strand else 0.83
			for i in spans+1:
				var t := float(i)/spans
				var v := t*(0.78+0.13*seed)-0.004+0.006*sin(j*91.0)
				var a := u*TAU+0.07*sin(5.1*t+seed)*t
				for side in 2:
					var d := a+(side-0.5)*w*(1.0-t*t)
					var height := -0.5+(5.2+1.5*seed)*sin(PI*t)+0.89*side
					if strand: height += 2.1
					var p := _scalp(d,v,height)
					var normal := Vector3(p.x,p.y-20.0,p.z-10.0)
					var uv := Vector2(u*5.0+0.016*side,t)
					_sample(p,normal,Color(hair,alpha),uv,2,i>0 and side==1)
	# A few flat strands break the contour at the temples.
	var direction := 1.0 if auburn else -1.0
	for j in (2 if _small else 7 if _close else 4):
		var a := Vector3(-direction*13,91+j*2,-52)
		var b := Vector3(direction*(18+j*8),71+j*5,-129+j*4)
		var c := Vector3(direction*(62+j*2),35+j*6,-60+j*5)
		_sweep(a,b,c,Vector2(1.64+j*0.57,1.8+j*0.68),Color(base.lightened(0.014*j),0.83))
	if auburn:
		_oval(Vector3(0,0.069,0.108),Vector3(0.047,0.045,0.052),Color(base,0.83))
		for side: float in [-1,1]:
			_sweep(Vector3(62*side,81,-54),Vector3(88*side,17,-67),Vector3(62*side,-34,-43),Vector2(6.6,5.6),Color(base,0.83))
			if _close:
				for j in 3:
					_sweep(Vector3(side*(59+j),78,-54),Vector3(side*(84+j*3),-2,-63),Vector3(side*(60+j*3),-43+j*7,-44),Vector2(0.54,0.66),Color(base.lightened(0.04*j),0.83))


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
	var at := Vector3(side*0.076,-0.006,0.006)
	var axis := Vector3.RIGHT*side
	var cushion := Color("28272a",0.185)
	piston(at,0.034,0.014,cushion,turn)
	piston(at+axis*0.009,0.0315,0.008,ALLOY,turn)
	piston(at+axis*0.014,0.0295,0.009,DARK,turn)
	if not _small:
		piston(at+axis*0.019,0.024,0.003,Color(Color.WHITE,0.1),turn)
		piston(at+axis*0.021,0.022,0.004,DARK,turn)
		for j in 4:
			box(at+axis*0.024+Vector3(0,0.005*(j-1.5),0),Vector3(0.002,0.0018,0.022),ALLOY)
		if _close:
			for j in 6:
				var d := Vector3(0,0.027*sin(j*PI/3.0),0.027*cos(j*PI/3.0))
				piston(at+d+axis*0.0186,0.00164,0.0012,ALLOY,turn)
				piston(at+d+axis*0.0192,0.00072,0.0004,DARK,turn)
			piston(at+axis*0.0217,0.021,0.0036,cushion,turn)
	if side<0:
		_sweep(Vector3(-92,-18,-7),Vector3(-92,-47,-95),Vector3(-43,-65,-108),Vector2(2.1,2.1),DARK,1.0)
		_oval(Vector3(-0.041,-0.065,-0.108),Vector3(0.011,0.0057,0.0064),cushion)
		if _close:
			piston(Vector3(-0.050,-0.064,-0.107),0.0047,0.004,ALLOY,turn)
			piston(Vector3(-0.034,-0.065,-0.108),0.0038,0.004,DARK,turn)


func _harness() -> void:
	# The external cockpit proxy includes shoulders and a pair of stick grips.
	box(Vector3(0,-0.232,0),Vector3(0.29,0.202,0.18),DARK)
	for side: float in [-1,1]:
		_oval(Vector3(side*0.131,-0.205,0.018),Vector3(0.081,0.093,0.104),Color(Color.WHITE,0.1))
		box(Vector3(side*0.086,-0.232,-0.094),Vector3(0.032,0.207,0.016),BONE,Vector3(0,0,-side*0.27))
		piston(Vector3(side*0.145,-0.195,-0.09),0.048,0.194,DARK,Vector3(1.31,0,0))
		_oval(Vector3(side*0.145,-0.185,-0.184),Vector3(0.051,0.043,0.063),ALLOY)
		piston(Vector3(side*0.145,-0.212,-0.197),0.018,0.12,DARK)
