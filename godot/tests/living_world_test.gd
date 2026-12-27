extends SceneTree

const Living := preload("res://scripts/visual/living_world.gd")
const Front := preload("res://scripts/visual/weather_front.gd")
const OUT := "res://../.tmp/lw215/"
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)


func _run() -> void:
	var capture := "--capture" in OS.get_cmdline_user_args()
	if capture:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for spec: Dictionary in GameDatabase.get_all_tracks():
		var id := String(spec.id)
		if id in ["canopy", "abyss"]:
			for kind in 3:
				var previous := 0
				for tier: String in ["background", "midfield", "foreground"]:
					var shape := TrackVisualProfiles.prop_mesh_for_tier(spec, kind, tier)
					var indices := shape.surface_get_array_index_len(0)
					var cap := 2400 if tier == "background" else 12000
					_check(shape.get_surface_count() == 1 and indices > previous and indices < cap, id + " " + tier + " budget")
					previous = indices
		var track := TrackFactory.begin_track(spec)
		for stage in TrackFactory.STAGES.size():
			if capture or stage in [0,4] or (stage == 3 and id in ["canopy", "abyss"]):
				TrackFactory.build_stage(track, stage)
		root.add_child(track)
		var world := Living.new()
		track.add_child(world)
		world.setup(track, id, false, 2)
		var fauna := id in ["dunes", "glacier", "canopy", "abyss"]
		if id in ["canopy","abyss"]:
			var shelves := (track.get_node("RootShelves") as MultiMeshInstance3D).multimesh
			var coverage := track.get_node("Scenery/MidfieldProps").get_child_count() + track.get_node("Scenery/CornerLandmarks").get_child_count()
			_check(shelves.instance_count == coverage, id + " anchored shelves")
			if capture:
				var route := world._curve.get_baked_points()
				for k in shelves.instance_count:
					var box := shelves.get_instance_transform(k) * shelves.mesh.get_aabb()
					var half := maxf(box.size.x, box.size.z) * 0.72 + float(track.get_meta("width")) * 0.5
					for point in route:
						var diff := point - box.get_center()
						_check(diff.x * diff.x + diff.z * diff.z > half * half, id + " clear of roots")
		_check((world._flock != null) == fauna, id + " habitat")
		_check(world.get_child_count() == (4 if fauna else 3), id + " draw budget")
		for group: MultiMeshInstance3D in world.get_children():
			_check(group.multimesh.mesh.get_surface_count() == 1, id + " one opaque surface")
			_check(group.multimesh.use_custom_data and group.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, id + " instanced")
		_check(not world._event.visible and world._crowd.multimesh.visible_instance_count == 96, id + " start")
		# Godot's dummy renderer returns identity for every multi-instance read.
		var before := world._flight(world._length * 0.075, 1.0, 24.0, 8.0)
		if capture:
			_check(world._ships.multimesh.get_instance_transform(0).is_equal_approx(before), id + " initial GPU transforms")
		var flight := Front.new(id, "quick", false)
		for level in 3:
			flight.advance(8.5)
			world.present(8.5, flight.strength, level)
			_check(world._event.visible and world._event.multimesh.visible_instance_count == [96,288,576][level], id + " incident quality")
			_check(world._ships.multimesh.visible_instance_count == [2,5,8][level], id + " patrol quality")
			if fauna:
				_check(world._flock.multimesh.visible_instance_count == [4,10,16][level], id + " flock quality")
			_check((world._event.material_override as ShaderMaterial).get_shader_parameter("front") == 1.0, id + " front")
		var after := world._flight(world._length * 0.075 + 26 * 8.5, 1.0, 27.0, 8.0)
		_check(not before.is_equal_approx(after), id + " moved")
		world.present(8.5, 1.0, 2)
		_check(world._last == 8.5, id + " pause")
		if capture:
			_check(world._ships.multimesh.get_instance_transform(0).is_equal_approx(after), id + " GPU in flight")
			for i in 12:
				var anchor := world._event.multimesh.get_instance_transform(i).origin
				_check(world._curve.get_closest_point(anchor).distance_to(anchor) > float(spec.width) * 0.5 + 9.0, id + " safe anchor")
		world.present(17.5, 0.0, 2)
		_check(not world._event.visible, id + " front over")
		world.present(0.0, 0.0, 2)
		_check(world._last == 0.0, id + " replay clock")
		if capture:
			_check(world._ships.multimesh.get_instance_transform(0).is_equal_approx(before), id + " GPU replay")
		var quiet := Living.new()
		track.add_child(quiet)
		quiet.setup(track, id, true, 0)
		quiet.present(8.5, 1.0, 2)
		_check(quiet.get_child_count() == 1 and quiet._last < 0.0, id + " still spectators only")
		quiet.free()
		if capture:
			root.set_meta(&"weather_quality", 2)
			flight.attach(track, root)
			flight.advance(8.5)
			flight.present(8.5)
			world.present(8.5, flight.strength, 2)
			await _shoot(track, world, id)
		track.free()
	print("Living world on 8 circuits. Failures = ", failures)
	quit(1 if failures else 0)


func _shoot(track: Node3D, world: Living, id: String) -> void:
	var camera := Camera3D.new()
	track.add_child(camera)
	camera.current = true
	camera.fov = 54.0
	for shot: String in ["flight","fans","event","road"]:
		if shot == "fans" and id != "dunes":
			continue
		var point := Vector3.ZERO
		match shot:
			"flight":
				var actor := world._flock if world._flock else world._ships
				var first := actor.multimesh.get_instance_transform(0)
				camera.position = first * Vector3(7, -4, -10)
				point = first.origin
			"fans":
				var tribune := world._crowd.transform
				point = tribune * world._crowd.multimesh.get_instance_transform(24).origin + Vector3.UP
				camera.position = point + tribune.basis * Vector3(12, 1, 6)
			"event":
				point = world._event.multimesh.get_instance_transform(2).origin + Vector3.UP * 14
				camera.position = TrackFactory.sample_pose(track, world._length * (2.6 / 12.0) - 25.0).origin + Vector3.UP * 3.0
			"road":
				var pose := TrackFactory.sample_pose(track, world._length * 0.20)
				camera.position = pose * Vector3(0, 4.0, 0)
				point = pose * Vector3(0, 5.5, -28.0)
		camera.look_at(point)
		await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		_check(image.save_jpg(OUT + id + "-" + shot + ".jpg", 0.95) == OK, "Save " + id)
