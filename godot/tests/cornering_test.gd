extends SceneTree

## Compare the same vehicle on the same road, with the same full throttle.
## Each driver starts in the centre. Neither uses boost or pickups.
const STEP := 1.0 / 120.0

var failed := false


func _initialize() -> void:
	call_deferred(&"_test")


func _check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failed = true


func _test() -> void:
	for chassis in GameDatabase.get_all_chassis():
		var id := String(chassis.id)
		var left := _bend(id, 0.9, 1.0)
		var right := _bend(id, -0.9, 1.0)
		_check(left > 0.06 and is_equal_approx(left, -right), id + " outward force")
		_check(_bend(id, 0.9, 0.52) < left * 0.55, id + " speed effect")
		_check(_bend(id, 0.0, 1.0) == 0.0, id + " straight stability")
		_check(_bend(id, 0.9, 1.0, true) < left, id + " drift control")
		_check(is_equal_approx(_bend(id, 0.9, 1.0, false, 30), _bend(id, 0.9, 1.0, false, 144)), id + " render cadence")
	for world in GameDatabase.get_all_tracks():
		var course := RaceController.new()
		course._track = TrackFactory.build(world)
		course.add_child(course._track)
		var length := TrackFactory.track_length(course._track)
		var times := Vector2.ZERO
		for i in 2:
			var driver := RacerState.new().configure({"lane": 0.0, "total_laps": 1, "track_length": length, "chassis_id": "tracked"})
			var elapsed := 0.0
			while not driver.finished and elapsed < 90.0:
				var turn := course._curvature_at(driver.distance)
				var steer := clampf(-driver.lane * 2.0 - turn * 0.4, -1.0, 1.0) if i == 1 else 0.0
				elapsed += STEP
				driver.step(STEP, {"throttle": 1.0, "steer": steer}, {"curvature": turn, "elapsed": elapsed})
				if absf(driver.lane) > driver.lane_limit + 0.00001:
					_check(false, "vehicle crossed rail")
					break
			_check(driver.finished, "lap completion")
			times[i] = elapsed
		print("APEX %s    throttle %.3f    steered %.3f" % [world.id, times.x, times.y])
		_check(times.x > times.y + 0.1, String(world.id) + " placement should matter")
		course.free()
	if not failed:
		print("CORNERING PASS - symmetric load, ten classes, 30/144 fps, eight circuits")
	quit(1 if failed else 0)


func _bend(chassis: String, curvature: float, ratio: float, drift: bool = false, hz: int = 60) -> float:
	var driver := RacerState.new().configure({"lane": 0.0, "chassis_id": chassis})
	driver.speed = driver.top_speed * ratio
	var ticks := 0
	for frame in range(1, hz / 2 + 1):
		var next := floori(frame * 120.0 / hz)
		while ticks < next:
			driver.step(STEP, {"drift": drift}, {"curvature": curvature})
			ticks += 1
	return driver.lane
