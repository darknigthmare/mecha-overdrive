extends SceneTree
const Course := preload("res://scripts/world/frontier_course.gd")
const Stream := preload("res://scripts/visual/sector_stream.gd")
const Coast := preload("res://scripts/visual/coast_reflection.gd")
var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, msg: String) -> void:
	if not ok:
		errors+=1
		push_error(msg)

func _run() -> void:
	var pose := Transform3D(Basis.from_euler(Vector3(-0.2,0.82,0.03)),Vector3(10,9,-3))
	var reflected := Coast.reflected(pose)
	check(reflected.origin.y == -9 and is_equal_approx(reflected.basis.determinant(),1.0),"Mirrored basis")
	check(Coast.reflected(reflected).is_equal_approx(pose),"Restores the camera")
	var total := 0
	var peak := 0
	for id: String in Course.Atlas.FORKS:
		var course := Course.new(id)
		var queue := Stream.new()
		root.add_child(queue)
		queue.setup(course)
		var origin := course.route[1]
		var first := course.height(origin)
		var fork: Vector2 = course.forks[2]
		queue.advance(origin,0,85,2,2,0)
		check(queue.cache.is_empty() and queue.pending.size()>=10,"Delay")
		check(queue.pending[0]==Stream.key(origin),"Nearest first")
		check(queue.pending.has(Stream.key(fork)) and queue.pending.has(Stream.key(course.route[2])),"Two branches "+id)
		for j in 12: queue.advance(origin,0,85,2,2,100000)
		check(queue.cache.has(Stream.key(fork)) and queue.cache.has(Stream.key(course.route[2])),"Preload "+id)
		var mm := (queue.cache[Stream.key(origin)] as MultiMeshInstance3D).multimesh
		var amount := mm.instance_count
		var sample := mm.get_instance_transform(0) if amount else Transform3D.IDENTITY
		queue.advance(fork,PI,103,3,2,0)
		check(queue.requested[0]==Stream.key(fork) and queue.cache.has(Stream.key(fork)),"Unexpected turn")
		for i in 75:
			var p := Vector2(-810+i*21,460*sin(i*0.13))
			queue.advance(p,0 if i<32 else PI,120,4,2,100000)
			peak = maxi(peak,queue.cache.size())
			check(queue.cache.size()<=24 and queue.pending.size()<=19,"Bounded layer")
			check(queue.cache.has(Stream.key(p)),"Local priority")
		check(queue.evicted>0,"LRU exercise")
		queue.advance(origin,0,85,2,1,100000)
		check(queue.cache.size()<=16 and queue.cache.has(Stream.key(origin)),"Balanced")
		var other := (queue.cache[Stream.key(origin)] as MultiMeshInstance3D).multimesh
		check(other.instance_count==amount and (not amount or sample.is_equal_approx(other.get_instance_transform(0))),"Seed retained")
		queue.advance(origin,0,85,2,0)
		check(queue.cache.is_empty() and queue.pending.is_empty() and course.height(origin)==first,"Coarse terrain unchanged")
		total+=queue.built
		queue.free()
	var chart := Course.new("na_delta")
	var water := Coast.new()
	root.add_child(water)
	water.install(chart,ShaderMaterial.new())
	var cam := Camera3D.new()
	root.add_child(cam)
	var p := chart.fords[0].center
	cam.position = Vector3(p.x,6,p.y)
	check(water.in_view(cam),"Shoreline")
	cam.position.y=99
	check(not water.in_view(cam),"High altitude")
	cam.position.y= -1
	check(not water.in_view(cam),"Submerged")
	water.present(cam,0,2.0)
	check(not water.active and not water.capture,"No second viewport on Eco")
	cam.free()
	water.free()
	print("STREAM | 6 territories, ",total," sectors generated, peak ",peak,", ",errors," errors")
	quit(1 if errors else 0)
