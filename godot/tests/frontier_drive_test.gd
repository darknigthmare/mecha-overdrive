extends SceneTree

const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const Course := preload("res://scripts/world/frontier_course.gd")
const State := preload("res://scripts/race/racer_state.gd")
const DB := preload("res://scripts/data/game_database.gd")

var failures := 0


func expect(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failures += 1


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var total := 0
	var recoveries := 0
	var pads := 0
	var meters := 0.0
	for id: String in Atlas.ROUTES:
		var course := Course.new(id)
		expect(is_equal_approx(course.length,Atlas.length_for(id)),id + " chart length")
		meters += course.length
		var rng := RandomNumberGenerator.new()
		rng.seed = 380
		var ai_times: Array[float] = []
		for craft in DB.get_all_chassis():
			var state := State.new().configure({"chassis_id":craft.id,"frontier":course,"seed":rng.randi_range(10,5900),"grid_index":total%8})
			var context := {"elapsed":0.0, "grip": 0.77,"race_active": true}
			var collected := 0
			const DT := 1.0/25.0
			for i in 7500:
				context.elapsed = float(i + 1) * DT
				var snap := state.step(DT,state.ai_controls(context),context)
				if snap.pad != collected:
					collected = snap.pad
					pads += 1
				if snap.finished:
					break
			expect(state.finished and state.frontier.next == course.route.size(),"%s %s stuck at %s %s" % [id,craft.id,state.frontier.next,state.frontier.p])
			if state.frontier.resets > 0:
				print("  recovery ",craft.id," ",state.frontier.resets)
			recoveries += state.frontier.resets
			ai_times.append(state.finish_time)
			total += 1
		print(id, "   m=",roundi(course.length),"   rocks=",course.obstacles.size(),"    t=",roundi(ai_times.min()),"–",roundi(ai_times.max()))
		if course.rush:
			_test_rush(course)
		else:
			_test_gates(course)
	expect(recoveries == 0,"Bots required checkpoint recovery")
	expect(pads > 0,"Bots never use a detour")
	print("Territories / ",total," finishes, ", roundi(meters), " m, ", pads," charges, ",recoveries," resets, ",failures," failures")
	quit(1 if failures else 0)


func _test_rush(course: Course) -> void:
	const Rush := preload("res://scripts/race/frontier_rush.gd")
	var alt := Rush.alternative(course)
	var option: Dictionary = Rush.options(course,course.route[0],0)[alt[0]]
	expect(alt[0]!=1 and float(option.metres)<course.length*1.055,"Competitive alternative "+course.id)
	for taken in range(16):
		var scores := Rush.options(course,course.route[0],taken)
		for index in range(1,5):
			expect(scores.has(index)!=Rush.claimed(taken,index),"Only unvisited signals")
			if not scores.has(index):
				continue
			var bits := taken
			var length := 0.0
			var start := 0
			var order: Array = scores[index].order
			expect(order[0]==index and order[-1]==Rush.FINISH,"Named first stop")
			for i: int in order:
				expect(not Rush.claimed(bits,i),"No repeat when plotting")
				length += course.route[start].distance_to(course.route[i])
				start = i
				if i<5:
					bits |= (1<<(i-1))
			expect(bits==15 and absf(length-float(scores[index].metres))<0.01,"Distance through the remaining stops")
	# Check all 24 permutations and every possible clear driving line.
	var count := 0
	for i in range(1,5):
		for j in range(1,5):
			if i==j: continue
			for k in range(1,5):
				if k in [i,j]: continue
				var racer := State.new().configure({"is_player":true,"frontier":course})
				var ctx := {"race_active":true}
				var drive := racer.frontier
				var last := course.route[0]
				var pos := 1
				drive.p = course.route[-1]
				racer.step(0.01,{},ctx)
				expect(not racer.finished and drive.next==1,"Finish locked")
				for n: int in [i,j,k,10-i-j-k,5]:
					var item := course.route[n]
					for rock in course.obstacles:
						var center := Vector2(rock.x,rock.y)
						expect(Geometry2D.get_closest_point_to_segment(center,last,item).distance_to(center)>rock.z+25,"Clear line "+course.id)
					drive.p = item
					drive.hunt.cycle()
					racer.step(0.01,{},ctx)
					racer.step(0.01,{},ctx)
					pos += 1
					expect(drive.next==pos and drive.hunt.last==n,"Any order, once per site")
					if pos==3:
						expect(racer.reset_to_checkpoint(0.0) and drive.p.distance_to(item)<22,"Return to last unique site")
					last = item
				expect(racer.finished and drive.hunt.mask==15 and drive.next==6,"All four before finish")
				count += 1
	expect(count==24,"Every order")


func _test_gates(course: Course) -> void:
	var racer := State.new().configure({"is_player":true,"frontier":course})
	var ctx := {"race_active":true}
	var drive := racer.frontier
	drive.p = course.route[-1]
	racer.step(0.01,{},ctx)
	expect(not racer.finished and drive.next == 1, "Cannot skip checkpoints")
	drive.p = course.route[1]
	racer.step(0.01,{},ctx)
	expect(drive.next == 2 and not racer.finished,"Collect in order")
	drive.p = course.route[-1]
	expect(racer.reset_to_checkpoint(course.length,1.0) and drive.p.distance_to(course.route[1]) < 22,"Recover at last valid gate")
	expect(not racer.reset_to_checkpoint(course.length),"Recovery has cooldown")
	for i in range(2,course.route.size()):
		drive.p = course.route[i]
		racer.step(0.01,{},ctx)
	expect(racer.finished and racer.laps_completed == 1,"Sprint finish")
	racer.configure({"is_player":true,"frontier":course,"roam":true})
	for p in course.route:
		racer.frontier.p = p
		racer.step(0.01,{},ctx)
	expect(not racer.finished and racer.distance == 0,"Exploration has no race result")
	var before := racer.frontier.p
	for i in 25:
		racer.step(0.04,{"brake":1.0},ctx)
	expect(racer.frontier.reversing and racer.frontier.p.distance_to(before) > 4.0,"Reverse in world space")
	expect(racer.snapshot().speed > 8.0, "Display actual speed in reverse")
	for stone in course.obstacles:
		var boulder := Vector2(stone.x,stone.y)
		racer.frontier.p = boulder
		racer.frontier.constrain(racer.vehicle_width)
		expect(racer.frontier.p.distance_to(boulder) > stone.z,"Escape exact rock centre")
		racer.frontier.p = boulder * 1.02
		racer.frontier.constrain(racer.vehicle_width)
		expect(racer.frontier.p.distance_to(boulder) > stone.z and racer.frontier.p==racer.frontier.p.clampf(-Course.EDGE,Course.EDGE), "Cliff and boundary intersection")
