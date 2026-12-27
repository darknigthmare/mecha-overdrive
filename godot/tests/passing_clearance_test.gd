extends SceneTree
## Overtake at the sharpest usable bend of every circuit. Run with --full for
## all ten drive families in both Wide and Endurance trims (or --shard=0/5).
## --layouts covers all four layouts. The ordinary CI samples the most
## demanding rigs at two tight corners, on each of the four layouts.
const Variants:=preload("res://scripts/data/track_variants.gd")
const STEP := RaceController.FIXED_STEP
const DT := 1.0 / 30.0
const SIDE := TrackSafety.PASSING_GAP_METERS + 0.5
var errors := 0
var count := 0
var start := 0
var stride := 1
var full := false
var capture := false
var worlds := {}
var turns := {}
var nearest := 999.0
var closest_camera := 999.0
var worst_aim := 0.0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	capture = args.has("--capture")
	full = args.has("--full")
	for arg: String in args:
		if arg.begins_with("--shard="):
			var pair := arg.trim_prefix("--shard=").split("/")
			full = true
			start = int(pair[0])
			stride = int(pair[1])
	var roster := GameDatabase.get_all_chassis()
	if start < 0 or start >= stride or stride > roster.size():
		quit(1)
		return
	var layouts:=4 if "--layouts" in args or not full else 1
	for base in GameDatabase.get_all_tracks():
		if not full and not base.id in ["tempest","glacier"]:
			continue
		for i in layouts:
			var spec:=Variants.spec(base.id,i)
			spec["junction"]=true
			var world := TrackFactory.build(spec) if capture else TrackFactory.begin_track(spec)
			if not capture:
				TrackFactory.build_stage(world, 1)
			var key:=String(base.id)+"/"+str(i) if layouts>1 else String(base.id)
			worlds[key] = world
			turns[key] = _sharpest(world)
	for index in range(start,roster.size(),stride):
		var craft: String = roster[index].id
		if not full and not craft in ["octopod","centurion"]:
			continue
		for option in LocomotionCatalog.get_configurations_for_chassis(craft):
			if not option.mount_id in ["wide","endurance"]:
				continue
			if not full and option.drive_id != "twin_antigrav":
				continue
			await _rig(craft, option.id)
	for track: Node in worlds.values():
		track.free()
	await process_frame
	var expected := 0
	for i in range(start,roster.size(),stride):
		expected += 20 * 8 * 4
	if count != (expected if full else 32)*layouts:
		errors += 1
	print("PASSING ",count," runs, min edge %.3f m, min TPS arm %.3f m, peak heading error %.2f deg, %d failures" % [nearest,closest_camera,worst_aim,errors])
	quit(1 if errors else 0)


func _sharpest(track: Node3D) -> float:
	var peak := 0.0
	var best := 0.0
	var fork := track.get_node("FoundryJunction") as RaceController.FoundryJunction
	for i in int(TrackFactory.track_length(track)):
		# Junctions split the bunch onto two decks and have their own test.
		if i >= fork.entry_at-75.0 and i <= fork.merge_at+65.0:
			continue
		var a := TrackFactory.sample_pose(track,i-8.0)
		var b := TrackFactory.sample_pose(track,i+8.0)
		var angle := a.basis.z.angle_to(b.basis.z)
		if angle>peak:
			peak=angle
			best=i
	return best


func _rig(craft: String, option: String) -> void:
	var race := RaceController.new()
	root.add_child(race)
	race.set_process(false)
	race._running=true
	race._config={"mode":"quick","racer_count":3,"category_chassis_id":craft,
		"laps":3,"performance_class_id":"unlimited",
		"roster":[{"locomotion_id":option},{"locomotion_id":option},{"locomotion_id":option}]}
	race._track_width=36.0
	race._track_length=1200.0
	race._build_racers()
	race._build_camera()
	for r: RacerState in race._racers:
		if r.locomotion_id!=option:
			push_error("Wrong homologation "+option)
			errors+=1
	for id: String in worlds:
		var track: Node3D=worlds[id]
		race.add_child(track)
		race._track=track
		race._track_width=float(track.get_meta("width"))
		race._track_length=TrackFactory.track_length(track)
		if capture:
			await physics_frame
		for side: int in [-1,1]:
			for view: String in ["tps","fps"]:
				await _pass(race, id, int(side), String(view))
		race.remove_child(track)
		race._track=null
	race.queue_free()
	await process_frame


func _edge(track: Node3D, rider: RacerState, transform: Transform3D) -> float:
	# Measure the outside corners against the actual 3D centreline, not a lane index.
	var limit := rider.track_width * 0.5
	var mount := rider.vehicle_width*0.5*signf(rider.lane)
	var margin := limit
	var curve: Curve3D = track.get_meta("curve")
	for end: float in [-0.5,0.5]:
		var corner := transform * Vector3(mount,0,rider.vehicle_length*float(end))
		var pose := curve.sample_baked_with_rotation(curve.get_closest_offset(corner),true,true)
		margin=minf(margin,limit-absf(pose.basis.x.dot(corner-pose.origin)))
	return margin


