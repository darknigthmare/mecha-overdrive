extends SceneTree

const Repair := preload("res://scripts/world/dock_repair.gd")
const Dock := preload("res://scripts/ui/dock_walk.gd")
var failures := 0
var completions := 0


func _initialize() -> void:
	call_deferred("_exercise")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _exercise() -> void:
	_arrival()
	for chassis: Dictionary in GameDatabase.get_all_chassis():
		_service(chassis, Vector2(0.7, 0), false)
		_service(chassis, Vector2(0, 0.6), true)
		_service(chassis, Vector2.ZERO, false)
	_service(GameDatabase.get_chassis("tracked"), Vector2(0.65, 0.85), false)
	print("DOCK REPAIR ", "PASS" if failures == 0 else "FAIL", " • 10 châssis, blindage, usure bilatérale, sauvegarde")
	quit(1 if failures else 0)


func _arrival() -> void:
	var save := root.get_node("SaveSystem") as SaveSystemService
	var session := root.get_node("GameSession") as GameSessionService
	var key := "user://repair_%d" % Time.get_ticks_usec()
	save._save_path = key + ".json"
	save._temp_path = key + ".tmp"
	save._backup_path = key + ".bak"
	save.profile = save._default_profile()
	var credits := int(save.profile.credits)
	var config := session.configure({"mode":"quick", "track_id":"foundry", "category_chassis_id":"biped", "drive_damage":true})
	var racer := RacerState.new().configure({"chassis_id":"biped","drive_damage":true})
	racer.drive.strike(0.95, 1)
	racer.drive.repair()
	_check(Repair.capture(racer.snapshot(), config).is_empty(), "Aucun retour des dégâts déjà réparés en piste")
	racer.drive.strike(0.5, -1)
	_check(Repair.capture(racer.snapshot(), {"track_id":"foundry"}).is_empty(), "Option transmission désactivée")
	racer.armor = racer.armor_max * 0.75
	var snapshot := racer.snapshot()
	snapshot.merge({"finished":true, "elapsed":150.0, "position":1, "laps_completed":3, "drive_peak_loss":racer.drive.peak_loss}, true)
	var result := session.complete_race(snapshot)
	var ticket := {"craft":"biped", "track":"foundry", "left":0.5, "right":0.0, "hull":0.25}
	_check(result.dock_repair == ticket, "Usure à l’arrivée au lieu du pic historique")
	_check(save.load_profile().dock_repair == ticket, "Ticket restauré au rechargement")
	_check(not save.finish_repairs({"craft":"other"}), "Une ancienne intervention ne doit rien effacer")
	_dock()
	_check(not save.finish_repairs(ticket) and save.load_profile().dock_repair == {}, "Clôture sauvegardée une seule fois")
	_check(save.profile.credits == credits + result.reward and save.profile.stats.races == 1, "Prime et classement inchangés")
	for bad: Variant in [null, [], 12, "0", {}, {"craft":7}, {"craft":"biped", "track":"absent"}]:
		_check(Repair.read(bad).is_empty(), "Rapport illisible")
	for bad: Variant in ["1", null, INF, NAN]:
		ticket.left = bad
		_check(Repair.read(ticket).is_empty(), "Usure illisible")
	for path: String in [save._save_path, save._backup_path, save._temp_path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _dock() -> void:
	# The normal application registers this action before creating the dock.
	if not InputMap.has_action("race_boost"):
		InputMap.add_action("race_boost")
	var dock := Dock.new()
	root.add_child(dock)
	dock.set_process(false)
	var pad := Dock.Deck.PAD
	dock.at = pad + Vector2(0, 10)
	dock._process(0.1)
	_check(is_instance_valid(dock.repair) and dock.repair.progress == 0.0, "Travail en attente à distance")
	dock.at = pad + Vector2(0, 6.1)
	for i in 50:
		dock._process(0.1)
	dock._refresh()
	_check(dock._bar.text.contains("50 %"), "Progression visible au sol")
	var percent := dock.repair.progress
	dock._map()
	dock._process(0.1)
	dock._close()
	dock.at = pad + Vector2(0, 10)
	dock._process(0.1)
	_check(dock.repair.progress == percent, "Pause sur la carte et loin de la plate-forme")
	dock.at = pad + Vector2(0, 6.1)
	for i in 51:
		dock._process(0.1)
	_check(dock.repair.done and dock._bar.text == "Mécha remis en état", "Validation de la réparation au hangar")
	dock.free()


func _service(chassis: Dictionary, wear: Vector2, quiet: bool) -> void:
	var craft := MechaFactory.build(chassis, Color.GRAY, false, {"style":{"livery":2}})
	root.add_child(craft)
	craft.set_accessibility(quiet)
	craft.set_camera_mode("tps")
	craft.scale *= 0.87
	craft.rotation.y = PI - 0.44
	var job := Repair.new()
	craft.add_child(job)
	var other := "hover" if chassis.id == "biped" else "biped"
	var ticket := {"craft":other, "track":"foundry", "left":wear.x, "right":wear.y, "hull":0.5}
	job.setup(craft, ticket, quiet)
	_check(job.status().is_empty() and job.get_child_count() == 0, "Châssis incompatible")
	ticket.craft = chassis.id
	job.setup(craft, ticket, quiet)
	var before := completions
	job.completed.connect(func() -> void: completions += 1)
	for i in 4:
		craft._process(0.05)
	job.advance(-1.0)
	_check(job.progress == 0.0 and craft.impact_rig.dent == wear and craft.damage_ratio == 0.5, "Dégâts conservés avant l’approche")
	_check(job._panel.material_override == job._skin, "Blindage marqué sur " + chassis.id)
	var count := 2 if wear.x > 0 and wear.y > 0 else 1
	_check(job._crew.size() == count, "Effectif adapté aux dégâts")
	job.advance(5.0)
	craft._process(0.05)
	_check(job.status().contains("50 %") and craft.damage_ratio > 0.0 and craft.damage_ratio < 0.5, "Réparation graduelle")
	if wear != Vector2.ZERO:
		_check(craft.impact_rig.dent.length() < wear.length() and craft.impact_rig.dent != Vector2.ZERO, "Redressage des panneaux")
	for tech in job._crew:
		var side := signf(tech.position.x)
		if wear == Vector2.ZERO:
			_check(side == 0.0 and tech.position.z < 0.0, "Intervention avant pour le blindage")
		else:
			_check((wear.x > 0 and side < 0) or (wear.y > 0 and side > 0), "Mécano du bon côté")
		_check(tech.global_basis.get_scale().is_equal_approx(Vector3.ONE), "Échelle humaine")
		_check(tech.beam.visible and tech.beam.scale.z > 0 and tech.beam.scale.z < 4, "Faisceau au contact de " + chassis.id)
		var arm := tech.arms[1].rotation.x
		job.advance(0.25)
		_check(is_equal_approx(arm, tech.arms[1].rotation.x) == quiet, "Geste et réduction de mouvement")
	job.advance(6.0)
	job.advance(1.0)
	craft._process(0.05)
	_check(job.done and job.progress == 1.0 and completions == before + 1, "Un seul signal de fin")
	_check(craft.damage_ratio == 0 and craft.impact_rig.dent == Vector2.ZERO, "Mécha remis en état")
	_check(job._panel.material_override == job._original and not job._crew[0].beam.visible, "Livrée et outil au repos")
	craft.free()
