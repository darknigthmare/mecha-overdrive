extends SceneTree
const Menu := preload("res://scenes/main_menu.tscn")
const Chart := preload("res://scripts/ui/circuit_survey.gd")
const Variants := preload("res://scripts/data/track_variants.gd")
const Purse := preload("res://scripts/systems/race_purse.gd")
var menu: MainMenuScreen
var launched: Dictionary
var failures := 0
var count := 0
var save: SaveSystemService
var capture := "--capture" in OS.get_cmdline_user_args()


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures+=1
		push_error(message)


func _press(id: String) -> void:
	var button := menu._surface.find_child(id,true,false) as Button
	_check(button!=null and not button.disabled,"Active button "+id)
	if button and not button.disabled: button.pressed.emit()


func _snap(name: String) -> void:
	if not capture: return
	await create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	var dir := ProjectSettings.globalize_path("res://../.tmp/tour")
	DirAccess.make_dir_recursive_absolute(dir)
	_check(root.get_texture().get_image().save_jpg(dir.path_join(name+".jpg"),0.95)==OK,"save "+name)


func _run() -> void:
	save=root.get_node("SaveSystem") as SaveSystemService
	save.profile=save._default_profile()
	save.profile.settings.large_text = true
	save.profile.settings.reduced_motion = true
	var input := MechaOverdriveApp.new()
	input._register_input_defaults()
	input.free()
	menu = Menu.instantiate() as MainMenuScreen
	root.add_child(menu)
	menu.race_requested.connect(func(cfg: Dictionary)->void: launched = cfg)
	await process_frame
	_press("Options")
	_press("Controls")
	await _snap("set-keys")
	_press("Pad")
	_press("TwinTouch")
	await _snap("set-pad")
	_press("Back")
	_press("Back")
	_press("Play")
	for mode: String in ["quick","time_trial"]:
		_press("Mode_"+mode)
		_press("Craft_tracked")
		await _snap("select-world")
		var keys := {}
		for world: Dictionary in GameDatabase.TRACKS:
			_press("Track_"+world.id)
			for i in 4:
				var entry := Variants.spec(world.id,i)
				var button := menu._surface.get_node("Layout_"+str(i)) as Button
				button.grab_focus()
				var plan := menu._surface.get_node("Survey") as Chart
				_check(menu._layout==i and plan.length>450 and plan._path.size()==361,"route graph")
				for point: Vector2 in plan._path:
					_check(Rect2(10,8,988,454).has_point(point), "map bounds")
				_check((plan.cut==0)==(mode=="time_trial") and plan.split>0,"eligible shortcuts")
				plan._seek(plan._path[40])
				_check(absf(plan._progress-40.0/360.0)<0.004,"map cursor")
				plan._seek(Chart.GRAPH.get_center())
				_check(is_equal_approx(plan._progress,0.5),"altitude cursor")
				if world.id==("orbital" if mode=="quick" else "dunes"):
					await _snap("chart-"+mode+"-"+str(i))
				_press("SelectLayout" if i%2==0 else "Layout_"+str(i))
				var key := menu._key_for(world.id,mode)
				_check(not keys.has(key) and ("+v%d"%i in key)==(i>0),"separate records")
				keys[key]=true
				if world.id=="abyss" and i==1: await _snap("layout-brief-"+mode)
				_press("Start")
				_check(launched.variant==i and launched.track_name==entry.name and launched.record_key==key,"confirmed geometry")
				var preview:=Purse.quote(world.id,"tracked",entry.default_laps,mode,menu._level,1,i)
				if mode=="time_trial":
					_check(launched.trial_target==preview.target and launched.racer_count==1 and not launched.items_enabled,"solo and payout")
				else:
					_check(not launched.mixed_divisions and menu._reward_heading().contains("+%d CR"%preview.base),"race and payout")
				_press("Back")
				_check(menu._page=="layouts" and root.gui_get_focus_owner().name=="Layout_"+str(i),"focus restored")
				count+=1
				await process_frame
			_press("Back")
		_press("Back")
		_press("Back")
	_press("Mode_elimination")
	_press("Craft_biped")
	_press("Track_dunes")
	_check(menu._page=="brief" and menu._route_index()==0,"elimination stays on its approved layout")
	menu._show("history")
	save.profile.records.dunes={"time_trial":61.0,"time_trial/v1":52.0,"time_trial/v2":73.0,"time_trial/v3":65.0}
	for i in 4:
		_press("History_"+str(i))
		_check(menu._record("dunes","time_trial")==menu._clock([61.0,52.0,73.0,65.0][i]),"four boards")
	await _snap("history-tech")
	menu.queue_free()
	await process_frame
	await _touch()
	print("LAYOUTS ",count," routes/modes, ",failures," failures")
	quit(1 if failures>0 else 0)


func _touch() -> void:
	var race := RaceController.new()
	root.add_child(race)
	race.set_process(false)
	race._config={"category_chassis_id":"tracked"}
	var controls := MobileTouchControls.new()
	root.add_child(controls)
	controls.control_changed.connect(race._on_mobile_control_changed)
	controls.configure(true)
	controls.use_twin_throttle(true)
	await process_frame
	await process_frame
	var left := controls._buttons[&"race_left"].get_global_rect()
	var right := controls._buttons[&"race_right"].get_global_rect()
	var boost := controls._buttons[&"race_boost"].get_global_rect()
	_finger(1,left.get_center(),true)
	_finger(2,right.get_center(),true)
	_finger(3,boost.get_center(),true)
	var pair := race._player_controls()
	_check(is_zero_approx(pair.steer) and pair.throttle==1.0 and pair.boost,"two engines and boost")
	var drag := InputEventScreenDrag.new()
	drag.index=2
	drag.position = right.get_center()+Vector2(0,right.size.y*0.5)
	root.push_input(drag,true)
	pair=race._player_controls()
	_check(is_equal_approx(pair.throttle,0.75) and is_equal_approx(pair.steer,0.5),"independent travel")
	_finger(4,left.get_center(),true)
	_finger(1,left.get_center(),false)
	_check(is_equal_approx(race._player_controls().throttle,0.75),"other finger keeps holding")
	_finger(2,right.get_center(),false)
	_check(is_equal_approx(race._player_controls().steer,1.0),"lift one thumb")
	controls.set_suppressed(true)
	pair=race._player_controls()
	_check(is_zero_approx(pair.throttle) and is_zero_approx(pair.steer) and not pair.boost,"pause releases all inputs")
	controls.set_suppressed(false)
	controls.use_twin_throttle(false)
	_finger(8,right.get_center(),true)
	var gas := controls._buttons[&"race_accelerate"].get_global_rect()
	_finger(9,gas.get_center(),true)
	pair=race._player_controls()
	_check(pair.steer>0.9 and pair.throttle>0.9,"normal touch with two fingers")
	controls.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(race._player_controls().steer==0.0 and race._player_controls().throttle==0.0,"focus release")
	controls.queue_free()
	race.queue_free()
	await process_frame


func _finger(index: int, point: Vector2, down: bool) -> void:
	var finger := InputEventScreenTouch.new()
	finger.index = index
	finger.position = point
	finger.pressed = down
	root.push_input(finger,true)
