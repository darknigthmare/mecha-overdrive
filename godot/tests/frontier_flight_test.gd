extends SceneTree
## Magnetic rings, input only from a standstill 220 m back. Headless checks
## the stock chassis matrix. --capture also shows the jump and the free map.
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const Course := preload("res://scripts/world/frontier_course.gd")
const Guide := preload("res://scripts/race/frontier_guide.gd")
const Tape := preload("res://scripts/race/finish_tape.gd")
const Archive := preload("res://scripts/race/replay_archive.gd")
const ANGLES := {"kharis":[0,6,0,0,0,2],"nacre":[0,0,0,1,10,0],"vesper":[0,0,1,0,0,0],"silex":[0,0,0,0,0,0],"oree":[1,11,8,7,8,2],"ione":[11,5,0,7,7,11]}
const STEP := 1.0/120.0
const FILE := "user://qa_jump.mor"
var failed := 0
var flights := 0
var capture := "--capture" in OS.get_cmdline_user_args()
var stats := {}


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, why: String) -> void:
	if not ok:
		failed += 1
		push_error(why)


func _snap(label: String) -> void:
	if not capture:
		return
	await create_timer(0.27).timeout
	await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://../.tmp/world218")
	DirAccess.make_dir_recursive_absolute(folder)
	_check(root.get_texture().get_image().save_jpg(folder.path_join(label+".jpg"),0.96)==OK,"Save QA frame")


func _run() -> void:
	var save := root.get_node("SaveSystem") as SaveSystemService
	save._save_path = "user://test_freejump.json"
	save._temp_path = "user://test_freejump.tmp"
	save._backup_path = "user://test_freejump.bak"
	save.profile = save._default_profile()
	save.profile.settings.tv_voice = false
	stats = Dictionary(save.profile.stats).duplicate(true)
	var funds: int = save.profile.credits
	_check(not save.record_jump("silex",6,80) and not save.record_jump("kharis",0,250),"Invalid ramp or value")
	var damaged := save._sanitize_profile({"jump_records":{"vesper":{"0":65,"1":null,"2":-1,"3":88.5,"4":224,"7":58}}})
	_check(damaged.jump_records.vesper=={"0":65},"Malformed records")
	var game := MechaOverdriveApp.new()
	game._register_input_defaults()
	game.free()
	var weak := 1000
	for zone: String in Atlas.WORLDS:
		var course := Course.new(Atlas.routes_for(zone)[0])
		var guide := Guide.new(course,true,save)
		var unique := {}
		for id in Atlas.routes_for(zone):
			var route := Course.new(id)
			if not route.rush:
				_check(Array(route.springs).max()>=0,"No launch option on "+id)
			for index in route.springs:
				if index>=0: unique[index] = true
		_check(unique.size()==6,zone+" six permanent rings")
		for i in 6:
			var goal: Array = Atlas.FLIGHTS[zone][i]
			var low := 1000
			for craft in GameDatabase.get_all_chassis():
				var state := RacerState.new().configure({"chassis_id":craft.id,"is_player":true,"frontier":course,"roam":true})
				_line_up(state,zone,i)
				var pilot := state.frontier
				var controls := {"throttle":1.0}
				var context := {"grip":0.95,"race_active":true}
				var peak := 0.0
				for tick in 1360:
					controls.boost = pilot.p.distance_to(goal[0])<115 or pilot.flight>=0
					state.step(STEP,controls,context)
					peak = maxf(peak,pilot.lift)
					if pilot.landing>0.0:
						break
				var length := floori(pilot.flight_m) if pilot.clean and pilot.last_flight==i else 0
				_check(length>=int(goal[2]) and pilot.jumps==1 and peak>2.7 and peak<6.3 and pilot.lift==0,"%s/%d %s %d vs %d at %.2f m" % [zone,i,craft.id,length,goal[2],peak])
				low = mini(length,low)
				flights += 1
				if craft.id=="biped":
					guide = Guide.new(course,true,save)
					var data := state.snapshot()
					data.jumps = 1
					guide.update(data,8.0)
					_check(guide.records.get(str(i),0)==length,"Clean jump saved from landing")
					_check(save.record_jump(zone,i,length-1) and int(save.profile.jump_records[zone][str(i)])==length,"A shorter jump cannot replace a record")
			weak = mini(weak,low)
			print("JUMP,",zone,",",i,",",low,",",goal[2])
		var restored := save.load_profile()
		_check(Atlas.marks(zone,restored.jump_records[zone])==6,"Scores retained")
		_check((Atlas.GLIDE_PAINT in restored.unlocked_paints)==(zone in ["silex","oree","ione"]),"Pulsar retained")
		_check((Atlas.HALO_PAINT in restored.unlocked_paints)==(zone=="ione"),"Halo after 36 jumps")
		var stationary := RacerState.new().configure({"is_player":true,"frontier":course,"roam":true})
		var drive := stationary.frontier
		drive.p = Atlas.FLIGHTS[zone][0][0]
		stationary.step(STEP,{},{"race_active":true})
		_check(drive.jumps==0,"No launch at rest")
		stationary.speed = 48
		stationary.step(STEP,{},{"race_active":true})
		_check(drive.flight==0,"Launch at speed")
		_check(stationary.reset_to_checkpoint(0.0) and drive.flight<0 and drive.lift==0 and drive.last_flight<0,"Reset cancels the flight")
	_check(stats==save.profile.stats and funds==save.profile.credits,"No races won or currency from jumps")
	await _render(save)
	print("FLIGHT ",flights," jumps, 36 permanent goals, minimum stock range ",weak," m, ",failed," failures")
	quit(1 if failed>0 else 0)


