extends SceneTree

const Run := preload("res://scripts/race/paddock_run.gd")
const Styles := preload("res://scripts/data/workshop_style.gd")
var _save: SaveSystemService
var _failures := 0


func _initialize() -> void:
	call_deferred("_exercise")


func _check(ok: bool, issue: String) -> void:
	if not ok:
		_failures += 1
		push_error(issue)


func _stage(kind: String, pilot := "rook") -> Dictionary:
	return {"kind":kind,"rival":pilot,"track":"dunes","variant":2}


func _invite(kind: String, pilot := "rook") -> Dictionary:
	return Run.configure(_save.profile,_stage(kind,pilot))


func _migration() -> void:
	var blank := Run.progress(null)
	for bad: Variant in [false,"test",42,[],{},{"iris":{"pending":"yes","cleared":"duel"},"rook":4}]:
		_check(Run.progress(bad)==blank,"Les invitations absentes ou corrompues restent verrouillées")
	var dirty := {"rook":{"cleared":["speed","duel","duel","loan","unknown",null],"pending":true},"fake":{"pending":true}}
	var data := Run.progress(dirty)
	_check(data.rook.pending and data.rook.cleared==["duel","speed"],"Défis uniques et revanche conservés")
	_check(data.size()==3 and data.iris==blank.iris and data.vex==blank.vex,"Aucune invitation fantôme")
	_check(Run.progress(data)==data,"Migration des défis répétable")
	_check(not Run.unlocked(blank.rook,"invalid"),"Défi inconnu")
	_check(_invite("duel","nobody").is_empty() and _invite("invalid").is_empty(),"Pilote ou contrat invalide")
	_check(Run.configure(_save.profile,{"kind":"speed","rival":"rook","track":"missing","variant":0}).is_empty(),"Circuit inexistant")


func _telemetry() -> void:
	var unit := RacerState.new()
	unit.finished = true
	unit.top_speed = 100.0
	unit.speed = 90.0
	unit.heat = 0.6
	unit.drafting = true
	var run := Run.new()
	var sprint: Dictionary = _invite("speed").outing
	var wake: Dictionary = _invite("shadow").outing
	var duel: Dictionary = _invite("duel").outing
	var rematch := _stage("rematch").merged({"segment":false})
	_check(not run.outcome(unit,duel,21.0,2).success,"Le duel exige la première place")
	_check(run.outcome(unit,duel,21.0,1).success,"Duel gagné")
	run.observe(unit,0.75)
	unit.speed = 89.99
	unit.drafting = false
	run.observe(unit,0.25)
	unit.speed = 90.0
	unit.drafting = true
	run.observe(unit,0.50)
	_check(not run.outcome(unit,sprint,30.0,1).success,"La pointe doit être continue")
	_check(not run.outcome(unit,wake,30.0,1).success,"Aspiration insuffisante")
	run.observe(unit,0.25)
	_check(run.outcome(unit,wake,30.0,2).success,"Deux passages dans l’aspiration suffisent même en seconde position")
	run.observe(unit,0.25)
	var result := run.outcome(unit,sprint,30.0,2)
	_check(result.success and result.streak==1.0 and result.speed==324.0 and result.heat==0.6,"Seuil de 90 % et pointe en km/h")
	for stage: Dictionary in [duel,rematch,wake,sprint]:
		_check(not run.indicator(stage,100.0).is_empty(),"Objectif visible "+String(stage.kind))
		unit.dnf = true
		_check(not run.outcome(unit,stage,5.0,1).success,"Abandon sans récompense "+String(stage.kind))
		unit.dnf = false
	run.impact("rail",unit,7.0)
	_check(run.outcome(unit,rematch,31.0,1).success,"Une glissière ne compte pas comme un contact avec le rival")
	_check(not run.outcome(unit,rematch,31.0,2).success,"Arrivée propre mais derrière le rival")
	run.impact("traffic",unit,8.0,"iris")
	run.impact("traffic",unit,8.1,"iris")
	run.impact("traffic",unit,8.2,"vex")
	run.impact("traffic",unit,8.3,"other")
	_check(run.disputes==["iris","vex"] and run.contact,"Un seul litige par rival même en cas de contact groupé")
	_check(not run.outcome(unit,rematch,31.0,1).success,"Un choc empêche de valider la revanche")


