extends SceneTree

## Default: all 80 class/track pairs. --quick: two seconds per class.
## --endurance: three laps per class. --season: all 80 grids at three laps.
## Add --control to disable items.
## --shard=0/2 and --shard=1/2 run disjoint parts of any matrix.
const ROSTER := [3423, 3617, 3811]
const OFFSETS := [0, 73, 733]
var layout := 0
var failures := 0
var session: GameSessionService


const Grid := preload("res://tests/frontier_pack_test.gd").Grid


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	var app := MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
	session = root.get_node("GameSession") as GameSessionService
	var save := root.get_node("SaveSystem") as SaveSystemService
	save.profile = save._default_profile()
	var args := OS.get_cmdline_user_args()
	var quick := args.has("--quick")
	var endurance := args.has("--endurance")
	var items := not args.has("--control")
	var shard := 0
	var parts := 1
	for arg: String in args:
		if arg.begins_with("--layout="): layout = clampi(int(arg.trim_prefix("--layout=")),0,3)
		if arg.begins_with("--shard="):
			var pair := arg.trim_prefix("--shard=").split("/")
			if pair.size() != 2 or not pair[0].is_valid_int() or not pair[1].is_valid_int():
				push_error("Expected --shard=index/count")
				quit(1)
				return
			shard = int(pair[0])
			parts = int(pair[1])
	var chassis := GameDatabase.get_all_chassis()
	var tracks := GameDatabase.get_all_tracks()
	if shard < 0 or parts <= shard or parts > chassis.size() or chassis.size() != 10 or tracks.size() != 8:
		push_error("Expected 10 classes, 8 circuits and a valid shard")
		quit(1)
		return
	_distribution()
	var started := Time.get_ticks_msec()
	for i in range(shard, chassis.size(), parts):
		_passing(chassis[i].id)
	for pass_id in (1 if quick or endurance else tracks.size()):
		for i in range(shard, chassis.size(), parts):
			var track := tracks[(i + pass_id) % tracks.size()]
			var variant := pass_id % ROSTER.size()
			if args.has("--orbital") and track.id!="orbital":
				continue
			_race(chassis[i].id, track.id, variant, quick, 3 if endurance or args.has("--season") else 1, items)
			await process_frame
	await process_frame
	print("GRID %d/%d %d failures in %d ms" % [shard, parts, failures, Time.get_ticks_msec() - started])
	quit(0 if failures == 0 else 1)


func _distribution() -> void:
	var race := RaceController.new()
	race._config = {"seed":3423,"track_id":"orbital"}
	var twin := RaceController.new()
	twin._config = race._config.duplicate()
	var racer := RacerState.new().configure({"racer_id":"tao"})
	var rival := RacerState.new().configure({"racer_id":"iris"})
	var other := RacerState.new().configure({"racer_id":"tao"})
	var previous := ""
	var distinct := false
	var seen := {}
	for i in 80:
		if i%GameDatabase.ITEMS.size()==0:
			seen.clear()
		race._collect_cell(rival)
		race._collect_cell(racer)
		twin._collect_cell(other)
		if racer.item!=rival.item:
			distinct = true
		if racer.item==previous or racer.item in seen or racer.item!=other.item or race._collect_cell(racer):
			push_error("Cell draw repeated, consumed while full, or dependent on rival order")
			failures += 1
			break
		seen[racer.item] = true
		previous = racer.use_item()
		rival.use_item()
		other.use_item()
	if not distinct:
		push_error("Each driver needs an independent bag")
		failures += 1
	race.free()
	twin.free()