func _pass(race: RaceController, id: String, side: int, view: String) -> void:
	var player := race._player as RacerState
	var rival := race._racers[1] as RacerState
	var third := race._racers[2] as RacerState
	var group: Array[RacerState] = [player,rival,third]
	var targets := [side,0,-side]
	var lane := (player.vehicle_width+SIDE)/(race._track_width*TrackSafety.LANE_SCALE)
	var turn := float(turns[id])
	var initial := turn - 0.55*player.top_speed
	# Keep distance unwrapped across a lap seam.
	if initial<0.0:
		initial+=race._track_length
	for i in 3:
		var r := group[i]
		r.track_width=race._track_width
		r.track_length=race._track_length
		r.lane_limit=TrackSafety.safe_lane_limit(r.track_width,r.vehicle_width)
		r.offroad_lane=minf(r.lane_limit-0.04,TrackSafety.offroad_lane_threshold(r.track_width,r.vehicle_width))
		r.lane=targets[i]*lane
		r.lane_velocity=0.0
		r.speed=(0.93 if i==0 else 0.55)*r.top_speed
		r.distance=initial+(0.0 if i==0 else 0.225*r.top_speed)
		r._throttle_memory=0.0
		r.boost_energy=0.5
	race._set_camera_mode(view,false)
	race._update_racer_visuals(0.0)
	race._update_camera(2.0)
	var contact := false
	var missed := false
	var seen := false
	var gap := 999.0
	var edge := 999.0
	var arm := 999.0
	var peak := 0.0
	var label := "%s,%s,%d,%s" % [id,player.locomotion_id,side,view]
	var a := race._visuals.player
	var b := race._visuals[rival.racer_id]
	var c := race._visuals[third.racer_id]
	for tick in 160:
		for i in 3:
			var r := group[i]
			var curvature := race._curvature_at(r.distance+6)
			var steer := (float(targets[i])*lane-r.lane)*4.0-r.lane_velocity*0.18-curvature*(0.28 if i==0 else 0.10)
			var throttle := 1.0 if r.speed < r.top_speed*(0.94 if i==0 else 0.56) else 0.0
			r.step(STEP,{"throttle":throttle,"steer":steer},{"curvature":curvature,"grip":0.86})
			race._visuals[r.racer_id].transform=TrackFactory.sample_pose(race._track,r.distance,r.lane)
		if RaceCollisionSystem.contact_between(a,b).colliding or RaceCollisionSystem.contact_between(b,c).colliding or RaceCollisionSystem.contact_between(a,c).colliding:
			contact=true
		if absf(player.distance-rival.distance) < player.vehicle_length:
			gap=minf(gap,TrackSafety.lateral_gap_meters(player.lane,rival.lane,player.track_width)-player.vehicle_width)
		if tick%4!=3:
			continue
		race._update_camera(DT)
		edge=minf(edge,minf(_edge(race._track,player,a.transform),_edge(race._track,third,c.transform)))
		var eye:=race._camera.global_position
		var target:=TrackFactory.sample_pose(race._track,player.distance+player.speed*0.22,player.lane)
		var aim:=target.origin+target.basis.y*1.6
		var error:=rad_to_deg((-race._camera.global_basis.z).angle_to(aim-eye))
		peak=maxf(peak,error)
		missed = missed or error>race._camera.fov*0.5
		if view=="tps":
			arm=minf(arm,eye.distance_to(a.global_position))
			var center:=a.global_position+a.global_basis.y*1.8
			if (-race._camera.global_basis.z).angle_to(center-eye)>deg_to_rad(32):
				contact=true
		elif eye.distance_to(a.camera_anchor("fps").global_position)>0.001:
			contact=true
		if not seen and player.distance>=rival.distance:
			seen=true
			if capture and side==1 and player.mount_id=="wide":
				race._update_racer_visuals(DT)
				await RenderingServer.frame_post_draw
				var dest:=ProjectSettings.globalize_path("res://../.tmp/world218")
				DirAccess.make_dir_recursive_absolute(dest)
				if root.get_texture().get_image().save_jpg(dest.path_join("pass-%s-%s-%s.jpg" % [id.replace("/","_"),player.chassis_id,view]),0.96)!=OK:
					errors+=1
	nearest=minf(nearest,edge)
	closest_camera=minf(closest_camera,arm)
	worst_aim=maxf(worst_aim,peak)
	count+=1
	var passed:=seen and player.distance-rival.distance>player.vehicle_length and gap>0.0 and edge>0.65 and not contact and not missed and arm>player.vehicle_length*0.5
	print("PASS,%s,%.3f,%.3f,%.3f,%.2f,%s" % [label,edge,gap,arm if view=="tps" else 0.0,peak,passed])
	if not passed:
		if errors<6:
			push_error("Pass failed %s edge %.2f gap %.2f gain %.2f angle %.1f arm %.1f contact %s" % [label,edge,gap,player.distance-rival.distance,peak,arm,contact])
		errors+=1
