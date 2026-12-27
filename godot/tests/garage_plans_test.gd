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
	var folder := ProjectSettings.globalize_path("res://../.tmp/plans217")
	DirAccess.make_dir_recursive_absolute(folder)
	_check(root.get_texture().get_image().save_jpg(folder.path_join(label + ".jpg"), 0.96) == OK, "capture")


func _run() -> void:
	var save := root.get_node("SaveSystem") as SaveSystemService
	save._save_path = "user://garage_plans_test.json"
	save._temp_path = "user://garage_plans_test.tmp"
	save._backup_path = "user://garage_plans_test.bak"
	save.profile = save._default_profile()
	save.profile.settings.reduced_motion = not capture
	var before := int(save.profile.credits)
	var app := MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
	var legacy := save.profile.duplicate(true)
	legacy.erase("plans")
	legacy.erase("styles")
	_check((save._sanitize_profile(legacy).plans as Dictionary).is_empty(), "Missing field from old profiles")
	var malformed := {"number": 101, "decal": -2, "sponsor": INF, "accent": "1", "finish": 1.5}
	_check(Workshop.sanitize(malformed) == Workshop.sanitize({}), "Invalid markers")
	var garage := Garage.instantiate() as GarageScreen
	root.add_child(garage)
	await process_frame
	await process_frame
	var id := garage._current_id
	var initial := garage._draft()
	garage.open_drawer("paint")
	garage._on_paint_selected(1)
	garage._choose_style(3, "finish")
	garage._choose_style(4, "livery")
	garage._choose_style(3, "accent")
	garage._choose_style(1, "hull")
	garage._choose_style(4, "pilot")
	garage._open_ink(2)
	garage._number_visible.button_pressed = true
	_check(garage._draft_style.number == 1, "00")
	garage._tens.select(9)
	garage._ones.select(9)
	garage._number_selected(9)
	_check(garage._draft_style.number == 100, "99")
	garage._tens.select(4)
	garage._ones.select(2)
	garage._number_selected(2)
	garage._choose_style(3, "decal")
	garage._choose_style(2, "sponsor")
	await _snap("marks")
	garage._open_ink(3)
	garage._choose_style(2, "size")
	garage._choose_style(1, "placement")
	await _snap("placement")
	garage._open_ink(1)
	await _snap("finish")
	garage._draft_loadout.core = "core_overdrive"
	garage._draft_locomotion_id = id + "__wheels__" + String(LocomotionCatalog.get_mount_options()[1].id)
	garage._refresh_configuration()
	var tuned := garage._draft()
	var cost := garage._current_loadout_cost()
	_check(cost > 0 and cost <= before, "Compatible planned purchases")
	garage.plans_button.pressed.emit()
	var plans := garage._plans
	_check(garage._drawer_id == "plans" and plans._editing and not garage.apply_button.is_visible_in_tree(), "Free slot")
	plans.title_edit.text = "Orbite rouge"
	await _snap("name")
	plans._write.pressed.emit()
	_check(garage._plan().get("name") == "Orbite rouge" and int(save.profile.credits) == before, "Plan saved before buying")
	_check(save.get_loadout(id).core == initial.loadout.core and not save.is_locomotion_owned(tuned.locomotion_id), "No equipment mutation")
	garage.close_drawer()
	garage._cancel_draft()
	garage.open_drawer("plans")
	_check(garage._comparing and garage.garage_preview._visual.style == tuned.style, "Compare B")
	_check(not garage._is_draft_dirty() and garage._draft() == initial, "Exact A preserved")
	_check(str(cost) in plans._price.text, "Show exact missing cost")
	await _snap("compare-b")
	plans._baseline.pressed.emit()
	_check(not garage._comparing and garage.garage_preview._visual.style == initial.style, "Compare A")
	await _snap("compare-a")
	plans._candidate.pressed.emit()
	_check(garage.garage_preview.auto_rotation_speed == 0.0, "Fixed comparison viewpoint")
	plans._edit.pressed.emit()
	plans.title_edit.text = "Orbite 42"
	plans._rename.pressed.emit()
	_check(garage._plan().get("name") == "Orbite 42" and garage._plan().style == tuned.style, "Rename B independently of A")
	garage._request_write("Écraser", false)
	_check(garage.confirm.visible, "Overwrite guard")
	garage.confirm.hide()
	garage._dismiss()
	_check(garage._plan().name == "Orbite 42", "Cancel overwrite")
	garage._request_remove()
	_check(garage.confirm.visible, "Delete guard")
	garage.confirm.hide()
	garage._dismiss()
	plans._use.pressed.emit()
	_check(garage._drawer_id == "paint" and garage._draft_style == tuned.style and garage._draft_locomotion_id == tuned.locomotion_id, "Plan to draft")
	_check(not garage.apply_button.disabled and int(save.profile.credits) == before, "No debit on load")
	garage._request_apply()
	_check(garage.confirm.visible, "Guard real purchase")
	garage.confirm.hide()
	garage._confirmed()
	_check(int(save.profile.credits) == before - cost and not garage._is_draft_dirty(), "One purchase")
	garage.open_drawer("plans")
	_check(garage._current_loadout_cost() == 0, "Paid only once")
	garage._view_plan(1)
	garage._request_write("Variante 2", false)
	_check(garage._current_plan_set().size() == 2, "Two slots")
	garage._view_plan(0)
	garage._request_remove()
	garage.confirm.hide()
	garage._confirmed()
	_check(garage._current_plan_set().size() == 1 and garage._plan().is_empty(), "Delete only one slot")
	garage.free()
	var loaded := save.load_profile()
	var row: Dictionary = loaded.plans[id]["1"]
	_check(row.style == tuned.style and row.loadout == tuned.loadout and row.locomotion_id == tuned.locomotion_id, "JSON round trip")
	_check(row.name == "Variante 2" and int(loaded.credits) == before - cost, "Persisted title and balance")
	_check(not save.save_plan(id, 6, row) and not save.save_plan("hover", 0, row), "Slot and family checks")
	var garbage := row.duplicate(true)
	garbage.loadout.core = ["bad"]
	_check(not save.save_plan(id, 3, garbage), "Unknown module")
	garbage = row.duplicate(true)
	garbage.paint = "a156aa"
	_check(not save.save_plan(id, 3, garbage), "Unregistered color")
	for n in SaveSystemService.PLAN_COUNT:
		row.name = "Grille %d" % n
		_check(save.save_plan(id, n, row), "Six slots")
	var backup := save.profile.duplicate(true)
	save._temp_path = "user://inaccessible-for-test/empty.tmp"
	_check(not save.delete_plan(id, 1) and save.profile == backup, "Failed write restored all slots")
	_check(not save.save_plan(id, 0, row) and save.profile == backup, "Failed overwrite restored original")
	await process_frame
	if failed == 0:
		print("PLANS PASS | 6 named slots, 00 to 99, A/B 3D, pending costs, purchase, reload and rollback")
	quit(1 if failed else 0)
