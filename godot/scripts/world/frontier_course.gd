extends RefCounted
## The 1.92 km square territory is fixed. Changing the route moves only the
## gates and their optional induction targets. No projection onto a curve.

const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const Tide := preload("res://scripts/world/frontier_tide.gd")
const Skyway := preload("res://scripts/world/skyway.gd")
const Gallery := preload("res://scripts/world/frontier_gallery.gd")
var galleries: Array[Gallery] = []
var lanes: Array[Skyway] = []
var bypass := -1

const GATE := 48.0
const PAD := Atlas.SPRING
const CELL := 128.0
const EDGE := Atlas.LIMIT
const VOID := Vector2(INF, INF)

var id: String
var zone: String
var world: Dictionary
var route: PackedVector2Array
var prefix := PackedFloat64Array([0.0])
var pads := PackedVector2Array([VOID])
var springs := PackedInt32Array([-1])
var obstacles := PackedVector3Array() # x, z, radius
var cells := {}
var length := 0.0
var climate_index: int
var fords: Array[Tide] = []
var tide_leg := -1
var starts: Dictionary = {}
var forks := {}
var rush := false
var special := ""


func _init(track_id: String, tides := true) -> void:
	id = track_id
	rush = Atlas.rush(id)
	forks = Atlas.FORKS.get(id,{})
	zone = Atlas.ROUTES[id][0]
	world = Atlas.WORLDS[zone]
	climate_index = Atlas.WORLDS.keys().find(zone)
	route = Atlas.points_for(id)
	if zone=="nacre" and tides:
		for i in Tide.SITES.size():
			var ford := Tide.new(i)
			if ford.course==id:
				tide_leg=i
			fords.append(ford)
	var segments: Array[Vector4] = []
	for other_id in Atlas.routes_for(zone):
		var other := Atlas.points_for(other_id)
		starts[other_id] = other[0]
		# Additional layouts must not move any existing rock or tunnel.
		if Atlas.rush(other_id) or Atlas.delta(other_id):
			continue
		for i in range(1, other.size()):
			var start := other[i - 1]
			var delta := other[i] - start
			segments.append(Vector4(start.x, start.y, delta.x, delta.y))
	for row: Array in Atlas.SKYWAYS[zone]:
		var lane := Skyway.new(row,Atlas.points_for(row[0]))
		if lane.route==id:
			bypass=lanes.size()
		lanes.append(lane)
	_place_relief(segments)
	for pair: Array in Gallery.CAVERNS[zone]:
		galleries.append(Gallery.new(pair,obstacles,climate_index,galleries.size()))
	_measure_route()


# The terrain, tunnels, traffic lanes and tide clocks belong to the region.
# Rebuild only the beacons and pickups for a validated roadbook.
func use_card(path: String) -> void:
	special = path
	rush = false
	forks = {}
	bypass = -1
	tide_leg = -1
	route.clear()
	for i in path.length():
		route.append(world.nodes[path.unicode_at(i)-65])
	_measure_route()


func _measure_route() -> void:
	length = 0.0
	prefix.resize(1)
	pads.resize(1)
	springs.resize(1)
	for i in range(1, route.size()):
		length += route[i - 1].distance_to(route[i])
		prefix.append(length)
		var point := VOID if rush or forks.has(i) or forks.has(i-1) else _detour(i)
		var coil := -1 if point==VOID else Atlas.flight_key(zone,point)
		springs.append(coil)
		pads.append(Atlas.FLIGHTS[zone][coil][0] if coil>=0 else point)