func _contracts() -> void:
	var win := {"done":true,"success":true,"contact":false}
	var failed := {"done":true,"success":false,"contact":false}
	var hit := {"done":false,"success":false,"contact":true}
	var before := _save.profile.duplicate(true)
	_check(not _save.record_challenge(_stage("loan"),win) and not _save.record_challenge(_stage("sample"),win),"Un prêt et un essai ne donnent pas de défi")
	_check(not _save.record_challenge(_stage("duel","nobody"),win),"Pilote inconnu")
	for pilot: String in Run.RIVALS:
		_check(_invite("rematch",pilot).is_empty() and _invite("loan",pilot).is_empty(),"Prêt et revanche initialement verrouillés "+pilot)
		_check(not _save.record_challenge(_stage("rematch",pilot),win),"Impossible d’enregistrer une revanche non débloquée")
		_check(_save.record_challenge(_stage("duel",pilot),failed) and Array(_save.profile.paddock_rivals[pilot].cleared).is_empty(),"Défaite sans progression")
		_check(_save.record_challenge(_stage("duel",pilot),win.merged({"done":false},true)) and Array(_save.profile.paddock_rivals[pilot].cleared).is_empty(),"Pas de victoire inachevée")
		for kind: String in ["duel","shadow","speed","rematch"]:
			if kind=="rematch":
				_check(_save.record_challenge(_stage("shadow",pilot),hit) and _save.profile.paddock_rivals[pilot].pending,"Contact en session privée")
				_check(_save.record_challenge(_stage("rematch",pilot),failed) and _save.profile.paddock_rivals[pilot].pending,"Une défaite laisse la revanche ouverte")
			var config := _invite(kind,pilot)
			_check(not config.is_empty(),"Invitation à bord de "+pilot+" / "+kind)
			if config.is_empty(): continue
			_check(not config.outing.segment and not config.items_enabled and config.drive_damage,"Règles privées "+kind)
			_check(config.racer_count==2 and Array(config.roster).size()==2 and config.track_id=="dunes" and config.variant==2,"Invitation sur le tracé choisi")
			_check(config.laps==(2 if kind=="rematch" else 1),"Nombre de tours "+kind)
			var guest: Dictionary = config.roster[1]
			_check(guest.racer_id==pilot and guest.pilot_id==pilot and guest.chassis_id==Run.MACHINES[pilot],"Véritable rival "+pilot)
			_check(guest.identity==Styles.rival(pilot) and guest.name==GameDatabase.get_pilot(pilot).name,"Livrée et nom du rival")
			for attempt in 2:
				_check(_save.record_challenge(config.outing,win),"Enregistrement de "+kind)
			if kind=="duel":
				_check(_invite("loan",pilot).is_empty() and _save.profile.paddock_rivals[pilot].cleared==["duel"],"Deux duels ne débloquent pas un prêt")
			elif kind=="shadow":
				_check(not _invite("loan",pilot).is_empty(),"Deux défis distincts suffisent")
		_check(not _save.profile.paddock_rivals[pilot].pending and Array(_save.profile.paddock_rivals[pilot].cleared).size()==4 and not _invite("rematch",pilot).is_empty(),"Revanche gagnée, défi rejouable")
		var loan := _invite("loan",pilot)
		_check(Array(loan.roster).size()==1 and loan.laps==1 and not loan.outing.segment,"Prêt en solo sur un tour")
		var machine: Dictionary = loan.roster[0]
		_check(machine.racer_id=="player" and machine.pilot_id=="player" and machine.name==_save.profile.pilot_name,"Identité du joueur conservée pendant le prêt")
		_check(machine.chassis_id==Run.MACHINES[pilot] and machine.identity==Styles.rival(pilot),"Emprunt de la machine et de la livrée")
		var driver := RacerState.new()
		_check(not Run.new().outcome(driver,loan.outing,10.0,1).success,"Le prêt impose de terminer le tour")
		driver.finished = true
		_check(Run.new().outcome(driver,loan.outing,20.0,1).success,"Tour de prêt terminé")
	var current := _save.profile.duplicate(true)
	before.paddock_rivals = current.paddock_rivals
	_check(current==before,"Les défis privés ne modifient ni carrière, ni matériel, ni crédits")
	_save.load_profile()
	_check(_save.profile.paddock_rivals==current.paddock_rivals,"Les trois carnets survivent au chargement")


func _segments() -> void:
	var original := _save.profile.duplicate(true)
	var driver := RacerState.new()
	var run := Run.new()
	for kind: String in ["sample","sector","incident"]:
		var outing := {"kind":kind,"track":"foundry","variant":1,"start":23.0,"end":175.0}
		if kind=="sample":
			outing.merge({"pass_b":false,"slot":"core","part":"core_overdrive"})
		var config := Run.configure(_save.profile,outing)
		_check(config.racer_count==1 and config.outing.segment and config.time_limit==120.0,"Tronçon solo "+kind)
		_check(config.outing.start==23.0 and config.outing.end==175.0,"Bornes du segment "+kind)
		driver.distance = 174.5
		_check(not run.outcome(driver,config.outing,7.0,1).done,"Avant la ligne "+kind)
		driver.distance = 175.0
		_check(run.outcome(driver,config.outing,7.1,1).success,"Ligne atteinte "+kind)
		if kind=="sample":
			var second := Run.configure(_save.profile,outing.merged({"pass_b":true},true))
			_check(config.roster[0].loadout==_save.profile.loadouts.biped and second.roster[0].loadout.core=="core_overdrive","Deux montages distincts")
			_check(Run.configure(_save.profile,Dictionary(second.outing).merged({"part":"unknown"},true)).is_empty(),"Aucun module inventé")
		elif kind=="incident":
			run.impact("gate",driver,6.0)
			_check(not run.outcome(driver,config.outing,7.1,1).success,"Nouvel incident malgré la ligne franchie")
	_check(original==_save.profile,"Les trois essais ne modifient pas le garage")


