extends Node3D
## Ground cover follows the same terrain samples as the vehicle. Build
## compact tiles once. Per-vertex gusts and wake deformation run on the GPU.
const FOLIAGE := preload("res://scripts/visual/frontier_foliage.gdshader")
const ATLAS := preload("res://assets/textures/openai/flora.png")
const TILE := 20
const MAX_VIEW := [64.0,126.0,188.0]
const HEIGHT := [1.01,1.25,0.89,0.95,1.33,1.06]
# The seed rows leave gutters, especially below the second and third stems.
const WINDOWS := [Vector4(0.004,0.032,0.493,0.337),Vector4(0.509,0.044,0.994,0.337),
	Vector4(0.005,0.355,0.492,0.655),Vector4(0.505,0.354,0.993,0.654),
	Vector4(0.008,0.671,0.493,0.972),Vector4(0.508,0.670,0.993,0.971)]
var coat := ShaderMaterial.new()
var _tier := -1
var _tiles: Array[MultiMeshInstance3D] = []
var amount := 0


# Two curved fans with a real bend and a second offset basal clump.
func _fronds() -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for plane in 3:
		var az:=2.17*plane
		var forward:=Vector3(cos(az),0,sin(az))
		var side:=Vector3.UP.cross(forward)
		var radius:=1.0 if plane==0 else 0.81 if plane==1 else 0.47
		var root:=forward*(-0.19 if plane<2 else 1.07)
		# Tilt the fan and face both directions. The normal stays upward
		# so lighting cannot flip inside-out as the camera passes the plant.
		for column in 2:
			for corner: int in [0,1,2,1,3,2]:
				var x:=0.5*(column+corner%2)
				var up:=1.0 if corner>1 else 0.0
				var crown:=1.0-absf(0.5-x)*0.20
				var p:=side*((x-0.5)*1.99)+Vector3.UP*(-0.18+up*crown*1.17)
				p+=forward*(up*0.24+absf(0.5-x)*0.49)
				st.set_normal((Vector3.UP+side*((x-0.5)*0.53)).normalized())
				st.set_uv(Vector2(x,up))
				st.add_vertex(root+p*radius)
	st.index()
	return st.commit()


func _patch(mesh: ArrayMesh, transforms: Array[Transform3D]) -> void:
	if transforms.is_empty():
		return
	var plants:=MultiMesh.new()
	plants.transform_format=MultiMesh.TRANSFORM_3D
	plants.mesh=mesh
	plants.instance_count=transforms.size()
	for i in transforms.size():
		plants.set_instance_transform(i,transforms[i])
	var cluster:=MultiMeshInstance3D.new()
	cluster.multimesh=plants
	cluster.material_override=coat
	cluster.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cluster.visibility_range_end_margin=18
	cluster.extra_cull_margin=1.6
	add_child(cluster)
	_tiles.append(cluster)
	amount+=transforms.size()


func setup(region: int, seed_value: int, points: PackedVector3Array, normals: PackedVector3Array, cover: PackedColorArray, row: int, channels: PackedVector2Array) -> void:
	coat.shader=FOLIAGE
	coat.set_shader_parameter("leaves",ATLAS)
	coat.set_shader_parameter("window",WINDOWS[region])
	coat.set_shader_parameter("region",region)
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_value+2791
	var mesh:=_fronds()
	var height: float=HEIGHT[region]
	var sparsity: float=[0.78,0.93,0.61,0.64,1.16,0.71][region]
	var rows:=PackedFloat32Array()
	rows.resize(row)
	for x in row:
		rows[x]=sin(points[x].x*0.053+region*0.73)
	# One sample every six metres, jittered on the local tangent plane.
	# Two spatial frequencies form drifts with distinct areas of open ground.
	for z in range(0,row-1,TILE):
		for x in range(0,row-1,TILE):
			var items: Array[Transform3D]=[]
			for j in range(z,mini(z+TILE,row-1)):
				var cross_band:=cos(points[j*row].z*0.041-region)
				for k in range(x,mini(x+TILE,row-1)):
					var i:=j*row+k
					var p:=points[i]
					if maxf(absf(p.x),absf(p.z))>989 or cover[i].g>0.78 or cover[i].b>0.33:
						continue
					if region in [1,2,5] and p.y<0.24:
						continue
					if not channels.is_empty() and (channels[i].length_squared()>0.05 or cover[i].a>0.12):
						continue
					var variation:=sin(p.x*0.119+p.z*0.085)+sin(p.z*0.173-0.039*p.x)
					var growth:=smoothstep(-1.46,1.74,variation*0.55+cross_band+rows[k])
					if rng.randf()>sparsity*(0.11+0.69*growth):
						continue
					var up:=normals[i]
					var spread:=Vector3(rng.randf_range(-2.87,2.87),0,rng.randf_range(-2.87,2.87))
					p+=spread.slide(up)-up*0.05
					var spin:=Basis(Vector3.UP,rng.randf()*TAU)
					var pivot:=Basis(Quaternion(Vector3.UP,up))*spin
					var scale_y:=height*(0.43+0.74*growth)*rng.randf_range(0.65,1.6)
					var wide:=scale_y*rng.randf_range(1.05,1.66)
					items.append(Transform3D(pivot*Basis.from_scale(Vector3(wide,scale_y,wide)),p))
			_patch(mesh,items)
	set_level(1)


func set_level(level: int) -> void:
	if level==_tier:
		return
	_tier=clampi(level,0,2)
	var limit: float=MAX_VIEW[_tier]
	coat.set_shader_parameter("reach",limit)
	for cluster in _tiles:
		cluster.visibility_range_end=limit+25.0
