extends SceneTree
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const Escort := preload("res://scripts/race/frontier_escort.gd")
const Course := preload("res://scripts/world/frontier_course.gd")
const CRAFT := ["biped","tripod","quadruped","hexapod","octopod","hover","tracked","monowheel","orb","centurion"]
const Menu := preload("res://scenes/main_menu.tscn")
var menu: MainMenuScreen
var launched: Dictionary
var capture := "--capture" in OS.get_cmdline_user_args()
var failed:=0
var save: SaveSystemService
func _snap(label: String) -> void:
	if not capture:
		return
	await create_timer(0.24).timeout
	await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://../.tmp/world218")
	DirAccess.make_dir_recursive_absolute(folder)
	_check(root.get_texture().get_image().save_jpg(folder.path_join(label + ".jpg"), 0.96) == OK, "capture")


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failed+=1
		push_error(message)


func _run() -> void:
	save = root.get_node("SaveSystem") as SaveSystemService
	save._save_path = "user://autotest224_fleet.json"
	save._temp_path = "user://autotest224_fleet.tmp"
	save._backup_path = "user://autotest224_fleet.bak"
	save.profile = save._default_profile()
	var app:=MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
	var session:=root.get_node("GameSession") as GameSessionService
	session.championship={}
	save.profile.settings.large_text = true
	save.profile.settings.dynamic_shadows = true
	save.profile.settings.tv_voice = false
	var base:=int(save.profile.credits)
	_check(not session.configure({"mode":"quick","track_id":"kh_solar","escort":"kharis"}).has("escort"),"No freight races")
	_check(not session.configure({"mode":"quick","track_id":"kh_solar","roam":true,"escort":"nacre"}).has("escort"),"Wrong planet")
	var clean:=save._sanitize_profile({"escorts":{"soleil":40000,"oree":1,"kharis":"32500","silex":true,"ione":45700.5,"nacre":57777.0}})
	_check(clean.escorts=={"nacre":57777},"Known territories and plausible integral times")
	_check(save.record_escort("kharis",8000)<0 and save.record_escort("other",40000)<0,"Reject invalid marks")
	_check(save.record_escort("kharis",41000)==650 and save.record_escort("kharis",42000)==0,"One fee")
	_check(save.record_escort("kharis",25000)==500 and save.record_escort("kharis",24000)==0,"Gold and record")
	_check(save.load_profile().escorts.kharis==24000 and save.profile.credits==base+1150,"Reload paid once")
	save.profile.escorts={}
	save.profile.credits=base
	menu=Menu.instantiate() as MainMenuScreen
	root.add_child(menu)
	menu.race_requested.connect(func(cfg: Dictionary) -> void: launched=cfg)
	await process_frame
	_press("Frontier")
	_press("Zone_oree")
	await _snap("freight-routes")
	_press("Escort")
	_check(menu._page=="categories" and not _button("Open"),"One chassis per job")
	menu._back()
	_check(menu._page=="routes" and root.gui_get_focus_owner()==_button("Escort"),"Return to selected escort")
	_press("Escort")
	_press("Craft_tracked")
	await _snap("freight-brief")
	_press("Start")
	_check(launched.get("escort","")=="oree" and launched.track_id=="or_seed" and launched.roam and launched.racer_count==1 and not launched.has("visit"),"Brief")
	menu.queue_free()
	await process_frame
	var race:=RaceController.new()
	root.add_child(race)
	race.start(launched)
	race.set_process(false)
	var fleet:=race._guide.fleet
	var me:=race._player as RacerState
	_check(fleet.active and fleet.stage==0 and race._tape==null,"Escorting")
	var held:={}
	await _snap("freight-start")
	var near:=false
	var switched:=false
	for step in 850:
		if step%2==0:
			_pilot(fleet,me,held)
			race._on_mobile_control_changed(&"race_accelerate",held.throttle)
			race._on_mobile_control_changed(&"race_brake",held.brake)
			race._on_mobile_control_changed(&"race_right",maxf(0,held.steer))
			race._on_mobile_control_changed(&"race_left",maxf(0,-held.steer))
			race._on_mobile_control_changed(&"race_boost",float(held.boost))
		race._process(0.06)
		if fleet.stage==0 and fleet.charge>1.3 and not near:
			near=true
			var score:=fleet.elapsed
			var xyz:=fleet.ships.duplicate()
			await _snap("freight-follow")
			race._on_mobile_action_triggered(&"race_item")
			var diary:=race._hud.journal
			_check(race._paused and diary.visible and diary._map.freight_page and not diary._orders.visible,"Open escort page")
			await _snap("freight-log")
			race._process(0.5)
			_check(score==fleet.elapsed and xyz==fleet.ships,"Pause stops ships and score")
			diary._set_target(0)
			_check(not race._paused and fleet.elapsed==score,"Resume without restarting")
			race._set_camera_mode("fps",false)
		if fleet.stage==1 and fleet.charge>1.9 and not switched:
			switched=true
			await _snap("freight-fps")
			race._hud.force_mobile_controls(true)
			race._update_feedback()
			await _snap("freight-touch")
			race._hud.force_mobile_controls(false)
			race._set_camera_mode("tps",false)
		if fleet.stage==2 and fleet.charge>5.6:
			save._temp_path="user://missing-dir-escort/blocked.tmp"
		if fleet.stage==3:
			break
	_check(near and switched and fleet.active and fleet.stage==3 and save.profile.credits==base,"Contact and deferred payment")
	save._temp_path="user://autotest224_fleet.tmp"
	for i in 55:
		race._process(0.06)
	_check(not fleet.active and save.profile.credits==base+1150 and race._hud.radar.car.has("escorted"),"One retry and first gold")
	await _snap("freight-finish")
	race._navigate()
	race._hud.journal._set_target(0)
	_check(fleet.active and fleet.stage==0,"Replay on site")
	race._navigate()
	race._hud.journal._cancel.pressed.emit()
	_check(not fleet.active and not race._paused and not race._guide.mail.active(),"Cancel without resetting player")
	race._on_mobile_action_triggered(&"race_pause")
	race._hud.journal_button.pressed.emit()
	race._hud.journal._freight.pressed.emit()
	_check(race._hud.journal._map.freight_page,"Select from atlas")
	race._hud.journal._orders.pressed.emit()
	race._hud.journal._set_target(1)
	_check(race._guide.mail.active() and not fleet.active,"Accept a parcel")
	race._navigate()
	_check(not race._hud.journal._freight.visible,"No concurrent orders")
	race.queue_free()
	await process_frame
	if capture:
		await _gallery(session)

	for zone: String in Atlas.FREIGHT:
		var course:=Course.new(Atlas.FREIGHT[zone].start)
		_clearance(course)
		for craft: String in CRAFT:
			_drive(course,craft)
	var data:=save.load_profile()
	_check(Atlas.escort_tally(data.escorts)==Vector2i(6,6) and data.credits==base+6900 and data.stats.wins==0,"Honours, no duplicate payments")
	_check(Atlas.ESCORT_PAINT in data.unlocked_paints and Atlas.PILOT_PAINT in data.unlocked_paints,"Both paints")
	print("ESCORTS ",failed," failures")
	quit(int(failed>0))


