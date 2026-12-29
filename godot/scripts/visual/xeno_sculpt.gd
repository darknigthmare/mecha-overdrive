extends Node3D
## A mould is built once. Each moving joint shares one indexed surface for
## all its skin, hardware, eyes and light organs. Distances are in metres.
const SKIN := 0
const PLATE := 1
const METAL := 2
const LIGHT := 3
const GLASS := 4
const VEIL := 5
const ROCK := 6
const DARK := 7
const IRIS := 8
const MAX_COMPACT := 1950
const FINISH := preload("res://scripts/visual/xeno_surface.gdshader")
var species := 6
var suit := 0
var paint := Color.WHITE
var accent := Color.WHITE
var compact := false
var focus := Vector3(0,1.0,0)
var close_size := 1.0
var coating := ShaderMaterial.new()
var _box := AABB()
var _parts := {}

class Surface:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var params := PackedVector2Array()
	var indices := PackedInt32Array()
	var spans: Array[Vector3] = []
	func point(p: Vector3, n: Vector3, c: Color, f: int) -> void:
		verts.append(p)
		normals.append(n)
		colors.append(c)
		params.append(Vector2(f,0.0))

	func quad(a:int,b:int,c:int,d:int) -> void:
		indices.append_array(PackedInt32Array([a,b,c,b,d,c]))

	# Track complete features in the cockpit, never cut a wing mid-polygon.
	func priority(start:int, weight:float) -> void:
		spans.append(Vector3(start,indices.size()-start,weight))

	func compile(cheap:bool) -> ArrayMesh:
		var output: Array = []
		output.resize(Mesh.ARRAY_MAX)
		if cheap and indices.size()>MAX_COMPACT*3:
			spans.sort_custom(func(a:Vector3,b:Vector3)->bool:return a.z>b.z)
			var reduced := PackedInt32Array()
			for span in spans:
				if reduced.size()+span.y<=MAX_COMPACT*3:
					reduced.append_array(indices.slice(int(span.x),int(span.x+span.y)))
			indices = reduced
		output[Mesh.ARRAY_VERTEX] = verts
		output[Mesh.ARRAY_NORMAL] = normals
		output[Mesh.ARRAY_COLOR] = colors
		output[Mesh.ARRAY_TEX_UV] = params
		output[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,output)
		return mesh

func sculpt() -> void:
	pass

func animate(_t:float,_pace:float,_work:float,_radio:float) -> void:
	pass

func bounds() -> AABB:
	return _box

func setup(id:int, cut:int, dye:Color, simple:=false) -> void:
	species = id
	suit = cut
	paint = dye
	compact = simple
	accent = Color(["e3ae5b","5dd7f1","ff6541","ede3c4"][clampi(cut,0,3)]).lerp(dye,0.36)
	coating.shader = FINISH
	coating.set_shader_parameter("simple",simple)
	coating.set_shader_parameter("variant_id",float(id))
	sculpt()
	# All initial transforms are resolved here. No scene-tree transforms
	# are required to assemble the seated or remote silhouette.
	var unified := Surface.new()
	for part:Node3D in _parts:
		var data := _parts[part] as Surface
		if data.indices.is_empty(): continue
		var frame := Transform3D.IDENTITY
		var step := part
		while step!=self:
			frame = step.transform*frame
			step = step.get_parent() as Node3D
		if not simple:
			var skin := _attach(part,data.compile(false))
			var local_box:AABB = frame*skin.mesh.get_aabb()
			_box = _box.merge(local_box) if _box.has_volume() else local_box
		else:
			var first := unified.verts.size()
			var offset := unified.indices.size()
			var normals := frame.basis.inverse().transposed()
			for j in data.verts.size():
				unified.point(frame*data.verts[j],(normals*data.normals[j]).normalized(),data.colors[j],int(data.params[j].x))
			for idx in data.indices: unified.indices.append(idx+first)
			for span in data.spans: unified.spans.append(span+Vector3(offset,0,0))
	_parts.clear()
	if simple:
		for node:Node in get_children(): node.free()
		_box = _attach(self,unified.compile(true)).mesh.get_aabb()

func _attach(parent:Node3D,geometry:ArrayMesh) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.name = "Tégument"
	piece.mesh = geometry
	piece.material_override = coating
	piece.extra_cull_margin = 0.075
	parent.add_child(piece)
	return piece

func joint(parent:Node3D,at:Vector3,label:String="") -> Node3D:
	var bone := Node3D.new()
	if not label.is_empty(): bone.name = label
	bone.position = at
	parent.add_child(bone)
	return bone

func _surface(parent:Node3D) -> Surface:
	if not _parts.has(parent): _parts[parent] = Surface.new()
	return _parts[parent] as Surface

func orb(parent:Node3D,at:Vector3,radii:Vector3,color:Color,rotation_radians:=Vector3.ZERO,finish:=SKIN) -> void:
	var scale3 := radii.abs().max(Vector3.ONE*0.0001)
	var size3 := scale3[scale3.max_axis_index()]
	if compact and size3<0.022 and finish!=LIGHT: return
	var n := 6 if compact else (10 if size3<0.06 else 16)
	var rows := 4 if compact else (6 if size3<0.06 else 11)
	var axes := Basis.from_euler(rotation_radians)
	var data := _surface(parent)
	var base := data.verts.size()
	var start := data.indices.size()
	for i in rows+1:
		var theta := PI*i/rows
		var st := sin(theta)
		for j in n:
			var phi := TAU*j/n
			var q := Vector3(st*cos(phi),cos(theta),st*sin(phi))
			data.point(at+axes*(scale3*q),axes*((q/scale3).normalized()),color,finish)
			if finish==IRIS:
				# Encode corneal coordinates without adding a UV set to every mesh.
				data.params[data.params.size()-1] = Vector2(IRIS+q.x*0.4,q.y)
			if i==rows: continue
			var a := base+i*n+j
			var b := base+i*n+(j+1)%n
			if i>0: data.indices.append_array(PackedInt32Array([a,a+n,b]))
			if i<rows-1: data.indices.append_array(PackedInt32Array([a+n,b+n,b]))
	if compact: data.priority(start,size3+(0.053 if finish==LIGHT else 0.0))

