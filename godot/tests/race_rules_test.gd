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
	save._save_path = "user://territory218_rules.json"
	save._temp_path = "user://territory218_rules.tmp"
	save._backup_path = "user://territory218_rules.bak"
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
	var chassis := "tripod"
	var original := save.profile.duplicate(true)
	save.profile.locomotions.tripod = "tripod__twin_antigrav__racing"
	save.profile.loadouts.tripod = {"core":"core_overdrive","mobility":"mobility_sprint","utility":"utility_scanner"}
	for key: String in GameDatabase.get_upgrade_ids():
		save.profile.upgrades.tripod[key] = 4
	var preview := save.profile.duplicate(true)
	menu = Menu.instantiate() as MainMenuScreen
	root.add_child(menu)
	menu.race_requested.connect(func(cfg: Dictionary) -> void: launched = cfg)
	await process_frame
	_press("Frontier")
	_press("Zone_nacre")
	_press("Route_na_reef")
	_press("Craft_"+chassis)
	await _snap("regulated")
	_press("Regulations")
	_check(menu._page=="inspect","Preflight opens")
	_press("Tier_stock")
	await _snap("stock")
	_press("Back")
	_check(menu._class_for_grid()=="tuned","Back cancels")
	var times := {}
	for option: Dictionary in GameDatabase.PERFORMANCE_CLASSES:
		var id: String = option.id
		_press("Regulations")
		_press("Tier_"+id)
		var check := menu._preflight(id)
		_check(Array(check.rows).size()==8 and int(check.upgrades.engine)==int(option.max_upgrade_level),"Eight compared parts")
		_check(id=="stock" or int(check.total)<=int(option.module_power_budget),"At or under budget "+id)
		if id=="tuned":
			_check(check.changes>=5 and check.locomotion_id!=save.profile.locomotions.tripod,"Tier limits")
		if id=="unlimited":
			_check(check.locomotion_id==save.profile.locomotions.tripod,"Prototype mount")
		await _snap("rules-"+id)
		_press("ApplyTier")
		_press("Start")
		_check(launched.performance_class_id==id and menu._key_for(launched.track_id,"quick")==launched.record_key,"Record key "+id)
		times[launched.record_key] = true
		var grid: Dictionary = launched.roster[0]
		_check(grid.loadout==check.loadout and grid.locomotion_id==check.locomotion_id,"Preview equals roster")
		var race := RaceController.new()
		root.add_child(race)
		race.start(launched)
		race.set_process(false)
		await process_frame
		await process_frame
		_check(race._film_roster[0].loadout==check.loadout and race._film_roster[0].locomotion_id==check.locomotion_id,"Preview equals race")
		_check(race._player_upgrades(save.profile,chassis,id)==check.upgrades,"Upgrades")
		race.queue_free()
		await process_frame
	_check(times.size()==3 and save.profile==preview,"Distinct keys without hangar mutation")
	_press("Back")
	_press("Back")
	_press("Back")
	_press("Raids")
	_press("Raid_pioneers")
	_press("Craft_tracked")
	_press("Regulations")
	_check(not _button("Tier_tuned") and menu._preview_class=="stock","Fixed class for Traversée")
	await _snap("rules-raid")
	_press("ApplyTier")
	_press("Back")
	_press("Back")
	_press("Back")
	_press("Back")
	_press("Play")
	_press("Mode_time_trial")
	_press("Craft_tripod")
	_press("Track_foundry")
	_press("Layout_1")
	_press("Regulations")
	_press("Tier_stock")
	_press("ApplyTier")
	await _snap("chrono-brief")
	_press("Start")
	_check(launched.performance_class_id=="stock" and launched.record_key==menu._key_for("foundry","time_trial"),"Circuit time trial rules")
	_press("Back")
	_press("Back")
	_press("Back")
	_press("Back")
	_press("Mode_grand_prix")
	_press("Craft_tripod")
	_press("Regulations")
	_check(menu._class_for_grid()=="tuned" and not _button("Tier_stock"),"Fixed category cup")
	_press("ApplyTier")
	await _snap("cup-rules")
	menu.queue_free()
	await process_frame
	save.profile = original
	var checked := 0
	for family: Dictionary in GameDatabase.CHASSIS:
		for variant: Dictionary in LocomotionCatalog.get_configurations_for_chassis(family.id):
			for option: Dictionary in GameDatabase.PERFORMANCE_CLASSES:
				var p := {"locomotions":{family.id:variant.id}}
				var review := MainMenuScreen.RaceRules.report(p,family.id,option.id)
				var approved := LocomotionCatalog.homologate_configuration(family,variant.id,option)
				_check(approved.id==review.locomotion_id and (option.id=="stock" or review.total<=option.module_power_budget),"Factory or user parts")
				checked += 1
	_check(checked==1500,"All 500 mounts in all three classes")
	await create_timer(0.35).timeout
	print("HOMOLOGATION | ",checked," loadouts, quick, solo, raid and cup. ",failed," failures")
	quit(1 if failed>0 else 0)


func _button(id: String) -> Button:
	return menu.find_child(id,true,false) as Button


func _press(id: String) -> void:
	var item := _button(id)
	_check(item != null and not item.disabled,"Available button "+id)
	if item:
		item.pressed.emit()