func _arrival() -> void:
	var official := {"mode":"quick","track_id":"dunes","variant":1,"finished":true,"elapsed":70.0,
		"racer_count":8,"position":4,"laps_completed":1,"disputes":["vex","other","vex","iris"]}
	_check(_save.record_race_result(official),"Contact pendant la course officielle")
	_save.load_profile()
	var disputes: Dictionary = _save.profile.paddock_rivals
	_check(disputes.vex.pending and disputes.iris.pending and not disputes.rook.pending,"Seuls les concurrents touchés demandent une revanche")
	var previous := _save.profile.duplicate(true)
	var tmp := _save._temp_path
	_save._temp_path = "user://missing-rival-folder/test.tmp"
	_check(not _save.record_challenge(_stage("rematch","iris"),{"success":true,"done":true}),"Écriture de revanche refusée")
	_check(previous==_save.profile,"Un échec de sauvegarde laisse la revanche ouverte")
	_save._temp_path = tmp
	_check(_save.record_challenge(_stage("rematch","iris"),{"success":true,"done":true}),"Revanche d’Iris validée après nouvel essai")
	_save.load_profile()
	var latest: Dictionary = _save.profile.paddock_rivals
	_check(not latest.iris.pending and latest.vex.pending,"La revanche d’Iris ne règle pas celle de Vex")


func _private_grid() -> void:
	var app := MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
	var session := root.get_node("GameSession") as GameSessionService
	var last_result := session.last_result.duplicate(true)
	_save.profile.styles[_save.profile.selected_chassis] = Styles.sanitize({"pilot":13,"suit":2})
	var previous := _save.profile.duplicate(true)
	for kind: String in ["shadow","loan","duel"]:
		var config := _invite(kind,"iris")
		var race := RaceController.new()
		var ends: Array[Dictionary] = []
		race.race_finished.connect(func(card: Dictionary) -> void: ends.append(card))
		root.add_child(race)
		race.start(config)
		race.set_process(false)
		var driver := race._player as RacerState
		_check(race._racers.size()==config.racer_count and driver.racer_id=="player","Grille privée "+kind)
		if kind=="loan":
			var model := race._visuals.player as RacerVisual
			_check(model.onboard_form!=null and model.style.pilot==13 and model.style.suit==2,"Le prêt conserve le pilote et sa tenue")
			_check(race._film_roster[0].identity.pilot==13 and race._appearances.player.occupied_style.pilot==13,"Pilote réel dans le film et le résultat")
			_check(driver.chassis_id=="hover" and race._appearances.player.style==Styles.rival("iris"),"Livrée et châssis d’Iris en piste")
		else:
			var other := race._racers[1] as RacerState
			_check(other.racer_id=="iris" and other.chassis_id=="hover","Iris conserve sa machine sur grille mixte")
			if kind=="shadow":
				_check(driver.distance<other.distance and driver.lane==other.lane,"Départ derrière le rival en entraînement")
				race.telemetry.wake = 1.75
		driver.distance = race._track_length-0.05
		driver.speed = 40.0
		race._elapsed = 19.0
		race._running = true
		race._refresh_snapshots_from_racers()
		race._step_simulation(RaceController.FIXED_STEP)
		race._check_end_conditions()
		_check(ends.size()==1 and ends[0].outing.kind==kind and ends[0].report.success,"Une seule arrivée privée "+kind)
		_check(session.last_result==last_result and _save.profile==previous,"Aucune arrivée officielle "+kind)
		race.close_feedback()
		race.queue_free()
		await process_frame


func _exercise() -> void:
	_save = root.get_node("SaveSystem") as SaveSystemService
	var key := "user://invitations_%d" % Time.get_ticks_usec()
	_save._save_path = key+".json"
	_save._temp_path = key+".tmp"
	_save._backup_path = key+".bak"
	_save.profile = _save._default_profile()
	_migration()
	_telemetry()
	_contracts()
	_segments()
	_arrival()
	await _private_grid()
	for file: String in [_save._save_path,_save._temp_path,_save._backup_path]:
		if FileAccess.file_exists(file): DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("INVITATIONS • 3 rivaux, 5 activités et 3 essais, %d erreur(s)" % _failures)
	quit(1 if _failures else 0)