func _line_up(state: RacerState, zone: String, ramp: int) -> void:
	var drive := state.frontier
	drive.yaw = float(ANGLES[zone][ramp])*TAU/12.0
	drive.motion = drive.yaw
	drive.p = Atlas.FLIGHTS[zone][ramp][0]-Vector2.from_angle(drive.yaw)*220


func _render(save: SaveSystemService) -> void:
	var session := root.get_node("GameSession") as GameSessionService
	for roam: bool in [true,false]:
		var race := RaceController.new()
		root.add_child(race)
		var config := session.configure({"mode":"quick","track_id":"kh_solar","category_chassis_id":"tracked","roam":roam})
		race.start(config)
		race.set_process(false)
		race._countdown = 0.0
		race._briefing_remaining = 0
		race._running = true
		race._hud.hide_race_briefing()
		race._apply_player_camera_mode()
		var me := race._player as RacerState
		_line_up(me,"kharis",0)
		if roam:
			race._select_waypoint(12)
		var drive := me.frontier
		var clock := -1.0
		var peak := 0.0
		var approach := false
		race._on_mobile_control_changed(&"race_accelerate",1)
		for frame in 345:
			if frame==72:
				race._on_mobile_control_changed(&"race_boost",1)
			race._process(1.0/30.0)
			if frame==0: race._update_camera(2.0)
			if not approach and drive.p.distance_to(Atlas.FLIGHTS.kharis[0][0])<110:
				approach = true
				await _snap("jump-approach" if roam else "jump-course")
			if drive.lift>peak:
				peak=drive.lift
				clock=race._elapsed
			if drive.flight>=0 and drive.vertical<0 and drive.vertical> -1.0 and drive.lift>3.0:
				if roam:
					_check(race._hud.radar.car.get("jump_goal")==54 and "DEMI" not in race._hud.radar.trip,"Live goal replaces return prompt")
				await _snap("jump-up" if roam else "jump-run")
			if drive.last_flight>=0 and drive.flight<0:
				break
		_check(peak>3.5 and drive.last_flight==0 and drive.clean,"Fixed ticks reach apex and landing")
		await _snap("jump-down" if roam else "jump-bonus")
		if roam:
			race._hud.show_pause(true)
			race._on_hud_pause(true)
			race._hud.journal_button.pressed.emit()
			await _snap("jump-records")
			_check(save.profile.stats==stats,"No official podium from field challenge")
		else:
			_check(Archive.write(race._tape,FILE),"Write packed vertical channels")
			var recovered := Archive.read(FILE)
			_check(recovered!=null,"Read flight")
			if recovered:
				var entry: Dictionary = recovered.at(clock).player
				_check(absf(entry.lift-peak)<0.05 and absf(entry.vertical)<1 and entry.drive_wear==Vector2.ZERO,"Apex replay after reload")
				var pose := race._pose(entry)
				_check(absf(pose.origin.y-race._chart.height(entry.xz)-peak)<0.05,"Lift in replay pose")
			var a := race._racers[0] as RacerState
			var b := race._racers[1] as RacerState
			a.frontier.p = b.frontier.p
			a.frontier.lift = b.vehicle_height+0.5
			race._frontier_contacts(STEP)
			_check(a.frontier.p==b.frontier.p,"Pass above a competitor")
			a.frontier.lift = 0
			race._frontier_contacts(STEP)
			_check(a.frontier.p!=b.frontier.p,"Ground collision")
			var position := a.frontier.p
			var transfer := {}
			race.retry_requested.connect(func(cfg: Dictionary) -> void: transfer.merge(cfg))
			race._on_hud_pause(true)
			race._hud.show_pause(true)
			(race._hud.find_child("ExploreHere",true,false) as Button).pressed.emit()
			_check(transfer.get("roam",false) and Vector2(transfer.arrival.x,transfer.arrival.y).distance_to(position)<0.03,"Leave race to explore")
		race.queue_free()
		await process_frame
	await create_timer(0.28).timeout
