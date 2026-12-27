extends SceneTree
const Bindings := preload("res://scripts/input/pilot_bindings.gd")
const Menu := preload("res://scenes/main_menu.tscn")
var menu: MainMenuScreen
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
	var folder := ProjectSettings.globalize_path("res://../.tmp/world218")
	DirAccess.make_dir_recursive_absolute(folder)
	_check(root.get_texture().get_image().save_jpg(folder.path_join(label + ".jpg"), 0.96) == OK, "capture")


func _run() -> void:
	var save := root.get_node("SaveSystem") as SaveSystemService
	save._save_path = "user://pilot218_bindings.json"
	save._temp_path = "user://pilot218_bindings.tmp"
	save._backup_path = "user://pilot218_bindings.bak"
	save.profile = save._default_profile()


	var game := MechaOverdriveApp.new()
	game._register_input_defaults()
	game.free()

	menu = Menu.instantiate() as MainMenuScreen
	save.profile.settings.large_text = true
	root.add_child(menu)
	await process_frame
	_press("Options")
	_press("Controls")
	await _snap("bindings")
	_check(menu._binding_plan=={} and root.gui_get_focus_owner()==_button("Bind_accelerate"),"Keyboard initial focus")
	_check(Bindings.LABELS.size()==14,"All fourteen actions")
	_check(Bindings.prompt({},"pit")=="P / Croix haut","Stand key and button")
	_check(not _key(KEY_P).is_action_pressed("race_pause") and _key(KEY_P).is_action_pressed("race_pit"),"No key overlap")
	_press("Bind_pod_left_thrust")
	menu._input(_key(KEY_U))
	_press("Bind_pod_right_thrust")
	menu._input(_key(KEY_U))
	_check(menu._note.text.contains("réacteur gauche"),"Refuse explicit twin conflict")
	_press("Bind_pit")
	menu._input(_key(KEY_B))
	_press("TwinTouch")
	_press("Pad")
	var axis := InputEventJoypadMotion.new()
	axis.axis = JOY_AXIS_RIGHT_X
	axis.axis_value = 1.0
	_press("Bind_pod_right_thrust")
	menu._input(axis)
	_press("ApplyControls")
	var learn := save.load_profile()
	_check(learn.settings.twin_touch and _key(KEY_U).is_action_pressed("pod_left_thrust") and _key(KEY_B).is_action_pressed("race_pit"), "Custom levers and pit persisted")
	_check(axis.is_action_pressed("pod_right_thrust") and not axis.is_action_pressed("pod_left_thrust"),"Analog half-axis")
	_press("Controls")
	_press("DefaultControls")
	_press("TwinTouch")
	_press("Pad")
	_press("DefaultControls")
	_press("ApplyControls")
	_press("Controls")
	_press("Bind_accelerate")
	menu._input(_key(KEY_M))
	_check(menu._binding_plan.is_empty() and menu._note.text.contains("Carte"),"Refuse duplicate")
	await _snap("binding-warning")
	_press("Bind_accelerate")
	menu._input(_key(KEY_ESCAPE))
	_check(menu._listening=="" and menu._page=="controls" and menu._binding_plan=={},"Cancel detection")
	_press("Bind_accelerate")
	menu._input(_key(KEY_I))
	_press("Back")
	_press("Controls")
	_check(menu._binding_plan.is_empty(),"Cancel unsaved changes")
	_press("Bind_map")
	menu._input(_key(KEY_H))
	_press("Bind_item")
	menu._input(_key(KEY_J))
	_press("Bind_camera")
	menu._input(_key(KEY_U))
	_press("Pad")
	var trigger := InputEventJoypadMotion.new()
	trigger.axis = JOY_AXIS_TRIGGER_RIGHT
	trigger.axis_value = 0.21
	_press("Bind_accelerate")
	menu._input(trigger)
	_check(menu._listening=="accelerate","Ignore axis noise")
	trigger.axis_value = 0.96
	menu._input(trigger)
	_press("Bind_item")
	menu._input(trigger)
	_check(menu._note.text.contains("bouton"),"Axis must target a continuous action")
	_press("Bind_reset")
	menu._input(_pad(JOY_BUTTON_RIGHT_STICK))
	_press("Bind_item")
	menu._input(_pad(JOY_BUTTON_DPAD_RIGHT))
	_press("Bind_drift")
	menu._input(_pad(JOY_BUTTON_START))
	_check(menu._listening=="","Start cancels capture")
	await _snap("pad")
	var plan := menu._binding_plan.duplicate()
	_check(Bindings.pod_pair(plan,false)[1]!=KEY_J and Bindings.pod_pair(plan,true)[1]!=-12,"Overrides displace unassigned Pod controls")
	_check(Bindings.codes({"key.camera":KEY_P},"pit",false)[0]!=KEY_P,"Existing custom key remains mapped")
	_check(plan=={"key.map":KEY_H,"key.item":KEY_J,"key.camera":KEY_U,"pad.accelerate":-12,"pad.reset":JOY_BUTTON_RIGHT_STICK,"pad.item":JOY_BUTTON_DPAD_RIGHT},"Merged edits")
	save._temp_path = "user://no-directory-218/input.tmp"
	_press("ApplyControls")
	_check(menu._page=="controls" and not InputMap.event_is_action(_key(KEY_H),"race_map") and Dictionary(save.profile.settings.bindings).is_empty(),"Keep old bindings on failure")
	save._temp_path = "user://pilot218_bindings.tmp"
	_press("ApplyControls")
	_check(menu._page=="options","Close on save")
	Bindings.install({})
	var loaded := save.load_profile()
	_check(Dictionary(loaded.settings.bindings)==plan,"Persistence through JSON")
	var app := MechaOverdriveApp.new()
	app._load_controls(loaded)
	app.free()
	_check(_key(KEY_H).is_action_pressed("race_map") and not _key(KEY_M).is_action_pressed("race_map"),"Replace keyboard actions")
	_check(trigger.is_action_pressed("race_accelerate") and not _pad(JOY_BUTTON_RIGHT_SHOULDER).is_action_pressed("race_accelerate"),"Right trigger")
	_check(_pad(JOY_BUTTON_DPAD_RIGHT).is_action_pressed("race_item") and _key(KEY_J).is_action_pressed("race_item"),"Independent devices")
	_check(_pad(JOY_BUTTON_START).is_action_pressed("race_pause") and _key(KEY_ESCAPE).is_action_pressed("race_pause"),"Fallback")
	_check(Bindings.sanitize({"key.left":KEY_D,"pad.camera":9.2,"key.right":[],"pad.reset":-123,"pad.item":2,"pad.boost":1,"key.reset":-2,"key.other":KEY_G})=={},"Invalid snapshot")
	_check(not save.update_settings({"bindings":{"key.left":KEY_D,"pad.camera":-23},"large_text":false}) and save.profile.settings.large_text,"Invalid edits are atomic")
	_press("Controls")
	_press("Pad")
	_press("DefaultControls")
	_check(menu._binding_plan.size()==3 and menu._binding_plan["key.camera"]==KEY_U,"Reset device independently")
	_press("Keys")
	_press("DefaultControls")
	_press("ApplyControls")
	_check(save.load_profile().settings.bindings=={} and _key(KEY_M).is_action_pressed("race_map"),"Restore and persist")
	menu.queue_free()
	await process_frame
	var hud := RaceHUD.new()
	root.add_child(hud)
	hud.configure({"mode":"quick","track_id":"foundry"})
	hud._unhandled_input(_pad(JOY_BUTTON_B))
	_check(not hud._paused,"B drifts without pausing")
	hud._unhandled_input(_pad(JOY_BUTTON_START))
	_check(hud._paused,"Start pauses")
	hud._unhandled_input(_pad(JOY_BUTTON_B))
	_check(not hud._paused,"B still resumes")
	hud.queue_free()
	await process_frame
	print("BINDINGS | 14 actions, 2 devices, capture, cancel, restore, rollback, profile, pause, ",failed," failures")
	quit(1 if failed else 0)


func _key(code: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.physical_keycode = code
	key.keycode = code
	key.pressed = true
	return key


func _pad(code: JoyButton) -> InputEventJoypadButton:
	var pad := InputEventJoypadButton.new()
	pad.button_index = code
	pad.pressed = true
	pad.device = 2
	return pad


func _button(id: String) -> Button:
	return menu.find_child(id,true,false) as Button


func _press(id: String) -> void:
	var item := _button(id)
	_check(item != null and not item.disabled,"Available button "+id)
	if item:
		item.pressed.emit()
