extends SceneTree

const Results := preload("res://scenes/results.tscn")
var failed := false


func _initialize() -> void:
	call_deferred("_verify")


func _expect(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failed = true


func _verify() -> void:
	var viewport := SubViewport.new()
	root.add_child(viewport)
	viewport.size = Vector2i(1280, 720)
	var results := Results.instantiate() as ResultsScreen
	var final := [
		{"racer_id": "player", "pilot": "Pilote 01", "position": 1, "finished": true, "chassis_id": "biped", "points": 15},
		{"racer_id": "nyx", "pilot": "Nyx", "position": 2, "finished": true, "chassis_id": "hover", "points": 12, "delta": "+0.123 s"},
	]
	results.present({"mode": "grand_prix", "can_continue": true, "position": 1, "classification": final, "championship": {"standings": final}})
	viewport.add_child(results)
	for dimensions: Vector2i in [Vector2i(1280, 720), Vector2i(390, 844), Vector2i(844, 390)]:
		viewport.size = dimensions
		for i in 5:
			await process_frame
		for control: Control in [results.next_button, results.menu_button, results.result_title, results.podium]:
			_expect(Rect2(Vector2.ZERO, dimensions).encloses(control.get_global_rect()), "Hors écran en %s : %s" % [dimensions, control.name])
	_expect(results.standings_list.get_item_text(1).contains("12 PTS"), "Points du général manquants")
	results._toggle.pressed.emit()
	_expect(results.standings_list.get_item_text(1).contains("+0.123 s"), "Écart de manche manquant")
	results._toggle.pressed.emit()
	_expect(results.standings_list.get_item_text(1).contains("12 PTS"), "Retour au général impossible")
	var trial := {"mode": "time_trial", "ghost_saved": true, "sector_summary": "S1  12.420   S2  11.301   S3  09.500"}
	results.present(trial)
	_expect(results.championship_summary.text.contains("Fantôme enregistré") and results.championship_summary.text.contains(trial.sector_summary), "Télémetrie de chrono incomplète")
	trial["save_failed"] = true
	results.present(trial)
	_expect(not results.championship_panel.visible and not results.podium_panel.visible, "Confirmation indue après un échec")
	viewport.free()
	if not failed:
		print("MECHA PODIUM PRESENTATION: PASS")
	quit(1 if failed else 0)
