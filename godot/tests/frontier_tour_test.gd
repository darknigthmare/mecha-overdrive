extends SceneTree
## Player channel, lights to podium. The test driver sends analog input only.
## --capture writes QA frames. --bench times actual frames without readbacks.
const Archive := preload("res://scripts/race/replay_archive.gd")
const FILE := "user://qa_frontier_tour.mor"
var failed := 0
var capture := "--capture" in OS.get_cmdline_user_args()
var race: RaceController
var session: GameSessionService
var me: RacerState
var result: Dictionary
var series := ""
var leg := -1


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, why: String) -> void:
	if not ok:
		failed += 1
		push_error(why)


func _snap(label: String) -> void:
	if not capture:
		return
	await create_timer(0.32).timeout
	await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://../.tmp/world218")
	DirAccess.make_dir_recursive_absolute(folder)
	_check(root.get_texture().get_image().save_jpg(folder.path_join(label + ".jpg"), 0.96) == OK, "capture")


func _grid(route: String, craft: String) -> void:
	var cfg: Dictionary
	if leg<0:
		cfg = session.configure({"mode":"quick","track_id":route,"category_chassis_id":craft,
			"difficulty":"rookie","seed":7080})
	else:
		cfg = session.configure({"mode":"grand_prix","championship_id":GameDatabase.Atlas.raid_id(series,craft),
			"new_championship":leg==0,"difficulty":"rookie","seed":7080})
		_check(cfg.track_id==route and cfg.stage==leg+1,"Fresh grid or resumed leg")
	race = RaceController.new()
	root.add_child(race)
	race.start(cfg)
	race.set_process(false)
	me = race._player as RacerState


func _input_tick() -> void:
	var axes := me.frontier.controls(me,race._snapshots,race._elapsed)
	race._on_mobile_control_changed(&"race_accelerate",axes.throttle)
	race._on_mobile_control_changed(&"race_brake",axes.brake)
	race._on_mobile_control_changed(&"race_right",maxf(0,axes.steer))
	race._on_mobile_control_changed(&"race_left",maxf(0,-axes.steer))
	race._on_mobile_control_changed(&"race_drift",float(axes.drift))
	race._on_mobile_control_changed(&"race_boost",float(axes.boost))


func _run() -> void:
	var app := MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
	var save := root.get_node("SaveSystem") as SaveSystemService
	save._save_path = "user://qa_frontier_tour.json"
	save._temp_path = "user://qa_frontier_tour.tmp"
	save._backup_path = "user://qa_frontier_tour.bak"
	save.profile = save._default_profile()
	save.profile.settings.tv_voice = false
	session = root.get_node("GameSession") as GameSessionService
	var args := OS.get_cmdline_user_args()
	if "--raid" in args:
		series = args[args.find("--raid")+1]
		var craft := args[args.find("--raid")+2]
		for i in 4:
			leg = i
			session.restore_championship()
			await _tour(save,GameDatabase.Atlas.RAIDS[series].routes[i],craft)
			_check(result.get("persisted",false) and result.get("round")==leg+1 and result.get("can_continue")== (leg<3),"Drive and record")
			var restored := save.load_profile()
			_check(Dictionary(restored.raid).get("round_index",-1)==(i+1 if i<3 else -1),"Raid slot after reload")
			if result.has("championship_standings"):
				print("LEG ",leg+1," ",String(result.track_id)," ",result.position,"/8, ", result.points, " pts. Leader ", result.championship_standings[0].pilot," ",result.championship_standings[0].points)
			if failed: break
	elif "--bench" in OS.get_cmdline_user_args():
		for pair: Array in [["kh_forge","tracked"],["na_rise","quadruped"],["ve_convoy","hover"],["si_port","monowheel"],["or_seed","hexapod"],["io_flash","centurion"]]:
			_grid(pair[0],pair[1])
			await _sample()
			race.queue_free()
			await process_frame
	elif "--single" in args:
		var pos := args.find("--single")
		await _tour(save,args[pos+1],args[pos+2])
	else:
		await _tour(save,"kh_solar","tracked")
		await _tour(save,"si_rush","monowheel")
	await create_timer(0.38).timeout
	print("TERRES LIBRES | Tour, ",failed," failures")
	quit(1 if failed>0 else 0)


