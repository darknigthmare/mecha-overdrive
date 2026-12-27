extends SceneTree
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const Gates := preload("res://scripts/data/frontier_gates.gd")
const Course := preload("res://scripts/world/frontier_course.gd")
const CRAFT := ["biped","tripod","quadruped","hexapod","octopod","hover","tracked","monowheel","orb","centurion"]
var menu: MainMenuScreen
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
	save._save_path="user://passages224.json"
	save._temp_path="user://passages224.tmp"
	save._backup_path="user://passages224.bak"
	save.profile=save._default_profile()
	save.profile.settings.season_intro_arc_2_seen=true
	save.profile.settings.large_text=true
	save.profile.settings.tv_voice=false
	save.profile.settings.dynamic_shadows=true
	var session:=root.get_node("GameSession") as GameSessionService
	session.championship={}
	_check(not session.configure({"mode":"quick","track_id":"kh_solar","chapter":"kharis"}).has("chapter"),"Solo only")
	_check(not session.configure({"mode":"quick","track_id":"kh_solar","chapter":"silex","roam":true}).has("chapter"),"Local stories only")
	_check(Gates.cleaned(["kharis/nacre","kharis/nacre","nacre/ione","kharis/orbit",3,false])==["kharis/nacre"],"Dedupe and remove invalid destinations")
	_check(not save.record_passage("other",1) and not save.record_passage("oree",3),"No arbitrary transit receipts")
	_runways()
	var app:=MechaOverdriveApp.new()
	root.add_child(app)
	await process_frame
	menu=app._active_screen as MainMenuScreen
	_press("Frontier")
	await _snap("transit-worlds")
	_press("Passages")
	_check(menu._chapter==0,"Start in Kharis")
	_press("Plate4")
	await _snap("transit-story")
	_press("Trace")
	menu._back()
	_check(menu._page=="memories" and menu._chapter==4 and root.gui_get_focus_owner()==_button("Trace"),"Restore chapter focus")
	_press("Plate0")
	_press("Trace")
	_press("Craft_tracked")
	await _snap("transit-brief")
	_press("Start")
	var race:=app._race
	race.set_process(false)
	var car:=race._player as RacerState
	_check(race._roam and race._guide.chapter and race._guide.signal_index==3 and car.chassis_id=="tracked","Kharis guided tour")
	_check(race._territory._portals.size()==3,"Portal models")
	for i in 6:
		var zone:String=Gates.CIRCUIT[i]
		var next:=Gates.destination(zone,0)
		var relay:=int(Gates.STORYLINE[zone][0])
		_check(race._chart.zone==zone and race._guide.signal_index==relay,"Next plate "+zone)
		_place(race,Atlas.WORLDS[zone].sites[relay][0],0.0)
		_check(race._guide.portal==0 and race._guide.chapter and not Gates.read(zone,save.profile),"Relay sets the destination")
		var at:=Gates.point(zone,0)
		var angle:=float(Gates.PORTS[zone][0].z)
		_place(race,at+Vector2.from_angle(angle)*128.0,angle+PI)
		_check(race._guide.target==at and not race._hud.radar.car.has("at_gate"),"Physical range "+zone)
		if i==0:
			race._on_mobile_action_triggered(&"race_pause")
			race._hud.journal_button.pressed.emit()
			var logbook:=race._hud.journal
			_check(logbook._offset==Gates.FIRST,"Open portal from map")
			logbook._entries[1].grab_focus()
			await _snap("transit-journal")
			logbook._set_target(1)
			_check(race._guide.portal==1 and not race._paused and not race._guide.chapter and save.profile.passages==[],"Guide only")
			race._navigate()
			_check(race._guide.portal==2,"Cycle next gate")
			race._select_waypoint(Gates.STORY)
			_check(race._guide.portal==0,"Return to story")
		if capture and i in [0,2,4,5]:
			race._set_camera_mode("tps",false)
			race._update_camera(2.0)
			await _snap(zone+"-gate")
		race._set_camera_mode("fps",false)
		race._on_mobile_control_changed(&"race_accelerate",1.0)
		for frame in 140:
			race._process(0.04)
			if race._hud.radar.car.has("at_gate"): break
		_check(race._hud.radar.car.get("at_gate",-1)==0 and car.frontier.p.distance_to(at)<=Gates.RANGE,"Enter under power "+zone)
		_check(Gates.count(save.profile)==i,"No automatic travel")
		if i==0:
			race._hud.force_mobile_controls(true)
			race._update_feedback()
			await _snap("transit-touch")
			_check(race._hud._mobile_controls._buttons[&"race_item"].text=="PASSER","Contextual touch")
			race._on_mobile_action_triggered(&"race_item")
			_check(race._paused and race._hud.journal.visible and race._hud.journal._offset==Gates.FIRST,"Confirmation required")
			await _snap("transit-confirm")
			race._hud._close_chart()
			_check(not race._paused and not app._preparing_grid,"Back onto ground")
			save._temp_path="user://no-transit-folder/blocked.tmp"
			race._navigate()
			race._hud.journal._set_target(0)
			_check(save.profile.passages==[] and not app._preparing_grid and not race._paused and "impossible" in race._guide.callout,"Failed write leaves gate available")
			save._temp_path="user://passages224.tmp"
			race._hud.force_mobile_controls(false)
		var distance:=car.frontier.travelled
		var clock:=race._elapsed
		var energy:=car.boost_energy
		var heat:=car.heat
		race._navigate()
		var journal:=race._hud.journal
		_check(root.gui_get_focus_owner()==journal._entries[0],"Correct gate selected")
		journal._entries[0].emit_signal("pressed")
		_check(app._preparing_grid,"Transition")
		await process_frame
		if i==0 and capture:
			await RenderingServer.frame_post_draw
			_check(root.get_texture().get_image().save_jpg(ProjectSettings.globalize_path("res://../.tmp/world218/transit-load.jpg"),0.96)==OK,"Transition photo")
		var page:Control
		for attempt in 100:
			page=app.find_child("RecoveredPlate",true,false) as Control
			if page or not app._preparing_grid: break
			await process_frame
		_check(page!=null and app._preparing_grid and Gates.read(zone,save.profile),"First reading "+zone)
		if page:
			await process_frame
			if i in [0,5]: await _snap("transit-read%d"%i)
			for caption: Node in page.get_children():
				if caption is Label:
					var area:Rect2=(caption as Label).get_rect()
					_check(area.end.x<=1910 and area.end.y<=1070,"All captions fit "+str(area))
			_check(app._race._elapsed==clock,"No time lost reading "+zone)
			(page.get_node("Continue") as Button).pressed.emit()
		race=app._race
		race.set_process(false)
		car=race._player as RacerState
		var target:=Gates.arrival(zone,0,clock)
		_check(not app._preparing_grid and race._chart.zone==next and race._camera_mode=="fps" and car.chassis_id=="tracked","Arrival "+next)
		_check(car.frontier.p.distance_to(Vector2(target.x,target.y))<0.01 and Gates.nearby(next,car.frontier.p)==-1 and race._elapsed==clock,"Safe exit and clock")
		_check(car.boost_energy==energy and car.heat==heat and car.frontier.travelled==distance,"Reactor and real kilometres preserved")
		await process_frame
		if i==0: await _snap("transit-arrival")
	var saved:=save.load_profile()
	_check(Gates.count(saved)==6 and Gates.links(saved.passages)==6 and Gates.GLASS in saved.unlocked_paints and Gates.STELLAR not in saved.unlocked_paints,"Six chapters from six links")
	_check(saved.stats.races==0 and saved.stats.wins==0,"Solo earns no race results")
	race._select_waypoint(RaceController.Guide.Mail.FIRST)
	race._navigate()
	_check(not race._hud.journal._portals.visible,"Transit hidden during a delivery")
	race._hud.journal._cancel.pressed.emit()
	race._select_waypoint(RaceController.Guide.Escort.FIRST)
	race._navigate()
	_check(not race._hud.journal._portals.visible,"Transit hidden during an escort")
	app._end_race_node()
	await process_frame
	for i in 3:
		_check(save.record_passage(Gates.CIRCUIT[i],2),"Opposite link")
		_check(save.record_passage(Gates.CIRCUIT[i+3],2),"Return link")
	saved=save.load_profile()
	_check(Gates.links(saved.passages)==9 and Gates.STELLAR in saved.unlocked_paints,"Count both directions once")
	app._show_main_menu()
	await process_frame
	menu=app._active_screen as MainMenuScreen
	_press("Frontier")
	_press("Passages")
	_press("Plate5")
	await _snap("transit-epilogue")
	app.queue_free()
	await process_frame
	print("PASSAGES 18 entries, 180 approaches, six chapters, nine links   ",failed," failures")
	quit(int(failed>0))


