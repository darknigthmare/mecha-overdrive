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


func _run() -> void:
	var input := MechaOverdriveApp.new()
	input._register_input_defaults()
	input.free()
	var save := root.get_node("SaveSystem") as SaveSystemService
	save._save_path = "user://world218_test.json"
	save._temp_path = "user://world218_test.tmp"
	save._backup_path = "user://world218_test.bak"
	save.profile = save._default_profile()

	save.profile.settings.dynamic_shadows = true
	var session := root.get_node("GameSession") as GameSessionService
	for zone: String in Atlas.WORLDS:
		if "--new" in OS.get_cmdline_user_args() and zone not in ["oree","ione"]: continue
		var id := Atlas.routes_for(zone)[0]
		var race := RaceController.new()
		root.add_child(race)
		var craft: String = {"kharis":"tracked","nacre":"quadruped","vesper":"hover","silex":"monowheel","oree":"hexapod","ione":"centurion"}[zone]
		var request := session.configure({"category_chassis_id":craft, "mode":"quick", "track_id":id})
		_check(request.laps == 1 and not request.items_enabled, "Sprint flags")
		race.start(request)
		race.set_process(false)
		var me := race._player as RacerState
		_check(race._racers.size() == 8 and me.frontier != null and race._chart.zone == zone,"Grid")
		for r: RacerState in race._racers:
			_check(r.chassis_id == craft,"Category lock")
		await _snap(zone+"-grid")
		var landmarks := race._territory.get_node("Landmarks")
		_check(landmarks.get_child_count()==6,"Six journal landmarks")
		for i in 6:
			var station := landmarks.get_node("Station%d"%i) as MeshInstance3D
			var boulder := race._chart.obstacles[race._territory.Sites.RIDGES[zone][i]]
			_check(station!=null and station.get_aabb().size.y>15,"Station bounds")
			_check(Vector2(station.position.x,station.position.z).distance_to(Vector2(boulder.x,boulder.y))<0.02,"Station over rock")
			_check(station.position.y-race._chart.height(Vector2(boulder.x,boulder.y))>=21.9,"Station deck clearance")
		var world := race._territory
		var verge:=world.plants
		var geological_atlas:=race._territory._freight_surface.get_shader_parameter("geology") as Texture2D
		_check(geological_atlas!=null and geological_atlas.get_size()==Vector2(1254,1254),"Soil atlas")
		_check(verge.amount>8000 and verge._tiles.size()<=324,"Instanced ground cover")
		_check(verge.coat.get_shader_parameter("window")==verge.WINDOWS[race._chart.climate_index],"Regional plant")
		print("PLANTS ",zone," ",verge.amount," in ",verge._tiles.size()," clusters")
		var base_level:=int(root.get_meta("weather_quality",1))
		for q in 3:
			root.set_meta("weather_quality",q)
			race._weather.present(0.0)
			_check(verge._tier==q and verge.coat.get_shader_parameter("reach")==verge.MAX_VIEW[q],"Adaptive visibility")
		root.set_meta("weather_quality",base_level)
		race._weather.present(0.0)
		var witness: Node3D
		match zone:
			"kharis": witness = world._mirrors
			"nacre": witness = world._rotors[0]
			"vesper": witness = world._sweep
			"silex": witness = world._loads[0]
			"oree": witness = world._spans._cars[0]
			"ione": witness = world._spans._electrodes[0]
		var at_start := witness.transform
		world.present(3.64,{})
		_check(not witness.transform.is_equal_approx(at_start),"Moving installation")
		var pose := witness.transform
		world.present(40.0,{})
		world.present(3.64,{})
		_check(witness.transform.is_equal_approx(pose),"Seek from the race clock")
		world.reduced = true
		world.present(3.64,{})
		_check(witness.transform.is_equal_approx(at_start),"Reduced motion")
		world.reduced = false
		world.present(0.0,{})
		var spans := race._territory._spans
		_check(spans.get_child_count()==(6 if zone=="kharis" else 5), "Crossings")
		for arch: Node3D in spans.get_children():
			var d: float = (arch.get_child(0) as MeshInstance3D).get_aabb().size.x*0.5
			for i in 41:
				var point := arch.transform*Vector3((i/20.0-1.0)*d,0,0)
				var h := race._chart.height(Vector2(point.x,point.z))
				_check(h+16.0<spans.FLOOR[race._chart.climate_index],"Span clearance")
		if capture and not "--verge" in OS.get_cmdline_user_args():
			var start := me.frontier.p
			var yaw := me.frontier.yaw
			for i: int in [0,2]:
				var arch := spans.get_child(i) as Node3D
				var center := Vector2(arch.position.x,arch.position.z)
				var offset := arch.basis.z*148
				me.frontier.p = center+Vector2(offset.x,offset.z)
				me.frontier.yaw = me.frontier.p.angle_to_point(center)
				race._update_racer_visuals(0.13)
				race._update_camera(2.0)
				race._update_feedback()
				race._hud.hide()
				await _snap(zone+"-bridge-"+str(i))
				race._hud.show()
			if "--sites" in OS.get_cmdline_user_args():
				for i in 6:
					var station := landmarks.get_node("Station%d"%i) as MeshInstance3D
					var spot: Vector2 = race._chart.world.sites[i][0]
					var center := Vector2(station.position.x,station.position.z)
					var direction := center.direction_to(spot)
					var extent := station.get_aabb().end.y*station.scale.y
					var eye := center+direction*maxf(spot.distance_to(center),maxf(125,(extent+44.0)*1.44))
					var focus := station.position+Vector3.UP*(extent*0.41-6.0)
					var cam := race._camera
					cam.position = race._chart.location(eye)+Vector3.UP*18
					cam.look_at(focus)
					cam.fov = 46.0
					race._hud.hide()
					await _snap(zone+"-site-"+str(i))
					race._hud.show()
				race._camera.fov = 64
			me.frontier.p = start
			me.frontier.yaw = yaw
		race._briefing_remaining = 0.0
		race._countdown = 0.0
		race._running = true
		race._set_start_lights(0)
		race._hud.hide_race_briefing()
		race._apply_player_camera_mode()
		for step in 90:
			race._step_simulation(1.0/120.0)
		_check((race._racers[1] as RacerState).speed > 0.0 and me.distance == 0.0, "AI participates")
		race._update_racer_visuals(0.1)
		race._update_camera(2.0)
		race._update_feedback()
		_check(int(verge.coat.get_shader_parameter("count"))==8,"Eight wakes")
		await _snap(zone+"-start")
		me.frontier.p = race._chart.route[0].lerp(race._chart.route[1],0.64)
		me.speed = me.top_speed
		race._step_simulation(1.0/120.0)
		race._update_racer_visuals(0.1)
		race._update_camera(2.0)
		race._update_feedback()
		await _snap(zone+"-tps")
		race._set_camera_mode("fps",false)
		race._update_camera(2.0)
		race._update_feedback()
		await _snap(zone+"-fps")
		race._set_camera_mode("tps",false)
		race._elapsed = 9
		race._update_camera(2.0)
		race._update_feedback()
		await _snap(zone+"-storm")
		if capture:
			for tile in verge._tiles:
				var p:=tile.multimesh.get_instance_transform(0).origin
				if absf(p.x)>621.0 or absf(p.z)>621.0 or p.y<0.7 or tile.multimesh.instance_count<62: continue
				race._camera.position=p+Vector3(1.0,1.08,3.8)
				race._camera.look_at(p+Vector3.UP*0.52)
				race._camera.fov=52
				race._hud.hide()
				await _snap(zone+"-flora")
				race._hud.show()
				break
		# Stop the procedural generator before destroying this repeated
		# headless scene. Otherwise its last buffer may outlive SceneTree.
		race.close_feedback()
		race.queue_free()
		await process_frame
	await create_timer(0.35).timeout
	print("TERRITORIES | Rendering, grid, cameras and climate checks, ",failed," failures")
	quit(1 if failed else 0)
