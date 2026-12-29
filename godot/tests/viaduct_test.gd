extends SceneTree

const Bridge := preload("res://scripts/visual/viaduct.gd")
const Director := preload("res://scripts/visual/trackside_cameras.gd")
const Race := preload("res://scripts/race/town_race.gd")
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
var failures := 0
var panels := 0
var shots := 0

# Retain the locations of the ribbon faces within the actual CPU arrays.
# Columns, reflectors and hazard strips can appear between adjacent panels.
class Probe extends Batch:
	var starts := PackedInt32Array()
	var faces := PackedInt32Array()
	var cursor := 0

	func ribbon(a: Vector3,b: Vector3,c: Vector3,d: Vector3,paint: Color,uv: Rect2,up_a: Vector3,up_b: Vector3) -> void:
		starts.append(_count)
		faces.append(cursor)
		super.ribbon(a,b,c,d,paint,uv,up_a,up_b)
		cursor += 6

	func _append(data: Array,pos: Vector3,color: Color,angles: Vector3,scale: Vector3) -> void:
		var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
		cursor += indices.size()
		super._append(data,pos,color,angles,scale)

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		if failures<=10: push_error(why)

func _bank(batch: Probe, road: bool, section: int, race: Race, start: PackedVector3Array, end: PackedVector3Array) -> void:
	var arrays := batch._tool.commit_to_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var stride := 8 if road else 4
	var count := Bridge.CUTS*stride
	var label := "%s %s section %d"%[race.name,"tablier" if road else "rampe",section]
	_check(batch.starts.size()==count+(2 if road else 0),label+" nombre de rubans")
	_check(points.size()==normals.size() and uv.size()==points.size() and batch.cursor==ids.size(),label+" attributs")
	for i in points.size():
		_check(points[i].is_finite() and normals[i].is_normalized() and uv[i].is_finite(),label+" sommet invalide")
	for n in batch.starts.size():
		var a := batch.starts[n]
		for k in 2:
			var face := batch.faces[n]+k*3
			var x := ids[face]
			var y := ids[face+1]
			var z := ids[face+2]
			var exterior := (points[z]-points[x]).cross(points[y]-points[x])
			_check(x==a and y==a+1+k and z==a+2+k,label+" indexation")
			_check(exterior.length_squared()>0.00000001 and exterior.dot(normals[x]+normals[y]+normals[z])>0,label+" orientation %d / %d"%[n,k])
		if n>=count:
			# The caps must meet the top and the underside while the banks rise.
			var first := n==count
			var upper := batch.starts[0 if first else count-stride]
			var lower := batch.starts[1 if first else count-stride+1]
			var seam := [upper,upper+3,lower,lower+3] if first else [upper+2,upper+1,lower+2,lower+1]
			for i in 4: _check(points[a+i].distance_to(points[seam[i]])<0.0001,label+" bouchon")
			continue
		var slot := n%stride
		if section==0 and n<stride:
			start.append(points[a])
			start.append(points[a+3])
			end.resize(stride*2)
		else:
			_check(points[a].is_equal_approx(end[slot*2]) and points[a+3].is_equal_approx(end[slot*2+1]),label+" discontinuité %d"%n)
		end[slot*2] = points[a+1]
		end[slot*2+1] = points[a+2]
		if road and slot==0:
			var j := section*Bridge.CUTS+n/stride
			var half := Race.HALF_WIDTH+0.19
			for i in 4:
				var station := j+int(i==1 or i==2)
				var lateral := -half if i<2 else half
				var at := race.point(float(station)*race.length/(Bridge.CUTS*6),lateral)
				_check(points[a+i].distance_to(at)<0.0001,label+" tracé %d"%j)
				_check(uv[a+i].is_equal_approx(Vector2(station/3.0,lateral)),label+" UV %d"%j)
			_check(normals[a].y>0.0 and normals[a+1].y>0.0,label+" normales de la voie")
			panels+=1
	if section==5:
		for i in start.size(): _check(start[i].is_equal_approx(end[i]),label+" fermeture")

func _cameras(race: Race, camera: Camera3D) -> void:
	var tv := Director.new()
	tv.install(race)
	_check(tv.positions.size()==8,race.name+" huit caméras")
	var span := race.length/8.0
	for i in 8:
		for lane: float in [-3.15,0,3.15]:
			for offset: float in [-0.499,0.0,0.499]:
				var d := (i+offset)*span
				tv.frame(camera,race,d,lane)
				var pose := camera.transform
				var lens := camera.fov
				var subject := race.point(d,lane)+Vector3.UP*1.56
				var look := (subject-camera.position).normalized()
				_check(tv.station==i and camera.position==tv.positions[i],race.name+" poste %d"%i)
				_check(pose.is_finite() and is_equal_approx(pose.basis.determinant(),1.0),race.name+" visée")
				_check(camera.position.y>subject.y and look.dot(-pose.basis.z)>0.99,race.name+" cadrage")
				_check(lens>=34.0 and lens<=87.0,race.name+" champ")
				tv.frame(camera,race,(i+0.501)*span,-lane)
				_check(tv.station==(i+1)%8,race.name+" coupe")
				tv.frame(camera,race,d+race.length,lane)
				_check(tv.station==i and pose.is_equal_approx(camera.transform) and is_equal_approx(lens,camera.fov),race.name+" tour suivant")
				tv.frame(camera,race,d,lane)
				_check(pose==camera.transform and lens==camera.fov,race.name+" rembobinage")
				shots+=1

func _run() -> void:
	var camera := Camera3D.new()
	root.add_child(camera)
	for i in 8:
		var race := Race.new(i)
		var deck := PackedVector3Array()
		var led := PackedVector3Array()
		var deck_end := PackedVector3Array()
		var led_end := PackedVector3Array()
		for section in 6:
			var road := Probe.new()
			var strips := Probe.new()
			Bridge.rail_section(road,strips,race,section,Color.CYAN)
			_bank(road,true,section,race,deck,deck_end)
			_bank(strips,false,section,race,led,led_end)
		_cameras(race,camera)
	camera.free()
	print("VIADUCT | 48 banks, %d panels, 64 cameras, %d shots | %d errors"%[panels,shots,failures])
	quit(1 if failures else 0)
