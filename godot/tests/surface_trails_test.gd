extends SceneTree
const Trails := preload("res://scripts/visual/surface_trails.gd")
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


func _run() -> void:
	var input := MechaOverdriveApp.new()
	input._register_input_defaults()
	input.free()
	var save := root.get_node("SaveSystem") as SaveSystemService
	save.profile = save._default_profile()
	save.profile.settings.dynamic_shadows = true
	var course := Trails.Course.new("kh_solar")
	var lead := RacerState.new().configure({"chassis_id":"hover","frontier":course,"is_player":true,"racer_id":"player"})
	var grid: Array[RefCounted] = [lead]
	var trails := Trails.new()
	trails.build(course)
	root.add_child(trails)
	trails.present(0,grid,2)
	_check(not trails.visible and trails._serial==0,"Grid clear")
	lead.speed=54.0
	for i in 121:
		lead.frontier.p=Vector2(i*0.9,0)
		trails.present(i/60.0,grid,2)
	var count:=trails._serial
	_check(count==30 and trails.multimesh.visible_instance_count==count,"Distance spacing at 60 Hz")
	for t in 9:
		trails.present(2,grid,2)
	_check(trails._serial==count,"Pause")
	lead.frontier.p=Vector2(-550,-768)
	trails.present(2.05,grid,2)
	_check(trails._serial==count,"No chord on recovery")
	for tick in 9:
		lead.frontier.deck=0 if tick<5 else -1
		lead.frontier.lift=3.0 if tick>=5 else 0.0
		lead.frontier.p+=Vector2.RIGHT*3.0
		trails.present(2.1+tick*0.05,grid,2)
	_check(trails._serial==count,"No marks over a bridge or in flight")
	trails.present(2.6,grid,0)
	_check(not trails.visible and not trails._serial,"Eco")
	lead.frontier.lift=0
	for i in 2600:
		lead.frontier.p=Vector2.RIGHT*340.0*sin(i/62.0)
		trails.present(3.0+i*0.1,grid,2)
	_check(trails._serial>Trails.CAPACITY and trails.multimesh.visible_instance_count==Trails.CAPACITY,"Bounded ring")
	trails.queue_free()
	await process_frame
	root.set_meta(&"weather_quality",2)
	var session := root.get_node("GameSession") as GameSessionService
	for zone: String in Atlas.WORLDS:
		var id := Atlas.routes_for(zone)[0]
		var race := RaceController.new()
		root.add_child(race)
		var craft: String = {"kharis":"tracked","nacre":"quadruped","vesper":"hover","silex":"monowheel","oree":"hexapod","ione":"centurion"}[zone]
		var request := session.configure({"category_chassis_id":craft, "mode":"quick", "track_id":id})
		race.start(request)
		race.set_process(false)
		race._countdown=0
		race._briefing_remaining=0
		race._running=true
		race._hud.hide_race_briefing()
		race._apply_player_camera_mode()
		var me:=race._player as RacerState
		race._on_mobile_control_changed(&"race_accelerate",1)
		for frame in 110:
			race._process(1.0/30.0)
		var wake := race._trails
		_check(wake!=null and wake.visible and wake._serial>=125,"Race traces "+zone)
		var checkpoint:=race._elapsed
		var pose:=race._pose(me.snapshot())
		await _snap(zone+"-tracks")
		race._camera.global_position = pose*Vector3(10,9,15)
		race._camera.look_at(pose*Vector3(0,0,6))
		race._camera.fov=52
		race._hud.visible=false
		await _snap(zone+"-traces")
		if capture or zone=="kharis":
			race._hud.visible=true
			race._set_camera_mode("fps",false)
			race._update_camera(2.0)
			race._update_feedback()
			var overlay:=race._hud._first_person_overlay
			_check(not overlay._cockpit_label.visible,"No overlap with compass")
			await _snap(zone+"-interior")
			race._hud.force_mobile_controls(true)
			race._update_feedback()
			await _snap(zone+"-touch-fps")
			_check(overlay._instrument_rect().position.y>300,"Compact instruments clear the guidance strip")
		var replay:=race._tape
		wake.present(checkpoint,race._racers,2,replay)
		var peak:=wake._serial
		var last_pose:=wake.multimesh.get_instance_transform(peak-1)
		wake.present(0.0,race._racers,2,replay)
		_check(not wake.visible,"Clear future")
		wake.present(checkpoint,race._racers,2,replay)
		_check(peak>=125 and peak==wake._serial and wake.multimesh.get_instance_transform(peak-1)==last_pose,"Seek reproduces final wake")
		race._audio._player.stop()
		race.queue_free()
		await process_frame
	await create_timer(0.3).timeout
	print("TRAILS | 4 zones, levels, pause, recovery, bounded memory and replay | ",failed," failures")
	quit(1 if failed>0 else 0)