func _passing(chassis: String) -> void:
	# A repair opportunity must never pull the AI across a neighbouring
	# machine until its tail is clear. Test both sides and both race orders.
	for side: int in [-1, 1]:
		for ahead: int in [-1, 0, 1]:
			var pilot := RacerState.new().configure({
				"chassis_id": chassis, "racer_id": "pilot", "drive_damage": true,
				"lane": 0.0, "distance": 100.0,
			})
			pilot.speed = pilot.top_speed * 0.75
			pilot.drive.strike(0.25, side)
			var rival := pilot.snapshot()
			rival["racer_id"] = "rival"
			rival["distance"] = pilot.distance + ahead * pilot.vehicle_length * 0.5
			rival["lane"] = side * 0.18
			var context := {"racers": [rival], "service_lane": side * 0.5, "service_distance": 42.0}
			var avoid := pilot.ai_controls(context)
			rival["distance"] = pilot.distance - pilot.vehicle_length - 2.0
			# Steering memory takes two ticks to reverse from a single avoidance input.
			pilot.ai_controls(context)
			var return_to_strip := pilot.ai_controls(context)
			if side * float(avoid.steer) >= 0.0 or side * float(return_to_strip.steer) <= 0.0:
				push_error("Unsafe merge %s side %d order %d" % [chassis, side, ahead])
				failures += 1
	# Holding a lane in a squeeze must inhibit acceleration by boost.
	var unit := RacerState.new().configure({"chassis_id": chassis, "lane": 0.0})
	unit.speed = unit.top_speed * 0.80
	var traffic := [{"lane": -0.15, "racer_id": "left"}, {"lane": 0.15, "racer_id": "right"}]
	if not unit.ai_controls({}).boost or unit.ai_controls({"racers": traffic}).boost:
		push_error("Unsafe boost in traffic %s" % chassis)
		failures += 1
	# A single overlapping neighbour can pin a driver even with the other
	# side open. Release the boost while rubbing and resume after separation.
	for side: int in [-1, 1]:
		var scale := unit.track_width * TrackSafety.LANE_SCALE
		var rival := {"racer_id": "ahead", "distance": unit.distance + unit.vehicle_length * 0.5}
		rival.lane = side * (unit.vehicle_width + 0.20) / scale
		var tight := unit.ai_controls({"racers": [rival]})
		rival.lane = side * (unit.vehicle_width + 0.30) / scale
		var free := unit.ai_controls({"racers": [rival]})
		if tight.boost or not free.boost:
			push_error("Unsafe side clearance %s side %d" % [chassis, side])
			failures += 1


func _race(chassis: String, track: String, variant: int, quick: bool, laps: int, items: bool) -> void:
	var config := session.configure({
		"mode": "quick", "track_id": track, "variant": layout, "category_chassis_id": chassis,
		"difficulty": "pilot", "drive_damage": true, "laps": laps, "seed": ROSTER[variant],
	})
	if not items:
		config.items_enabled = false
	var race := Grid.new()
	root.add_child(race)
	race.start(config)
	race.set_process(false)
	race._briefing_remaining = 0.0
	race._countdown = 0.0
	race._running = true
	for r: RacerState in race._racers:
		if config.variant!=layout or r.chassis_id != chassis or r.total_laps != laps or not r.drive_enabled or config.items_enabled != items:
			push_error("Wrong race configuration for %s / %s" % [chassis, track])
			failures += 1
			race.queue_free()
			return
		r.seed += int(OFFSETS[variant])
		r.is_player = false
	race._player = null
	race._refresh_snapshots_from_racers()
	race._sort_and_rank_snapshots()
	var contacts := 0
	var strips := 0
	for _tick in (240 if quick else 7200 * laps):
		race._step_simulation(RaceController.FIXED_STEP)
		for cooldown: float in race._contact_cooldowns.values():
			if cooldown > 0.099:
				contacts += 1
		for key: String in race._marker_cooldowns:
			if race._marker_cooldowns[key] > 2.399 and key.contains("repair"):
				strips += 1
		var done := true
		for r: RacerState in race._racers:
			if not r.finished and not r.dnf:
				done = false
		if done:
			break
	var dnf := 0
	var fixes := 0
	var count := 0
	var times := 0.0
	var hull := 0.0
	var stalled := 0
	for r: RacerState in race._racers:
		if r.dnf:
			dnf += 1
			print("RETIRE,%s,%s,%d,%s,%s,%.2f,%.2f" % [chassis,track,ROSTER[variant],r.racer_id,r.reason,r.armor,r.distance])
		if r.finished:
			times += r.finish_time
			count += 1
		hull += r.armor / r.armor_max
		fixes += r.drive.repairs
		if r.speed < 1.0 or not is_finite(r.distance):
			stalled += 1
	print("GRID,%s,%s,%d,%d,%d,%.3f,%d,%d,%d,%.1f,%d,%d,%s,%d" % [
		chassis, track, ROSTER[variant], count, dnf, times / maxf(count, 1.0), contacts, strips, fixes, hull * 12.5, stalled, laps, items, layout,
	])
	var bad_grid := race._racers.size() != 8 or race._workshops.size() != 2
	var bad_finish := count + dnf != 8 or count < 6 or not is_finite(times) or contacts > 110 * laps
	if bad_grid or ((dnf > 0 or stalled > 0 or contacts > 2) if quick else bad_finish):
		push_error("Missing or depleted grid %s / %s" % [chassis, track])
		failures += 1
	if quick and not bad_grid:
		# A lower contact count is only valid if a real overlap still registers.
		var first := race._racers[0] as RacerState
		var second := race._racers[1] as RacerState
		second.distance = first.distance
		second.lane = first.lane
		race._contact_cooldowns.clear()
		race._resolve_close_contacts()
		if not race._contact_cooldowns.has(race._contact_pair_key(first.racer_id, second.racer_id)):
			push_error("Missing physical contact on %s" % chassis)
			failures += 1
	race.queue_free()
