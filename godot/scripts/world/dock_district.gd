extends Node3D
## East gate, inclined access and one of eight local floor plans. All positions
## passed to the navigator stay in the hangar's X/Z frame, even on a ramp.
const Paint := preload("res://scripts/visual/dock_paint.gd")
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const Trials := preload("res://scripts/world/dock_trials.gd")
const Pilot := preload("res://scripts/world/dock_pilot.gd")
const Sites := preload("res://scripts/world/dock_sites.gd")
const LOOKOUT := Vector2(75,-18)
const STEEL := Color("637790")
const DARK := Color("172331")
const LEVELS := [2.4,1.3,-1.7,3.8,4.2,3.1,-3.3,-4.2]
# Even edges correspond to the modular two-metre tiles. Negative spaces are
# fenced physically and added to AStar, allowing sight down to the world below.
const PLANS := {
	"foundry":{"floor":"554848","voids":[Rect2(69,-12,4,12),Rect2(79,-6,4,12)],"posts":[Vector2(65,-7),Vector2(86,-10),Vector2(69,12),Vector2(82,17)]},
	"dunes":{"floor":"b48157","voids":[Rect2(61,14,6,12),Rect2(85,-22,6,6)],"posts":[Vector2(66,-6),Vector2(75,-5),Vector2(84,-9),Vector2(71,12),Vector2(83,16)]},
	"glacier":{"floor":"7496ac","voids":[Rect2(61,-14,10,8),Rect2(77,-6,14,4),Rect2(69,10,6,16)],"posts":[Vector2(68,0),Vector2(85,-11),Vector2(83,13)]},
	"orbital":{"floor":"555975","voids":[Rect2(69,-10,14,10),Rect2(69,10,14,8)],"posts":[Vector2(66,-10),Vector2(86,-5),Vector2(65,13),Vector2(87,12)]},
	"canopy":{"floor":"67503e","voids":[Rect2(61,-14,12,12),Rect2(79,-14,12,12),Rect2(67,10,8,16),Rect2(81,10,10,16)],"posts":[Vector2(66,-18),Vector2(85,-18),Vector2(87,4),Vector2(65,17)]},
	"tempest":{"floor":"454764","voids":[Rect2(65,-12,14,4),Rect2(75,-2,12,4),Rect2(61,12,18,6)],"posts":[Vector2(66,-3),Vector2(85,-11),Vector2(84,13),Vector2(72,22)]},
	"abyss":{"floor":"275365","voids":[Rect2(61,-22,6,22),Rect2(83,-22,8,22),Rect2(61,12,6,14),Rect2(83,12,8,14)],"posts":[Vector2(70,-7),Vector2(80,-11),Vector2(71,13),Vector2(79,20)]},
	"caldera":{"floor":"594449","voids":[Rect2(61,-12,14,6),Rect2(83,-14,8,16),Rect2(75,10,4,16)],"posts":[Vector2(66,-1),Vector2(80,-5),Vector2(68,15),Vector2(85,12)]}
}
var trials := Trials.new()
var pits: Array[Rect2] = []
var counter: Vector2
var counter_room: Node3D
var _height: float
var _tint: Color
var _solid := Batch.new()
var _light := Batch.new()
var _buildings: Array[Node3D] = []
var _walls: Array[Rect2] = []
var _staff: Array[Pilot] = []
var _quiet: bool
var _elapsed := 0.0

func floor_at(at: Vector2) -> float:
	return _height*clampf((at.x-50.0)/11.0,0.0,1.0)

func install(port: Dictionary, obstacles: Array[Rect2], quiet: bool) -> void:
	name = "Quartier"
	_height = LEVELS[port.index]
	_tint = port.color
	_quiet = quiet
	position.y = _height
	var plan: Dictionary = PLANS[port.id]
	pits.assign(plan.voids)
	obstacles.append(Rect2(47,-23,14,24))
	obstacles.append(Rect2(47,9,14,17))
	obstacles.append(Rect2(61,-23,30,1))
	obstacles.append_array(pits)
	_access()
	for point: Vector2 in plan.posts:
		var wall := Rect2(point-Vector2(2.12,1.71),Vector2(4.24,3.42))
		_walls.append(wall)
		obstacles.append(wall)
		var room := Node3D.new()
		room.name = "Atelier%d" % _buildings.size()
		if _buildings.is_empty():
			counter = point+Vector2(0,2.56)
			counter_room = room
		add_child(room)
		_buildings.append(room)
		room.position = Vector3(point.x,0,point.y)
		Sites.workshop(room,port,_buildings.size())
		var attendant := Pilot.new()
		room.add_child(attendant)
		attendant.position = Vector3(0,0.15,0.41)
		attendant.rotation.y = PI
		attendant.fit((int(port.index)+_staff.size())%6,_staff.size()%4,_tint,quiet)
		_staff.append(attendant)
	_plaza(Color(plan.floor))
	Sites.horizon(self,port,_solid,_light)
	Paint.finish(_solid.mount(self,"Terrasse",Batch.coating()),"east",port.color)
	_light.mount(self,"Balisage",Batch.coating(true))
	_solid = null
	_light = null
	add_child(trials)
	trials.build(port,quiet)

