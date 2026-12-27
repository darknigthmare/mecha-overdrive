extends SceneTree

const Variants := preload("res://scripts/data/track_variants.gd")
const Cut := preload("res://scripts/world/shortcut.gd")
const Lines := preload("res://scripts/world/track_lines.gd")
const Chart := preload("res://scripts/ui/dock_recon.gd")
const Fork := preload("res://scripts/world/foundry_junction.gd")
const Archive := preload("res://scripts/race/replay_archive.gd")
var failures := 0
var _replayed := false


func _initialize() -> void:
	call_deferred("_exercise")


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _exercise() -> void:
	var names := {}
	var chart := Chart.new()
	for base: Dictionary in GameDatabase.TRACKS:
		var principal := TrackFactory.begin_track(base)
		var original: Curve3D = principal.get_meta("curve")
		for index in 4:
			var spec := Variants.spec(base.id,index)
			_check(spec.id == base.id and spec.variant == index, "Track ID")
			_check(not names.has(spec.name), spec.name + " duplicate")
			names[spec.name] = true
			spec.junction = true
			chart.survey(spec,true)
			var track := TrackFactory.begin_track(spec)
			_geometry(track,spec,original)
			for stage: int in [1,2,3,5]:
				TrackFactory.build_stage(track,stage)
			_routes(track,spec,chart)
			track.free()
		_check(Variants.spec(base.id,4).name == base.name, "Fallback")
		principal.free()
	chart.free()
	_check(names.size()==32 and Variants.spec("unknown").is_empty(), "32 routes")
	await _archive()
	_check(_replayed,"Replay executed")
	print("TRACK_VARIANTS ", "PASS" if failures == 0 else "FAIL", "  ", names.size(), " tracks")
	quit(0 if failures == 0 else 1)


func _geometry(track: Node3D, spec: Dictionary, original: Curve3D) -> void:
	var curve: Curve3D = track.get_meta("curve")
	var length := curve.get_baked_length()
	var variant := int(spec.variant)
	var label := String(spec.name)
	_check(roundi(length)==int(String(spec.tags[2]).trim_suffix(" M")),label + " posted distance")
	_check(TrackSafety.passing_columns(spec.width)>=3, label + " three wide")
	if variant==1: _check(length<original.get_baked_length()*0.9,label + " short")
	if variant==2: _check(length>original.get_baked_length()*1.15,label + " endurance")
	var deviation := 0.0
	for i in curve.point_count:
		var delta := curve.get_point_position(i).distance_to(original.get_point_position(i))
		if i<=5 or i>=43: _check(delta==0.0,label + " shared grid and finish")
		deviation = maxf(deviation,delta)
	_check(deviation>10 if variant else deviation==0,label + " distinct route")
	# Check that a rail never folds backwards on a tight turn.
	for m in range(0,int(length),4):
		var a := curve.sample_baked_with_rotation(m,true,true)
		var b := curve.sample_baked_with_rotation(minf(length,m+4),true,true)
		for side: float in [-0.5,0.5]:
			var rail := Vector3.RIGHT * float(spec.width) * float(side)
			if ((b*rail)-(a*rail)).dot(b.origin-a.origin) <= 0.0:
				_check(false,label + " rail at %d" % m)
				return


func _routes(track: Node3D, spec: Dictionary, chart: Chart) -> void:
	var label := String(spec.name)
	var scenery: Dictionary = track.get_meta("scenery_report")
	_check(track.get_node("Scenery/CornerLandmarks").get_child_count()==scenery.hero_props,label + " landmarks")
	_check(scenery.actual_descendants<=scenery.node_budget,label + " web budget")
	var fork := track.get_node("FoundryJunction") as Fork
	var cut := Cut.new()
	cut.install(track)
	for i in Cut.PANELS*2:
		_check(absf(cut._fragment(i,0.07).origin.x)>5.0,label + " camera clearance")
	var lines := Lines.new()
	lines.install(track)
	_check(fork._inside>1 and fork._outside<1,label + " bridge")
	_check(cut.travel + 3.0<float(cut.profile.span),label + " faster shortcut")
	_check(absf(float(cut.profile.lane))<TrackSafety.offroad_lane_threshold(spec.width, TrackSafety.MAX_HOMOLOGATED_WIDTH),label + " wide vehicles")
	_check(TrackFactory.gameplay_markers(track).size()==18,label + " race markers")
	var zones := TrackHazardSystem.zones(spec,chart.length)
	_check(chart._loop.size()==361 and chart._hazards==zones,label + " danger overlay")
	_check(track.get_meta("hazard_zones")==zones and zones.size()==[3,2,4,5][spec.variant],label + " hazard count")
	var bounds := {"BIFURCATION":[fork.split_at,fork.merge_at],"TRAJECTOIRE":[lines.line_start,lines.line_end],"GRILLE":[cut.gate,cut.exit_at]}
	var last := 0.0
	for sector in chart.sectors:
		var times: Array = bounds[sector.kind]
		_check(is_equal_approx(sector.start,times[0]) and is_equal_approx(sector.end,times[1]),label + " survey " + sector.kind)
		_check(sector.start>=last and sector.end<chart.length,label + " ordered sectors")
		last = sector.end
	last = 0.0
	for zone in zones:
		var sample := TrackHazardSystem.sample_zones(zones,chart.length,zone.center_distance,zone.lane_center)
		_check(sample.active and sample.id==zone.id,label + " simulation")
		_check(zone.start_distance>last and zone.end_distance<chart.length,label + " hazard placement")
		last = zone.end_distance
		if spec.variant:
			for sector in chart.sectors:
				_check(last<sector.start or zone.start_distance>sector.end,label + " hazard overlap " + sector.kind)


func _archive() -> void:
	var app := MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
	var save := root.get_node("SaveSystem") as SaveSystemService
	save.profile = save._default_profile()
	var race := RaceController.new()
	root.add_child(race)
	race.start({"track_id":"foundry","variant":2,"mode":"quick","category_chassis_id":"tracked","racer_count":3,"laps":3})
	race.set_process(false)
	race._running = true
	var player := race._player as RacerState
	player.distance = race._shortcut.gate-0.05
	player.lane = race._shortcut.profile.lane
	player.speed = player.top_speed
	race._refresh_snapshots_from_racers()
	for i in 90: race._step_simulation(RaceController.FIXED_STEP)
	var tape := race._tape
	var path := "user://test_track_variant.mor"
	_check(roundi(race._track_length)==945 and Archive.write(tape,path),"Race on endurance and replay")
	var saved := Archive.read(path)
	_check(saved!=null and saved.config.get("variant")==2,"Reload variant")
	for invalid: Variant in [1.5,-1,4,"2"]:
		tape.config["variant"] = invalid
		_check(not Archive.write(tape,path),"Refuse malformed variant")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	race._audio._player.stop()
	race.queue_free()
	await process_frame
	if not saved: return
	var restored := RaceController.new()
	root.add_child(restored)
	restored.start(saved.config)
	restored.open_recording(saved,Callable())
	_check(roundi(restored._track_length)==945 and restored._shortcut.gate==789,"Replay geometry")
	restored._seek_replay(0.5,0,0.0)
	_check(restored._shortcut._green,"Recorded gate opening")
	restored._seek_replay(0.0,0,0.0)
	_check(not restored._shortcut._green,"Recorded gate rewind")
	restored._audio._player.stop()
	restored.queue_free()
	await process_frame
	# Let the last audio playback drain even after a long load frame.
	await process_frame
	await create_timer(0.25, true, false, true).timeout
	_replayed = true