func _tour(save: SaveSystemService, route: String, craft: String) -> void:
	result = {}
	_grid(route,craft)
	_check(race._grid_preview()[0].starting_place==8,"Briefing shows actual rear slot")
	var rush := race._chart.rush
	var tag := "raid-%s-%d-"%[series,leg] if leg>=0 else "rush-" if rush else ""
	race.race_finished.connect(func(board: Dictionary) -> void: result = board)
	var count_seen := false
	for i in 200:
		race._process(1.0/30.0)
		if race._countdown < 1 and not count_seen:
			count_seen = true
			_check(race._territory._lamps.size()==3 and race._territory._lamps[2].albedo_color==Color("ff3222"),"Three red countdown lights")
			await _snap(tag+"lights")
		if race._running:
			break
	_check(race._territory._lamps[0].albedo_color==Color("51ff96"),"Green launch")
	_check(count_seen and race._running and race._elapsed==0 and not race._false_start,"Start sequence")
	if rush:
		var first := me.frontier.hunt.target
		race._on_mobile_action_triggered(&"race_item")
		_check(me.frontier.hunt.target!=first and me.frontier.hunt.mask==0 and me.distance==0,"Switch guidance, not score")
	var seen := 1
	var peak := 0.0
	for frame in (10800 if leg>=0 else 4500):
		_input_tick()
		race._process(1.0/30.0)
		peak = maxf(peak,me.speed)
		if me.frontier.next != seen:
			_check(me.frontier.next==seen+1,"Sequential gates")
			seen = me.frontier.next
		if race._finished:
			break
		if frame==210:
			var map_button := InputEventAction.new()
			map_button.action = &"race_map"
			map_button.pressed = true
			race._hud._unhandled_input(map_button)
			var before_map := me.frontier.p
			var clock := race._elapsed
			race._process(0.13)
			_check(race._paused and race._hud.journal.visible and before_map==me.frontier.p and clock==race._elapsed,"Map freezes clock and pose")
			await _snap(tag+"map")
			if rush and leg<0:
				var active := me.frontier.hunt
				var journal := race._hud.journal
				var bits := active.mask
				var first := active.target
				var opts := journal._offers
				var best := first
				for key: int in opts:
					if float(opts[key].metres)<float(opts[best].metres):
						best = key
				var button := journal.find_child("Path%d"%best,true,false) as Button
				button.grab_focus()
				_check(active.target==first and journal._map.itinerary[0]==best,"Preview is separate from controls")
				await _snap("rush-best")
				button.pressed.emit()
				_check(me.frontier.p==before_map and active.target==best and active.mask==bits and race._elapsed==clock,"Changed guidance alone")
			else:
				race._hud._unhandled_input(map_button)
			_check(not race._paused and not race._hud.journal.visible,"Map resumes")
		if capture and frame in [13,70,155,292,400,555,750,910,1210]:
			await _snap(tag+"ride-%04d" % frame)
		if frame % 90 == 0:
			await process_frame
	_check(me.finished and not me.dnf and seen==race._chart.route.size() and me.frontier.resets==0,"All gates on wheels")
	_check(race.has_replay() and me.frontier.travelled>(1750 if rush else 3000) and peak>50,"Travel, telemetry and replay")
	print("DRIVE ",me.finish_time,"s ",me.frontier.travelled,"m ",seen-1," gates ",me.frontier.resets," resets, peak ",peak)
	if not me.finished:
		race.queue_free()
		return
	race._process(0.6)
	await _snap(tag+"line")
	_check(Archive.write(race._tape,FILE),"Save sprint archive")
	var restored := Archive.read(FILE)
	_check(restored!=null,"Read complete sprint")
	await create_timer(1.78).timeout
	_check(not result.is_empty() and result.get("finished",false) and result.get("badges",0)>0,"Podium transaction")
	if result.is_empty() or not restored:
		race.queue_free()
		return
	if rush:
		_check(int(restored.at(0.14).player.rush_target)==2 and int(restored.at(me.finish_time).player.rush_mask)==15,"Target and completed signals archived")
		var invalid := Archive.read(FILE)
		invalid.samples[19] = 1+32*(1+16)
		_check(Archive.write(invalid,FILE) and Archive.read(FILE)==null,"Reject an already collected target")
	var before := save.profile.duplicate(true)
	var board := (load("res://scenes/results.tscn") as PackedScene).instantiate() as ResultsScreen
	race.park_for_results()
	root.add_child(board)
	var transfer := {}
	race.retry_requested.connect(func(next: Dictionary) -> void: transfer.merge(next,true))
	board.replay_requested.connect(func() -> void: pass)
	board.explore_requested.connect(race.explore_here)
	board.present(result)
	_check(board.next_button.visible==(leg<0 or leg<3) and (board.next_button.text=="EXPLORER ICI")==(leg<0),"Roam transfer only for stand-alone races")
	await _snap(tag+"podium" if leg>=0 else "rush-podium" if rush else "sprint-podium")
	board.hide()
	await process_frame
	race.open_recording(restored,func() -> void: pass)
	for i in 4:
		race._replay.angle = i
		var point: float = me.finish_time * [0.09,0.27,0.51,0.81][i]
		race._replay._jump(point)
		var replay_point: Vector3 = race._visuals.player.global_position
		var xz: Vector2 = restored.at(point).player.xz
		_check(xz.distance_to(Vector2(replay_point.x,replay_point.z))<0.05 and race._camera.global_transform.is_finite(),"Round-trip frame %d"%i)
		await _snap((tag+"review-%d" if leg>=0 else "rush-review-%d" if rush else "sprint-review-%d")%i)
	_check(save.profile==before,"Archive grants no rewards")
	race._replay._close()
	var arrival := me.frontier.p
	var heading := me.frontier.yaw
	var clock := race._elapsed
	var phase := race._weather.strength
	if leg<0:
		board.show()
		board.next_button.pressed.emit()
		_check(transfer.has("arrival") and transfer.roam and not session.config.has("arrival"),"Scoped arrival hand-off after replay")
		_check(save.profile==before,"No second payment")
	board.queue_free()
	race.queue_free()
	await process_frame
	if leg<0 and not transfer.is_empty():
		race = RaceController.new()
		root.add_child(race)
		race.start(transfer)
		race.set_process(false)
		me = race._player
		_check(race._roam and race._running and race._racers.size()==1 and me.speed==0.0 and me.frontier.hunt==null,"Return alone at rest")
		_check(me.frontier.p.distance_to(arrival)<0.02 and absf(angle_difference(me.frontier.yaw,heading))<0.0001 and me.chassis_id==craft,"Arrive at correct location and yaw")
		_check(absf(race._elapsed-clock)<0.001 and absf(race._weather.strength-phase)<0.02,"Same sun and local weather")
		_check(not race._config.has("arrival") and not race._config.has("raid"),"No position in retries or other competitive grids")
		_check(race._territory._guide.visible and race._territory._destination==race._guide.target,"Matching world and HUD beacon")
		await _snap(tag+"here")
		transfer.clear()
		race.retry_requested.connect(func(next: Dictionary) -> void: transfer.merge(next,true))
		race._request_retry()
		_check(transfer.roam and not transfer.has("arrival"),"Reset to base camp")
		race.queue_free()
		await process_frame


func _sample() -> void:
	for i in 181:
		race._process(1.0/30.0)
		if race._running:
			break
	await process_frame
	var samples := PackedFloat32Array()
	var then := Time.get_ticks_usec()
	var start := then
	var calls := 0.0
	var primitives := 0.0
	while then-start < 14800000:
		_input_tick()
		race._process(clampf(get_root().get_process_delta_time(),0.001,0.066))
		await process_frame
		var now := Time.get_ticks_usec()
		if then-start >= 2400000:
			samples.append((now-then)*0.001)
			calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			primitives += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		then = now
	samples.sort()
	var n := samples.size()
	var ms := 0.0
	for value in samples:
		ms += value
	print("FRAMES %s %dx%d  n %d  %.2f fps  p50 %.2f ms  p95 %.2f ms  p99 %.2f ms  %.1f calls  %.1f prim  %.2f s  %.1f m" % [race._config.track_id,root.size.x,root.size.y,n,1000*n/ms,samples[n/2],samples[int(n*0.95)],samples[int(n*0.99)],calls/n,primitives/n,race._elapsed,me.frontier.travelled])
