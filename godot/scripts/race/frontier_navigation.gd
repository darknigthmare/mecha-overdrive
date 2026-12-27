extends RefCounted
## Only the display uses this navigator. It never writes to the driver's inputs.
## Build the local grid on the first blocked ray, retain the corner list until
## the rider leaves it, and aim at the actual goal again as soon as it is clear.
const Course := preload("res://scripts/world/frontier_course.gd")
const STEP := 20.0
const EDGE := 940.0
const BUFFER := 22.0
const SAFE := 13.0
var chart: Course
var _grid: AStarGrid2D
var way:=PackedVector2Array()
var _goal:=Course.VOID
var _at:=Course.VOID
var _origin:=Course.VOID
var builds:=0


func _init(course: Course) -> void:
	chart=course


func _prepare() -> void:
	_grid=AStarGrid2D.new()
	var n:=roundi(2.0*EDGE/STEP)+1
	_grid.region=Rect2i(0,0,n,n)
	_grid.cell_size=Vector2.ONE*STEP
	_grid.offset=-Vector2.ONE*EDGE
	_grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	_grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	_grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for rock in chart.obstacles:
		var center:=Vector2(rock.x,rock.y)
		var radius:=rock.z+BUFFER
		var cell:=_cell(center)
		var half:=ceili(radius/STEP)+1
		for i in range(-half,half+1):
			for j in range(-half,half+1):
				var tile:=cell+Vector2i(i,j)
				if _grid.region.has_point(tile) and _grid.get_point_position(tile).distance_squared_to(center)<radius*radius:
					_grid.set_point_solid(tile)


func _cell(p: Vector2) -> Vector2i:
	return Vector2i(((p+Vector2.ONE*EDGE)/STEP).round()).clampi(0,roundi(2*EDGE/STEP))


func clear(a: Vector2, b: Vector2, margin:=SAFE) -> bool:
	for rock in chart.obstacles:
		var center:=Vector2(rock.x,rock.y)
		var radius:=rock.z+margin
		if absf(center.x-a.x)>absf(b.x-a.x)+radius or absf(center.y-a.y)>absf(b.y-a.y)+radius:
			continue
		var closest:=Geometry2D.get_closest_point_to_segment(center,a,b)
		if closest.distance_squared_to(center)<radius*radius:
			# A car recovering on the rim is allowed to move out, never in.
			if (a-center).dot(b-a)<0.0 or a.distance_squared_to(center)<rock.z*rock.z:
				return false
	return true


func _access(p: Vector2) -> Vector2i:
	var cell:=_cell(p)
	var start:=Vector2i(-1,-1)
	var best:=INF
	for k in 5:
		for i in range(-k,k+1):
			for j in range(-k,k+1):
				if maxi(absi(i),absi(j))!=k: continue
				var tile:=cell+Vector2i(i,j)
				if not _grid.region.has_point(tile) or _grid.is_point_solid(tile): continue
				var here:=_grid.get_point_position(tile)
				var d:=here.distance_squared_to(p)
				if d<best and clear(p,here):
					start=tile
					best=d
		if best<INF:
			break
	return start


func path(start: Vector2, goal: Vector2) -> PackedVector2Array:
	var route:=PackedVector2Array()
	if start==goal or clear(start,goal,18.0):
		route.append(goal)
		return route
	if _grid==null: _prepare()
	var a:=_access(start)
	var b:=_access(goal)
	if a.x<0 or b.x<0: return route
	var points:=_grid.get_point_path(a,b)
	if points.is_empty(): return route
	points.append(goal)
	var anchor:=start
	var next:=0
	while next<points.size():
		var j:=points.size()-1
		while j>next and not clear(anchor,points[j],18.0):
			j-=1
		anchor=points[j]
		route.append(anchor)
		next=j+1
	return route


func follow(p: Vector2, goal: Vector2) -> PackedVector2Array:
	if goal==Course.VOID or not p.is_finite(): return PackedVector2Array()
	if goal!=_goal or _at.distance_squared_to(p)>16.0:
		_at=p
		var changed:=goal!=_goal or way.is_empty()
		if not changed:
			var direct:=Geometry2D.get_closest_point_to_segment(p,_origin,way[0])
			changed=direct.distance_squared_to(p)>21*21 or not clear(p,way[0])
		if changed:
			way=path(p,goal)
			_goal=goal
			_origin=p
			builds+=1
		elif way.size()>1 and (p.distance_to(way[0])<52.0 or clear(p,goal,18.0)):
			for j in range(way.size()-1,0,-1):
				if clear(p,way[j],16.0):
					way=way.slice(j)
					_origin=p
					break
	return way


static func length_from(p: Vector2, route: PackedVector2Array) -> float:
	var d:=0.0
	for q in route:
		d+=p.distance_to(q)
		p=q
	return d
