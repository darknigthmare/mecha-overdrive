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
	save._save_path = "user://territory218_raid.json"
	save._temp_path = "user://territory218_raid.tmp"
	save._backup_path = "user://territory218_raid.bak"
	save.profile = save._default_profile()

	var game := MechaOverdriveApp.new()
	game._register_input_defaults()
	game.free()
	var session := root.get_node("GameSession") as GameSessionService
	session.championship = {}
	save.profile.settings.large_text = true
	save.profile.settings.reduced_motion = true
	save.profile.settings.tv_voice = false
	session.raid = {}
	_countback()
	_catalogue()
	var first := session.configure({"mode":"grand_prix","championship_id":"cycle_cup","new_championship":true})
	_check(not first.is_empty() and first.category_chassis_id=="monowheel","Start separate championship")
	var cup := session.complete_race(_finish(1))
	_check(cup.persisted and cup.can_continue,"Saved cup")
	var held := save.get_championship()
	menu = Menu.instantiate() as MainMenuScreen
	root.add_child(menu)
	menu.race_requested.connect(func(cfg: Dictionary) -> void: launched = cfg)
	await process_frame
	_press("Frontier")
	_press("Raids")
	_check(_button("Raid_pioneers") and _button("Raid_blackout") and _button("Raid_meridian"),"Choose a raid")
	await _snap("raids")
	_press("RaidSet1")
	_check(_button("Raid_pioneers")==null and _button("Raid_roots")!=null,"Rivages, single page of five")
	_button("Raid_wildfire").grab_focus()
	await _snap("raids-second")
	_press("Raid_roots")
	_check(menu._page=="categories" and not _button("Open"),"Rivages single class")
	menu._back()
	_check(root.gui_get_focus_owner()==_button("Raid_roots"),"Back restores raid on second page")
	_press("RaidSet2")
	_check(_button("Raid_twins")!=null and _button("Raid_divide")!=null,"Deltas calendar")
	await _snap("raid-deltas")
	_press("RaidSet0")
	_check(root.gui_get_focus_owner()==_button("Raid_pioneers"),"First page")
	_button("Raid_meridian").grab_focus()
	await _snap("marathon")
	_press("Raid_pioneers")
	_check(not _button("Open") and _button("Craft_tracked"),"Single category only")
	_press("Craft_tracked")
	_press("Level_rookie")
	await _snap("raid-brief")
	_press("Start")
	_check(launched.get("stage")==1 and launched.get("raid")=="pioneers" and not launched.has("season"),"Not a career round")
	if not launched.has("raid"):
		quit(1)
		return
	_check(launched.track_id=="kh_solar" and launched.performance_class_id=="stock" and launched.racer_count==8 and not launched.roam,"Stage 1")
	_check(save.get_championship()==held,"Cup unchanged")
	menu.queue_free()
	await process_frame
	var roster := Array(launched.roster).duplicate(true)
	var view := preload("res://scenes/results.tscn").instantiate() as ResultsScreen
	var race := RaceController.new()
	root.add_child(race)
	race.start(launched)
	race.set_process(false)
	await _snap("raid-grid")
	race._briefing_remaining = 0.0
	race._countdown = 0.0
	race._running = true
	race._hud.hide_race_briefing()
	for i in 156:
		race._step_simulation(1.0/120.0)
	race._update_racer_visuals(0.1)
	race._update_camera(2.0)
	race._update_feedback()
	await _snap("raid-live")
	race._hud.show_pause(true)
	await _snap("raid-hold")
	await process_frame
	const FILE := "user://qa_raid_218.mor"
	_check(Archive.write(race._tape,FILE) and Archive.read(FILE)!=null,"World GP replay")
	race.queue_free()
	await process_frame
	_check(session.abort_race().is_empty() and save.profile.raid.round_index==0,"Pause keeps current stage unscored")
	var failing := save._temp_path
	save._temp_path = "user://missing-dir-frontier/raid.tmp"
	var before := save.profile.duplicate(true)
	var failure := session.complete_race(_finish(2))
	_check(not failure.can_continue and failure.get("save_failed",false) and failure.points==0 and not failure.has("badges") and save.profile==before,"Failed stage rolls back")
	save._temp_path = failing
	var board := session.retry_result_persistence()
	_check(board.persisted and board.can_continue and board.points==12 and not session.has_pending_persistence(),"Only one scored attempt")
	_check(session.retry_result_persistence()==board and save.profile.raid.round_index==1,"Retry is idempotent")
	_check(not save.record_race_result(board),"Stale stage rejected")
	var guest := Dictionary(save.profile.raid).duplicate(true)
	guest["tracks"] = ["foundry"]
	guest["grid_policy"] = "mixed"
	guest["performance_class_id"] = "unlimited"
	guest.entrants[0]["finishes"] = [2.4,1,"10"]
	var clean := save._sanitize_profile({"raid":guest})
	_check(clean.raid.tracks==Atlas.RAIDS.pioneers.routes and clean.raid.performance_class_id=="stock" and clean.raid.grid_policy=="division" and clean.raid.entrants[0].finishes==[0],"Immutable calendar and bracket")
	guest.entrants[1].chassis_id = "orb"
	_check(save._sanitize_profile({"raid":guest}).raid=={} and save._sanitize_profile({"championship":save.profile.raid}).championship=={},"No cross-slot or mixed entrants")
	save.load_profile()
	session.restore_championship()
	_check(session.cup==held and session.raid.round_index==1 and session.raid.entrants[0].finishes==[2],"Both series restored")
	menu = Menu.instantiate() as MainMenuScreen
	root.add_child(menu)
	menu.race_requested.connect(func(cfg: Dictionary) -> void: launched = cfg)
	await process_frame
	_press("GrandPrixButton")
	_check(menu._cup=="cycle_cup","Home restores conventional cup")
	_press("Back")
	_press("Frontier")
	await _snap("two-series")
	_press("Raids")
	_press("Raid_blackout")
	_press("Craft_octopod")
	_press("Start")
	_check(menu._page=="replace" and session.raid.round_index==1,"Confirm replacement")
	await _snap("raid-confirm")
	_press("Cancel")
	_press("Back")
	_press("Back")
	_press("Back")
	_press("ResumeRaid")
	_check(menu._page=="brief" and menu._track=="na_rise" and menu._resume,"Resume after reload")
	await _snap("raid-resume")
	_press("Start")
	_check(launched.stage==2 and launched.difficulty=="rookie" and launched.roster[0].chassis_id=="tracked","Grid lock")
	for i in roster.size():
		_check(launched.roster[i].id==roster[i].id and launched.roster[i].locomotion_id==roster[i].locomotion_id and launched.roster[i].loadout==roster[i].loadout,"Keep parts and roster")
	menu.queue_free()
	await process_frame
	root.add_child(view)
	for i in range(1,4):
		if i>1:
			launched = session.start_next_championship_round()
		_check(launched.track_id==Atlas.RAIDS.pioneers.routes[i] and launched.stage==i+1,"Advance")
		board = session.complete_race(_finish(1))
		_check(board.persisted and board.can_continue==(i<3) and board.get("badges")==3,"Points and medals after stage")
		view.present(board)
		await process_frame
		if i in [1,3]:
			await _snap("raid-stage-"+str(i+1))
	_check(board.championship_won and view.result_title.text=="RAID REMPORTÉ" and board.raid_prize==Atlas.RAIDS.pioneers.prize,"Raid epilogue")
	_check(board.championship_standings[0].finishes==[2,1,1,1] and board.championship_standings[0].points==57,"Positions and cumulative table")
	view.queue_free()
	await process_frame
	_check(save.load_profile().raid_titles.pioneers==["tracked"] and save.profile.raid=={} and Atlas.RAIDS.pioneers.paint in save.profile.unlocked_paints,"Trophy and paint")
	_check(save.get_championship()==held and save.profile.stats.championships==0 and save.profile.stats.races==5,"Cup and qualification untouched")
	_check(not GameDatabase.championship_access("nexus_open",save.profile.stats).available,"No career shortcut")
	for key: String in Atlas.RAIDS:
		var id := Atlas.raid_id(key,"tracked")
		var cfg := session.configure({"mode":"grand_prix","new_championship":true,"championship_id":id,"grid_policy":"mixed","roam":true})
		for i in 4:
			_check(cfg.racer_count==8 and cfg.grid_policy=="division" and cfg.performance_class_id==Atlas.RAIDS[key]["class"] and not cfg.roam,"Dedicated grid "+key)
			board = session.complete_race(_finish(1))
			if i!=3:
				cfg = session.start_next_championship_round()
		_check(board.championship_won and (board.raid_prize=="")==(key=="pioneers"),"First win only")
	_check(Dictionary(save.load_profile().raid_titles).size()==12 and Array(save.profile.unlocked_paints).size()==20,"Twelve first wins")
	session.restore_championship()
	_check(session.start_next_championship_round().track_id==held.tracks[1],"Resume old cup")
	await create_timer(0.38).timeout
	print("RAIDS | Calendars, 120 brackets, countback, menu, two slots, failure, replay and reload. ",failed," failures")
	quit(1 if failed>0 else 0)


