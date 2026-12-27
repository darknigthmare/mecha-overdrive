extends SceneTree
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const Wind := preload("res://scripts/data/wind_wells.gd")
const Trap := preload("res://scripts/race/frontier_anemometer.gd")
const Course := preload("res://scripts/world/frontier_course.gd")
const DB := preload("res://scripts/data/game_database.gd")
const BEARINGS := {
	"ione": [192,278,136,38],
	"kharis": [106,184,84,264],
	"nacre": [140,216,30,74],
	"oree": [232,56,88,282],
	"silex": [304,354,140,40],
	"vesper": [200,198,78,176],
}
var failed := 0
var count := 0
var capture := "--capture" in OS.get_cmdline_user_args()
var calibrate := "--measure" in OS.get_cmdline_user_args()


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, why: String) -> void:
	if not ok:
		failed += 1
		push_error(why)


func _run() -> void:
	for zone: String in Atlas.WORLDS:
		var course := Course.new(Atlas.routes_for(zone)[0])
		for i in 4:
			var p := Wind.point(zone,i)
			for rock in course.obstacles:
				_check(p.distance_to(Vector2(rock.x,rock.y))>rock.z+66.0,"Core inside cliff")
			for craft in DB.get_all_chassis():
				_drive(course,i,craft.id,true)
				if calibrate: _drive(course,i,craft.id,false)
	_check(count==(480 if calibrate else 240),"Every class measured")
	if not calibrate: await _records()
	print("WIND | ",count," crossings, ",failed," failures")
	quit(1 if failed else 0)


func _drive(course: Course,i: int,id: String,boost: bool) -> void:
	var zone := course.zone
	var state := RacerState.new().configure({"chassis_id":id,"frontier":course,"roam":true})
	var goal := Wind.point(zone,i)
	var dir := deg_to_rad(BEARINGS[zone][i])
	state.frontier.p = goal-Vector2.from_angle(dir)*267.0
	state.frontier.yaw = dir
	state.frontier.motion = dir
	var sensor := Trap.new(zone,null,state.frontier.p)
	var context := {"elapsed":0.0, "grip": 0.77,"race_active": true}
	const DT := 1.0/30.0
	var gains:=0
	var hits:=0
	for tick in 610:
		context.elapsed = float(tick+1)*DT
		var distance := state.frontier.p.distance_to(goal)
		state.step(DT,{"throttle":1.0,"boost":boost and distance<115.0},context)
		var prev := state.boost_energy
		sensor.advance(state,DT,false)
		hits += int(state.frontier.hit>0.0)
		if sensor.completed>=0:
			_check(sensor.completed==i and is_equal_approx(minf(1.0,prev+0.38),state.boost_energy),"Recharged")
			gains+=1
		if state.frontier.travelled>=337.0: break
	var score := int(sensor.scores.get(str(i),0))
	_check(gains==1 and score>=Wind.MINIMUM and hits==0 and state.frontier.resets==0,"Passage %s %d %s %d"%[zone,i,id,score])
	if not calibrate: _check(score>=Wind.gold(zone,i),"Unattainable gold %s %d %s"%[zone,i,id])
	count+=1
	if calibrate: print("WIND,%s,%d,%s,%d,%d,%d,%d"%[zone,i,id,int(boost),score,gains,hits])


var save: SaveSystemService
var session: GameSessionService


func _records() -> void:
	var app:=MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
	save=root.get_node("SaveSystem") as SaveSystemService
	save.profile=save._default_profile()
	save._save_path="user://qa_wind.json"
	save._backup_path="user://qa_wind.bak"
	save._temp_path="user://qa_wind.tmp"
	save.profile.settings.dynamic_shadows=true
	save.profile.settings.large_text=true
	save.profile.settings.tv_voice=false
	session=root.get_node("GameSession") as GameSessionService
	var origin:=save.profile.duplicate(true)
	var bad:={"ione":{"0":123,"1":-7,"2":66,"3":850,"4":213},"oree":{"0":119.7,"1":false},"elsewhere":{"3":189}}
	_check(Wind.cleaned(bad)=={"ione":{"0":123}} and Wind.cleaned(14).is_empty(),"Reject bad records")
	_check(not save.record_wind("ione",4,45) and not save.record_wind("void",0,200),"Invalid target")
	save._temp_path="user://wind-no-folder/bad.tmp"
	_check(not save.record_wind("ione",0,200) and save.profile==origin,"Failed write rolls back")
	save._temp_path="user://qa_wind.tmp"
	for zone:String in Atlas.WORLDS:
		for i in 4:
			_check(save.record_wind(zone,i,110),"First run")
	_check(Wind.COPPER in save.profile.unlocked_paints and not Wind.BOREAL in save.profile.unlocked_paints,"Base paint")
	for zone:String in Atlas.WORLDS:
		for i in 4:
			_check(save.record_wind(zone,i,Wind.gold(zone,i)),"Qualified")
			_check(save.record_wind(zone,i,139),"Previously qualified")
	_check(Wind.tally(save.load_profile().wind_records)==Vector2i(24,24),"No downgrade")
	_check(Wind.BOREAL in save.profile.unlocked_paints,"Rare paint")
	_check(save.profile.credits==origin.credits and save.profile.stats.races==0,"No farm")
	save.profile=origin
	for zone:String in Atlas.WORLDS:
		if (capture and (not "--ion" in OS.get_cmdline_user_args() or zone in ["vesper","oree","ione"])) or (not capture and zone=="kharis"):
			await _field(zone)
	_check(Dictionary(save.reset_profile().wind_records).is_empty(),"Reset")
	await create_timer(0.25).timeout


