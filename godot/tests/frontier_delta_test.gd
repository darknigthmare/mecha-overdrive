extends SceneTree
## Three junctions per world, any steering input, no modal choice.
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const Course := preload("res://scripts/world/frontier_course.gd")
const Archive := preload("res://scripts/race/replay_archive.gd")
const STEP := 1.0/120.0
const FILE := "user://test_delta.mor"
var failures := 0
var capture := "--capture" in OS.get_cmdline_user_args()


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		push_error(why)


func _snap(id: String) -> void:
	if not capture: return
	await create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://../.tmp/world218")
	DirAccess.make_dir_recursive_absolute(folder)
	_check(root.get_texture().get_image().save_jpg(folder.path_join(id+".jpg"),0.97)==OK,"Save "+id)


func _run() -> void:
	var input := MechaOverdriveApp.new()
	input._register_input_defaults()
	input.free()
	var save := root.get_node("SaveSystem") as SaveSystemService
	save.profile = save._default_profile()
	save._save_path = "user://qa_delta.json"
	save._temp_path = "user://qa_delta.tmp"
	save._backup_path = "user://qa_delta.bak"
	save.profile.settings.tv_voice = false
	var session := root.get_node("GameSession") as GameSessionService
	save.profile.settings.large_text = true
	save.profile.settings.reduced_motion = true
	var total := 0
	var all_craft := "--all" in OS.get_cmdline_user_args()
	for id: String in Atlas.FORKS:
		var course := Course.new(id)
		_check(course.forks.size()==3 and course.route.size()==11,"Three choices "+id)
		var primary:=Course.new(Atlas.routes_for(course.zone)[0])
		_check(primary.obstacles==course.obstacles,"Terrain changed "+id)
		_check(primary.starts[id]==course.route[0] and primary.starts.size()==6,"Six starts "+id)
		for index: int in course.forks:
			_measure(course,index)
		for craft in GameDatabase.get_all_chassis():
			if not all_craft and craft.id!="tracked": continue
			for path in 8:
				_run_line(course,craft.id,path)
				total+=1
	await _game(session,save)
	await create_timer(0.35).timeout
	print("DELTAS | ",total," lines, 18 junctions, radar, recovery, both gates, TV and podium. ",failures," failures")
	quit(int(failures>0))


func _measure(course: Course,index: int) -> void:
	var a:=course.route[index]
	var b:Vector2=course.forks[index]
	_check(a.distance_to(b)>265 and Atlas.detour(course.id,index)>20,"Genuine shortcut")
	for end: Vector2 in [a,b]:
		for i: int in [index-1,index+1]:
			for rock in course.obstacles:
				var pos:=Vector2(rock.x,rock.y)
				var edge:=Geometry2D.get_closest_point_to_segment(pos,course.route[i],end)
				_check(edge.distance_to(pos)>rock.z+39.9,"Narrow gate "+course.id)
	var pilot:=RacerState.new().configure({"is_player":true,"frontier":course})
	var drive:=pilot.frontier
	drive.next=index
	drive.p=course.route[index-1]
	var origin:=drive.p
	for gate: Vector2 in [a,b,a]:
		drive.yaw=origin.angle_to_point(gate)
		drive._suggest()
		_check((drive.choices==8)==(gate==b),"Heading feedback "+course.id+" "+str(index))
	# The HUD points at blue. A sideways drift through gold must still win.
	var axis:=origin.direction_to(b)
	drive.p=b+axis*61.0
	pilot.heat=0.8
	pilot.boost_energy=0.03
	drive._gate_step(pilot,b-axis*64.0,STEP)
	_check(drive.next==index+1 and drive.choices==Course.fork_bit(index),"Swept acceptance")
	_check(pilot.boost_energy==1.0 and pilot.heat<0.7,"Charge and cool")
	drive.p=a
	drive.reset(pilot)
	_check(drive.p.distance_to(b)<20,"Recover on actual lane")
	_check(drive.next==index+1 and drive.choices==Course.fork_bit(index),"No duplicate credit")
	for gold: bool in [true,false]:
		drive.next=index
		drive._selected=index
		drive.choices=8 if gold else 0
		var goal:=b if gold else a
		drive.p=origin.move_toward(goal,(origin.distance_to(goal)-Course.GATE)*0.5)
		drive._gate_step(pilot,drive.p,STEP)
		var expected:float=lerpf(course.prefix[index-1],course.prefix[index],0.5)
		_check(absf(pilot.distance-expected)<0.001,"Fair halfway score")
		drive.choices ^= 8
		drive._gate_step(pilot,drive.p,STEP)
		_check(absf(pilot.distance-expected)<0.001,"Stationary steering cannot change ranking")


