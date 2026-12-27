extends RefCounted
## Indexed sweeps for the hands, control sticks and structural frame.
## Tangents follow each thumb/finger so the fabric wraps around the grip.
const LEATHER := Color("637285")
const RUBBER := Color("303840")
const METAL := Color("8ba3ae")
const WEAVE := 1.0
const GRIP := 0.66
const SOLID := 0.25
const FABRIC := preload("res://assets/textures/openai/flightdeck.png")
const PANEL := preload("res://scripts/visual/flightdeck.gdshader")

var _mesh := SurfaceTool.new()
var _count := 0


func _init() -> void:
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)


static func finish(kind: int, tint: Color, panel_scale := 1.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = PANEL
	mat.set_shader_parameter("atlas",FABRIC)
	mat.set_shader_parameter("kind",kind)
	mat.set_shader_parameter("trim",tint)
	mat.set_shader_parameter("repeat_x",panel_scale)
	return mat


# Control points hold local XYZ and radius. Side axis perpendicular to the
# curve stays stable across the knuckles instead of flipping at the tips.
func sweep(path: Array[Vector4], axis: Vector3, tint: Color, coat: float, segments: int, aspect := 1.0) -> void:
	var first := _count
	var travel := 0.0
	var previous := Vector3.ZERO
	for j in path.size():
		var v := path[j]
		var point := Vector3(v.x,v.y,v.z)
		var chord := path[mini(j+1,path.size()-1)]-path[maxi(0,j-1)]
		var z := Vector3(chord.x,chord.y,chord.z).normalized()
		var y := z.cross(axis).normalized()
		var x := y.cross(z)
		if j>0:
			travel += point.distance_to(previous)
		previous = point
		for i in segments+1:
			var a := TAU*float(i)/segments
			var edge := x*aspect*cos(a)+y*sin(a)
			var n := (x*(cos(a)/aspect)+y*sin(a)).normalized()
			if j==0 or j+1==path.size():
				n = n.lerp(-z if j==0 else z,0.42).normalized()
			_mesh.set_color(Color(tint,coat))
			_mesh.set_normal(n)
			_mesh.set_uv(Vector2(float(i)/segments,travel*5.0))
			_mesh.add_vertex(point+edge*v.w)
			if i>0 and j>0:
				var p := _count-segments-2
				for k: int in [p,p+segments+1,p+1,p+1,p+segments+1,_count]:
					_mesh.add_index(k)
			_count += 1
	var end := _count-segments-1
	for i in range(1,segments-1):
		for k: int in [first,first+i,first+i+1,end,end+i+1,end+i]:
			_mesh.add_index(k)


func grip(side: float, fabric: Color, accent: Color) -> ArrayMesh:
	# Hand heels sit behind the stick. The thumb curls towards the top
	# switch while each of the other four digits closes over the front.
	sweep([Vector4(0,-0.177,-0.030,0.046),Vector4(0,-0.118,-0.021,0.04),
		Vector4(0,0.062,-0.021,0.037),Vector4(0,0.081,-0.013,0.052),
		Vector4(0,0.102,-0.007,0.049),Vector4(0,0.109,-0.003,0.04)],Vector3.RIGHT,RUBBER,GRIP,12)
	sweep([Vector4(0,0.083,0.031,0.022),Vector4(0,0.091,0.047,0.019),
		Vector4(0,0.094,0.050,0.015)],Vector3.RIGHT,accent,SOLID,10)
	sweep([Vector4(side*0.19,-0.207,0.289,0.088),Vector4(side*0.131,-0.153,0.207,0.086),
		Vector4(side*0.092,-0.105,0.155,0.069),Vector4(side*0.074,-0.095,0.145,0.074),
		Vector4(side*0.045,-0.058,0.089,0.060)],Vector3.RIGHT,fabric,WEAVE,12)
	for i in 3:
		var v := Vector4(0.06*side,-0.077,0.111,0.065)+Vector4(0.008*side,-0.010,0.014,0.003)*float(i)
		sweep([v-Vector4(0.004*side,-0.004,0.006,0.0007),v+Vector4(0.004*side,-0.004,0.006,0.0007)],
			Vector3.RIGHT,[RUBBER,accent,METAL][i],SOLID,10)
	sweep([Vector4(side*0.047,-0.074,0.105,0.046),Vector4(side*0.027,-0.039,0.057,0.056),
		Vector4(side*0.017,0.013,0.033,0.065),Vector4(side*0.018,0.049,0.024,0.054),
		Vector4(side*0.021,0.061,0.021,0.039)],Vector3.RIGHT,LEATHER,GRIP,12,0.95)
	# Impact guard covers the back of the hand. Two narrow seams hold the pad.
	sweep([Vector4(side*0.035,-0.042,0.095,0.027),Vector4(side*0.03,-0.025,0.094,0.037),
		Vector4(side*0.026,0.022,0.09,0.039),Vector4(side*0.028,0.034,0.081,0.029)],
		Vector3.RIGHT,fabric.lightened(0.19),WEAVE,10,1.08)
	for j in 3:
		var h := 0.012-0.017*j
		sweep([Vector4(side*0.001,h+0.006,0.122,0.004),Vector4(side*0.026,h,0.134,0.005),
			Vector4(side*0.056,h+0.006,0.121,0.004)],Vector3.UP,accent,SOLID,5)
	sweep([Vector4(-side*0.017,-0.020,0.064,0.03),Vector4(-side*0.046,0.016,0.046,0.027),
		Vector4(-side*0.054,0.046,0.032,0.022),Vector4(-side*0.036,0.071,0.043,0.019),
		Vector4(-side*0.023,0.075,0.048,0.014)],Vector3.BACK,LEATHER,GRIP,9)
	for i in 4:
		var h := 0.052-i*0.029
		var r := 0.0151-0.001*i
		var shift := 0.002*i
		sweep([Vector4(side*0.044,h,0.048,r),Vector4(side*0.066,h,0.023,r),
			Vector4(side*(0.058-shift),h,-0.027,r),Vector4(side*0.044,h-0.003,-0.058,r),
			Vector4(side*0.007,h-0.005,-0.068,r),Vector4(-side*0.019,h-0.006,-0.058,r*0.81)],
			Vector3.UP,LEATHER,GRIP,7)
		sweep([Vector4(side*0.061,h,0.054,0.009),Vector4(side*0.074,h,0.028,0.012),
			Vector4(side*0.076,h,0.014,0.010)],Vector3.UP,METAL if i>0 else accent,SOLID,6)
	return _mesh.commit()
