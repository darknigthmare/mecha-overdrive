extends SceneTree

const Convoy := preload("res://scripts/systems/convoy.gd")
const Podium := preload("res://scenes/results.tscn")

class TestSave extends SaveSystemService:
	var offline := false
	func _write_profile() -> String:
		return "disque simulé" if offline else ""
	func _report_save_failure(_message: String) -> void:
		pass

var save := TestSave.new()
var session := GameSessionService.new()
var failed := 0
var returned := false

func _initialize() -> void:
	call_deferred("_exercise")

func _check(ok: bool, message: String) -> void:
	if not ok:
		failed += 1
		push_error(message)

func _start(id: String, risk := false, craft := "tracked") -> Dictionary:
	return session.configure({"convoy_id": id, "risk": risk, "category_chassis_id": craft,
		"laps": 9, "track_id": "orbital", "racer_count": 1, "convoy": {"parts": ["ram"]}})

func _finish(rank := 1, hits := 0, gates := 6) -> Dictionary:
	var order: Array = Array(session.config.roster).duplicate(true)
	var player: Dictionary = order.pop_front()
	order.insert(rank - 1, player)
	for entry: Dictionary in order:
		entry["finished"] = true
	return session.complete_race({"position": rank, "elapsed": 42.0, "finished": true,
		"laps_completed": session.config.laps, "classification": order, "convoy_hits": hits, "convoy_gates": gates})

func _reload() -> void:
	var before: Dictionary = save.profile.convoy
	save.profile = save._sanitize_profile(JSON.parse_string(JSON.stringify(save.profile)))
	_check(save.profile.convoy == before, "JSON round trip")