func _run_line(course: Course, chassis: String, itinerary: int) -> void:
	var pilot:=RacerState.new().configure({"chassis_id":chassis,"frontier":course,"seed":523,"grid_index":2})
	var drive:=pilot.frontier
	var context:={"elapsed":0.0,"grip":0.77,"race_active":true}
	const DT:=1.0/25.0
	var hits:=0
	var at:=0.0
	for tick in 6100:
		context.elapsed=(tick+1)*DT
		var idx:=drive.next
		if course.forks.has(idx) and drive._selected!=idx:
			drive._selected=idx
			drive.choices=(drive.choices & 7) | (8 if itinerary & Course.fork_bit(idx) else 0)
		pilot.step(DT,pilot.ai_controls(context),context)
		if drive.hit>0.0 and at<=0.0: hits+=1
		at=drive.hit
		if pilot.finished: break
	var code:="%s,%s,%d"%[course.id,chassis,itinerary]
	_check(pilot.finished and drive.resets==0 and drive.choices==itinerary,"Incomplete "+code)
	print("LANES,%s,%.3f,%.2f,%d,%d"%[code,pilot.finish_time,drive.travelled,drive.resets,hits])


func _game(session: GameSessionService,save: SaveSystemService) -> void:
	var menu := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate() as MainMenuScreen
	root.add_child(menu)
	await process_frame
	for button: String in ["Play","Frontier","Zone_oree"]:
		(menu.find_child(button,true,false) as Button).pressed.emit()
	var route:=menu.find_child("Route_or_delta",true,false) as Button
	route.grab_focus()
	await _snap("delta-plan")
	route.pressed.emit()
	(menu.find_child("Craft_tracked",true,false) as Button).pressed.emit()
	await _snap("delta-brief")
	menu.queue_free()
	await process_frame
	var settings:=session.configure({"mode":"quick","track_id":"or_delta","category_chassis_id":"tracked"})
	var race:=RaceController.new()
	root.add_child(race)
	race.start(settings)
	race.set_process(false)
	race._running=true
	race._briefing_remaining=0
	race._countdown=0
	race._hud.hide_race_briefing()
	race._apply_player_camera_mode()
	race._weather.phase="day"
	race._weather.filter="clear"
	var pilot:=race._player as RacerState
	var drive:=pilot.frontier
	var map:=race._chart
	for i in range(1,map.route.size()):
		drive.deck=-1
		drive.p=map.point(i,5)
		drive.yaw=map.route[i-1].angle_to_point(drive.p)
		drive.motion=drive.yaw
		race._elapsed+=5.0
		race._step_simulation(STEP)
		if i==1:
			var gold:Vector2=map.forks[2]
			for goal: Vector2 in [map.route[2],gold]:
				drive.yaw=drive.p.angle_to_point(goal)
				drive.motion=drive.yaw
				race._step_simulation(STEP)
				race._update_racer_visuals(0.1)
				race._update_camera(2)
				race._update_feedback()
				_check(race._territory._gold.visible and race._territory._gate.visible,"Both gates")
				_check(race._guide.target==goal and race._hud.radar.destination==goal,"HUD switches")
				await _snap("delta-gold" if goal==gold else "delta-short")
			race._hud.force_mobile_controls(true)
			await _snap("delta-touch")
			race._hud.force_mobile_controls(false)
			var button:=InputEventAction.new()
			button.action=&"race_map"
			button.pressed=true
			race._hud._unhandled_input(button)
			var book:=race._hud.journal
			_check(book.visible and book._race_note.text.contains("OR   +"),"Detours visible")
			await _snap("delta-map")
			book._next.pressed.emit()
			if capture:
				race._hud.hide()
				var center:=map.route[1].lerp(map.route[3],0.5)
				var back:=map.route[3].direction_to(map.route[1])
				race._camera.position=map.location(center+back*404.0)+Vector3.UP*201
				race._camera.look_at(map.location(center))
				await _snap("delta-over")
				race._hud.show()
		elif i==2:
			race._update_racer_visuals(0.1)
			race._update_camera(2)
			race._update_feedback()
			_check(not race._territory._gold.visible and drive.choices==1,"Hide the other choice")
	_check(drive.choices==5 and pilot.finished and session.last_result.get("choices")==5,"Finish line 101")
	_check(Dictionary(save.load_profile().rally_badges).get("or_delta")==3,"Three badges")
	_check(Archive.write(race._tape,FILE),"Save TV")
	var tape:=Archive.read(FILE)
	_check(tape!=null,"Read TV")
	if tape:
		_check(tape.at(tape.clock[-1]).player.choices==5 and tape.at(11.0).player.choices==1,"TV seek across choices")
		tape.samples[14]=1
		_check(Archive.write(tape,FILE) and Archive.read(FILE)==null,"Reject an early branch")
		tape.samples[14]=16
		_check(Archive.write(tape,FILE) and Archive.read(FILE)==null,"Reject extra bits")
	race.queue_free()
	await process_frame
	var results:=(load("res://scenes/results.tscn") as PackedScene).instantiate() as ResultsScreen
	root.add_child(results)
	results.present(session.last_result)
	_check(results.result_summary.text.contains("OR   ›   COURT   ›   OR"),"Podium recall")
	await _snap("delta-results")
	results.queue_free()
	await process_frame
