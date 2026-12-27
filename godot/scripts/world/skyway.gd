extends RefCounted
## A traversable magnetic ribbon. Its translucent underside is permeable at
## ground level. Only crossing an end facing along the ribbon can latch on.
const HALF := 14.0
const RISE := 14.0
const INK := Color("ff547b")
const LANE := preload("res://scripts/visual/skyway.gdshader")

var name: String
var route: String
var leg: int
var start: Vector2
var end: Vector2
var forward: Vector2
var right: Vector2
var length: float
var bounds: Rect2


func _init(entry: Array, points: PackedVector2Array) -> void:
	route = entry[0]
	leg = entry[1]
	var a := points[leg-1]
	var b := points[leg]
	length = entry[3]
	name = entry[4]
	forward = a.direction_to(b)
	right = Vector2(-forward.y,forward.x)
	start = (a+b)*0.5+right*float(entry[2])-forward*length*0.5
	end = start+forward*length
	bounds = Rect2(start,end-start).abs().grow(HALF+6.0)


func along(p: Vector2) -> float:
	return forward.dot(p-start)


func across(p: Vector2) -> float:
	return right.dot(p-start)


func rise(distance: float) -> float:
	var t := minf(distance,length-distance)
	return RISE*smoothstep(0.0,length*0.385,t)


func slope(distance: float) -> float:
	return (rise(distance+0.35)-rise(distance-0.35))/0.70


func entry(old: Vector2, p: Vector2, width: float) -> int:
	if not bounds.has_point(p):
		return 0
	var at := along(p)
	if at<0 or at>length or absf(across(p)) > HALF-width*0.45:
		return 0
	var before := along(old)
	if before>0 and before<length:
		return 0
	var dot := old.direction_to(p).dot(forward)
	if before<=0 and dot>0.63:
		return 1
	return -1 if before>=length and dot< -0.63 else 0


func station(p: Vector2) -> Vector2:
	# Return a short run-up so that the pilot can line up with the current.
	return start-forward*20.0 if start.distance_squared_to(p)<=end.distance_squared_to(p) else end+forward*20.0


func mesh(terrain: Callable) -> ArrayMesh:
	# The same height formula and abscissa drive the mesh, wheels and replay.
	var grid := SurfaceTool.new()
	grid.begin(Mesh.PRIMITIVE_TRIANGLES)
	const LANES:=14
	var steps:=ceili(length/2.5)
	for i in steps+1:
		var s:=length*float(i)/steps
		for j in LANES+1:
			var u:=2*HALF*float(j)/LANES-HALF
			var p:=start+forward*s+right*u
			var lift:=rise(s)
			grid.set_uv(Vector2(u,s))
			grid.set_color(Color(lift/RISE,0,0))
			grid.add_vertex(Vector3(p.x,float(terrain.call(p))+lift+0.095,p.y))
			if i==steps or j==LANES:
				continue
			var k:=i*(LANES+1)+j
			grid.add_index(k)
			grid.add_index(k+LANES+1)
			grid.add_index(k+1)
			grid.add_index(k+1)
			grid.add_index(k+LANES+1)
			grid.add_index(k+LANES+2)
	grid.generate_normals()
	return grid.commit()