func _exercise() -> void:
	session._save_system_override = save
	save.profile = save._default_profile()
	var ordinary := save.profile.duplicate(true)
	var account := int(ordinary.credits)
	var old := ordinary.duplicate(true)
	old.erase("convoy")
	_check(save._sanitize_profile(old).convoy == Convoy.read(null), "v6 compatibility")
	var tampered := {"version":1, "path":["red","rain"], "spares":2, "step":3, "parts":["wake"], "best":{"red":999999}}
	_check(Convoy.read(tampered) == Convoy.read(null), "unknown progression rejected")
	_check(_start("charter").is_empty() and _start("bogus").is_empty(), "cannot skip legs")
	_check(_start("red", false, "alien").is_empty(), "invalid craft")
	_check(session.configure({"convoy_id":"red","k17_id":"beacon"}).is_empty(), "no combined contract")
	save.offline = true
	_check(_start("red").is_empty() and save.profile == ordinary, "failed lock rolled back")
	save.offline = false
	var cfg := _start("forge")
	_check(cfg.laps == 2 and cfg.racer_count == 8 and cfg.track_id == "foundry" and cfg.drive_damage, "authoritative event")
	_check(cfg.roster[0].chassis_id == "tracked" and cfg.convoy.parts == [] and cfg.grid_policy == "mixed", "correct chassis, no injection")
	_check(not cfg.items_enabled and cfg.record_key == "", "weapons and records off")
	_reload()
	_check(_start("red").is_empty() and _start("forge", true).is_empty() and _start("forge", false, "biped").is_empty(), "route, risk and craft locked")
	var locked := save.profile.duplicate(true)
	save.offline = true
	var interrupted := _finish(5)
	_check(interrupted.save_failed and interrupted.reward == 0 and not interrupted.has("convoy_report"), "no unconfirmed reward")
	_check(save.profile == locked and session.has_pending_persistence(), "failed result rolled back")
	save.offline = false
	var paid := session.retry_result_persistence()
	_check(paid.reward == 400 and save.profile.credits == account + 400 and not paid.record_valid, "credit after retry")
	_check(session.retry_result_persistence() == paid and _finish() == paid and save.profile.credits == account + 400, "no double commit")
	_check(not save.record_race_result(paid), "stale receipt")
	_reload()
	_check(save.profile.convoy.parts == ["fins"], "first loan")
	_start("signal")
	var failed_gate := _finish(1, 0, 5)
	_check(not failed_gate.convoy_report.passed and save.profile.convoy.spares == 1, "missed gate")
	_reload()
	_check(_start("signal").convoy.spares == 1, "last chance")
	var lost := session.complete_race({"reason":"abandoned","dnf":true})
	_check(lost.convoy_report.lost and save.profile.convoy.step == 0 and save.profile.convoy.parts == [], "abandonment consumes last chance")
	_check(save.profile.convoy.best.forge == 400 and save.profile.credits == account + 400, "balance and maximum persist")
	_start("forge", true)
	_check(_finish(4).reward == 0 and save.profile.convoy.step == 1, "missed podium still progresses")
	save.reset_convoy()
	_start("forge", true)
	_check(_finish(3).reward == 200 and save.profile.credits == account + 600, "pay only the improvement")
	_start("spores")
	_check(not _finish(2, 3).convoy_report.passed, "too many collisions")
	_start("spores")
	_check(_finish(6, 2).convoy_report.passed, "two contacts accepted")
	_start("rain")
	_check(_finish().convoy_report.passed, "duel against Iris")
	cfg = _start("charter", true)
	_check(cfg.convoy.parts == ["fins","coil","wake"] and cfg.items_enabled, "three loan parts for final")
	var win := _finish()
	_check(win.convoy_report.complete and win.reward == 2100 and save.profile.convoy.clears == 1, "finish before Vex")
	_reload()
	_check(save.profile.convoy.step == 0 and save.profile.convoy.parts == [] and save.profile.convoy.spares == 2, "fresh run")
	_check(save.profile.stats.wins == 0 and save.profile.stats.podiums == 0 and save.profile.records == {} and save.profile.class_records == {}, "independent records")
	for key: String in ["season", "k17_completed", "loadouts", "championship", "selected_chassis", "owned_modules"]:
		_check(save.profile[key] == ordinary[key], "unmodified " + key)
	var screen := Podium.instantiate() as ResultsScreen
	root.add_child(screen)
	screen.convoy_requested.connect(func() -> void: returned = true)
	screen.present(win)
	_check(screen.result_title.text == "CONVOI LIVRÉ" and screen.next_button.visible and not screen.retry_button.visible, "convoy result buttons")
	screen.next_button.pressed.emit()
	_check(returned, "podium routes back to convoy")
	screen.present(lost)
	_check(screen.result_title.text == "CONVOI PERDU", "loss explained")
	screen.present(interrupted)
	_check(screen.retry_button.visible and not screen.next_button.visible, "persistence retry takes priority")
	screen.queue_free()
	await process_frame
	_start("red")
	_check(not _finish(6).convoy_report.passed, "sprint position")
	_start("red")
	_finish(5)
	_start("spores")
	_finish()
	_check(_start("rain").is_empty(), "veteran route substitution")
	_check(_start("echo").track_id == "orbital" and _finish(3).convoy_report.passed, "veteran route unlocked")
	_start("charter")
	_check(_finish(8).convoy_report.lost, "no final win from last")
	_start("red")
	_finish(5)
	_start("signal")
	_finish(7, 0, 6)
	_start("seal")
	_check(not _finish(5, 0).convoy_report.passed, "no pressure reading")
	_start("seal")
	_check(_finish(5, 1).convoy_report.passed, "contact path")
	_check(_start("charter").convoy.parts == ["ram","guard","bleed"], "alternative kit")
	var current := save.profile.duplicate(true)
	var forged := win.duplicate(true)
	forged.reward = 99999
	_check(not save.record_race_result(forged) and current == save.profile, "no credit injection")
	_check(not session.configure({"mode":"quick"}).has("convoy"), "quick mode isolated")
	_check(save.profile == current, "ordinary race leaves convoy intact")
	for chassis: Dictionary in GameDatabase.CHASSIS:
		save.reset_convoy()
		_check(_start("forge", false, chassis.id).roster[0].chassis_id == chassis.id, "selection " + chassis.id)
	session.free()
	save.free()
	if failed == 0:
		print("CONVOY SEASON PASS — all eight dispatches, credits, replay, branch locks, ten chassis, podium and rollback")
	quit(1 if failed else 0)
