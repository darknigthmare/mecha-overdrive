extends SceneTree
## Exercise the same scene transitions and result persistence as a player.
## Only the final race state is injected, immediately before classification.
const Dock := preload("res://scripts/ui/dock_walk.gd")
var app: MechaOverdriveApp
var failed := false

func _initialize() -> void:
	call_deferred("_test")
	create_timer(50).timeout.connect(func() -> void: quit(1))

func _check(ok: bool, issue: String) -> void:
	if not ok:
		failed = true
		push_error(issue)

func _press(key: String) -> void:
	var button := app._active_screen.find_child(key,true,false) as Button
	if not button or button.disabled:
		_check(false,"Commande indisponible "+key)
		return
	button.pressed.emit()

func _test() -> void:
	var save := root.get_node("SaveSystem") as SaveSystemService
	var key := "user://dock_return_%d" % Time.get_ticks_usec()
	save._save_path = key+".json"
	save._temp_path = key+".tmp"
	save._backup_path = key+".bak"
	save.profile = save._default_profile()
	save.profile.settings.season_intro_arc_2_seen = true
	app = preload("res://scenes/app.tscn").instantiate() as MechaOverdriveApp
	app._archive_path = key+".replay"
	root.add_child(app)
	await process_frame
	_press("WalkButton")
	await process_frame
	var berth := (app._active_screen as Dock).at
	_press("Map")
	_press("Expedition")
	await process_frame
	_check((app._active_screen as MainMenuScreen)._page=="worlds","Carte ouverte depuis le quai")
	_press("Back")
	await process_frame
	_check((app._active_screen as Dock).at == berth,"Position au quai")
	_press("Map")
	_press("Board")
	await process_frame
	var ship := app._active_screen as MechaOverdriveApp.Ship
	var cabin := ship.at
	ship._show_room("nav")
	_press("Expedition")
	await process_frame
	_press("Zone_nacre")
	_press("Roam")
	_press("Craft_tracked")
	_press("Start")
	while app._preparing_grid:
		await process_frame
	_check(app._race._chart.zone=="nacre" and app._race._roam,"Vol de la passerelle au delta")
	app._race._request_menu()
	await process_frame
	await process_frame
	_check((app._active_screen as MainMenuScreen)._page=="routes","Retour par le territoire")
	_press("Back")
	_press("Back")
	await process_frame
	var restored := app._active_screen as MechaOverdriveApp.Ship
	_check(restored.at==cabin and not app._expedition_return.is_valid(),"Passerelle retrouvée")
	restored.closed.emit()
	await process_frame
	_check((app._active_screen as Dock).at==berth,"Débarquement")
	_press("Map")
	_press("Ports")
	_press("Port4")
	await process_frame
	var screen := app._active_screen as Dock
	_press("Map")
	_press("Stop0")
	for step in 480:
		screen._drive(Vector2.ZERO,0.07,false)
		if screen._path.is_empty(): break
	screen._refresh()
	_check(screen._near==0,"Cabine du pilote")
	_press("Use")
	_press("Recon")
	_press("Later")
	_press("Play")
	_press("Race")
	await process_frame
	while app._preparing_grid:
		await process_frame
	var race := app._race
	_check(race!=null and race._config.track_id=="canopy" and race._shortcut!=null,"Grille de la Canopée")
	var driver := race._player as RacerState
	driver.drive.strike(0.78,-1)
	driver.armor = driver.armor_max*0.68
	driver.laps_completed = 3
	driver.finished = true
	driver.distance = race._track_length*3+0.3
	race._elapsed = 102
	race._refresh_snapshots_from_racers()
	await race._finish_race(driver.snapshot())
	await process_frame
	await process_frame
	var results := app._active_screen as ResultsScreen
	_check(results!=null and results.menu_button.text=="RETOUR AU PADDOCK","Invitation sur le podium")
	var order: Dictionary = save.profile.dock_repair
	_check(save.profile.port_id=="canopy" and order.get("left",0)>0 and order.get("hull",0)>0,"Retour de la coque et du flanc gauche")
	_check(save.profile.dock_visit.positions.player==1,"Classement du pilote")
	results.menu_button.pressed.emit()
	await process_frame
	var dock := app._active_screen as Dock
	_check(dock.at==Dock.SERVICE and dock.deck.port.id=="canopy","Dépose devant le mécha")
	for i in 115: dock._process(0.1)
	_check(dock.repair.done and save.load_profile().dock_repair=={},"Clôture du rapport")
	for path: String in [save._save_path,save._temp_path,save._backup_path,app._archive_path]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	app.queue_free()
	await process_frame
	print("Cabine, course, résultat et réparation • échec = ",failed)
	quit(1 if failed else 0)