func _access() -> void:
	var slope := atan2(_height,11.0)
	var length := Vector2(11,_height).length()
	var angles := Vector3(0,0,slope)
	_solid.box(Vector3(55.5,-_height*0.5-0.18,5),Vector3(length+0.12,0.34,8),STEEL,angles)
	for z: float in [1.1,8.9]:
		_solid.box(Vector3(55.5,-_height*0.5+0.42,z),Vector3(length,0.84,0.19),DARK,angles)
		_light.box(Vector3(55.5,-_height*0.5+0.87,z),Vector3(length,0.073,0.22),_tint,angles)
	for i in 12:
		var p := Vector3(50.0+i,_height*(i/11.0-1.0),5)
		if i%3==1:
			for side: int in [-1,1]:
				var tilt := Basis.from_euler(angles)
				var mark := tilt * Basis(Vector3.UP,0.76*side)
				_light.box(p+Vector3(0,0.048,0.21*side),Vector3(0.72,0.028,0.097),_tint,mark.get_euler())
		for s: float in [-1,1]:
			_solid.box(p+Vector3(0,0.02,3.4*s),Vector3(0.39,0.047,0.69),DARK,angles)
			_light.box(p+Vector3(0,0.042,3.4*s),Vector3(0.21,0.046,0.51),_tint,angles)

func _is_floor(p: Vector2) -> bool:
	if not Rect2(61,-22,30,48).has_point(p): return false
	for pit in pits:
		if pit.has_point(p): return false
	return true

func _plaza(color: Color) -> void:
	for x in range(62,91,2):
		for z in range(-21,26,2):
			var cell := Vector2(x,z)
			if not _is_floor(cell): continue
			var p := Vector3(x,-0.21,z)
			var shade := color if (x+z)%4==1 else color.darkened(0.11)
			_solid.box(p,Vector3(1.99,0.42,1.99),shade)
			for d: Vector2 in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
				if _is_floor(cell+2*d): continue
				if x==62 and d==Vector2.LEFT and z in [1,3,5,7,9]:
					if z in [1,9]:
						_rail(Vector3(61,0,0.5 if z==1 else 9.5),1.0,PI*0.5)
					continue
				_rail(Vector3(x+d.x,0,z+d.y),2.0,absf(d.x)*PI*0.5)
	_mark(LOOKOUT,1.13,24)
	_mark(counter,0.67,14)

func _mark(point: Vector2, radius: float, count: int) -> void:
	for i in count:
		var angle := TAU*i/count
		_light.box(Vector3(point.x+cos(angle)*radius,0.03,point.y+sin(angle)*radius),Vector3(0.12,0.025,0.23),_tint,Vector3(0,-angle,0))

func _rail(mid: Vector3, length: float, yaw: float) -> void:
	var angle := Vector3(0,yaw,0)
	_solid.box(mid+Vector3.UP*0.095,Vector3(length,0.19,0.16),DARK,angle)
	_solid.box(mid+Vector3.UP*0.54,Vector3(0.088,1.08,0.09),STEEL)
	_light.box(mid+Vector3.UP*1.07,Vector3(length,0.08,0.09),_tint,angle)
	_solid.box(mid+Vector3.UP*0.61,Vector3(length,0.083,0.063),STEEL,angle)

func frame(camera: Camera3D, at: Vector2, high: bool, orbit := false) -> void:
	if orbit or at.x<44:
		for building in _buildings: building.show()
		return
	if at.x<54 and at.y>0.9 and at.y<10.0:
		# The trailing camera would otherwise pass through the south gate pillar.
		var top := 1.0-smoothstep(1.47,4.0,absf(at.x-48.75))
		var center := Vector3(at.x,floor_at(at),at.y)
		camera.position = camera.position.lerp(center+Vector3(0,17.4 if high else 12.8,0.49),top)
		camera.look_at(center+Vector3(0,0.88,-1.7)*(1.0-top))
	var eye := Vector2(camera.position.x,camera.position.z)
	for i in _buildings.size():
		var wall := _walls[i].grow(0.45)
		_buildings[i].visible = not (at.x>=wall.position.x and at.x<=wall.end.x and at.y<wall.position.y+0.47 and eye.y>wall.position.y)
	# Tilt towards the practice ring only within the unobstructed apron.
	var near := smoothstep(9.0,17.0,-at.y)*(1.0-smoothstep(4.0,9.0,absf(at.x-LOOKOUT.x)))
	if near <= 0.0 or high: return
	var point := Vector3(at.x,_height,at.y)
	camera.position = camera.position.lerp(point+Vector3(0,5.95,9.1),near)
	camera.look_at(point+Vector3(0,lerpf(0.86,-0.42,near),lerpf(-1.7,-14.5,near)))
	camera.fov = lerpf(55.0,52.0,near)

func advance(delta: float, at: Vector2) -> void:
	visible = at.x>22.0
	trials.advance(delta,at)
	if not visible or _quiet: return
	_elapsed += delta
	for i in _staff.size():
		_staff[i].pose(Vector2.ZERO,0,_elapsed+i,true)