func _pilot(fleet: Escort, car: RacerState, held: Dictionary) -> void:
	var f:=car.frontier
	var i:=fleet.stage
	var goal:=fleet.sample(fleet.offset(i)-16.0)
	var diff:=goal-f.p
	var yaw:=angle_difference(f.yaw,diff.angle())
	var turn:=wrapf(yaw-f.turn*0.154,-PI,PI)
	held.steer=int(signf(turn)) if absf(turn)>0.105 else 0
	held.throttle=int(absf(turn)<1.50)
	held.boost=not fleet.aligned and absf(turn)<0.32 and diff.length()>120.0
	held.brake=int(absf(turn)>0.66 and car.speed>24.0)


func _drive(course: Course, chassis: String) -> void:
	var state:=RacerState.new().configure({"chassis_id":chassis,"frontier":course,"is_player":true,"roam":true})
	var f:=state.frontier
	var context:={"elapsed":0.0,"grip":0.87,"race_active":true}
	var fleet:=Escort.new(course.zone,save)
	fleet.accept(0)
	var held:={"throttle":1,"steer":0,"brake":0}
	var hits:=0
	var lost:=0
	var started:=0.0
	const DT:=1.0/30
	for tick in 3600:
		context.elapsed+=DT
		if tick%4==0:
			_pilot(fleet,state,held)
		var input:=held.duplicate()
		fleet.assist(state,input)
		state.step(DT,input,context)
		var was:=fleet.aligned
		fleet.advance(state,context.elapsed,DT)
		if started==0.0 and fleet.aligned: started=context.elapsed
		if f.hit>0.0: hits+=1
		if was and not fleet.aligned and fleet.event=="": lost+=1
		if not fleet.active:
			break
	print("ESCORT,%s,%s,%d,%.3f,%.3f,%d,%d,%d,%d,%d"%[course.zone,chassis,fleet.stage,fleet.elapsed,started,f.travelled,hits,lost,f.resets,fleet.job.goal])
	_check(not fleet.active and f.resets==0 and fleet.elapsed<=fleet.job.goal,"Formation "+chassis+" "+course.zone)

