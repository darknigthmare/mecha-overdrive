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
		_expect(cfg["difficulty"] == "pilot" and cfg["racer_count"] == 1, "chrono non normalisé")
		var result := session.complete_race({"finished": true, "position": 1, "elapsed": 220.0, "laps_completed": 3})
		_expect(result["reward"] == 950 and result["best_time"] == 220.0, "gain ou record solo incohérent")
	var stats: Dictionary = service.profile["stats"]
	_expect(stats["races"] == 3 and stats["wins"] == 0 and stats["podiums"] == 0, "un chrono a créé une victoire fictive")
	_expect(service.profile["credits"] == 4650, "crédits du chrono manquants")
	session.configure({"mode": "quick", "track_id": "foundry", "difficulty": "ace"})
	var win := session.complete_race({"finished": true, "position": 1, "elapsed": 210.0, "laps_completed": 3})
	stats = service.profile["stats"]
	_expect(win["reward"] == 1235 and stats["wins"] == 1 and stats["podiums"] == 1, "victoire de course perdue")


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
