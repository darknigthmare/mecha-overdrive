extends SceneTree

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	var skies: Dictionary = {}
	for spec: Dictionary in GameDatabase.get_all_tracks():
		var track := TrackFactory.build(spec)
		var id := String(spec.id)
		var env := (track.get_node("WorldEnvironment") as WorldEnvironment).environment
		var sky := env.sky.sky_material as ShaderMaterial
		var panorama := sky.get_shader_parameter("panorama") as Texture2D
		var sector := int(sky.get_shader_parameter("sector"))
		skies["%s/%d" % [panorama.resource_path, sector]] = true
		var ground := track.get_node("Ground") as MeshInstance3D
		var curve := track.get_meta("curve") as Curve3D
		for point in curve.get_baked_points():
			if ground.visible and ground.position.y > point.y - 11.99:
				failures.append(id + " ground intersects race")
				break
		_check(id != "orbital" or not ground.visible, "orbital void")
		var deck := (track.get_node("Road") as MeshInstance3D).material_override as ShaderMaterial
		_check(deck.get_shader_parameter("deck") is Texture2D and deck.get_shader_parameter("substrate") is Texture2D, id + " deck layers")
		var body := track.get_node("TrackBarrierBody/TrackBarrierShape") as CollisionShape3D
		var faces := (body.shape as ConcavePolygonShape3D).get_faces()
		var wall := track.get_node("SafetyWalls") as MeshInstance3D
		var posts := wall.get_node("Stanchions") as MultiMeshInstance3D
		var rendered: PackedVector3Array = wall.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		_check(faces == rendered and faces.size() > 0, id + " visible barrier must match physics")
		_check(posts.multimesh.instance_count * 6 == faces.size(), id + " post count")
		_check(wall.mesh.get_surface_count() == 1 and posts.multimesh.mesh.get_surface_count() == 1, id + " two wall batches")
		track.free()
	_check(skies.size() == 8, "eight distinct horizons")
	for player: bool in [true, false]:
		_test_drafting(player)
	if failures.is_empty():
		print("CIRCUIT PRESENTATION PASS - 8 skies, walls, clearance, drafting and steering")
		quit(0)
	else:
		for issue in failures:
			push_error(issue)
		quit(1)


func _test_drafting(player: bool) -> void:
	var pilot := RacerState.new()
	var leader := {"racer_id": "lead", "lane": 0.0, "distance": 115.0, "vehicle_width": 4.0, "speed": 36.0}
	var context := {"race_active": true, "racers": [leader]}
	for scenario: String in ["clean", "distant", "side", "behind", "contact", "slow", "finished", "eliminated", "dnf", "empty", "brake", "boost", "emp"]:
		pilot.configure({"racer_id": "test", "is_player": player, "chassis_id": "biped"})
		pilot.speed = 36.0
		pilot.distance = 100.0
		pilot.lane = 0.0
		var other := leader.duplicate()
		context.racers = [other]
		var input := {"throttle": 1.0, "steer": 0.3}
		match scenario:
			"distant": other.distance = 140.0
			"side": other.lane = 0.75
			"behind": other.distance = 98.0
			"contact": other.distance = 101.0
			"slow": other.speed = 10.0
			"finished", "eliminated", "dnf": other[scenario] = true
			"empty": context.racers = []
			"brake": input.brake = 1.0
			"boost": input.boost = true
			"emp": pilot.apply_emp()
		var start := pilot.boost_energy
		var result := pilot.step(0.02, input, context)
		_check(bool(result.drafting) == (scenario == "clean"), "draft signal " + scenario)
		if scenario == "clean":
			_check(is_equal_approx(pilot.boost_energy, start + 0.02 * 0.075), "charge rate")
			_check(float(result.steer) > 0.0, "steering reaches rig")
		else:
			_check(pilot.boost_energy <= start, "unearned charge " + scenario)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
