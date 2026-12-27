extends SceneTree
const Archive := preload("res://scripts/race/replay_archive.gd")
const Menu := preload("res://scenes/main_menu.tscn")
var menu: MainMenuScreen
var launched: Dictionary
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
var failed := 0
var capture := "--capture" in OS.get_cmdline_user_args()


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, why: String) -> void:
	if not ok:
		failed += 1
		push_error(why)


func _snap(label: String) -> void:
	if not capture:
		return
	await create_timer(0.42).timeout
	await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://../.tmp/world218")
	DirAccess.make_dir_recursive_absolute(folder)
	_check(root.get_texture().get_image().save_jpg(folder.path_join(label + ".jpg"), 0.96) == OK, "capture")


func _run() -> void:
	var save := root.get_node("SaveSystem") as SaveSystemService
	save._save_path = "user://territory218_flow.json"
	save._temp_path = "user://territory218_flow.tmp"
	save._backup_path = "user://territory218_flow.bak"
	save.profile = save._default_profile()

	var game := MechaOverdriveApp.new()
	game._register_input_defaults()
	game.free()
	var session := root.get_node("GameSession") as GameSessionService
	session.championship = {}
	save.profile.settings.large_text = true
	save.profile.settings.reduced_motion = true
	save.profile.settings.tv_voice = false
	_check(session.configure({"mode":"grand_prix","track_id":"na_reef"}).get("track_id","") not in Atlas.ROUTES,"Championship split")
	session.championship = {}
	_check(session.configure({"track_id":"kh_solar","mode":"time_trial"}).is_empty(),"No lap mode on an open course")
	var before := save.profile.duplicate(true)
	save._temp_path = "user://missing-dir-frontier/territory.tmp"
	_check(not save.discover_relay("nacre",0) and before == save.profile,"Relay rollback on failed write")
	save._temp_path = "user://territory218_flow.tmp"
	_check(not save.discover_relay("kharis",-1) and not save.discover_relay("vesper",6),"Out of range")
	var bad := save._sanitize_profile({"relays":{"nacre":[-1,2.0,2.0,4.2,"5",{},9]},"rally_badges":{"na_rise":"A","ve_fault":4}})
	_check(bad.relays.nacre == [2] and bad.rally_badges == {},"Damaged progress")
	menu = Menu.instantiate() as MainMenuScreen
	menu.has_recording = true
	root.add_child(menu)
	menu.race_requested.connect(func(cfg: Dictionary) -> void: launched = cfg)
	await process_frame
	await _snap("home")
	_press("Play")
	await _snap("modes")
	_press("Frontier")
	await _snap("worlds")
	_press("Zone_vesper")
	await _snap("routes")
	for zone: String in Atlas.WORLDS:
		menu._back()
		_press("Zone_"+zone)
		for id in Atlas.routes_for(zone):
			if id=="si_rush":
				_button("Route_"+id).grab_focus()
				await _snap("rush-plan")
			_press("Route_"+id)
			_check(menu._page == "categories" and _button("Open") != null,"Dedicated or explicit Open")
			_press("Craft_tracked")
			_check(menu._page == "brief" and not _button("DriveDamage"),"Dedicated brief")
			if id == "si_rush":
				await _snap("rush-brief")
			if id == "na_surge":
				await _snap("rally")
			_press("Level_ace")
			_press("Start")
			_check(launched.track_id == id and launched.category_chassis_id == "tracked" and launched.difficulty == "ace" and launched.racer_count == 8 and launched.grid_policy == "division","Sprint "+id)
			_check(launched.record_key == menu._key_for(id,"quick"),"Times use same bracket")
			for unit: Dictionary in launched.roster:
				_check(unit.chassis_id == "tracked","Roster category")
			menu._back()
			_press("Open")
			_press("Start")
			_check(launched.grid_policy == "mixed","Mixed only on request")
			menu._back()
			menu._back()
			_check(root.gui_get_focus_owner()==_button("Route_"+id),"Restore route focus")
	menu._back()
	_press("Zone_vesper")
	_press("Journal")
	_check(menu._entry==0 and menu._page=="archives","Journal from route list")
	await _snap("locked")
	_press("Previous")
	_check(menu._entry==5,"Cycle archive")
	_press("Visit")
	_check(menu._visit==5 and menu._page=="categories" and _button("Open")==null,"Journal starts solo")
	_press("Craft_tracked")
	_press("Start")
	_check(launched.get("visit")==5 and launched.roam,"Route pack keeps relay request")
	var visit := RaceController.new()
	root.add_child(visit)
	visit.start(launched)
	visit.set_process(false)
	_check(visit._guide.target==Atlas.WORLDS.vesper.sites[5][0] and visit._guide.launch.is_empty(),"Guide points at selected discovery")
	_check(visit._guide.found.is_empty() and not visit._hud.journal._photo.visible,"No early reveal")
	# Draw the visit before replacing it. The GL backend allocates sky
	# textures on creation and prepares their mip chain on the first frame.
	await process_frame
	await process_frame
	visit.close_feedback()
	await create_timer(0.10).timeout
	visit.queue_free()
	await process_frame
	session.abort_race()
	menu._back()
	menu._back()
	_check(menu._page=="archives","Categories return to archives")
	_press("Back")
	_press("Roam")
	_check(not _button("Open"), "No grid selector while exploring")
	_press("Craft_monowheel")
	await _snap("explore-brief")
	_press("Start")
	_check(launched.roam and launched.racer_count==1 and not launched.items_enabled and launched.record_key=="","Exploration rules")
	var resume := launched.duplicate(true)
	menu.queue_free()
	await process_frame
	var race := RaceController.new()
	root.add_child(race)
	race.start(launched)
	race.set_process(false)
	var player := race._player as RacerState
	_check(race._running and race._tape == null,"No false start, timeout or tape in free mode")
	await _snap("explore")
	race._on_hud_pause(true)
	race._hud.show_pause(true)
	await process_frame
	race._hud.journal_button.pressed.emit()
	await _snap("journal")
	_check(not race._hud.journal._photo.visible,"No early thumbnail")
	race._hud.journal._next.pressed.emit()
	await _snap("starts")
	race._hud.journal._set_target(1)
	_check(not race._paused and race._guide.waypoint=="ve_fault" and race._guide.target==race._chart.starts.ve_fault,"Waypoint chosen without teleport")
	race._guide.cycle()
	race._on_hud_pause(true)
	race._hud.show_pause(true)
	race._hud.journal_button.pressed.emit()
	var chart := race._hud.journal
	chart._next.pressed.emit()
	chart._next.pressed.emit()
	await _snap("jump-list")
	chart._set_target(2)
	_check(not race._paused and race._guide.ramp==2 and race._guide.target==Atlas.FLIGHTS.vesper[2][0],"Choose a jump in the field journal")
	race._navigate()
	_check(race._guide.ramp==3,"Cycle selected jumps")
	race._select_waypoint(0)
	_check(race._guide.ramp<0,"Return to relay navigation")
	race._hud.force_mobile_controls(true)
	race._update_feedback()
	await _snap("explore-touch")
	race._hud.force_mobile_controls(false)
	race._elapsed = 1820
	race._step_simulation(0.008)
	_check(not race._finished,"No timer in free mode")
	var stats: Dictionary = Dictionary(save.profile.stats).duplicate(true)
	var money: int = save.profile.credits
	for site: Array in race._chart.world.sites:
		player.frontier.p = site[0]
		race._elapsed += 7
		race._update_racer_visuals(0.016)
		race._update_camera(2.0)
		race._update_feedback()
		race._update_feedback()
	await _snap("collected")
	race._on_hud_pause(true)
	race._hud.show_pause(true)
	await process_frame
	race._hud.journal_button.pressed.emit()
	await _snap("lore")
	_check(race._hud.journal._photo.visible,"Newly decoded image")
	_check(race._hud.journal._copy.text.begins_with(Atlas.WORLDS.vesper.sites[0][2]+"\nPhoto"),"Restore relay story")
	race._hud.journal._set_target(0)
	_check(race._guide.found.size()==6,"Discover all relays only once")
	_check(session.abort_race().is_empty(),"No rewards for abandoning free mode")
	var loaded := save.load_profile()
	_check(Array(loaded.relays.vesper).size()==6 and Array(loaded.unlocked_paints).has(Atlas.WORLDS.vesper.paint),"Unlocked paint after reload")
	_check(loaded.stats == stats and loaded.credits == money,"No career or economy side effects")
	var change := "ve_fault"
	player.frontier.p = race._chart.starts[change]
	race._update_feedback()
	_check(race._guide.watching and race._guide.launch==change and not race._hud.radar.car.has("observing"),"The green start takes precedence over photography")
	race.retry_requested.connect(func(cfg: Dictionary) -> void: launched = cfg)
	race._navigate()
	_check(not launched.roam and launched.track_id==change and launched.racer_count==8 and launched.category_chassis_id=="monowheel","Launch sprint in world")
	race.close_feedback()
	await create_timer(0.10).timeout
	race.queue_free()
	await process_frame
	race = RaceController.new()
	root.add_child(race)
	race.start(launched)
	race.set_process(false)
	race._running = true
	race._briefing_remaining = 0
	race._countdown = 0
	race._hud.hide_race_briefing()
	race._hud.force_mobile_controls(true)
	race._update_camera(2)
	race._update_feedback()
	await _snap("grid-touch")
	player = race._player as RacerState
	race._hud.show_pause(true)
	race._on_hud_pause(true)
	await _snap("sprint-menu")
	race._hud._resume()
	player.frontier.p += Vector2(26,3)
	for tick in 141:
		race._step_simulation(1.0/120.0)
	const FILE := "user://test_frontier.mor"
	_check(Archive.write(race._tape,FILE),"Save rally broadcast")
	var tape := Archive.read(FILE)
	_check(tape!=null,"Restore rally broadcast")
	if tape:
		# A world trajectory cannot be reinterpreted as a circuit movie.
		var original := tape.config
		for option: Dictionary in [{"variant":1},{"route_version":3},{"cut_at":0.1},{"pit_log":[]},{"track_changes":[]}]:
			tape.config = original.merged(option,true)
			_check(not Archive.write(tape,FILE),"Reject circuit metadata on Atlas "+str(option))
		tape.config = original
		var frame: Dictionary = tape.at(0.8).player
		_check(Vector2(frame.xz).distance_to(player.frontier.p)<0.001 and absf(angle_difference(player.frontier.yaw,frame.heading))<0.0001,"Restored free position")
		_check(tape.at(0.02).player.xz == tape.at(0.0).player.xz,"Recovery is a cut")
		tape.samples[19]=31.0
		_check(Archive.write(tape,FILE) and Archive.read(FILE)==null,"Reject bad gate")
		tape.samples[19]=1.0
		tape.samples[11]=6.5
		_check(Archive.write(tape,FILE) and Archive.read(FILE)==null,"Reject bad jump height")
	for i in range(1,race._chart.route.size()):
		player.frontier.p = race._chart.route[i]
		race._elapsed += 5.0
		race._step_simulation(1.0/120.0)
	_check(player.finished and session.last_result.get("badges")==3,"Sprint recorded")
	var result := session.last_result.duplicate(true)
	loaded = save.load_profile()
	_check(Dictionary(loaded.rally_badges).get(change)==3 and Dictionary(loaded.class_records).has(launched.record_key),"Sprint record and grade survive reload")
	_check(loaded.stats.races==int(stats.races)+1 and loaded.credits>money,"One podium transaction")
	await create_timer(1.8).timeout
	race.close_feedback()
	await create_timer(0.10).timeout
	race.queue_free()
	await process_frame
	menu = Menu.instantiate() as MainMenuScreen
	menu.return_course = resume
	root.add_child(menu)
	await process_frame
	_check(menu._page=="routes" and root.gui_get_focus_owner()==_button("Roam"),"Return to itinerary after a drive")
	await _snap("saved")
	_press("Journal")
	_check(menu._entry in loaded.relays.vesper,"Reopen known relay")
	await _snap("archive")
	for zone: String in Atlas.WORLDS:
		for i in 6:
			var entry := menu.Art.transmission(zone,i)
			_check(entry!=null and entry.atlas.get_size()==Vector2(1254,1254) and entry.region.end.x<=1254 and entry.region.end.y<=1254,"Atlas bounds")
			_check(String(menu.Atlas.TRANSMISSIONS[zone][i][1]).length()>79,"Transmission "+zone+" "+str(i))
	menu.queue_free()
	await process_frame
	var results := (load("res://scenes/results.tscn") as PackedScene).instantiate() as ResultsScreen
	root.add_child(results)
	results.present(result)
	_check(results.menu_button.text=="AUTRE ITINÉRAIRE","Return to territory")
	await _snap("podium")
	results.queue_free()
	await create_timer(0.26).timeout
	print("TERRES LIBRES | Menus, category, discovery, failure, replay, reload, finish. ",failed," failures")
	quit(1 if failed else 0)


func _button(id: String) -> Button:
	return menu.find_child(id,true,false) as Button


func _press(id: String) -> void:
	var item := _button(id)
	_check(item != null and not item.disabled,"Available button "+id)
	if item:
		item.pressed.emit()
