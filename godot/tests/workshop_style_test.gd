extends SceneTree
const Workshop := preload("res://scripts/data/workshop_style.gd")
const Warmup := preload("res://scripts/visual/grid_warmup.gd")
const Garage := preload("res://scenes/garage.tscn")
var failed := 0
var capture := "--capture" in OS.get_cmdline_user_args()


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, why: String) -> void:
	if not ok:
		failed += 1
		push_error(why)


func _snap(label: String) -> void:
	if not capture:
		return
	await create_timer(0.42).timeout
	await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://../.tmp/workshop216")
	DirAccess.make_dir_recursive_absolute(folder)
	_check(root.get_texture().get_image().save_jpg(folder.path_join(label + ".jpg"), 0.96) == OK, "capture")


func _run() -> void:
	var save := root.get_node("SaveSystem") as SaveSystemService
	save._save_path = "user://workshop_test.json"
	save._temp_path = "user://workshop_test.tmp"
	save._backup_path = "user://workshop_test.bak"
	save.profile = save._default_profile()
	save.profile.settings.reduced_motion = not capture
	var before := int(save.profile.credits)
	var app := MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
	var broken := Workshop.sanitize({"pilot": NAN, "hull": 99, "utility": 3.2, "sfx": -1, "other": true})
	_check(broken == Workshop.sanitize(null), "Invalid indices")
	_check(Workshop.rival("vex") == Workshop.rival("vex") and Workshop.rival("vex") != Workshop.rival("ada"), "Rival identities")
	var signatures := {}
	for voice in (Workshop.CHOICES.sfx as Array).size():
		var mix := AudioDirector.new()
		mix.engine_voice = voice
		mix.music_gain = 0.0
		var samples := PackedFloat32Array()
		for n in 512:
			samples.append(mix._sample_frame().x)
		_check(samples[48] != 0 and not signatures.has(hash(samples)), "Engine waveform")
		signatures[hash(samples)] = true
		mix.muted = true
		_check(mix._sample_frame() == Vector2.ZERO, "Muted audition")
		mix.free()
	var garage := Garage.instantiate() as GarageScreen
	root.add_child(garage)
	await process_frame
	await process_frame
	garage.open_drawer("paint")
	var id := garage._current_id
	garage._choose_style(3, "livery")
	await _snap("livery")
	garage._open_section(1)
	garage._choose_style(2, "sfx")
	garage._choose_style(5, "vfx")
	await _snap("effects")
	garage._open_section(2)
	for key: String in ["hull", "core", "utility", "mobility"]:
		garage._choose_style(2, key)
	await _snap("parts")
	garage._open_section(3)
	for index in 6:
		var variant := index % 4
		garage._choose_style(index, "pilot")
		garage._choose_style(index, "crew")
		garage._choose_style(variant, "suit")
		garage._choose_style((variant + 1) % 4, "workwear")
		var pilot := garage.garage_preview._pilot
		_check(pilot.visible and int(pilot.get_meta("species")) == index and int(pilot.get_meta("outfit")) == variant, "Portrait")
		_check(garage.garage_preview.pit_crew().find_children("*", "MeshInstance3D", true, false).size() <= 46, "Crew budget")
		await _snap("crew-%d" % index)
	if capture:
		root.size = Vector2i(844, 390)
		await _snap("compact")
		root.size = Vector2i(1440, 810)
		await process_frame
	var draft := garage._draft_style.duplicate()
	_check(garage._is_draft_dirty() and draft == garage.garage_preview._visual.style, "Preview")
	garage._apply_draft()
	_check(not garage._is_draft_dirty() and before == int(save.profile.credits), "Free style commit")
	garage._choose_style(4, "crew")
	garage._cancel_draft()
	_check(garage._draft_style == draft, "Cancel pending uniform")
	garage.close_drawer()
	_check(not garage.garage_preview._pilot.visible, "Return to full machine")
	await _snap("hangar")
	garage.free()
	var restored := save.load_profile()
	_check(Workshop.for_chassis(restored, id) == draft and Workshop.for_chassis(restored, "other") == Workshop.sanitize({}), "Per-chassis JSON")
	_check(not save.purchase_and_apply_garage(id, "invalid", {}, "", {"sfx": 4}) and Workshop.for_chassis(save.profile, id) == draft, "Invalid transaction")
	var unit := Warmup.new()
	root.add_child(unit)
	var first := Warmup.plan(true,true,true)
	_check("Bitume" not in first and "Prairies" in first and "Embruns" not in first, "Terrain and motion settings")
	var batch := Warmup.plan(true,true,false)
	_check("Précipitations" in batch and "Embruns" in batch and "Empreintes" in batch,"Prime the effects before departure")
	for task: String in batch:
		unit.prime(task)
		_check(unit._batch.visible == (task in Warmup.INSTANCED) and unit._batch.visible!=unit._tile.visible,"Draw mode "+task)
		if capture: await process_frame
	_check(Warmup.plan(true,true,false).is_empty(),"No duplicate draw")
	var road := Warmup.plan(false,false,false)
	_check(road.size()==3 and "Bitume" in road and "Pilotes" not in road,"Only circuit programs remain")
	for task: String in road:
		unit.prime(task)
	_check(Warmup.plan(false,true,false).is_empty(),"All grid programs retained")
	unit.free()
	var session := root.get_node("GameSession") as GameSessionService
	var race := RaceController.new()
	root.add_child(race)
	race.start(session.configure({"category_chassis_id":id, "mode":"quick", "track_id":"foundry"}))
	_check(race._visuals.player.style == draft and race._audio.engine_voice == draft.sfx, "Race customization")
	var ids := {}
	for rival: String in race._visuals:
		var machine := race._visuals[rival]
		_check(machine.adaptive_pose == (rival != "player"), "Distance tiers")
		_check(machine.pose_interval(100) == 0.0 and machine.pose_interval(7000) < machine.pose_interval(20000), "Pose cadence")
		ids[hash(machine.style)] = true
	_check(ids.size() == 8, "Grid diversity")
	await _snap("grid")
	race.queue_free()
	await create_timer(0.32).timeout
	if not failed:
		print("WORKSHOP PASS | 18 independent choices, 6 engine spectra, 6 teams, 4 uniforms, 8 identities, staging and JSON")
	quit(1 if failed else 0)
