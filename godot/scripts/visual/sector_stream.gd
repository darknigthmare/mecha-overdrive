extends Node3D
## A small independent cache for the near-field layer. Terrain, landmarks,
## deck geometry, collision and the original prairie never enter this queue.
const Course := preload("res://scripts/world/frontier_course.gd")
const STEP := 72.0
const CAP := [0,16,24]
const LIMIT := [0,12,19]
const TINT := [Color("c08250"),Color("7ae3cc"),Color("b8d5ec"),Color("a87767"),Color("9cc858"),Color("b596ea")]
var cache := {}
var pending: Array[Vector2i] = []
var requested: Array[Vector2i] = []
var _recent: Array[Vector2i] = []
var _center := Vector2(INF,INF)
var _forward := Vector2.ZERO
var _chart: Course
var _mesh: ArrayMesh
var _lod := -1
var _gate := -1
var _speed := 0.0
var _coat := ShaderMaterial.new()
var built := 0
var evicted := 0

func setup(course: Course) -> void:
	_chart = course
	name = "Secteurs"
	_coat.shader = preload("res://scripts/visual/sector_detail.gdshader")
	_coat.set_shader_parameter("tint",TINT[course.climate_index])
	_mesh = _mineral(course.climate_index)

# A low-poly mineral rosette. Distinct strata, crystalline spires, basalt
# scales and bankside reeds all share a single mesh per territory.
static func _mineral(region: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var height: float = [0.35,0.68,0.92,0.24,1.12,0.87][region]
	var sides := 4 if region in [1,4] else 6
	for arm in 3:
		var spin := TAU*float(arm)/3.0
		var out := Vector3(cos(spin),0,sin(spin))
		var core := out*0.23
		var apex := core+out*(0.14+arm*0.06)+Vector3.UP*height*(1.0-arm*0.22)
		var radius := 0.13 if region in [1,4] else 0.41
		for i in sides:
			var a := spin+TAU*i/sides
			var b := spin+TAU*(i+1)/sides
			var first := core+Vector3(cos(a),-0.18,sin(a))*radius
			var second := core+Vector3(cos(b),-0.18,sin(b))*radius
			var shoulder := first.lerp(apex,0.46)+Vector3.UP*0.08
			var end := second.lerp(apex,0.46)+Vector3.UP*0.08
			for v: Vector3 in [first,second,shoulder,shoulder,second,end,shoulder,end,apex]:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()

static func key(p: Vector2) -> Vector2i:
	return Vector2i((p/STEP).floor())

func _want(id: Vector2i) -> void:
	if requested.size()>=int(LIMIT[_lod]) or requested.has(id) or id.x< -15 or id.y< -15 or id.x>14 or id.y>14: return
	requested.append(id)

func _trim() -> void:
	while cache.size()>int(CAP[_lod]):
		var oldest: Vector2i = _recent.pop_front()
		var retired := cache[oldest] as MultiMeshInstance3D
		cache.erase(oldest)
		retired.free()
		evicted+=1

func _plan(p: Vector2, axis: Vector2, speed: float, gate: int, level: int) -> void:
	_center = p
	_forward = axis
	_gate = gate
	_speed = speed
	_lod = level
	pending.clear()
	requested.clear()
	if level==0:
		_trim()
		return
	_coat.set_shader_parameter("reach",89.0 if level==1 else 122.0)
	var center := key(p)
	_want(center)
	var neighbours: Array[Vector2i] = []
	for z in range(-2,3):
		for x in range(-2,3):
			if x!=0 or z!=0: neighbours.append(center+Vector2i(x,z))
	var aim := p+axis*clampf(speed*0.32,6.0,28.0)
	neighbours.sort_custom(func(a: Vector2i,b: Vector2i) -> bool:
		return (Vector2(a)+Vector2(0.5,0.5)).distance_squared_to(aim/STEP)<(Vector2(b)+Vector2(0.5,0.5)).distance_squared_to(aim/STEP))
	for id: Vector2i in neighbours.slice(0,4): _want(id)
	_want(key(p+axis*clampf(speed*1.35,72.0,190.0)))
	# Warm both branches before a turn. A player reversing the decision
	# never waits behind the previous route's low-priority requests.
	for k: int in [gate,gate+1]:
		if not _chart.forks.has(k) or k>=_chart.route.size(): continue
		var fork: Vector2 = _chart.forks[k]
		_want(key(_chart.route[k]))
		_want(key(fork))
		if level==2:
			_want(key(p.move_toward(_chart.route[k],132)))
			_want(key(p.move_toward(fork,132)))
		break
	for id in neighbours: _want(id)
	for id in requested:
		if cache.has(id):
			_recent.erase(id)
			_recent.append(id)
		else: pending.append(id)
	_trim()

func _load_sector(id: Vector2i) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = int(_chart.world.seed)+id.x*773+id.y*4099
	var transforms: Array[Transform3D] = []
	var colors := PackedColorArray()
	for i in 40:
		var center := (Vector2(id)+Vector2(r.randf(),r.randf()))*STEP
		for j in 3:
			var at := center+Vector2(r.randf_range(-1.35,1.35),r.randf_range(-1.35,1.35))
			var bed := _chart.bed(at)
			if _chart.climate_index in [1,2,5] and bed<0.24: continue
			var size := r.randf_range(0.16,0.69)*(1.0-0.18*j)
			var pose := Basis(Vector3.UP,r.randf()*TAU).scaled(Vector3(size,size*r.randf_range(0.58,1.24),size))
			transforms.append(Transform3D(pose,Vector3(at.x,_chart.surface_height(bed)-0.045,at.y)))
			var value := r.randf_range(0.55,0.98)
			colors.append(Color(value,value*0.97,1.0-value*0.22))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i,transforms[i])
		mm.set_instance_color(i,colors[i])
	var tile := MultiMeshInstance3D.new()
	tile.multimesh = mm
	tile.material_override = _coat
	tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tile.visibility_range_end = 186
	tile.visible = not transforms.is_empty()
	add_child(tile)
	cache[id] = tile
	_recent.append(id)
	built += 1
	_trim()

func advance(p: Vector2, bearing: float, speed: float, gate: int, level: int, budget_usec := 800) -> void:
	var axis := Vector2.from_angle(bearing)
	if _lod!=level or p.distance_squared_to(_center)>169 or key(p)!=key(_center) or _forward.dot(axis)<0.90 or _gate!=gate or absf(speed-_speed)>28:
		_plan(p,axis,speed,gate,level)
	var deadline := Time.get_ticks_usec()+budget_usec
	for i in (2 if level==2 else 1):
		if pending.is_empty() or Time.get_ticks_usec()>=deadline: break
		_load_sector(pending.pop_front())
