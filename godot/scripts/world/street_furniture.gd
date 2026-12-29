extends Node3D

## Replaceable fascia on the temporary rails. The underlying barrier,
## pathfinding, impact cooldown and steering remain owned by TownRace.
const Race := preload("res://scripts/race/town_race.gd")
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const PER_EDGE := 72
const PARTS := 4
const FRAGMENTS := 24
const LIFE := 0.61
const METAL := Color("bdc7dc")
const GOLD := Color("ffac35")
const INK := Color("172338")
const OFF := Transform3D(Basis.IDENTITY,Vector3(0,-40,0))

var _route: Race
var _paint: Color
var _quiet: bool
var _panels: MultiMesh
var _chips: MultiMesh
var _marks: MultiMesh
var _surface: Array[Transform3D] = []
var _broken := PackedByteArray()
var _heights := PackedFloat32Array()
# Distance, signed side, fixed simulation time and seed. One hit per plate.
var hits: Array[Vector4] = []
var _first_live := 0
var _mark_count := 0


func _batch(parent: Node3D, label: String, count: int) -> MultiMesh:
	var boxes := MultiMesh.new()
	boxes.transform_format = MultiMesh.TRANSFORM_3D
	boxes.use_colors = true
	boxes.mesh = BoxMesh.new()
	boxes.instance_count = count
	boxes.visible_instance_count = 0
	# WebGL uploads the whole instance buffer when a bank first appears.
	# Give even the unused impact slots a finite pose and an explicit colour.
	for i in count:
		boxes.set_instance_transform(i,OFF)
		boxes.set_instance_color(i,Color.BLACK)
	var display := MultiMeshInstance3D.new()
	display.name = label
	display.multimesh = boxes
	display.material_override = Batch.coating(true)
	display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(display)
	return boxes


func install(route: Race, paint: Color, marks: Node3D, quiet: bool) -> void:
	_route = route
	_paint = paint
	_quiet = quiet
	_panels = _batch(self,"Plaques",PER_EDGE*2*PARTS)
	if not quiet: _chips = _batch(self,"Attaches",FRAGMENTS)
	_marks = _batch(marks,"Éraflures",PER_EDGE*2*PARTS)
	_heights.resize(6)
	_heights.fill(-11.0)
	_broken.resize(PER_EDGE*2)
	for i in PER_EDGE*2:
		var side := -1 if i%2==0 else 1
		var d := (floori(i*0.5)+0.5)*route.length/PER_EDGE
		var tangent := route.forward(d)
		var right := route.right(d)
		var up := right.cross(tangent)
		var p := route.point(d,(Race.HALF_WIDTH-0.28)*side)
		_surface.append(Transform3D(Basis(tangent,up,right),p))
		_panel(i)
	_panels.visible_instance_count = _panels.instance_count
	route.wall_contact.connect(strike)


func _part(batch: MultiMesh, index: int, pose: Transform3D, offset: Vector3, size: Vector3, color: Color, angle := 0.0) -> void:
	batch.set_instance_transform(index,pose*Transform3D(Basis(Vector3.BACK,angle).scaled_local(size),offset))
	batch.set_instance_color(index,color)


func _panel(i: int, repair := 1.0) -> void:
	var pose := _surface[i]
	pose.origin.y += _heights[floori(i*3.0/PER_EDGE)]
	var side := -1 if i%2==0 else 1
	var width := _route.length/PER_EDGE*0.80
	var paint := _paint if i%6<4 else GOLD
	# A dark mounting pad with a cap and twin direction chevrons.
	_part(_panels,i*PARTS,pose,Vector3(0,0.51,0),Vector3(width,0.57,0.12),INK)
	if _broken[i] and repair<=0.0:
		for j in range(1,PARTS): _panels.set_instance_transform(i*PARTS+j,OFF)
		return
	var h := 0.55 - 0.35*(1.0-repair)
	_part(_panels,i*PARTS+1,pose,Vector3(0,h,-side*0.09),Vector3(width*0.94,0.41*repair,0.09),paint)
	for j in 2:
		_part(_panels,i*PARTS+2+j,pose,Vector3(width*0.18,h+(j-0.5)*0.19*repair,-side*0.15),
				Vector3(0.13,0.26*repair,0.05),INK,0.69 if j else -0.69)


# Synchronise each bank with the moving viaduct sections. Refit broken
# covers during the end-of-race hold, before the infrastructure descends.
func marshal(sections: Array[MeshInstance3D]) -> void:
	for s in sections.size():
		var height := sections[s].position.y
		if height==_heights[s]: continue
		_heights[s] = height
		var span := floori(PER_EDGE*2.0/sections.size())
		for i in range(s*span,(s+1)*span): _panel(i)


