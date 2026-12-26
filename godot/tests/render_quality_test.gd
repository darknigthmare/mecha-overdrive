extends SceneTree

## Headless checks use repeatable time samples. With a real GL renderer, pass
## --resolution 844x390 -- --capture to additionally inspect a frozen race.
var failures := 0
var app: MechaOverdriveApp
var menu: MainMenuScreen
var initial := 1 if OS.has_feature("web") or OS.has_feature("mobile") else 2


func _initialize() -> void:
	call_deferred(&"_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func _press(id: String) -> void:
	var button := menu.find_child(id, true, false) as Button
	_check(button != null and not button.disabled, "Commande absente " + id)
	if button:
		button.pressed.emit()


func _expect(tier: int, reason: String) -> void:
	_check(root.get_meta(&"weather_quality", -1) == tier, reason + " / météo")
	_check(is_equal_approx(root.scaling_3d_scale, [0.70, 0.85, 1.0][tier]), reason + " / résolution")


func _feed(fps: int, seconds: int) -> void:
	for i in fps * seconds:
		app._process(1.0 / fps)


func _run() -> void:
	# Redirect all profile writes before touching the real controls.
	var save := root.get_node("SaveSystem") as SaveSystemService
	var original := save.profile
	var paths := {}
	var stem := "user://quality-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	for key: String in ["_save_path", "_temp_path", "_backup_path", "_corrupt_path", "_backup_corrupt_path"]:
		paths[key] = save.get(key)
		save.set(key, stem + key)
	save.profile = save._default_profile()
	_check(save.profile.settings.render_quality == "auto", "Profil initial")
	for value: Variant in [false, null, 2, {}, "unknown"]:
		var clean := save._sanitize_profile({"settings": {"render_quality": value}})
		_check(clean.settings.render_quality == "auto", "Profil corrompu")
		_check(not save.update_settings({"render_quality": value}), "Qualité invalide acceptée")
	var settings: Dictionary = save.profile.settings
	settings.erase("render_quality")
	settings.merge({"season_intro_arc_2_seen": true, "large_text": true, "high_contrast": true,
			"reduced_motion": true, "dynamic_shadows": true}, true)
	save.profile = save._sanitize_profile(save.profile)
	_check(save.profile.settings.render_quality == "auto", "Migration du profil")
	app = MechaOverdriveApp.new()
	root.add_child(app)
	menu = app._active_screen as MainMenuScreen
	_press("Options")
	_expect(initial, "Ouverture Auto")
	var canvas := root.get_canvas_transform()
	var size := root.get_visible_rect()
	var positions: Array[Rect2] = []
	for mode: String in ["eco", "balanced", "ultra", "auto"]:
		var id := "Quality_" + mode
		_press(id)
		var button := menu.find_child(id, true, false) as Button
		_check(root.gui_get_focus_owner() == button and button.get_node_or_null("Selected") is Line2D, "Focus perdu " + mode)
		_check(not button.accessibility_description.is_empty(), "Description absente " + mode)
		var rect := button.get_global_rect()
		_check(size.encloses(rect) and rect.size.y >= 120, "Cible tactile hors champ " + mode)
		for previous in positions:
			_check(not previous.intersects(rect), "Cibles superposées")
		positions.append(rect)
		var tier: int = {"eco": 0, "balanced": 1, "ultra": 2, "auto": initial}[mode]
		_expect(tier, mode)
		save.profile = {}
		var disk := save.load_profile()
		_check(disk.settings.render_quality == mode, "Rechargement " + mode)
		_check(disk.settings.dynamic_shadows and disk.settings.reduced_motion, "Préférences écrasées")
		if mode != "auto":
			for i in 130:
				app._render_quality.advance(0.05, true)
			for i in 900:
				app._render_quality.advance(1.0 / 60.0, true)
			_expect(tier, "Palier fixe " + mode)
	_check(root.get_canvas_transform() == canvas and root.get_visible_rect() == size, "Canvas redimensionné")
	_check_auto_quality()
	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await _capture(save)
	app.free()
	for key: String in paths:
		var path := String(save.get(key))
		if FileAccess.file_exists(path):
			_check(DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK, "Nettoyage " + key)
		save.set(key, paths[key])
	save.profile = original
	await process_frame
	if failures == 0:
		print("RENDER QUALITY PASS | 4 modes, profile reload, UI, fixed tiers, hysteresis, pause and race lifecycle")
	quit(1 if failures else 0)


func _check_auto_quality() -> void:
	_feed(20, 4)
	_expect(initial, "Menu")
	var race := RaceController.new()
	app._race = race
	_feed(20, 4)
	_expect(initial, "Présentation de grille")
	race._briefing_remaining = 0.0
	race._countdown = 0.0
	race._running = true
	app._preparing_grid = true
	_feed(20, 4)
	_expect(initial, "Préparation")
	app._preparing_grid = false
	_feed(20, 1)
	race._paused = true
	_feed(20, 3)
	race._paused = false
	_feed(20, 1)
	app._process(2.0)
	_feed(20, 1)
	_expect(initial, "Pause ou inactivité")
	_feed(40, 4)
	_expect(initial, "Zone neutre")
	if initial == 2:
		_feed(20, 3)
		_expect(1, "Descente d'un seul palier")
	_feed(20, 3)
	_expect(0, "Ralentissement soutenu")
	_feed(60, 5)
	_expect(0, "Remontée prématurée")
	_feed(60, 2)
	_expect(1, "Un seul cran récupéré")
	_feed(60, 6)
	_expect(2, "Retour au rendu natif")
	race._finish_cinematic = true
	_feed(20, 4)
	_expect(2, "Arrivée")
	app._race = null
	race.free()


func _capture(save: SaveSystemService) -> void:
	var folder := "res://../.tmp/render-quality-%d/" % root.size.y
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(folder + "options.png") == OK, "Capture options")
	var session := root.get_node("GameSession") as GameSessionService
	app._start_race(session.configure({"mode": "quick", "track_id": "tempest", "category_chassis_id": "tracked"}))
	var race := app._race
	race.set_process(false)
	race._hud.hide_race_briefing()
	race._hud.show_countdown(3)
	var hud := race._hud._countdown_label
	await RenderingServer.frame_post_draw
	var rect := hud.get_global_rect()
	var samples: Array[Image] = []
	for mode: String in ["eco", "balanced", "ultra"]:
		_check(save.update_settings({"render_quality": mode}), "Sauvegarde en course")
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		_check(frame.save_png(folder + mode + ".png") == OK, "Capture " + mode)
		_check(hud.get_global_rect() == rect, "Le chrono a changé de dimensions")
		samples.append(frame)
	_check(samples[0].get_data() != samples[2].get_data(), "Le rendu 3D n'a pas changé")
	# Compare the same HUD over a uniform background so the transparent
	# areas never mix different track pixels into the measurement.
	root.disable_3d = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var reference := root.get_texture().get_image()
	_check(reference.save_png(folder + "hud.png") == OK, "Capture instruments")
	for mode: String in ["eco", "balanced"]:
		_check(save.update_settings({"render_quality": mode}), "Changement de qualité")
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		_check(reference.get_data() == root.get_texture().get_image().get_data(), "Instruments modifiés en " + mode)
	root.disable_3d = false
	print("Rendu paysage ", samples[0].get_size(), " • comparaison des instruments sur trois paliers")