func tube(parent:Node3D,path:Array,radii:Array,color:Color,finish:=SKIN,sides:=10) -> void:
	if path.size()<2 or path.size()!=radii.size(): return
	var radius := float(radii.max())
	if compact and radius<0.014: return
	var count := mini(5,sides) if compact else sides
	var data := _surface(parent)
	var base := data.verts.size()
	var start := data.indices.size()
	var first := Vector3(path[0])
	var last := Vector3(path.back())
	var across := Vector3.ZERO
	var rows := mini(5,path.size()) if compact else path.size()
	for i in rows:
		var k := roundi(float(i)*(path.size()-1)/(rows-1))
		var at := Vector3(path[k])
		var prev := maxi(0,k-1)
		var next := mini(k+1,path.size()-1)
		var chord := Vector3(path[next])-Vector3(path[prev])
		var axis := chord.normalized() if chord.length_squared()>0.000000001 else Vector3.UP
		# Transport a section along the curve without flipping its frame.
		across = across.slide(axis)
		if across.length_squared()<0.0001:
			across = axis.cross(Vector3.UP if absf(axis.y)<0.86 else Vector3.RIGHT)
		across = across.normalized()
		var up := axis.cross(across)
		var slope := (float(radii[next])-float(radii[prev]))/maxf(chord.length(),0.0001)
		for j in count:
			var a := base+i*count+j
			var b := base+i*count+(j+1)%count
			var angle := TAU*j/count
			var q := across*cos(angle)+up*sin(angle)
			data.point(at+q*maxf(0.0001,float(radii[k])),(q-slope*axis).normalized(),color,finish)
			if i<rows-1: data.quad(a,a+count,b,b+count)
	for j in range(1,count-1):
		var end := base+(rows-1)*count
		data.indices.append_array(PackedInt32Array([base,base+j,base+j+1,end,end+j+1,end+j]))
	if compact: data.priority(start,radius+first.distance_to(last)*0.25)

func foil(parent:Node3D,edge_a:Array,edge_b:Array,color:Color,finish:=VEIL,bulge:=0.0) -> void:
	if edge_a.size()<2 or edge_a.size()!=edge_b.size(): return
	var data := _surface(parent)
	var base := data.verts.size()
	var start := data.indices.size()
	var rows := edge_a.size()
	var slices := 1 if compact else 6
	var width := 0.0
	for i in rows:
		var a := Vector3(edge_a[i])
		var b := Vector3(edge_b[i])
		width = maxf(width,a.distance_to(b))
		var next := mini(i+1,rows-1)
		var prev := maxi(i-1,0)
		var along := Vector3(edge_a[next])+Vector3(edge_b[next])-Vector3(edge_a[prev])-Vector3(edge_b[prev])
		var normal := (b-a).cross(along).normalized()
		if normal.is_zero_approx(): normal = Vector3.UP
		for j in slices+1:
			var u := float(j)/slices
			var index := base+i*(slices+1)+j
			var p := a.lerp(b,u)+normal*(sin(u*PI)*bulge)
			var slope := (normal-(b-a).normalized()*cos(u*PI)*bulge*PI/maxf(0.01,b.distance_to(a))).normalized()
			data.point(p,slope,color,finish)
			if i<rows-1 and j<slices: data.quad(index,index+slices+1,index+1,index+slices+2)
	if compact: data.priority(start,width+0.12)

func eye(parent:Node3D,at:Vector3,radius:float,iris:Color,normal:=Vector3.FORWARD) -> void:
	var forward := normal.normalized()
	var side := forward.cross(Vector3.UP).normalized()
	if side.is_zero_approx(): side = Vector3.RIGHT
	var rot := Basis(side,side.cross(forward),-forward).get_euler()
	orb(parent,at,Vector3.ONE*radius,Color("302321"),rot,GLASS)
	orb(parent,at+forward*radius*0.82,Vector3(0.665,0.665,0.28)*radius,iris,rot,LIGHT if compact else IRIS)
	if compact: return
	orb(parent,at+forward*radius*1.04,Vector3(0.23,0.44,0.11)*radius,Color("07090d"),rot,GLASS)
	orb(parent,at+(forward*1.12+side*0.18+Vector3.UP*0.23)*radius,Vector3.ONE*radius*0.087,Color("fcf6dc"),rot,LIGHT)

func ring(parent:Node3D,at:Vector3,normal:Vector3,radius:float,thickness:float,color:Color,finish:=METAL) -> void:
	var side := normal.cross(Vector3.UP if absf(normal.normalized().y)<0.88 else Vector3.RIGHT).normalized()
	var up := normal.normalized().cross(side)
	var points:Array = []
	var widths:Array = []
	var n := 12 if compact else 28
	for i in n+1:
		points.append(at+radius*(side*cos(TAU*i/n)+up*sin(TAU*i/n)))
		widths.append(thickness)
	tube(parent,points,widths,color,finish,7)