func strike(distance: float, side: int, time: float, seed_value: int) -> void:
	var hit := Vector4(fposmod(distance,_route.length),side,time,seed_value)
	var d := hit.x
	var i := _plate(hit)
	if _broken[i]: return
	_broken[i] = 1
	_panel(i,0.0)
	hits.append(hit)
	var p := _route.point(d,side*(Race.HALF_WIDTH-0.55))
	if p.y<0.24:
		# Only damage on pavement survives the removal of the elevated decks.
		p.y = 0.083
		var edge := _route.right(d)
		var pose := Transform3D(Basis(Vector3.UP.cross(edge),Vector3.UP,edge),p)
		for j in PARTS:
			var size := Vector3(1.37-j*0.32,0.013,0.078)
			var pos := Vector3(0.23*j,0,-0.14*j*side)
			var hue := Color("202633") if j<2 else _paint if j==2 else METAL
			_part(_marks,_mark_count,pose,pos,size,hue)
			_mark_count += 1
		_marks.visible_instance_count = _mark_count


func _plate(hit: Vector4) -> int:
	return floori(fposmod(hit.x,_route.length)/_route.length*PER_EDGE)*2+int(hit.y>0)


func advance(now: float, exit_time: float) -> void:
	if exit_time>0.0 and exit_time<=1.0:
		var fitted := 1.0 if _quiet else smoothstep(0.14,0.65,exit_time)
		for hit in hits:
			var idx := _plate(hit)
			if _broken[idx]:
				_panel(idx,fitted)
				if fitted==1.0: _broken[idx] = 0
	if _quiet: return
	var t := now+exit_time
	while _first_live<hits.size() and hits[_first_live].z+LIFE<=t:
		_first_live += 1
	var next := 0
	for k in range(hits.size()-1,_first_live-1,-1):
		if next>=FRAGMENTS: break
		_fragments(hits[k],maxf(0,t-hits[k].z),next)
		next += PARTS
	_chips.visible_instance_count = next


# Closed-form trajectories replay at any render cadence. Debris travels
# along the shoulder and falls away within 1.4 metres of the barrier.
func _fragments(hit: Vector4, age: float, slot: int) -> void:
	var forward := _route.forward(hit.x)
	var edge := _route.right(hit.x)
	var start := _route.point(hit.x,hit.y*(Race.HALF_WIDTH-0.42))
	var frame := Transform3D(Basis(forward,edge.cross(forward),edge),start)
	var paint := _paint if _plate(hit)%6<4 else GOLD
	for j in PARTS:
		_chips.set_instance_transform(slot+j,frame*trajectory(hit,age,j))
		_chips.set_instance_color(slot+j,paint if j==0 else METAL if j==1 else GOLD)


static func trajectory(hit: Vector4, age: float, j: int) -> Transform3D:
	var variation := sin(hit.w*3.17+j*1.79)
	var slide := age*(2.5+variation)
	var rise := maxf(0.09,0.53+age*(3.25+variation-8.8*age))
	var p := Vector3(slide,rise,-hit.y*age*(0.84+variation*0.64))
	var spin := Basis.from_euler(Vector3(age*(4.7+variation),age*variation*4,age*8))
	var size := Vector3(0.68,0.26,0.085) if j==0 else Vector3(0.11,0.12,0.16)
	return Transform3D(spin.scaled_local(size*(1.0-smoothstep(0.40,LIFE,age))),p)


func replay(events: Array[Vector4], time: float) -> void:
	if is_same(events,hits): events = events.duplicate()
	_broken.fill(0)
	for i in _surface.size(): _panel(i)
	hits.clear()
	_first_live = 0
	_mark_count = 0
	_marks.visible_instance_count = 0
	for event in events:
		if event.z<=time: strike(event.x,int(event.y),event.z,int(event.w))
	advance(time,0.0)


# Replay the prefix only when reversing across a strike. A smaller rewind
# can still bring fragments that had expired back into the live window.
func seek(events: Array[Vector4], time: float) -> void:
	if not hits.is_empty() and hits[-1].z>time:
		replay(events,time)
		return
	while _first_live>0 and hits[_first_live-1].z+LIFE>time:
		_first_live -= 1
	for i in range(hits.size(),events.size()):
		var event := events[i]
		if event.z>time: break
		strike(event.x,int(event.y),event.z,int(event.w))
	advance(time,0.0)