func _finish(rank: int) -> Dictionary:
	return {"position":rank,"finished":true,"elapsed":68.74,"gate":11,"laps_completed":1,"travelled":4047.1}


func _catalogue() -> void:
	var all := {}
	for key: String in Atlas.RAIDS:
		var areas := {}
		for id: String in Atlas.RAIDS[key].routes:
			all[id] = true
			areas[Atlas.ROUTES[id][0]] = true
		_check(areas.size()==4,"Four planets for "+key)
		for craft: Dictionary in GameDatabase.CHASSIS:
			var cup := GameDatabase.get_championship(Atlas.raid_id(key,craft.id))
			_check(cup.category_chassis_id==craft.id and cup.track_ids==Atlas.RAIDS[key].routes and not cup.mixed_divisions,"Official bracket")
	_check(all.size()==36 and all.size()==Atlas.ROUTES.size(),"Every itinerary in at least one raid")
	_check(GameDatabase.get_championship("raid/pioneers/fake").is_empty(),"Reject unknown category")


func _countback() -> void:
	const Table := preload("res://scripts/systems/league_table.gd")
	var a := {"id":"z","points":25,"finishes":[1,3]}
	var b := {"id":"a","points":25,"finishes":[3,1]}
	_check(Table.ordered([a,b])[0].id=="a","Last decisive stage")
	_check(Table.ordered([b,a])[0].id=="a","Independent of roster order")
	b["finishes"] = [2,2]
	_check(Table.ordered([b,a])[0].id=="z","Win before recent place")
	b["points"] = 27
	_check(Table.ordered([a,b])[0].id=="a","Points before countback")
	_check(Table.history(null,2)==[0,0],"No invented results on legacy profiles")


func _button(id: String) -> Button:
	return menu.find_child(id,true,false) as Button


func _press(id: String) -> void:
	var item := _button(id)
	_check(item != null and not item.disabled,"Available button "+id)
	if item:
		item.pressed.emit()
