extends SceneTree
## Isolated career regression suite. The detached service never writes the pilot's files.

class CareerSave extends SaveSystemService:
	var offline := false
	var failures: Array[Dictionary] = []

	func _write_profile() -> String:
		return "disque simulé" if offline else ""

	func _report_save_failure(message: String) -> void:
		failures.append(profile.duplicate(true))
		save_failed.emit(message)


var errors: Array[String] = []


func _initialize() -> void:
	var service := CareerSave.new()
	service.profile = service._default_profile()
	var session := GameSessionService.new()
	session._save_system_override = service
	_test_solo(service, session)
	_test_failed_writes(service)
	_test_homologation()
	_test_distances()
	session.free()
	service.free()
	if errors.is_empty():
		print("MECHA CAREER INTEGRITY: PASS (solo, credits, save rollback, class limits, lap distances)")
	else:
		for message: String in errors:
			push_error(message)
	quit(0 if errors.is_empty() else 1)


func _test_solo(service: CareerSave, session: GameSessionService) -> void:
	for level: String in ["rookie", "pilot", "ace"]:
		var cfg := session.configure({"mode": "time_trial", "difficulty": level, "track_id": "foundry"})
		_expect(cfg.difficulty == "pilot" and cfg.racer_count == 1 and cfg.trial_target == 45.75, "chrono non normalisé")
		var elapsed := 45.75 if level=="pilot" else 45.751 if level=="rookie" else 44.0
		var result := session.complete_race({"finished":true, "position":1, "elapsed":elapsed, "laps_completed":3})
		var hit := elapsed <= float(cfg.trial_target)
		_expect(result.reward == (724 if hit else 534) and result.best_time == elapsed, "gain ou record solo incohérent")
		_expect(result.trial_bonus == (190 if hit else 0), "prime de cible incorrecte")
	var stats: Dictionary = service.profile["stats"]
	_expect(stats["races"] == 3 and stats["wins"] == 0 and stats["podiums"] == 0, "un chrono a créé une victoire fictive")
	_expect(service.profile["credits"] == 3782, "crédits du chrono manquants")
	session.configure({"mode": "quick", "track_id": "foundry", "difficulty": "ace"})
	var win := session.complete_race({"finished": true, "position": 1, "elapsed": 210.0, "laps_completed": 3})
	stats = service.profile["stats"]
	# Fonderie, 3 tours, bipède. 49,078 s mesurées, arrondies à 49 s.
	_expect(win.reward == 1009, "Prime As sur 49 s incorrecte (%s)" % win.reward)
	_expect(stats.wins == 1 and stats.podiums == 1, "victoire de course perdue")
	session.configure({"mode": "quick", "track_id": "foundry", "difficulty": "ace"})
	var fast := session.complete_race({"finished":true, "position":1, "elapsed":48.0, "laps_completed":3})
	_expect(fast.reward == win.reward, "Attendre sur la grille augmente la prime")
	const Purse := GameSessionService.Purse
	var ids: Array = GameDatabase.Atlas.ROUTES.keys()
	for track: Dictionary in GameDatabase.get_all_tracks():
		ids.append(track.id)
	for track: String in ids:
		_expect(Purse.PACK.has(track) and Array(Purse.PACK[track]).size()==10, "Tarif absent "+track)
		for craft: String in Purse.CRAFT:
			var first := int(Purse.quote(track,craft,3,"quick","pilot").base)
			var last := int(Purse.quote(track,craft,3,"quick","pilot",8).base)
			_expect(first>last and last>0 and first<int(Purse.quote(track,craft,3,"grand_prix","pilot").base), "Barème "+track)
			if not track in GameDatabase.Atlas.ROUTES:
				var three := float(Purse.target(track,craft))
				_expect(three>30 and three<80 and Purse.target(track,craft,1)>three/3.0 and Purse.target(track,craft,9)<3.0*three, "Cible "+track)
				for variant in range(1,4):
					var key:="%s/v%d"%[track,variant]
					_expect(key in Purse.PACK and key in Purse.TRIAL and key in Purse.START,"Durées du tracé "+key)
					var aim:=Purse.target(track,craft,3,variant)
					var payout:=Purse.quote(track,craft,3,"quick","pilot",1,variant)
					_expect(aim==Purse.TRIAL[key][Purse.CRAFT.find(craft)] and payout.base==roundi(950*float(Purse.PACK[key][Purse.CRAFT.find(craft)])/60.0),"Référence du tracé "+key+" "+craft)


func _test_failed_writes(service: CareerSave) -> void:
	var wheel_id := "biped__wheels__balanced"
	var owned: Array = service.profile["owned_locomotions"]
	owned.append(wheel_id)
	var previous := service.profile.duplicate(true)
	service.offline = true
	_expect(not service.buy_upgrade("engine", "biped"), "achat accepté hors ligne")
	_expect(not service.set_camera_view("fps"), "caméra confirmée à tort")
	_expect(not service.update_settings({"large_text": true}), "réglage confirmé à tort")
	_expect(not service.set_pilot_name("Essai"), "nom confirmé à tort")
	_expect(not service.select_chassis("orb"), "châssis confirmé à tort")
	_expect(not service.set_module("biped", "core", "core_overdrive"), "module confirmé à tort")
	_expect(not service.set_locomotion("biped", wheel_id), "montage confirmé à tort")
	_expect(not service.set_paint("biped", "#123456"), "peinture confirmée à tort")
	_expect(service.reset_profile() == previous, "réinitialisation non persistée")
	_expect(service.failures.size() == 9, "une opération n'a pas atteint l'écriture simulée")
	for observed: Dictionary in service.failures:
		_expect(observed == previous, "profil incohérent au signal d'échec")
	service.offline = false
	_expect(service.buy_upgrade("engine", "biped"), "achat impossible après reprise")
	_expect(service.get_upgrade_level("engine", "biped") == 1 and service.profile["credits"] == int(previous["credits"]) - 650, "double débit après reprise")


func _test_homologation() -> void:
	for chassis: Dictionary in GameDatabase.get_all_chassis():
		var chassis_id := String(chassis["id"])
		var default_id := LocomotionCatalog.get_default_configuration_id(chassis_id)
		for rules: Dictionary in GameDatabase.get_all_performance_classes():
			for mount: Dictionary in LocomotionCatalog.get_configurations_for_chassis(chassis_id):
				var selected := LocomotionCatalog.homologate_configuration(chassis, String(mount["id"]), rules)
				_expect(LocomotionCatalog.is_configuration_allowed_for_class(selected, rules), "montage de repli interdit pour " + chassis_id)
				if rules["id"] == "stock":
					_expect(selected["id"] == default_id, "montage hors série accepté")
				if rules["id"] == "tuned" and int(mount["tier"]) == 2:
					_expect(selected["id"] == default_id, "montage de niveau 2 accepté hors exception constructeur")


func _test_distances() -> void:
	for track: Dictionary in GameDatabase.get_all_tracks():
		var length_m := TrackFactory._build_curve(track).get_baked_length()
		var label := "%d M" % roundi(length_m)
		_expect(label in track["tags"], "Distance par tour de %s attendue à %s" % [track["name"], label])


func _expect(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