# Each rock has a physical footprint. Ensure every shared start, gate and
# discovery has clearance, including the rear of the largest starting grid.
func _place_relief(segments: Array[Vector4]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = world.seed
	for attempt in 570:
		if obstacles.size() >= 78:
			break
		var point := Vector2(rng.randf_range(-944,944),rng.randf_range(-944,944))
		var radius := rng.randf_range(12.0,45.0)
		if _clear_site(point,radius,segments):
			var rock := Vector3(point.x,point.y,radius)
			obstacles.append(rock)
			var cell := Vector2i((point / CELL).floor())
			for dx in range(-1,2):
				for dz in range(-1,2):
					var key := cell + Vector2i(dx,dz)
					if not cells.has(key):
						cells[key] = PackedVector3Array()
					var members: PackedVector3Array = cells[key]
					members.append(rock)


func _clear_site(p: Vector2, r: float, segments: Array[Vector4]) -> bool:
	for site: Array in world.sites:
		if p.distance_to(site[0]) < r + 49.0:
			return false
	for node: Vector2 in world.nodes:
		if p.distance_to(node) < r + 70.0:
			return false
	for rock in obstacles:
		if p.distance_to(Vector2(rock.x,rock.y)) < r + rock.z + 32.0:
			return false
	for segment in segments:
		var from := Vector2(segment.x,segment.y)
		var to := from + Vector2(segment.z,segment.w)
		if Geometry2D.get_closest_point_to_segment(p,from,to).distance_to(p) < r + 40.0:
			return false
	return true


func shelter(p: Vector2) -> float:
	var depth := 0.0
	for roof in galleries:
		if roof.bounds.has_point(p):
			depth = maxf(depth,roof.cover(p))
	return depth


func shelter_name(p: Vector2) -> String:
	for roof in galleries:
		if roof.cover(p)>0.62:
			return roof.name
	return ""


func nearby(p: Vector2) -> PackedVector3Array:
	return cells.get(Vector2i((p / CELL).floor()), PackedVector3Array())


# A secondary line cuts to a capacitor beside long straights. Keep both
# approach and exit clear of the same rocks used by player collisions.
func _detour(i: int) -> Vector2:
	if not forks.is_empty():
		var launch:Vector2i = Atlas.DELTA_JUMPS[id]
		if launch.x==i: return Atlas.FLIGHTS[zone][launch.y][0]
	var a := route[i-1]
	var b := route[i]
	var span := b - a
	if span.length() < 290.0:
		return VOID
	for side: float in [1.0,-1.0]:
		var offset := span.normalized().orthogonal() * float(side) * (-1 if i % 2 else 1)
		var center := a.lerp(b,0.5) + offset * clampf(span.length() * 0.18,54,94)
		var allowed := true
		for rock in obstacles:
			var p := Vector2(rock.x,rock.y)
			if minf(Geometry2D.get_closest_point_to_segment(p,a,center).distance_to(p),Geometry2D.get_closest_point_to_segment(p,b,center).distance_to(p)) < rock.z + 28.0:
				allowed = false
				break
		if allowed:
			return center
	return VOID


# Height and substrate are sampled in world space, independently of the
# chosen route. On Nacre the negative bed is under shallow, traversable water.
func bed(p: Vector2) -> float:
	var x := p.x
	var z := p.y
	match climate_index:
		0:
			return 14.0 * sin(x * 0.009 + z * 0.003) + 10.0 * cos(z * 0.011) + 4.2 * sin(z * 0.019 - x * 0.014) + 1.45 * sin(x * 0.044 + z * 0.015)
		1:
			return 2.4 + 6.5 * sin(x * 0.013 - z * 0.004) + 4.5 * cos(z * 0.016 + x * 0.006) + 1.6 * sin((x-z) * 0.029)
		3:
			var flats := 8.0*sin(0.0105*x+0.006*z) + 6.0*cos(0.014*z-0.007*x)
			return 0.67*flats+3.1*sin(0.036*x+0.008*z)+1.4*cos(0.031*z)-0.02
		4:
			var ridge := 0.0065*x+0.009*z
			return 13.0*sin(ridge)+6.8*sin(0.018*x-0.007*z)+4.0*cos(0.022*z)+1.4*cos(0.035*x+0.024*z)
		5:
			var saltern := 0.4+5.0*cos(x*0.014+z*0.007)-3.4*cos(z*0.012-x*0.008)
			return saltern+6.0*smoothstep(3.0,10.0,saltern)+1.0*sin(x*0.037+z*0.021)
		_:
			return 1.1 + 7.5 * sin(x * 0.007 - z * 0.01) + 5.0 * cos(z * 0.015) + 1.5 * cos(x * 0.031 + z * 0.023)


func height(p: Vector2) -> float:
	return surface_height(bed(p))


func surface_height(h: float) -> float:
	if climate_index in [0,3,4]:
		return h
	return maxf(0.0, h) * smoothstep(0.0, 3.0, h)


func loose(p: Vector2, depth: float) -> float:
	if climate_index == 0:
		return smoothstep(-0.15,0.78, sin(p.x*0.023 + p.y*0.007) * 0.61 + sin(p.y*0.029-p.x*0.011) * 0.64)
	if climate_index==4:
		return smoothstep(-0.74,0.82,sin(p.x*0.018+p.y*0.009)*0.82+cos(p.y*0.021)+depth*0.027)
	if climate_index==3:
		return smoothstep(-3.0,6.0,depth+4.0*sin(p.x*0.017-p.y*0.024))
	return 1.0 - smoothstep(-0.4,1.9,depth)


# X = instantaneous substrate, Y = current, Z = protected dry line.
func inundation(p: Vector2, seconds: float, base: float) -> Vector3:
	for ford in fords:
		if not ford.bounds.has_point(p):
			continue
		var local := ford.field(p)
		var level := ford.water(seconds)
		var loose_here := lerpf(base,level,local.x)*(1.0-local.y)
		return Vector3(loose_here,local.x*level,local.y)
	return Vector3(base,0,0)


func normal(p: Vector2) -> Vector3:
	const X := Vector2(2.5,0)
	const Z := Vector2(0,2.5)
	return Vector3(height(p-X)-height(p+X),5.0,height(p-Z)-height(p+Z)).normalized()


func location(p: Vector2) -> Vector3:
	return Vector3(p.x,height(p),p.y)


func pose(p: Vector2, angle: float) -> Transform3D:
	var up := normal(p)
	var dir := Vector2.from_angle(angle)
	var right := Vector3(dir.x,0,dir.y).cross(up).normalized()
	return Transform3D(Basis(right, up, right.cross(up)), location(p))


func raised(p: Vector2, angle: float, deck: int) -> Transform3D:
	var ground := pose(p,angle)
	if deck<0 or deck>=lanes.size():
		return ground
	var lane := lanes[deck]
	var at := lane.along(p)
	ground.origin.y += lane.rise(at) + 0.095
	var up := ground.basis.y
	var slope := lane.slope(at)
	up = Vector3(up.x-up.y*lane.forward.x*slope,up.y,up.z-up.y*lane.forward.y*slope).normalized()
	var dir := Vector2.from_angle(angle)
	var right := Vector3(dir.x,0,dir.y).cross(up).normalized()
	ground.basis=Basis(right,up,right.cross(up))
	return ground


# The lowest three bits record crossed branches. The fourth holds the
# current suggestion, which never locks a human pilot into a lane.
func point(i: int, choices: int, active := false) -> Vector2:
	if forks.has(i) and choices & (8 if active else fork_bit(i)):
		return forks[i]
	return route[i]


static func fork_bit(i: int) -> int:
	return 1 << floori(float(i)/3.0)


func gate_pose(i: int) -> Transform3D:
	i = clampi(i,0,route.size()-1)
	var dir := (route[i] - route[i-1]) if i > 0 else (route[1]-route[0])
	return pose(route[i],dir.angle())


func chart_curve() -> Curve3D:
	var chart := Curve3D.new()
	for p in route:
		chart.add_point(location(p))
	return chart
