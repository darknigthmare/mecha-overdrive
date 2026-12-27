extends SceneTree
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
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
	print(label," calls=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," fps=",Engine.get_frames_per_second())
	var folder := ProjectSettings.globalize_path("res://../.tmp/world218")
	DirAccess.make_dir_recursive_absolute(folder)
	_check(root.get_texture().get_image().save_jpg(folder.path_join(label + ".jpg"), 0.96) == OK, "capture")


var captured := ""


func _run() -> void:
	var input := MechaOverdriveApp.new()
	input._register_input_defaults()
	input.free()
	var save := root.get_node("SaveSystem") as SaveSystemService
	save.profile = save._default_profile()
	save._save_path = "user://qa_field_photo.json"
	save._backup_path = "user://qa_field_photo.bak"
	save._temp_path = "user://qa_field_photo.tmp"
	save.profile.settings.dynamic_shadows = true
	save.profile.settings.large_text = true
	save.profile.settings.tv_voice = false
	var session := root.get_node("GameSession") as GameSessionService
	for zone: String in Atlas.WORLDS:
		var id := Atlas.routes_for(zone)[0]
		var race := RaceController.new()
		root.add_child(race)
		var craft: String = {"kharis":"tracked","nacre":"quadruped","vesper":"hover","silex":"monowheel","oree":"hexapod","ione":"centurion"}[zone]
		var req := session.configure({"category_chassis_id":craft, "mode":"quick", "track_id":id, "roam":true,"mail":Atlas.MAIL[zone][0].id})
		race.start(req)
		race.set_process(false)
		var car := race._player as RacerState
		var job := race._guide.mail
		car.frontier.p=job.way[0]
		race._set_camera_mode("fps",false)
		race._elapsed=15.4
		race._process(0.06)
		_check(job.loaded and not race._territory._cargo.visible,"Cargo in cockpit")
		var clock := race._elapsed
		var cargo_time := job.elapsed
		var start := car.frontier.p
		var before := race._weather.strength
		var original := race._camera.global_transform
		var lens := race._camera.fov
		race._on_mobile_action_triggered(&"race_pause")
		await process_frame
		if zone=="kharis":
			await _snap("field-pause")
		_check(race._paused and race._hud.photo_button.is_visible_in_tree(),"Pause")
		race._hud.photo_button.pressed.emit()
		var view := race._studio
		_check(view!=null and not race._hud.visible and view.visible and not race._territory._guide.visible,"Private studio")
		_check(race._territory._cargo.visible and not race._territory._markers[0].visible,"Cargo visible, markers hidden")
		view.captured.connect(func(path: String)->void: captured=path)
		view._compose()
		var base := race._camera.transform
		view._look(Vector2(0.31,0.12))
		_check(not base.basis.is_equal_approx(race._camera.basis),"Drag the lens")
		view._reset()
		view._light()
		view._front()
		_check(race._weather.phase=="day" and race._weather.strength==0.0,"Clear")
		view._compose()
		if zone=="kharis":
			await _snap("field-photo")
		view._toggle.pressed.emit()
		_check(view._clean and view.visible and not view._shutter.visible,"Clean shot")
		await _snap(zone+"-portrait")
		var tap := InputEventMouseButton.new()
		tap.button_index=MOUSE_BUTTON_LEFT
		view._gui_input(tap)
		_check(not view._clean and view._shutter.has_focus(),"Tap to restore")
		view._compose()
		view._light()
		view.hide()
		await _snap(zone+"-sunset")
		view.show()
		view._light()
		view._compose()
		view.hide()
		await _snap(zone+"-night")
		view.show()
		if capture and zone=="vesper":
			view._capture()
			await process_frame
			await process_frame
			_check(captured.ends_with(".png") and FileAccess.file_exists(captured),"Write PNG")
			if FileAccess.file_exists(captured):
				var file:=Image.load_from_file(captured)
				_check(file.get_size()==root.size,"Full resolution")
				print("PHOTO ",captured)
		view._compose()
		view._front()
		_check(race._weather.phase=="night" and race._weather.strength==1.0,"Night front")
		var framing := race._camera.global_transform
		race._process(0.45)
		_check(race._camera.global_transform.is_equal_approx(framing) and race._elapsed==clock,"Race frozen")
		_check(job.elapsed==cargo_time and job.loaded and car.frontier.p==start,"Mail frozen")
		var pad := InputEventJoypadButton.new()
		pad.button_index=JOY_BUTTON_B
		pad.pressed=true
		view._unhandled_input(pad)
		_check(race._studio==null and race._paused and race._hud.visible and race._hud.photo_button.has_focus(),"Return to pause")
		_check(race._camera.global_transform.is_equal_approx(original) and race._camera_mode=="fps" and race._camera.fov==lens,"Exact cockpit restored")
		_check(not race._territory._cargo.visible and race._territory._guide.visible and race._territory._markers[0].visible,"Restore guidance")
		_check(race._weather.phase=="cycle" and race._weather.strength==before and race._weather.filter=="auto","Forecast restored")
		race._hud._resume()
		race._process(0.03)
		_check(job.elapsed>cargo_time and race._elapsed>clock and not race._paused,"Resume")
		var restart := {}
		race.retry_requested.connect(func(next: Dictionary)->void: restart.assign(next))
		_check(race._hud._retry_button.text.contains("COLIS"),"Parcel return is explicit")
		race._request_retry()
		_check(restart.get("roam",false) and not restart.has("mail") and not restart.has("visit"),"Camp clears guidance")
		race.queue_free()
		await process_frame
	await create_timer(0.4).timeout
	print("FIELD PHOTO | frozen exploration, cargo, environment, return to cockpit | ",failed," failures")
	quit(1 if failed>0 else 0)
