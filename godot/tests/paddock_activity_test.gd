extends SceneTree
## Simulate both passes with real controls, then verify the private and official paths.
const Dock := preload("res://scripts/ui/dock_walk.gd")
var app: MechaOverdriveApp
var failed := false

func _initialize() -> void:
	call_deferred("_test")
	create_timer(120).timeout.connect(func() -> void: quit(1))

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
	var key := "user://free_trials_%d" % Time.get_ticks_usec()
	save._save_path = key+".json"
	save._temp_path = key+".tmp"
	save._backup_path = key+".bak"
	save.profile = save._default_profile()
	save.profile.settings.large_text = true
	save.profile.settings.season_intro_arc_2_seen = true
	app = preload("res://scenes/app.tscn").instantiate() as MechaOverdriveApp
	app._archive_path = key+".replay"
	root.add_child(app)
	await process_frame
	_press("WalkButton")
	await process_frame

	var dock := app._active_screen as Dock
	_arrive(dock,8)
	var id := String(dock._shop._offers[dock._shop._index].id)
	var slot := String(dock._shop._offers[dock._shop._index].slot)
	var money := int(save.profile.credits)
	var kit := save.get_loadout().duplicate(true)
	var stats: Dictionary = Dictionary(save.profile.stats).duplicate(true)
	_press("Trial")
	_press("Layout")
	await _layout(dock)
	_press("Sector0")
	var cfg: Dictionary = app._race._config
	_check(cfg.variant==1 and cfg.roster[0].loadout==kit and not cfg.outing.pass_b,"Premier montage")
	var brief := RaceBroadcast.briefing(cfg)
	_check(brief.track_name=="COUR DES PRESSES" and "614 M" in brief.conditions,"Nom et distance du tracé court")
	_check("SESSION PRIVÉE" in app._race._hud._briefing_eyebrow.text,"Briefing privé")
	var begin := float(cfg.outing.start)
	var end := float(cfg.outing.end)
	await _drive()
	dock = app._active_screen as Dock
	_check(dock._activity.state.report.done,"Mesures A")
	await _layout(dock)
	_press("PassB")
	cfg = app._race._config
	_check(cfg.roster[0].loadout[slot]==id and cfg.outing.pass_b and cfg.outing.start==begin and cfg.outing.end==end,"Même secteur, module en prêt")
	await _drive()
	dock = app._active_screen as Dock
	var report: Dictionary = dock._activity.state
	_check(report.report.done and report.baseline.elapsed>0 and report.report.speed>0 and report.report.handling>0,"Comparaison")
	await _layout(dock)
	_press("Offer")
	_check(dock._shop.visible and dock._shop._offers[dock._shop._index].id==id,"Même offre")
	_check(save.profile.credits==money and save.get_loadout()==kit and save.profile.stats==stats,"Aucun achat ni record")
	_press("Leave")
	var craft := String(save.profile.selected_chassis)
	var plan := {"name":"Contre-essai","locomotion_id":save.get_locomotion(craft),
		"paint":GameDatabase.get_chassis(craft).paint,"loadout":kit.duplicate()}
	plan.loadout[slot] = id
	_check(save.save_plan(craft,0,plan),"Plan alternatif sans achat")
	_arrive(dock,2)
	_press("Layout3")
	_press("Visit")
	_check(dock._activity.state.rival=="rook" and dock._activity.state.variant==3,"Invitation en technique")
	await _layout(dock)
	_press("Run1")
	_check(app._race._racers.size()==2 and app._race._config.outing.kind=="shadow","Entraînement à deux")
	app._race._request_menu()
	await process_frame
	dock = app._active_screen as Dock
	_check(dock._activity.state.kind=="rivals","Abandon vers le même pilote")
	dock._activity.back()
	_arrive(dock,12)
	_press("Layout2")
	_press("Recon")
	_press("Later")
	_press("Practice")
	_check(app._race._config.variant==2 and app._race._config.outing.kind=="sector","Entraînement endurance")
	app._race._request_menu()
	await process_frame
	dock = app._active_screen as Dock
	_arrive(dock,9)
	_press("Layout1")
	_press("Race")
	var race := app._race
	race._running = true
	Input.action_press("race_accelerate")
	for frame in 410: race._step_simulation(1.0/120.0)
	Input.action_press("race_left")
	for frame in 310: race._step_simulation(1.0/120.0)
	Input.action_release("race_left")
	Input.action_release("race_accelerate")
	var driver := race._player as RacerState
	_check(not race.telemetry.events.is_empty(),"Impact sans injection")
	race.telemetry.impact("traffic",driver,race._elapsed,"iris",-1)
	driver.drive.strike(0.7,-1)
	driver.distance = race._track_length*3+0.3
	driver.laps_completed = 3
	driver.finished = true
	race._refresh_snapshots_from_racers()
	await race._finish_race(driver.snapshot())
	await process_frame
	await process_frame
	var results := app._active_screen as ResultsScreen
	_check(save.profile.paddock_rivals.iris.pending and save.profile.debrief.variant==1,"Incident et revanche sauvegardés")
	var board: Dictionary = save.profile.records[race._config.track_id]
	_check(board.has("quick/v1") and not board.has("quick"),"Chrono du tracé court séparé")
	results.menu_button.pressed.emit()
	await process_frame
	dock = app._active_screen as Dock
	_check(dock._extra.visible,"Débrief au sol")
	_press("Context")
	await _layout(dock)
	_press("SwitchPlan")
	_press("Review")
	_check(app._race!=null and app._race._replay.speed==1,"Ralenti du bon film")
	app._race._replay.closed.emit()
	await process_frame
	dock = app._active_screen as Dock
	_check(dock._activity.state.kind=="incident","Retour à l’incident")
	var stamp := FileAccess.get_sha256(app._archive_path)
	_press("Practice")
	cfg = app._race._config
	_check(cfg.roster[0].loadout[slot]==id and save.get_loadout()==kit,"Autre réglage pour le virage uniquement")
	_check(cfg.variant==1 and is_equal_approx(cfg.outing.end-cfg.outing.start,246.0),"Fenêtre autour du choc")
	await _drive()
	_check(FileAccess.get_sha256(app._archive_path)==stamp and stamp!="","Film officiel conservé")
	_press("Return")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(app._archive_path))
	_press("Review")
	dock = app._active_screen as Dock
	_check(dock._activity.state.has("error"),"Film absent, reprise accessible")
	for path: String in [save._save_path,save._temp_path,save._backup_path,app._archive_path]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	app.queue_free()
	await process_frame
	print("Essai A/B, invitations, secteur, impact, ralenti et reprise • échec = ",failed)
	quit(1 if failed else 0)

func _arrive(dock: Dock,index: int) -> void:
	dock.at=dock.deck.locations[index].pos
	dock._refresh()
	_check(dock._near==index,"Accès au quai %d"%index)
	dock._interact()

func _drive() -> void:
	var race := app._race
	race._running = true
	Input.action_press("race_accelerate")
	for tick in 7400:
		race._step_simulation(1.0/120.0)
		if race._finished: break
	Input.action_release("race_accelerate")
	_check(race._finished,"Ligne de mesure")
	await process_frame
	await process_frame

func _layout(dock: Dock) -> void:
	await process_frame
	for node: Node in dock._activity.find_children("*","Label",true,false):
		var line := node as Label
		_check(line.position.y+line.size.y<=986 and line.size.y<=100,"Débordement vertical "+line.text)
		_check(line.get_line_count()*line.get_line_height()<=line.size.y+2,"Hauteur "+line.text)
	for node: Node in dock._activity.find_children("*","Button",true,false):
		var btn := node as Button
		var text := btn.get_theme_font("font").get_string_size(btn.text,HORIZONTAL_ALIGNMENT_LEFT,-1,btn.get_theme_font_size("font_size"))
		_check(text.x<=btn.size.x-22,"Largeur "+btn.text)