func _place(race: RaceController, p: Vector2, yaw: float) -> void:
	var rider:=race._player as RacerState
	rider.frontier.p=p
	rider.frontier.yaw=yaw
	rider.frontier.motion=yaw
	rider.speed=0.0
	race._refresh_snapshots_from_racers()
	race._update_racer_visuals(0)
	race._update_camera(2.0)
	race._update_feedback()


func _runways() -> void:
	for zone: String in Gates.CIRCUIT:
		var chart:=Course.new(Atlas.routes_for(zone)[0])
		for i in 3:
			var dest:=Gates.destination(zone,i)
			var return_slot:=int([1,0,2][i])
			_check(Gates.destination(dest,return_slot)==zone,"Reciprocal link "+zone)
			var p:=Gates.point(zone,i)
			var dir:=Vector2.from_angle(Gates.PORTS[zone][i].z)
			var end:=p+dir*343
			var width:=INF
			for rock in chart.obstacles:
				var pos:=Vector2(rock.x,rock.y)
				width=minf(width,pos.distance_to(Geometry2D.get_closest_point_to_segment(pos,p,end))-rock.z)
			_check(width>67.0 and absf(end.x)<922 and absf(end.y)<922,"Run-up clear "+zone)
			for key:String in CRAFT:
				var machine:=RacerState.new().configure({"chassis_id":key,"frontier":chart,"is_player":true,"roam":true})
				var drive:=machine.frontier
				drive.p=end
				drive.yaw=(-dir).angle()
				drive.motion=drive.yaw
				machine.speed=72.0
				for frame in 240:
					drive.advance(machine,1.0/30,0.0,1.0,1.0,1.0)
					if Gates.nearby(zone,drive.p)==i or drive.hit>0.0: break
				_check(Gates.nearby(zone,drive.p)==i and drive.deck<0 and drive.flight<0 and drive.hit==0.0,"Inbound "+zone+" "+key)


func _button(id: String) -> Button:
	return menu.find_child(id,true,false) as Button


func _press(id: String) -> void:
	var item := _button(id)
	_check(item != null and not item.disabled,"Available button "+id)
	if item:
		item.pressed.emit()