func _field(zone: String) -> void:
	var race:=RaceController.new()
	root.add_child(race)
	var chosen:=session.configure({"mode":"quick","track_id":Atlas.routes_for(zone)[0],"category_chassis_id":"hover","roam":true})
	race.start(chosen)
	race.set_process(false)
	var me:=race._player as RacerState
	var atmosphere:=race._territory.columns
	_check(atmosphere.get_child_count()==8,"Four columns and four drifts")
	var base_level:=int(root.get_meta("weather_quality",1))
	for q in 3:
		root.set_meta("weather_quality",q)
		atmosphere.present(7.5,0.6)
		_check(atmosphere._drifts[0].multimesh.visible_instance_count==atmosphere.COUNTS[q],"Adaptive density")
	root.set_meta("weather_quality",base_level)
	race._territory.reduced=true
	race._territory.present(13.5,{})
	_check(atmosphere.curtain.get_shader_parameter("clock")==0.0,"Reduced motion")
	race._territory.reduced=false
	race._territory.present(21.5,{})
	race._territory.present(13.5,{})
	_check(atmosphere.fragments.get_shader_parameter("clock")==13.5,"Seeking")
	var idx:=1
	var goal:=Wind.point(zone,idx)
	var dir:=deg_to_rad(BEARINGS[zone][idx])
	me.frontier.p=goal-Vector2.from_angle(dir)*189.0
	me.frontier.yaw=dir
	me.frontier.motion=dir
	me.speed=me.top_speed
	race._briefing_remaining=0
	race._countdown=0.0
	race._running=true
	race._set_start_lights(0)
	race._hud.hide_race_briefing()
	race._elapsed=4.2
	race._refresh_snapshots_from_racers()
	race._update_racer_visuals(0.0)
	race._update_camera(2.0)
	race._update_feedback()
	var hud:=race._hud
	var logbook:=hud.journal
	race._on_mobile_action_triggered(&"race_pause")
	hud.journal_button.pressed.emit()
	logbook._weather.pressed.emit()
	_check(logbook._map.weather_page and logbook._next.visible,"Dedicated map")
	logbook._entries[idx].grab_focus()
	if capture: await _snap(zone+"-wind-map")
	logbook._entries[idx].emit_signal("pressed")
	_check(not race._paused and race._guide.well==idx and race._guide.target==goal and race._guide.portal<0,"Guidance")
	if capture:
		await _snap(zone+"-wind")
		race._hud.hide()
		race._territory.photo_mode(true)
		_check(not race._territory._freight_surface.get_shader_parameter("sampling"),"No gameplay rings in photo")
		race._camera.position=race._chart.location(me.frontier.p)+Vector3.UP*39
		race._camera.look_at(race._chart.location(goal)+Vector3.UP*63)
		race._camera.fov=52
		await _snap(zone+"-wind-wide")
		race._elapsed=10.4
		race._update_feedback()
		await _snap(zone+"-wind-front")
		race._territory.photo_mode(false)
		race._camera.fov=64
		race._hud.show()
	if not capture:
		# A teleport onto the goal and a mission already in progress are invalid.
		var sensor := Trap.new(zone,null,me.frontier.p)
		var prev := me.frontier.p
		for attempt in 2:
			for j in range(-42,43):
				me.frontier.p = goal+Vector2.RIGHT*(maxi(0,j) if attempt==0 else j)
				me.frontier.ground_speed=54.0
				sensor.advance(me,0.025,attempt==1)
		_check(sensor.scores.is_empty(),"No teleported, interrupted or busy score")
		me.frontier.p = prev
	var prev_count := Wind.tally(save.profile.wind_records).x
	for j in 690:
		me.step(1.0/120.0,{"throttle":1.0,"boost":me.frontier.p.distance_to(goal)<105.0},{"race_active":true,"grip":0.84})
		race._guide.advance_wind(me,1.0/120.0)
		if race._guide.weather.completed>=0: break
	race._refresh_snapshots_from_racers()
	race._update_racer_visuals(0.016)
	race._update_camera(2.0)
	race._update_feedback()
	_check(Wind.tally(save.load_profile().wind_records).x==prev_count+1,"One speed after reload")
	_check(race._guide.well==(idx+1)%4 and not race._guide.weather.message.is_empty(),"Next column selected")
	if capture: await _snap(zone+"-wind-end")
	race._on_mobile_action_triggered(&"race_pause")
	hud.journal_button.pressed.emit()
	_check(logbook._offset==Wind.FIRST and logbook._map.weather_page,"Restore map")
	logbook._next.pressed.emit()
	_check(logbook._offset==0 and not logbook._map.weather_page,"Back to journal")
	logbook._set_target(1)
	_check(race._guide.well<0,"Switch back to relays")
	race.close_feedback()
	await create_timer(0.1).timeout
	race.queue_free()
	await process_frame


func _snap(label: String) -> void:
	if not capture:
		return
	await create_timer(0.42).timeout
	await RenderingServer.frame_post_draw
	print(label," calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," fps=",Engine.get_frames_per_second())
	var folder := ProjectSettings.globalize_path("res://../.tmp/world218")
	DirAccess.make_dir_recursive_absolute(folder)
	_check(root.get_texture().get_image().save_jpg(folder.path_join(label + ".jpg"), 0.96) == OK, "capture")
