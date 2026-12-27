extends RefCounted
## Each pilot owns a selection and a 4-bit scorecard. No route array is
## reordered. All 24 permutations are legal in exactly the same world.
const Course := preload("res://scripts/world/frontier_course.gd")
const FULL := 15
const FINISH := 5
var course: Course
var target := 1
var following := 2
var mask := 0
var last := 0
var _order: Array[int] = [1,2,3,4,FINISH]


func _init(chart: Course, grid: int) -> void:
	course = chart
	if grid%4 in [1,2]:
		_order.assign(alternative(chart))
	_select()


# A route to B that passes through A actually collects A. Reject that
# false alternative even if its raw distance is the best of the remaining
# permutations. Allow room for lateral traffic along the chosen segment.
static func alternative(chart: Course) -> Array:
	var shortest := INF
	var order: Array = [1,2,3,4,FINISH]
	var scores := options(chart,chart.route[0],0)
	for i in range(2,FINISH):
		var choice: Dictionary = scores[i]
		var path: Array = choice.order
		if choice.metres>=shortest: continue
		var a := chart.route[0]
		var clear := true
		for k in range(0,path.size()-2):
			var b := chart.route[path[k]]
			for j in range(k+1,path.size()-1):
				var gate := chart.route[path[j]]
				if Geometry2D.get_closest_point_to_segment(gate,a,b).distance_to(gate)<Course.GATE+20:
					clear = false
					break
			if not clear: break
			a = b
		if clear:
			shortest = choice.metres
			order = path
	return order


static func claimed(bits: int, i: int) -> bool:
	return i>=1 and i<=4 and (bits & (1<<(i-1)))!=0


static func valid(bits: int, focus: int, step: int) -> bool:
	if bits<0 or bits>FULL:
		return false
	if bits==FULL:
		return focus==FINISH and (step==5 or step==6)
	if focus<1 or focus>4 or claimed(bits,focus):
		return false
	var count := 0
	for i in range(1,5):
		count += int(claimed(bits,i))
	return step==count+1


static func best_order(chart: Course) -> Array:
	return _best(chart,chart.route[0],0).order


func plan(value: String) -> void:
	if mask or not Course.Atlas.bearing_valid(course.id,value): return
	for i in 4:
		_order[i]=value.unicode_at(i)-64
	_select()


func _select() -> void:
	target = _order[0]
	following = _order[1] if _order.size()>1 else FINISH


func cycle() -> bool:
	if _order.size()<3:
		return false
	var prior: int = _order.pop_front()
	_order.insert(_order.size()-1,prior)
	_select()
	return true


# Evaluate at most 4! segments, only when opening the paused chart or
# choosing a new target. This changes neither the score nor the AI routes.
static func options(chart: Course, position: Vector2, taken: int) -> Dictionary:
	var choices := {}
	for i in range(1,FINISH):
		if not claimed(taken,i):
			var rest := _best(chart,chart.route[i],taken | (1<<(i-1)))
			var order: Array = rest.order
			order.push_front(i)
			choices[i] = {"order": order, "metres": position.distance_to(chart.route[i])+float(rest.metres)}
	return choices


static func _best(chart: Course, position: Vector2, taken: int) -> Dictionary:
	if taken==FULL:
		return {"order":[FINISH],"metres":position.distance_to(chart.route[FINISH])}
	var scores := options(chart,position,taken)
	var best := {"metres":INF}
	for candidate: Dictionary in scores.values():
		if float(candidate.metres)<float(best.metres):
			best = candidate
	return best


func guide(first: int, from: Vector2) -> bool:
	if first<1 or first>=FINISH or claimed(mask,first):
		return false
	_order.assign(options(course,from,mask)[first].order)
	_select()
	return true


func closest(p: Vector2) -> float:
	var best := INF
	for i in _order:
		if i!=FINISH or mask==FULL:
			best = minf(best,p.distance_squared_to(course.route[i]))
	return sqrt(best)


func collect(a: Vector2, b: Vector2) -> bool:
	for i in _order:
		if i==FINISH and mask!=FULL:
			continue
		var point := course.route[i]
		var close := Geometry2D.get_closest_point_to_segment(point,a,b)
		if point.distance_squared_to(close) > Course.GATE*Course.GATE:
			continue
		last = i
		if i!=FINISH:
			mask |= 1<<(i-1)
			_order.erase(i)
			_select()
		return true
	return false
