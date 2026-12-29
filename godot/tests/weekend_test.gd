extends SceneTree
## Exercise the same scene transitions and result persistence as a player.
## Lap times and finishing states are injected just before classification.
const Weekend := preload("res://scripts/data/race_weekend.gd")
const GridWalk := preload("res://scripts/ui/grid_walk.gd")
const Office := preload("res://scripts/ui/paddock_office.gd")
var app: MechaOverdriveApp
var failed := false

func _initialize() -> void:
	call_deferred("_test")
	create_timer(160).timeout.connect(func() -> void: quit(1))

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
	var key := "user://grand_tour_%d" % Time.get_ticks_usec()
	save._save_path = key+".json"
	save._temp_path = key+".tmp"
	save._backup_path = key+".bak"
	save.profile = save._default_profile()
	save.profile.settings.season_intro_arc_2_seen = true
	save.profile.settings.large_text = true
	save.profile.credits=7000
	app = preload("res://scenes/app.tscn").instantiate() as MechaOverdriveApp
	app._archive_path = key+".replay"
	root.add_child(app)
	await process_frame
	_press("WalkButton")
	await process_frame
	_press("Map")
	_press("Salvage")
	_press("Scan")
	_press("Buy")
	await process_frame
	for i in 5:
		for j in 2:
			_press("Part%d"%i)
			await process_frame
	_press("Equip")
	_check(save.profile.salvage.active=="foundry","Restauration et engagement de la série 91")
	_press("Sell")
	_press("Cancel")
	_press("Close")
	await process_frame
	_press("Map")
	_press("Weekend")
	await process_frame
	_press("Stables")
	await process_frame
	_press("Next")
	_check((app._active_screen as GridWalk).seat==1,"Changer de box")
	_press("Close")
	await process_frame
	_press("Sponsor0")
	_press("Camp")
	_press("Stand")
	await process_frame
	while app._preparing_grid: await process_frame
	var tribune:=app._race
	_check(tribune._session_clock.observing and tribune._session_clock.release.size()==7,"Les sept rivaux s’entraînent sans le joueur")
	_check(not tribune._hud._briefing_grid.text.contains("VOUS"),"Aucun participant fictif en tribune")
	tribune._request_menu()
	await process_frame
	_check(save.profile.weekend.laps==0 and save.profile.weekend.stage=="practice","Sortie des tribunes sans tour fantôme")
	_press("Practice")
	await _finish(26.0)
	_check(save.profile.weekend.laps==1 and save.profile.weekend.best==26000,"Essais libres enregistrés")
	_press("Table")
	_press("Clocks")
	_check((app._active_screen as Office)._timing,"Tableau des temps de séance")
	_press("Table")
	_press("Inspect")
	_press("Pass")
	_press("Qualify")
	await _finish(45.0)
	_check(save.profile.weekend.stage=="parade" and save.profile.weekend.qual==45000 and int(save.profile.stats.races)==0,"Qualification sans prime")
	_press("RetryQual")
	_press("KeepQual")
	_check(save.profile.weekend.stage=="parade" and save.profile.weekend.qual==45000,"Conserver la grille en cas de deuxième tentative annulée")
	for i in 8:
		_press("Later")
		await process_frame
	_press("Parade")
	var saved:=save.profile.duplicate(true)
	_press("Immersive")
	await process_frame
	(app._active_screen as GridWalk)._finish(false)
	await process_frame
	_check(save.profile==saved and save.profile.weekend.stage=="race","Retour vestiaire sans abandon")
	_check(app._active_screen.find_child("Race",true,false)!=null,"Départ direct disponible")
	_press("Immersive")
	await process_frame
	_press("Skip")
	await _finish(86.0)
	var results:=app._active_screen as ResultsScreen
	_check(results!=null and results.menu_button.text=="PODIUM ET PRESSE" and not results.retry_button.visible,"Podium sans répétition des primes")
	_check(save.profile.weekend.stage=="press" and save.profile.weekend.points==25 and save.profile.weekend.last.sponsor==180,"Classement et sponsor")
	results.menu_button.pressed.emit()
	await process_frame
	_check(app._active_screen is GridWalk and (app._active_screen as GridWalk).phase==GridWalk.Phase.INBOUND,"Retour au garage")
	_press("Skip")
	await process_frame
	_check(app._active_screen is Office and (app._active_screen as Office)._people.size()==3,"Animation des pilotes")
	_press("Table")
	_press("Table")
	_press("Press1")
	_press("Travel")
	await process_frame
	var p:=save.load_profile()
	_check(p.weekend.respect==1 and p.port_id=="dunes" and p.weekend.round==1,"Étape, entretien et voyage persistants")
	var session:=root.get_node("GameSession") as GameSessionService
	for j in range(1,8):
		for step: String in ["arrive","camp","inspect","pass"]:
			_check(save.port_action("weekend",step,"",j%3),"Changement de phase "+step)
		p=save.profile
		var times:={}
		for index in Weekend.FIELD.size(): times[Weekend.FIELD[index]]=22000+index*1000
		var stage:={"kind":"qualify","track":Weekend.VENUES[j],"variant":Weekend.FORMATS[j]}
		_check(not Weekend.timed(p,stage,{"done":false,"elapsed":10}),"Rejet du tour incomplet")
		_check(Weekend.timed(p,stage,{"done":true,"elapsed":13.55,"rivals":times}),"Qualification")
		_check(save.port_action("weekend","parade"),"Présentation")
		p=save.profile
		var request:=Weekend.race_config(p.weekend,p)
		var alternate:=p.duplicate(true)
		alternate.selected_chassis="hover"
		_check(Weekend.race_config(alternate.weekend,alternate).is_empty(),"Nouvelle machine sans contrôle refusée")
		var cfg:=session.configure(request)
		_check(cfg.variant==Weekend.FORMATS[j] and cfg.track_id==p.port_id and cfg.roster[0].grid_slot==0,"Tracé et pole position")
		var rows: Array[Dictionary]=[]
		for entry: Dictionary in cfg.roster: rows.append({"racer_id":entry.racer_id,"finished":true})
		var spare:=p.duplicate(true)
		rows[0].dnf=true
		var abandoned:={"weekend":j,"track_id":p.port_id,"variant":cfg.variant,"finished":false,"sponsor_bonus":0,
			"classification":rows,"position":1,"pit_stops":0,"pit_seconds":0.0}
		_check(Weekend.score(spare,abandoned) and spare.weekend.last.place==0 and spare.weekend.points==p.weekend.points,"Abandon sans prime ni points")
		rows[0].dnf=false
		var result:=session.complete_race({"position":1,"finished":true,"elapsed":101.5,"pit_stops":2,"pit_seconds":5.2,"laps_completed":cfg.laps,"classification":rows})
		_check(save.profile.weekend.stage=="press" and save.profile.weekend.last.time==5200,"Arrêts et podium")
		_check(not save.record_race_result(result),"Refus de payer deux fois")
		_check(save.port_action("weekend","press","",1),"Interview")
		if j<7: _check(save.port_action("weekend","travel"),"Voyage")
	_check(save.profile.weekend.titles==1 and save.profile.weekend.points==200 and save.profile.stats.races==8,"Titre et huit résultats")
	_check(save.port_action("weekend","again") and save.profile.weekend.year==2 and save.profile.weekend.points==0,"Saison suivante")
	for path: String in [save._save_path,save._temp_path,save._backup_path,app._archive_path]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	app.queue_free()
	await process_frame
	# Allow the audio server to release the last grid before tearing down
	# the tree. A long loading frame must not count towards this interval.
	await process_frame
	await create_timer(0.35,true,false,true).timeout
	print("WEEKEND ", "FAIL" if failed else "PASS", " • restauration, chronos, grille, presse, huit manches, saison suivante")
	quit(1 if failed else 0)

func _finish(seconds: float) -> void:
	await process_frame
	while app._preparing_grid: await process_frame
	var race:=app._race
	var driver:=race._player as RacerState
	if race._config.has("outing"):
		_check(race._racers.size()==8 and race._config.laps==2,"Sortie à huit et tour de chauffe")
		var clock:=race._session_clock
		for i in Weekend.FIELD.size(): clock.times[Weekend.FIELD[i]]=24000+i*900
		clock.starts.player=18.0
		clock.times.player=roundi(seconds*1000)
		seconds+=18.0
		_check("GRAND TOUR" in String(race._hud._briefing_eyebrow.text),"Chronométrage du Grand Tour")
	if race._config.has("weekend"):
		_check(driver.grid_index==7 and race._config.roster[0].heritage=="foundry","Mauvais chrono en dernière ligne")
	driver.laps_completed=race._config.laps
	driver.finished=true
	driver.distance=race._track_length*driver.laps_completed+0.3
	race._elapsed=seconds
	race._refresh_snapshots_from_racers()
	await race._finish_race(driver.snapshot())
	await process_frame
	await process_frame