func _clearance(course: Course) -> void:
	var fleet:=Escort.new(course.zone)
	var width:=INF
	var radius:=INF
	for i in ceili(fleet.length*0.5):
		var p:=fleet.sample(2.0*i)
		for rock in course.nearby(p):
			width=minf(width,p.distance_to(Vector2(rock.x,rock.y))-rock.z)
		for deck in course.lanes:
			radius=minf(radius,p.distance_to(Geometry2D.get_closest_point_to_segment(p,deck.start,deck.end)))
	_check(width>29.0 and radius>40.0,"Loop clearance "+course.zone)
	_check(fleet.sample(-0.2).distance_to(fleet.sample(0.2))<0.42,"No fold")
	var pilot:=RacerState.new().configure({"chassis_id":"hover","frontier":course,"is_player":true,"roam":true})
	var drive:=pilot.frontier
	fleet.accept(0)
	drive.p=fleet.sample(fleet.flow-34.0)
	drive.motion=fleet.bearings[0].angle()
	fleet.advance(pilot,0.0,0.1)
	_check(not fleet.aligned and fleet.elapsed==0.0,"Parking is not escorting")
	drive.ground_speed=28.0
	drive.motion+=PI
	fleet.advance(pilot,0.0,0.1)
	_check(not fleet.aligned,"Wrong direction")
	drive.motion-=PI
	fleet.advance(pilot,0.0,0.1)
	_check(fleet.aligned,"Inside the cone")
	var brake:={"brake":0.95,"throttle":0.0}
	fleet.assist(pilot,brake)
	_check(brake.brake==0.95,"Always obey brakes")
	drive.p=Vector2.ZERO
	drive.resets+=1
	fleet.advance(pilot,0.0,0.1)
	_check(fleet.charge==0.0 and fleet.stage==0,"Cannot skip")
	print("CORRIDOR,%s,%.2f,%.2f,%.2f"%[course.zone,fleet.length,width,radius])


func _gallery(session: GameSessionService) -> void:
	for zone: String in Atlas.WORLDS:
		var race:=RaceController.new()
		root.add_child(race)
		var cfg:=session.configure({"category_chassis_id":"biped","mode":"quick","roam":true,"track_id":Atlas.FREIGHT[zone].start})
		race.start(cfg)
		race.set_process(false)
		race._process(0.06)
		race._hud.hide()
		race._territory.photo_mode(true)
		race._elapsed=5.1
		race._guide.fleet.move(race._elapsed)
		race._update_feedback()
		race._territory.photo_mode(true)
		var ship:=race._territory._carriers[0]
		var cam:=race._camera
		cam.fov=52
		cam.global_position=ship.global_transform*Vector3(20,6.1,-21)
		cam.look_at(ship.global_position+Vector3.UP*1.6)
		await _snap("freight-"+zone)
		race.queue_free()
		await process_frame


func _button(id: String) -> Button:
	return menu.find_child(id,true,false) as Button


func _press(id: String) -> void:
	var item := _button(id)
	_check(item != null and not item.disabled,"Available button "+id)
	if item:
		item.pressed.emit()
