extends SceneTree
## Microbenchmarks for both ford choices plus the full player, chart,
## approach advice, clock, archive and historical course integration.
const Course := preload("res://scripts/world/frontier_course.gd")
const Archive := preload("res://scripts/race/replay_archive.gd")
const STEP := 1.0/120.0
const FILE := "user://test_tide.mor"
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
	save._save_path = "user://qa_ford.json"
	save._temp_path = "user://qa_ford.tmp"
	save._backup_path = "user://qa_ford.bak"
	save.profile.settings.tv_voice = false
	var session := root.get_node("GameSession") as GameSessionService
	var total := 0
	for id: String in ["na_isles","na_surge"]:
		var chart := Course.new(id)
		var ford := chart.fords[chart.tide_leg]
		var low := Course.Tide.PERIOD-ford.phase
		var high := low+Course.Tide.PERIOD*0.5
		_check(ford.water(low)==0 and ford.water(high)==1 and ford.water(high+56)==1,"Cycle extrema")
		_check(ford.until_change(low)==7 and ford.until_change(high)==7,"Countdown")
		_check(chart.pads[ford.gate].distance_to(ford.shoal(0))<1.0,"Permanent dry boost")
		for sample in 201:
			var p := ford.shoal(ford.reach*(sample*0.01-1.0))
			var field := chart.inundation(p,high,chart.loose(p,chart.bed(p)))
			_check(field.x<0.01 and field.y<0.01 and field.z>0.99,"Dry route all the way")
			for rock in chart.obstacles:
				_check(p.distance_to(Vector2(rock.x,rock.y))>rock.z+20,"Wide clear bypass")
		for craft in GameDatabase.get_all_chassis():
			var state := RacerState.new().configure({"chassis_id":craft.id,"frontier":chart,"grid_index":1})
			var drive := state.frontier
			drive.p = ford.center
			var grip := drive.surface_factor(low)
			_check(grip>drive.surface_factor(high)+0.30 and drive.current>0.99,"Grip "+craft.id)
			drive.lift=3.0
			drive.surface_factor(high)
			_check(drive.current==0,"No drag in flight")
			var direct := _drive(chart,ford,craft.id,low,false)
			var flood := _drive(chart,ford,craft.id,high,false)
			var terrace := _drive(chart,ford,craft.id,high,true)
			_check(flood>direct+0.31,"Speed delta "+craft.id)
			_check(direct<terrace and terrace<flood,"Time advantage reverses at high tide "+craft.id)
			print("TIDE,%s,%s,%.3f,%.3f,%.3f"%[id,craft.id,direct,flood,terrace])
			total+=3
		var settings := session.configure({"mode":"quick","track_id":id,"category_chassis_id":"tracked","racer_count":2})
		_check(String(settings.record_key).ends_with("+rally2"),"New Nacre timing class")
		var race := RaceController.new()
		root.add_child(race)
		race.start(settings)
		race.set_process(false)
		race._running = true
		race._briefing_remaining=0
		race._countdown=0
		race._hud.hide_race_briefing()
		race._apply_player_camera_mode()
		var pilot := race._player as RacerState
		var world := race._territory
		_check(world._floats.size()==8 and world._tidal!=null,"Two banks")
		var player := pilot.frontier
		player.p=ford.center-ford.axis*142
		player.yaw=ford.axis.angle()
		player.motion=player.yaw
		player.next=ford.gate
		for i in 168:
			race._step_simulation(STEP)
		_check(race._tape.config.get("tide_version")==1 and Archive.write(race._tape,FILE),"Versioned movie")
		var tape := Archive.read(FILE)
		_check(tape!=null,"Round trip")
		if tape:
			var movie := tape.config.duplicate(true)
			movie.erase("tide_version")
			tape.config=movie
			_check(Archive.write(tape,FILE) and Archive.read(FILE)!=null,"Previous format accepted")
			var probe := RaceController.new()
			probe._prepare(movie)
			_check(not probe._track_spec().tides and Course.new(id,false).fords.is_empty(),"No retroactive flood")
			probe.free()
			tape.config["tide_version"]=9
			_check(not Archive.write(tape,FILE),"Unknown tide version rejected")
		for clock: float in [low,high]:
			race._elapsed=clock
			race._weather.phase="day"
			race._weather.filter="clear"
			race._update_racer_visuals(0.1)
			race._update_camera(2)
			race._update_feedback()
			var data := race._hud.radar.car
			_check(data.get("tide_clock")==clock and data.has("tide"),"Live tide advice")
			var amounts: Vector2 = world._tidal.get_shader_parameter("waterline")
			_check(amounts[chart.tide_leg]==ford.water(clock),"Rendered water")
			var name := id+("-low" if clock==low else "-high")
			await _snap(name)
			if capture:
				race._hud.hide()
				race._camera.position = chart.location(ford.center-ford.axis*216+ford.right*44)+Vector3.UP*73
				race._camera.look_at(chart.location(ford.center-ford.right*41))
				await _snap(name+"-over")
				race._hud.show()
			var button := InputEventAction.new()
			button.action=&"race_map"
			button.pressed=true
			race._hud._unhandled_input(button)
			race._process(0.12)
			var journal := race._hud.journal
			_check(race._paused and race._elapsed==clock and journal.visible and journal._race_note.text.contains(ford.forecast(clock)),"Pause and forecast")
			if clock==high: await _snap(id+"-chart")
			journal._next.pressed.emit()
			_check(not race._paused,"Return to race")
			race._hud.show_pause(true)
			race._on_hud_pause(true)
			race._hud.journal_button.pressed.emit()
			journal._next.pressed.emit()
			_check(race._paused and not journal.visible and race._hud._pause_overlay.visible,"Return to pause when entered there")
			race._hud._resume()
			var marker := world._floats[chart.tide_leg*4]
			var before := marker.position
			world.reduced=true
			world.present(clock+14,{})
			_check(absf(marker.position.y-before.y)>3.7,"Reduced mode retains safety information")
			world.present(clock,{})
			_check(marker.position==before,"Seek")
			world.reduced=false
		# Scrub across a full cycle and back on an actual serialized movie.
		# A sampler interpolates poses while the surface follows the requested clock.
		var old_balance := int(save.profile.credits)
		for j in 540:
			race._tape.record(1.5+j*0.1,race._snapshots)
		_check(Archive.write(race._tape,FILE),"Save full cycle")
		var replay:=Archive.read(FILE)
		_check(replay!=null,"Read full cycle")
		if replay:
			race.open_recording(replay,func() -> void: pass)
			for stamp: float in [high,low,high,1.0,low]:
				race._replay._jump(stamp)
				var levels: Vector2=world._tidal.get_shader_parameter("waterline")
				_check(is_equal_approx(levels[chart.tide_leg],ford.water(stamp)),"TV tide "+str(stamp))
				var buoy:=world._floats[chart.tide_leg*4]
				var expected:=float(buoy.get_meta("bed"))+0.58+3.82*ford.water(stamp)
				_check(absf(buoy.position.y-expected)<0.001,"TV tide marker")
			race._replay._close()
		_check(save.profile.credits==old_balance,"Replay has no rewards")
		race.queue_free()
		await process_frame
		var guide:=preload("res://scripts/race/frontier_guide.gd").new(chart,true,save)
		guide.nearest(ford.start)
		guide.mail.accept(0,0)
		var courier:=RacerState.new().configure({"chassis_id":"tracked","frontier":chart,"roam":true})
		courier.frontier.p=ford.center-ford.axis*142
		courier.frontier.yaw=ford.axis.angle()
		for stamp: float in [low,high]:
			var sample:=courier.snapshot()
			guide.update(sample,stamp)
			_check(guide.mail.active() and sample.get("tide_clock")==stamp and sample.get("ford_tip")==ford.advice(courier.frontier.p,stamp,0.0),"Mail forecast "+id)
	var old := session.configure({"mode":"quick","track_id":"or_seed","category_chassis_id":"tracked"})
	_check(String(old.record_key).ends_with("+rally1"),"Other time brackets unchanged")
	await create_timer(0.25).timeout
	print("TIDES | ",total," lines, ",failures," failures")
	quit(1 if failures>0 else 0)


func _drive(chart: Course, ford: Course.Tide, craft: String, phase: float, bank: bool) -> float:
	var pilot := RacerState.new().configure({"chassis_id":craft,"frontier":chart,"grid_index":0})
	var drive := pilot.frontier
	drive.p=ford.start
	drive.next=ford.gate
	drive.yaw=ford.axis.angle()
	drive.motion=drive.yaw
	pilot.speed=46
	var now := phase-ford.reach/pilot.speed
	drive.controls(pilot,[],now)
	_check(drive._ford_choice==int(ford.water(phase)>0.5),"AI forecasts arrival")
	drive._ford_choice=int(bank)
	for tick in 2300:
		var input := drive.controls(pilot,[],now)
		input.boost=false
		pilot.step(STEP,input,{"elapsed":now,"race_active":true})
		if drive.next>ford.gate:
			_check(not bank or drive.last_pad==ford.gate,"Dry line charges "+craft)
			_check(drive.resets==0,"No recovery")
			return tick*STEP
		now+=STEP
	_check(false,"Missed exit "+craft)
	return INF
