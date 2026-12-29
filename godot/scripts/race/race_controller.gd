class_name RaceController
extends Node3D

## Complete arcade race loop for the reconstructed Godot branch.
## The simulation runs at a fixed step, while procedural visuals interpolate at
## display rate. This keeps pickups, AI and finishing rules frame independent.

signal race_finished(result: Dictionary)
signal menu_requested
signal retry_requested(config: Dictionary)

const Gates := preload("res://scripts/data/frontier_gates.gd")
const Guide := preload("res://scripts/race/frontier_guide.gd")
var _guide: Guide
const Frontier := preload("res://scripts/world/frontier_course.gd")
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const RaceRules := preload("res://scripts/systems/race_rules.gd")
const Territory := preload("res://scripts/world/frontier_scenery.gd")
const Salvage := preload("res://scripts/data/salvage.gd")
const Run := preload("res://scripts/race/paddock_run.gd")
const Variants := preload("res://scripts/data/track_variants.gd")
var telemetry := Run.new()
const TrackSession := preload("res://scripts/race/track_session.gd")
var _session_clock: TrackSession
const TrackFactoryType := preload("res://scripts/world/track_factory.gd")
const TrackShortcut := preload("res://scripts/world/shortcut.gd")
const TrackLines := preload("res://scripts/world/track_lines.gd")
const FoundryJunction := preload("res://scripts/world/foundry_junction.gd")
const TrackSafetyType := preload("res://scripts/world/track_safety.gd")
const RaceCollisionSystemType := preload("res://scripts/race/race_collision_system.gd")
const TrackHazardSystemType := preload("res://scripts/world/track_hazard_system.gd")
const MechaFactoryType := preload("res://scripts/mecha/mecha_factory.gd")
const RacerStateType := preload("res://scripts/race/racer_state.gd")
const AudioDirectorType := preload("res://scripts/audio/audio_director.gd")
const RaceHUDType := preload("res://scripts/ui/race_hud.gd")
const Atmosphere := preload("res://scripts/visual/race_atmosphere.gd")
const Weather := preload("res://scripts/visual/weather_front.gd")
const LivingWorld := preload("res://scripts/visual/living_world.gd")
const Trails := preload("res://scripts/visual/surface_trails.gd")
const Wake := preload("res://scripts/visual/track_wake.gd")
const Book := preload("res://scripts/world/frontier_roadbook.gd")
const SpecialEcho := preload("res://scripts/race/frontier_echo.gd")
const Echo := preload("res://scripts/race/time_trial_echo.gd")
const FinishTape := preload("res://scripts/race/finish_tape.gd")
const ReplayConsole := preload("res://scripts/ui/replay_console.gd")
const Commentator := preload("res://scripts/audio/race_commentator.gd")
const DriveCondition := preload("res://scripts/race/drive_condition.gd")
const RepairStrip := preload("res://scripts/visual/repair_strip.gd")

const FIXED_STEP := 1.0 / 120.0
const GRID_SIZE := 8
const MAX_RACE_SECONDS := 480.0
const ELIMINATION_START := 42.0
const ELIMINATION_INTERVAL := 32.0
const AI_ITEM_PICKUP_DELAY := 0.45
const AI_ITEM_REEVALUATE_INTERVAL := 0.30
const AI_ITEM_REUSE_DELAY := 1.25
const STRAIGHT_CURVATURE_LIMIT := 0.15
const GRID_BRIEFING_SECONDS := 2.45
const COUNTDOWN_SECONDS := 3.0
const FALSE_START_PENALTY_SECONDS := 0.85
const FINISH_BROADCAST_SECONDS := 1.65
const DANGER_NAMES := {
	"vent": "ÉVENT BRÛLANT", "debris": "DÉBRIS", "sand": "SABLE", "ice": "VERGLAS",
	"gravity": "GRAVITÉ", "mud": "BOUE", "spores": "SPORES", "rain": "PLUIE",
	"crosswind": "VENT LATÉRAL", "current": "COURANT", "pressure": "PRESSION",
	"lava": "LAVE", "eruption": "ÉRUPTION",
}

var _config: Dictionary = {}
var _track: Node3D
var _chart: Frontier
var _territory: Territory
var _roam := false
var _soil_grip := 1.0
var _track_length := 1.0
var _junction: FoundryJunction
var _lines: TrackLines
const Changes := preload("res://scripts/world/race_changes.gd")
const PitLane := preload("res://scripts/race/pit_lane.gd")
const Bindings := preload("res://scripts/input/pilot_bindings.gd")
var _changes: Changes
var _pits: PitLane
var _shortcut: TrackShortcut
var _hazards: Array[Dictionary] = []
var _hazard_track_id := ""
var _hazard_length := -1.0
var _track_width := TrackSafetyType.MIN_ROAD_WIDTH
var _racers: Array[RefCounted] = []
var _visuals: Dictionary[String, RacerVisual] = {}
var _snapshots: Array[Dictionary] = []
var _player: RefCounted
var _echo: Echo
var _atmosphere: Atmosphere
var _weather: Weather
var _living: LivingWorld
var _wake: Wake
var _trails: Trails
var _camera: Camera3D
var _camera_mode := "tps"
var _reduced_motion := false
var _hud: RaceHUD
const Workshop := preload("res://scripts/data/workshop_style.gd")
var _appearances: Dictionary = {}
var _audio: AudioDirector
var _accumulator := 0.0
var _elapsed := 0.0
var _briefing_remaining := GRID_BRIEFING_SECONDS
var _countdown := COUNTDOWN_SECONDS
var _last_countdown_number := 3
var _running := false
var _finished := false
var _finish_cinematic := false
var _cinematic_elapsed := 0.0
const FieldCamera := preload("res://scripts/ui/photo_studio.gd")
var _studio: FieldCamera
var _paused := false
var _false_start := false
var _false_start_latched := false
var _start_penalty_remaining := 0.0
var _item_was_pressed := false
var _mobile_item_pending := false
var _mobile_control_strengths: Dictionary[StringName, float] = {}
var _next_elimination := ELIMINATION_START
var _pickup_bags := {}
var _marker_cooldowns: Dictionary[String, float] = {}
var _workshops: Array[Dictionary] = []
var _contact_cooldowns: Dictionary[String, float] = {}
var _camera_collision_adjusted := false
var _ai_item_cooldowns: Dictionary[String, float] = {}
var _finish_order: Array[String] = []
var _road_surface: ShaderMaterial
var _footprints := PackedVector4Array()
var _crop_wakes := PackedVector4Array()
var _tape: FinishTape
var _film_roster: Array[Dictionary] = []
var _replay: ReplayConsole
var _replay_side := 1.0
var _commentary := Commentator.new()
var _engineer := preload("res://scripts/audio/engineer.gd").new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(true)
	set_process_unhandled_input(true)


func start(request: Dictionary) -> void:
	_prepare(request)
	_build_track()
	_build_racers()
	_build_camera()
	_finish_grid()


## On a single-threaded WebGL canvas shader linking and buffer uploads block
## the browser. Draw each completed stage under the cover before adding more.
## Simulation and the start lights remain disabled until the first full frame.
func start_staged(request: Dictionary, progress: Callable) -> void:
	set_process(false)
	set_process_unhandled_input(false)
	_prepare(request)
	var stages := TrackFactoryType.STAGES.size()
	var frontier: bool = _config.track_id in GameDatabase.Atlas.ROUTES
	var labels := ["Horizon","Sol et végétation","Relief","Architecture","Balises","Faune et météo"] if frontier else TrackFactoryType.STAGES
	var batch := Warmup.plan(frontier,_has_wake(),_reduced_motion) if OS.has_feature("web") or OS.has_feature("mobile") else []
	var count := _grid_size()
	var total := stages + batch.size() + count + 2
	var origin := Time.get_ticks_msec()
	_track = TrackFactoryType.begin_track(_track_spec())
	add_child(_track)
	_build_camera()
	_update_grid_camera(2.0)
	for i in stages:
		if i==1 and not batch.is_empty():
			var unit := Warmup.new()
			_camera.add_child(unit)
			for k in batch.size():
				unit.prime(batch[k])
				progress.call("Préparation    /    "+str(batch[k]),k+2,total)
				await get_tree().process_frame
			unit.free()
			await get_tree().process_frame
		progress.call(labels[i], i + 1 + (0 if i==0 else batch.size()), total)
		TrackFactoryType.build_stage(_track, i)
		await get_tree().process_frame
	_finish_track()
	var track_done := Time.get_ticks_msec()
	for i in count:
		progress.call("Grille de départ    %02d / %02d" % [i + 1, count], stages + batch.size() + i + 1, total)
		_build_racers(i)
		# Prime the two detail levels separately. Rivals reuse a single
		# program family, so avoid rendering the entire grid after each one.
		if i <= 1 or i == count - 1 or i % 3 == 1:
			await get_tree().process_frame
	var grid_done := Time.get_ticks_msec()
	progress.call("Instruments et communications", total - 1, total)
	_finish_grid()
	await get_tree().process_frame
	progress.call("Grille prête", total, total)
	await get_tree().process_frame
	if OS.has_feature("web") or OS.is_debug_build():
		print("GRIDLOAD track_ms=%d grid_ms=%d cockpit_ms=%d total_ms=%d" % [
			track_done - origin, grid_done - track_done, Time.get_ticks_msec() - grid_done, Time.get_ticks_msec() - origin])
	set_process_unhandled_input(true)
	set_process(true)


func _prepare(request: Dictionary) -> void:
	_film_roster.clear()
	telemetry = Run.new()
	_config = request.duplicate(true)
	if _config.has("special") and not Book.valid_request(_config):
		_config.erase("special")
	_config["track_id"] = request.get("track_id", "foundry")
	_config["drive_damage"] = DriveCondition.allowed(String(_config.get("mode", "quick"))) and bool(request.get("drive_damage", false))
	var profile := _profile()
	var settings: Dictionary = profile.get("settings", {}) if profile.get("settings", {}) is Dictionary else {}
	_reduced_motion = bool(settings.get("reduced_motion", false))
	var circuit := GameDatabase.get_track(_config.track_id)
	_roam = circuit.has("frontier") and bool(_config.get("roam",false))
	if circuit.has("frontier"):
		# Atlas routes have their own terrain, events and service pads. Never
		# carry a circuit's variant or a segment start into a free drive.
		_config["variant"] = 0
		for option: String in ["outing","convoy","k17_id","weekend","pit_log","track_changes","cut_at"]:
			_config.erase(option)
		if not _config.has("special") and _config.get("mode","quick") not in ["quick","grand_prix"]:
			_config["mode"] = "quick"
		_config["drive_damage"] = false
		_config["laps"] = 1
		_config["items_enabled"] = false
		_config["roam"] = _roam
		_soil_grip = circuit.base_grip
	elif int(_config.get("variant",0)) > 0:
		circuit = Variants.spec(_config.track_id,int(_config.variant))
	_config["track_name"] = Book.title(_config.track_id,_config.special) if _config.has("special") else circuit.get("name",_config.track_id)
	var weather_mode := "contract" if _config.has("k17_id") else String(_config.get("mode", "quick"))
	_weather = Weather.new(circuit.get("climate",_config.track_id), weather_mode, _reduced_motion)
	_running = false
	_finished = false
	_briefing_remaining = GRID_BRIEFING_SECONDS
	_countdown = COUNTDOWN_SECONDS
	_last_countdown_number = 3
	_false_start = false
	_false_start_latched = false
	_start_penalty_remaining = 0.0
	_finish_cinematic = false
	_cinematic_elapsed = 0.0
	_camera_mode = String(_config.get("camera_view", "tps"))
	if _camera_mode not in ["tps", "fps"]:
		_camera_mode = "tps"


func _finish_grid() -> void:
	# Only a direct transfer into solo exploration may keep the last pose.
	# Consume the hand-off here so that 'Revenir au camp' always resets it.
	if _roam and _config.has("arrival"):
		var arrival: Vector4 = _config.arrival
		_config.erase("arrival")
		if arrival.is_finite():
			var state := _player as RacerState
			state.frontier.p = Vector2(arrival.x,arrival.y)
			var high := int(_config.get("arrival_deck",-1))
			if high>=0 and high<_chart.lanes.size() and _chart.lanes[high].bounds.has_point(state.frontier.p):
				state.frontier.deck=high
				# Taking over midway does not award a full traversal.
				state.frontier.from_end=0
			_config.erase("arrival_deck")
			state.frontier.constrain(state.vehicle_width)
			state.frontier.yaw = wrapf(arrival.z,-PI,PI)
			state.frontier.motion = state.frontier.yaw
			_elapsed = maxf(0.0,arrival.w)
			if _config.has("crossing"):
				var dock: Dictionary=_config.crossing
				# Vector4 stores single precision. Retain the full race clock for the tide and weather.
				_elapsed=dock.clock
				state.frontier.travelled=maxf(0.0,dock.travelled)
				state.boost_energy=clampf(dock.energy,0,1)
				state.heat=clampf(dock.heat,0,1)
				state.speed=clampf(dock.speed,0,36)
				_weather.advance(_elapsed)
				_config.erase("crossing")
	if _player != null and _config.has("outing"):
		var stage: Dictionary = _config.outing
		var driver := _player as RacerState
		if stage.kind in ["practice","qualify"]:
			_session_clock=TrackSession.new()
			_session_clock.begin(_racers,stage.get("observe",false))
			PitLane.new().install(_track,_config,_profile(),_reduced_motion)
			stage.start=PitLane.BOX
		elif stage.segment:
			driver.distance = float(stage.start)
			driver.lane = 0.0
			driver.speed = 18.0
		elif stage.kind=="shadow":
			driver.distance = (_racers[1] as RacerState).distance - 10.5
			driver.lane = (_racers[1] as RacerState).lane
		_briefing_remaining = 2.8
		_update_racer_visuals(0.0)
	if _player != null:
		var player_state: Dictionary = _player.call(&"snapshot")
		_config["chassis_id"] = String(player_state.get("chassis_id", "biped"))
		if _config.get("mode") == "time_trial":
			_echo = SpecialEcho.new() if _config.has("special") else Echo.new()
			_echo.begin(_config, _profile(), _track_length, player_state)
			_echo.attach(self, player_state, _reduced_motion)
			if not _chart:
				(_track.get_node("GameplayMarkers") as Node3D).visible = false
	# Grid and countdown cameras are external even when FPS is the saved choice.
	_config["camera_active_view"] = "tps"
	_update_grid_camera(2.0)
	_build_feedback()
	_commentary.configure(_profile().get("settings", {}))
	_engineer.configure(_profile())
	_tape = FinishTape.new()
	_tape.config = {
		"track_id": _config.track_id, "mode": _config.get("mode", "quick"),
		"laps": _config.get("laps", 3), "grid_policy": _config.get("grid_policy", "division"),
		"category_chassis_id": _config.get("category_chassis_id", _config.get("chassis_id", "biped")),
		"performance_class_id": _config.get("performance_class_id", "tuned"),
		"drive_damage": _config.drive_damage, "tape_sun": _weather.phase, "route_version": 3 if _shortcut else 2,
		"racer_count": _film_roster.size(), "roster": _film_roster.duplicate(true),
	}
	if _config.has("special"):
		_tape.config["special"] = _config.special
	if _chart and not _chart.fords.is_empty():
		_tape.config["tide_version"] = Frontier.Tide.VERSION
	if _changes: _tape.config["track_changes"] = _changes.history
	if _pits: _tape.config["pit_log"] = _pits.history
	if int(_config.get("variant",0))>0: _tape.config["variant"] = _config.variant
	if _config.has("k17_id"):
		_tape.config["k17_id"] = _config.k17_id
	# Record the grid without altering the first physics tick's context.
	var grid: Array[Dictionary] = []
	for racer in _racers:
		grid.append(racer.call(&"snapshot"))
	_tape.record(0.0, grid)
	if _chart:
		_snapshots.assign(grid)
		_sort_and_rank_snapshots()
	_update_racer_visuals(0.0)
	_set_camera_mode(_camera_mode, false)
	if _hud != null and _hud.has_method(&"configure"):
		_hud.call(&"configure", _config)
	if _chart:
		_guide = Guide.new(_chart,_roam,get_node_or_null("/root/SaveSystem") as SaveSystemService)
		_hud.install_radar(_chart,_roam,_guide.found)
		if _roam or _chart.rush:
			_hud.journal.selected.connect(_select_waypoint)
			if _roam: _hud.journal.trail_changed.connect(_toggle_trail)
		if _roam:
			_guide.nearest((_player as RacerState).frontier.p)
			_guide.fleet.move(_elapsed)
			_territory.show_relays(_guide.found)
	if _roam:
		_tape = null
		_countdown = 0.0
		_briefing_remaining = 0.0
		_running = true
		_apply_player_camera_mode()
		_update_camera(2.0)
		_update_feedback()
		if _config.has("mail"):
			for idx in Array(Guide.Atlas.MAIL[_chart.zone]).size():
				if Guide.Atlas.MAIL[_chart.zone][idx].id==_config.mail:
					_select_waypoint(Guide.Mail.FIRST+idx)
					break
		elif _config.get("escort","")==_chart.zone:
			_select_waypoint(Guide.Escort.FIRST)
		elif _config.get("observation","")==_chart.zone:
			_guide.observe()
			_update_feedback()
		elif _config.get("chapter","")==_chart.zone:
			_select_waypoint(Gates.STORY)
		elif _config.has("visit"):
			_select_waypoint(_config.visit)
	elif _hud != null and _hud.has_method(&"show_race_briefing"):
		if _chart:
			_update_feedback()
		_hud.call(&"show_race_briefing", _config, _grid_preview())


func _process(delta: float) -> void:
	if _track == null or _studio:
		return
	if _finish_cinematic:
		_cinematic_elapsed += delta
		_update_finish_camera(delta)
		return
	if _finished:
		return
	if _paused:
		if _running:
			_update_camera(delta)
		else:
			_update_grid_camera(delta)
		return

	if _briefing_remaining > 0.0:
		_briefing_remaining -= delta
		if _briefing_remaining <= 0.0:
			_set_start_lights(3)
			if _hud != null and _hud.has_method(&"hide_race_briefing"):
				_hud.call(&"hide_race_briefing")
			if _hud != null and _hud.has_method(&"show_countdown"):
				_hud.call(&"show_countdown", 3)
			_audio.play_event("count")
		_update_grid_camera(delta)
		return

	if _countdown > 0.0:
		_detect_false_start()
		_countdown -= delta
		var next_second := clampi(ceili(maxf(0.0, _countdown)), 0, 3)
		if next_second != _last_countdown_number:
			_last_countdown_number = next_second
			_set_start_lights(next_second)
			if _hud != null and _hud.has_method(&"show_countdown"):
				_hud.call(&"show_countdown", next_second)
			_audio.play_event("go" if next_second == 0 else "count")
		if _countdown <= 0.0:
			_running = true
			_apply_player_camera_mode()
			_start_penalty_remaining = FALSE_START_PENALTY_SECONDS if _false_start else 0.0
		if _running:
			_update_camera(delta)
		else:
			_update_grid_camera(delta)
		return

	if _start_penalty_remaining > 0.0:
		_start_penalty_remaining = maxf(0.0, _start_penalty_remaining - delta)

	_accumulator = minf(_accumulator + delta, FIXED_STEP * 8.0)
	while _accumulator >= FIXED_STEP and not _finished:
		_step_simulation(FIXED_STEP)
		_accumulator -= FIXED_STEP
	# In a gate race the last physics tick already includes every contact.
	# In free drive and on circuits, jobs, repairs and items may still have
	# changed a racer. Re-sample those here and share the player reading.
	var grid: Array[Dictionary] = []
	if _chart and not _roam and not _finished: grid=_snapshots
	var sample:=_update_racer_visuals(delta,{},grid)
	_update_camera(delta,false,sample)
	_update_feedback(sample)


func _unhandled_input(event: InputEvent) -> void:
	if _finished or _studio:
		return
	if event.is_action_pressed(&"race_pit") and _pits and _running and not _paused:
		_choose_pit()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"race_pause"):
		_on_hud_pause(not _paused)
		if _hud != null and _hud.has_method(&"show_pause"):
			_hud.call(&"show_pause", _paused)
		get_viewport().set_input_as_handled()
	elif _paused and event.is_action_pressed(&"ui_cancel"):
		_on_hud_pause(false)
		if _hud != null and _hud.has_method(&"show_pause"):
			_hud.call(&"show_pause", false)
		get_viewport().set_input_as_handled()
	elif _chart and (_roam or _chart.rush) and _running and not _paused and event.is_action_pressed(&"race_item"):
		get_viewport().set_input_as_handled()
		_navigate()
	elif event.is_action_pressed(&"race_camera") and not _paused:
		switch_camera_view()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"race_reset") and _running and not _paused and _player != null:
		_try_reset_player()
		get_viewport().set_input_as_handled()


func _choose_pit() -> void:
	if _pits and _running and not _paused and not _finished:
		_pits.cycle(_player as RacerState)


func _step_simulation(delta: float) -> void:
	if _session_clock and _session_clock.paused(delta): return
	if _config.has("k17_id") and _contract == null:
		_contract = K17.new(_config.k17_id)
	_elapsed += delta
	if _weather:
		_weather.advance(_elapsed)
	if _chart:
		_step_frontier(delta)
		return
	_update_marker_cooldowns(delta)
	_update_ai_item_cooldowns(delta)
	var base_context := _race_context()
	_snapshots.clear()

	for racer in _racers:
		var before: Dictionary = racer.call(&"snapshot")
		if bool(before.get("finished", false)) or bool(before.get("dnf", false)) or bool(before.get("eliminated", false)):
			_snapshots.append(before)
			continue
		if _session_clock and _session_clock.depart(racer as RacerState,_elapsed):
			_snapshots.append(racer.call(&"snapshot"))
			continue
		if _pits and _pits.advance(racer as RacerState,_elapsed,delta):
			(racer as RacerState).support.advance(racer as RacerState,delta,{},0.0,0.0,false)
			_snapshots.append(racer.call(&"snapshot"))
			continue
		# The previous grid is read-only and common to all eight racers.
		var context: Dictionary = base_context.duplicate()
		var racer_distance := float(before.get("distance", 0.0))
		var racer_lane := float(before.get("lane", 0.0))
		var lookahead := clampf(18.0 + float(before.get("speed", 0.0)) * 0.82, 18.0, 66.0)
		context["curvature"] = _curvature_at(racer_distance, context)
		context["curvature_ahead"] = _curvature_at(racer_distance + lookahead)
		context["curvature_far"] = _curvature_at(racer_distance + lookahead * 1.75)
		var hazard_sample := _hazard_sample(racer_distance, racer_lane)
		var hazard_ahead := _hazard_sample(racer_distance + lookahead, racer_lane)
		var hazard_far := _hazard_sample(racer_distance + lookahead * 1.75, racer_lane)
		context["hazard_sample"] = hazard_sample
		context["hazard_sample_ahead"] = hazard_ahead
		context["hazard_sample_far"] = hazard_far
		context["hazard"] = String(hazard_sample.get("active_hazard", ""))
		context["hazard_ahead"] = String(hazard_ahead.get("active_hazard", ""))
		context["hazard_far"] = String(hazard_far.get("active_hazard", ""))
		context["hazard_intensity"] = float(hazard_sample.get("intensity", 0.0))
		context["lookahead_distance"] = lookahead
		context["position"] = _rank_in_snapshots(String(before.get("racer_id", "")), Array(base_context.get("racers", [])))
		context["race_progress"] = clampf(racer_distance / maxf(1.0, _track_length * int(_config.get("laps", 3))), 0.0, 1.0)
		context["speed_multiplier"] = _simulation_speed_multiplier(before, float(base_context.get("speed_multiplier", 1.0)))
		if _junction:
			_junction.prepare(context, before)
		if _lines:
			_lines.prepare(context, before)
		if _shortcut:
			_shortcut.prepare(context, before, _elapsed)
		if _changes: _changes.prepare(context,before,_elapsed)
		if racer != _player:
			_service_approach(before, context)
		var controls: Dictionary = _player_controls() if bool(before.get("is_player", false)) else racer.call(&"ai_controls", context)
		if _session_clock: _session_clock.regulate(racer as RacerState,_elapsed,controls)
		var after: Dictionary = racer.call(&"step", delta, controls, context)
		_soil_armor(racer as RacerState, delta, context)
		if _session_clock: _session_clock.sample(racer as RacerState,racer_distance,_elapsed,delta,float(context.speed_multiplier))
		if racer == _player:
			var driver := racer as RacerState
			telemetry.observe(driver,delta)
			if context.has("deflected"):
				telemetry.impact("gate",driver,_elapsed,"",signf(racer_lane))
			elif float(before.armor_ratio)>float(after.armor_ratio) and context.hazard!="":
				telemetry.impact("hazard",driver,_elapsed,"",0.0,float(before.armor_ratio)-float(after.armor_ratio))
		if context.has("shattered") and _tape:
			_tape.config["cut_at"] = _shortcut.opened_at
		if racer == _player and (context.has("shattered") or context.has("deflected")):
			_audio.play_event("impact")
			var mech: RacerVisual = _visuals.get(String(after.racer_id))
			if mech != null:
				mech.notify_impact(0.25 if context.has("shattered") else 0.60, -signf(racer_lane))
		if racer == _player and context.get("charge_fired", false):
			_audio.play_event("shield" if context.get("charge_kind") in ["BOUCLIER", "RÉPARATION"] else "boost")
		# Trigger once on reaching the rail, never on every tick of a scrape.
		var edge := float(after.lane_limit) - 0.001
		if absf(float(before.lane)) < edge and absf(float(after.lane)) >= edge and float(after.speed) > 15.0:
			if racer == _player:
				telemetry.impact("rail",racer as RacerState,_elapsed,"",signf(float(after.lane)))
			var visual: RacerVisual = _visuals.get(String(after.racer_id))
			if visual != null:
				visual.notify_impact(0.52, -signf(float(after.lane)))
		if racer == _player and _echo != null:
			_echo.advance(after)
		_process_marker_contact(racer, after)
		if _contract != null and racer == _player:
			_contract.advance(racer as RacerState, delta, _elapsed, racer_distance, controls)
		if bool(after.get("finished", false)):
			var racer_id := String(after.get("racer_id", ""))
			if not racer_id in _finish_order:
				_finish_order.append(racer_id)
		_snapshots.append(after)

	_resolve_close_contacts()
	_sort_and_rank_snapshots()
	_handle_ai_items()
	_handle_item_input()
	_handle_elimination_mode()
	if _tape:
		_tape.record(_elapsed, _snapshots)
	_check_end_conditions()


func _pose(state: Dictionary) -> Transform3D:
	if _chart and state.has("xz"):
		var pose := _chart.raised(state.xz,state.heading,int(state.get("deck",-1)))
		var lift := float(state.get("lift",0))
		if lift>0.0:
			pose.origin.y += lift
			var weight := smoothstep(0,1.25,lift)
			var dir := Vector2.from_angle(state.heading)
			var pitch := clampf(float(state.vertical)*0.008,-0.13,0.13)
			var level := Basis.looking_at(Vector3(dir.x,pitch,dir.y).normalized())
			pose.basis = pose.basis.slerp(level,weight).orthonormalized()
		return pose
	var road_pose := TrackFactoryType.sample_pose(_track, float(state.distance), float(state.lane))
	if state.has("support"): road_pose.origin += road_pose.basis.y * float(state.support.w)
	return road_pose


func _step_frontier(dt: float) -> void:
	var traffic := _snapshots
	_snapshots=[]
	var grip := _soil_grip * (_weather.grip if _weather else 1.0)
	var tier := GameDatabase.get_difficulty(_config.get("difficulty","pilot"))
	var context := {"elapsed":_elapsed, "grip":grip, "racers":traffic, "race_active":_running}
	for racer: RacerState in _racers:
		if racer.finished or racer.dnf:
			_snapshots.append(racer.snapshot())
			continue
		# A canopy cancels only the weather penalty. Ground, class,
		# loadout and the global storm clock remain unchanged.
		context.grip = lerpf(grip,_soil_grip,_chart.shelter(racer.frontier.p)) if grip<_soil_grip else grip
		var gate := racer.frontier.next
		var pad := racer.frontier.last_pad
		var jumps := racer.frontier.jumps
		var lanes := racer.frontier.used_lanes
		var inputs := _player_controls() if racer.is_player else racer.ai_controls(context)
		context["speed_multiplier"] = 1.0 if racer.is_player else float(tier.get("speed",1)) * 0.94
		if _roam:
			_guide.fleet.assist(racer,inputs)
		var after := racer.step(dt,inputs,context)
		_soil_armor(racer, dt, context)
		if racer.is_player and _echo:
			_echo.advance(after)
		if racer.frontier.landing>0.0 and _visuals.has(racer.racer_id):
			_visuals[racer.racer_id].notify_landing(racer.frontier.landing)
		if racer.is_player and _audio:
			if racer.frontier.hit > 0.0:
				_audio.play_event("impact")
				if _visuals.has("player"):
					_visuals["player"].notify_impact(racer.frontier.hit,1.0)
			elif after.used_lanes!=lanes:
				_audio.play_event("capacitor")
			elif after.jumps>jumps:
				_audio.play_event("launch")
			elif racer.frontier.landing>0.0:
				_audio.play_event("land")
			elif after.pad > pad or (after.gate>gate and _chart.forks.has(gate) and (int(after.choices) & Frontier.fork_bit(gate))):
				_audio.play_event("capacitor")
			elif after.gate > gate and not after.finished:
				_audio.play_event("signal" if _chart.rush else "gate")
		if racer.finished and not racer.racer_id in _finish_order:
			_finish_order.append(racer.racer_id)
		_snapshots.append(after)
	if _roam:
		_guide.advance_wind(_player as RacerState,dt)
		if _guide.weather.event!="" and _audio: _audio.play_event(_guide.weather.event)
		var dispatch := _guide.mail
		dispatch.advance(_player as RacerState,dt)
		var fleet := _guide.fleet
		fleet.advance(_player as RacerState,_elapsed,dt)
		if fleet.event!="" and _audio:
			_audio.play_event(fleet.event)
		if dispatch.event!="" and _audio:
			_audio.play_event(dispatch.event)
		return
	if _frontier_contacts(dt):
		_refresh_snapshots_from_racers()
	_sort_and_rank_snapshots()
	if _tape:
		_tape.record(_elapsed,_snapshots)
	_check_end_conditions()


func _frontier_contacts(dt: float) -> bool:
	_update_contact_cooldowns(dt)
	var changed := false
	for i in _racers.size():
		var a := _racers[i] as RacerState
		if a.finished or a.dnf:
			continue
		for j in range(i+1,_racers.size()):
			var b := _racers[j] as RacerState
			if b.finished or b.dnf:
				continue
			var offset := b.frontier.p - a.frontier.p
			var width := (a.vehicle_width+b.vehicle_width)*0.45
			if offset.length_squared() >= width*width:
				continue
			var delta_y := a.frontier.clearance()-b.frontier.clearance()
			if delta_y >= b.vehicle_height or -delta_y >= a.vehicle_height:
				continue
			var normal := offset.normalized() if not offset.is_zero_approx() else Vector2.RIGHT
			var ratio := a.mass/(a.mass+b.mass)
			var shove := normal*(width-offset.length())
			a.frontier.p -= shove*(1.0-ratio)
			b.frontier.p += shove*ratio
			a.frontier.constrain(a.vehicle_width)
			b.frontier.constrain(b.vehicle_width)
			changed = true
			var pair := _contact_pair_key(a.racer_id,b.racer_id)
			if _contact_cooldowns.has(pair):
				continue
			var rel := Vector2.from_angle(a.frontier.motion)*a.speed-Vector2.from_angle(b.frontier.motion)*b.speed
			var approach := maxf(0.0,rel.dot(normal))
			if approach < 2:
				continue
			if a.frontier.flight>=0: a.frontier.clean = false
			if b.frontier.flight>=0: b.frontier.clean = false
			a.speed = maxf(0,a.speed-minf(approach*(1-ratio),a.speed*0.26))
			b.speed = maxf(0,b.speed-minf(approach*ratio,b.speed*0.26))
			_contact_cooldowns[pair] = 0.38
			if _audio and (a.is_player or b.is_player) and approach > 9:
				_audio.play_event("impact")
			for unit: RacerState in [a,b]:
				if _visuals.has(unit.racer_id):
					_visuals[unit.racer_id].notify_impact(clampf(approach/28,0.12,0.86),-1 if unit == a else 1)
	return changed


## Return throttle and steering together so the countdown sees the same inputs.
func _pod_levers() -> Vector2:
	if _config.get("category_chassis_id",_config.get("chassis_id")) != "tracked" or not InputMap.has_action(&"pod_left_thrust"):
		return Vector2.ZERO
	var left := maxf(Input.get_action_strength(&"pod_left_thrust"), _mobile_control_strengths.get(&"pod_left_thrust",0.0))
	var right := maxf(Input.get_action_strength(&"pod_right_thrust"), _mobile_control_strengths.get(&"pod_right_thrust",0.0))
	return Vector2((left + right) * 0.5, left - right)


func _player_controls() -> Dictionary:
	var left := maxf(Input.get_action_strength(&"race_left"), float(_mobile_control_strengths.get(&"race_left", 0.0)))
	var right := maxf(Input.get_action_strength(&"race_right"), float(_mobile_control_strengths.get(&"race_right", 0.0)))
	var steer := right - left
	var controls := {
		"throttle": maxf(Input.get_action_strength(&"race_accelerate"), float(_mobile_control_strengths.get(&"race_accelerate", 0.0))),
		"brake": maxf(Input.get_action_strength(&"race_brake"), float(_mobile_control_strengths.get(&"race_brake", 0.0))),
		"steer": clampf(steer, -1.0, 1.0),
		"drift": Input.is_action_pressed(&"race_drift") or float(_mobile_control_strengths.get(&"race_drift", 0.0)) > 0.5,
		"boost": Input.is_action_pressed(&"race_boost") or float(_mobile_control_strengths.get(&"race_boost", 0.0)) > 0.5,
	}
	var levers := _pod_levers()
	if levers.x > 0.0:
		controls.throttle = levers.x
		controls.steer = levers.y
	if _start_penalty_remaining > 0.0:
		controls["throttle"] = 0.0
		controls["boost"] = false
	return controls


func _detect_false_start() -> void:
	if _session_clock: return
	if _false_start_latched or _briefing_remaining > 0.0:
		return
	var throttle := maxf(Input.get_action_strength(&"race_accelerate"), float(_mobile_control_strengths.get(&"race_accelerate", 0.0)))
	var boost := Input.is_action_pressed(&"race_boost") or float(_mobile_control_strengths.get(&"race_boost", 0.0)) > 0.5
	if maxf(throttle, _pod_levers().x) < 0.12 and not boost:
		return
	_false_start = true
	_false_start_latched = true
	if _hud != null and _hud.has_method(&"show_false_start"):
		_hud.call(&"show_false_start", FALSE_START_PENALTY_SECONDS)
	_audio.play_event("impact")


func start_phase() -> String:
	if _finish_cinematic:
		return "finish"
	if _briefing_remaining > 0.0:
		return "briefing"
	if _countdown > 0.0:
		return "countdown"
	return "racing" if _running else "stopped"


func has_false_start() -> bool:
	return _false_start


func start_penalty_remaining() -> float:
	return _start_penalty_remaining


func _handle_item_input() -> void:
	var physical_pressed := Input.is_action_pressed(&"race_item")
	var pressed := physical_pressed or _mobile_item_pending
	if pressed and not _item_was_pressed and _player != null and not (_pits and _pits.busy(_player as RacerState)):
		var item_id := String(_player.call(&"use_item"))
		if not item_id.is_empty():
			_apply_item(_player, item_id)
	_mobile_item_pending = false
	_item_was_pressed = physical_pressed


## AI item decisions are evaluated on the fixed simulation clock. Racers keep
## an item until its tactical condition is met, so render framerate never
## changes consumption order and dense pickup sections cannot cause spam.
func _handle_ai_items() -> void:
	for racer: RefCounted in _racers:
		if racer == _player or (_pits and _pits.busy(racer as RacerState)):
			continue
		var state: Dictionary = racer.call(&"snapshot")
		if not _is_active_racer_state(state):
			continue
		var racer_id := String(state.get("racer_id", ""))
		if float(_ai_item_cooldowns.get(racer_id, 0.0)) > 0.0:
			continue
		var item_id := String(state.get("item", ""))
		if item_id.is_empty():
			continue
		if not _should_ai_use_item(racer, state, item_id):
			_ai_item_cooldowns[racer_id] = AI_ITEM_REEVALUATE_INTERVAL
			continue
		var used_item := String(racer.call(&"use_item"))
		if used_item.is_empty():
			continue
		_apply_item(racer, used_item)
		_ai_item_cooldowns[racer_id] = AI_ITEM_REUSE_DELAY


func _should_ai_use_item(source: RefCounted, state: Dictionary, item_id: String) -> bool:
	var armor_ratio := float(state.get("armor_ratio", 1.0))
	var speed_ratio := float(state.get("speed_ratio", 0.0))
	var distance := float(state.get("distance", 0.0))
	var lane := float(state.get("lane", 0.0))
	var rank := _rank_for_racer(String(state.get("racer_id", "")))
	var ai_style := String(state.get("ai_trait", "adaptive"))
	var aggression := clampf(float(state.get("ai_aggression", 0.50)), 0.0, 1.0)
	var progress := clampf(distance / maxf(1.0, _track_length * int(_config.get("laps", 3))), 0.0, 1.0)
	var gap_ahead := _nearest_racer_gap(source, 1, 108.0)
	var gap_behind := _nearest_racer_gap(source, -1, 28.0)
	var nearby_count := _nearby_racer_count(source, 24.0)
	match item_id:
		"repair":
			var power: Vector2 = state.get("drive_output", Vector2.ONE)
			if minf(power.x, power.y) < (0.78 if ai_style == "defensive" else 0.64):
				return true
			var repair_threshold := 0.74 if ai_style == "defensive" else 0.62
			if ai_style in ["aggressive", "rammer"]:
				repair_threshold = 0.54
			if progress > 0.88 and rank <= 2:
				repair_threshold -= 0.08
			return armor_ratio <= repair_threshold
		"shield":
			var threatened := gap_ahead <= 22.0 or gap_behind <= (26.0 if rank == 1 else 20.0)
			var shield_threshold := 0.92 if ai_style == "defensive" else 0.80
			return not bool(state.get("shielded", false)) and armor_ratio <= shield_threshold and (threatened or armor_ratio <= 0.46)
		"overdrive":
			var lookahead := clampf(20.0 + float(state.get("speed", 0.0)) * 0.72, 20.0, 58.0)
			var on_straight := absf(_curvature_at(distance)) <= STRAIGHT_CURVATURE_LIMIT and absf(_curvature_at(distance + lookahead)) <= STRAIGHT_CURVATURE_LIMIT * 1.25
			var safe_sector := _hazard_at(distance + lookahead, lane).is_empty()
			var needs_energy := float(state.get("boost_energy", 0.0)) <= 0.72
			var tactical_window := needs_energy or rank > 1 or progress > 0.90
			return on_straight and safe_sector and speed_ratio >= 0.45 and float(state.get("heat_ratio", 0.0)) < (0.82 + aggression * 0.07) and tactical_window
		"emp", "shockwave":
			# Chasers attack a nearby racer ahead; leaders only fire defensively
			# against a close pursuer or when the pack is clustered.
			var attack_reach := 18.0 + aggression * 10.0
			return nearby_count >= (2 if aggression < 0.70 else 1) or (rank > 1 and gap_ahead <= attack_reach) or (rank == 1 and gap_behind <= 10.0 + aggression * 6.0)
		"mine":
			var mine_reach := 14.0 + aggression * 7.0
			return gap_behind <= mine_reach and (rank <= 4 or progress > 0.72)
		"ion":
			return rank > 1 and gap_ahead <= 58.0 + aggression * 18.0
		"rail":
			return rank > 1 and gap_ahead <= 88.0 + aggression * 20.0 and (speed_ratio > 0.38 or progress > 0.82)
		_:
			return false


func _rank_for_racer(racer_id: String) -> int:
	for index in range(_snapshots.size()):
		if String(_snapshots[index].get("racer_id", "")) == racer_id:
			return index + 1
	return maxi(1, _racers.size())


func _nearest_racer_gap(source: RefCounted, direction: int, reach: float) -> float:
	var source_state: Dictionary = source.call(&"snapshot")
	var source_distance := float(source_state.get("distance", 0.0))
	var best_gap := INF
	for target: RefCounted in _racers:
		if target == source or (_pits and _pits.busy(target as RacerState)):
			continue
		var state: Dictionary = target.call(&"snapshot")
		if not _is_active_racer_state(state) or (_junction and _junction.separated(source_state, state)):
			continue
		var signed_gap := float(state.get("distance", 0.0)) - source_distance
		if direction > 0 and signed_gap <= 0.0:
			continue
		if direction < 0 and signed_gap >= 0.0:
			continue
		var gap := absf(signed_gap)
		if gap <= reach and gap < best_gap:
			best_gap = gap
	return best_gap


func _nearby_racer_count(source: RefCounted, reach: float) -> int:
	var source_state: Dictionary = source.call(&"snapshot")
	var source_distance := float(source_state.get("distance", 0.0))
	var count := 0
	for target: RefCounted in _racers:
		if target == source or (_pits and _pits.busy(target as RacerState)):
			continue
		var state: Dictionary = target.call(&"snapshot")
		if _junction and _junction.separated(source_state, state):
			continue
		if _is_active_racer_state(state) and absf(float(state.get("distance", 0.0)) - source_distance) <= reach:
			count += 1
	return count


func _is_active_racer_state(state: Dictionary) -> bool:
	return not bool(state.get("finished", false)) and not bool(state.get("dnf", false)) and not bool(state.get("eliminated", false))


func _apply_item(source: RefCounted, item_id: String) -> void:
	var source_state: Dictionary = source.call(&"snapshot")
	var source_distance := float(source_state.get("distance", 0.0))
	var source_lane := float(source_state.get("lane", 0.0))
	match item_id:
		"repair":
			if source == _player:
				_audio.play_event("repair")
			return
		"shield", "overdrive":
			pass # Timed defensive/mobility effects are activated inside RacerState.use_item().
		"emp", "shockwave":
			for target in _racers:
				if target == source or (_pits and _pits.busy(target as RacerState)):
					continue
				var state: Dictionary = target.call(&"snapshot")
				if _junction and _junction.separated(source_state, state):
					continue
				if _is_active_racer_state(state) and absf(float(state.get("distance", 0.0)) - source_distance) < 24.0:
					var shove := signf(float(state.get("lane", 0.0)) - source_lane) * 0.35
					target.call(&"apply_hit", _item_damage(10.0 if item_id == "emp" else 16.0), shove, false, item_id != "emp")
					_signal_hit(state, shove, 0.56)
					if item_id == "emp":
						# EMP combines light impact damage with its authored control debuff.
						target.call(&"apply_emp", 1.8)
		"mine":
			var target := _nearest_racer_behind(source, 18.0)
			if target != null:
				var state: Dictionary = target.call(&"snapshot")
				var shove := _weapon_impulse(state, source_lane, 0.48)
				if bool(target.call(&"apply_ground_mine", _item_damage(18.0), shove)):
					_signal_hit(state, shove, 0.68)
		"ion", "rail":
			var target := _nearest_racer(source, true, 72.0 if item_id == "ion" else 108.0)
			if target != null:
				var state: Dictionary = target.call(&"snapshot")
				var shove := _weapon_impulse(state, source_lane, 0.24)
				target.call(&"apply_hit", _item_damage(20.0 if item_id == "ion" else 25.0), shove)
				_signal_hit(state, shove, 0.85)
	_audio.play_event(item_id if item_id in ["emp", "shield", "boost"] else "impact")


func _item_damage(base: float) -> float:
	# In mechanical races a hit also costs thrust. Give a packed grid a chance
	# to reach the next workshop without softening steering kicks or EMP time.
	return base * 0.30 if _config.get("drive_damage", false) else base


func _weapon_impulse(target: Dictionary, source_lane: float, magnitude: float) -> float:
	if not _config.get("drive_damage", false):
		return magnitude
	return signf(float(target.lane) - source_lane) * magnitude


func _signal_hit(state: Dictionary, impulse: float, severity: float) -> void:
	if state.get("is_player",false) and _player is RacerState:
		telemetry.impact("weapon",_player as RacerState,_elapsed,"",-signf(impulse))
	var visual: RacerVisual = _visuals.get(String(state.racer_id))
	if visual != null:
		visual.notify_impact(severity * (0.15 if state.shielded else 1.0), signf(impulse))


func _nearest_racer(source: RefCounted, forward: bool, reach: float) -> RefCounted:
	var source_state: Dictionary = source.call(&"snapshot")
	var source_distance := float(source_state.get("distance", 0.0))
	var best: RefCounted
	var best_gap := INF
	for target in _racers:
		if target == source or (_pits and _pits.busy(target as RacerState)):
			continue
		var state: Dictionary = target.call(&"snapshot")
		if _junction and _junction.separated(source_state, state):
			continue
		if not _is_active_racer_state(state):
			continue
		var gap := float(state.get("distance", 0.0)) - source_distance
		if forward and gap < 0.0:
			continue
		if not forward:
			gap = absf(gap)
		if gap <= reach and gap < best_gap:
			best_gap = gap
			best = target
	return best


func _nearest_racer_behind(source: RefCounted, reach: float) -> RefCounted:
	var source_state: Dictionary = source.call(&"snapshot")
	var source_distance := float(source_state.get("distance", 0.0))
	var best: RefCounted
	var best_gap := INF
	for target: RefCounted in _racers:
		if target == source or (_pits and _pits.busy(target as RacerState)):
			continue
		var state: Dictionary = target.call(&"snapshot")
		if not _is_active_racer_state(state) or (_junction and _junction.separated(source_state, state)):
			continue
		var signed_gap := float(state.get("distance", 0.0)) - source_distance
		if signed_gap >= 0.0:
			continue
		var gap := absf(signed_gap)
		if gap <= reach and gap < best_gap:
			best_gap = gap
			best = target
	return best


func _service_approach(state: Dictionary, context: Dictionary) -> void:
	if _workshops.is_empty():
		return
	var available: Vector2 = state.drive_output
	if minf(available.x, available.y) > 0.96:
		return
	for pad in _workshops:
		var gap := fposmod(float(pad.progress) - float(state.distance), _track_length)
		if gap <= 95.0:
			context["service_lane"] = pad.lane
			context["service_distance"] = gap
			return


# A fixed shuffle per driver avoids metre rounding locking a pack into one
# weapon when the spacing between gates is a multiple of the item count.
# Only a successful pickup advances the bag, never a full inventory.
func _collect_cell(racer: RacerState) -> bool:
	if not racer.item.is_empty():
		return false
	var key := racer.racer_id
	if not _pickup_bags.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([_config.get("seed",0),_config.get("track_id",""),key])
		_pickup_bags[key] = {"rng":rng,"pool":[],"previous":""}
	var bag: Dictionary = _pickup_bags[key]
	var pool: Array = bag.pool
	if pool.is_empty():
		var rng: RandomNumberGenerator = bag.rng
		for option in GameDatabase.ITEMS:
			pool.append(option.id)
		for i in range(pool.size()-1,0,-1):
			var j := rng.randi_range(0,i)
			var tmp: String = pool[i]
			pool[i] = pool[j]
			pool[j] = tmp
		if pool.size()>1 and pool.back()==bag.previous:
			pool.push_front(pool.pop_back())
	if not racer.grant_item(pool.back()):
		return false
	bag.previous = pool.pop_back()
	return true


func _process_marker_contact(racer: RefCounted, snapshot: Dictionary) -> void:
	if _echo != null or (not bool(_config.get("items_enabled", true)) and _workshops.is_empty()):
		return
	var distance := float(snapshot.get("distance", 0.0))
	var lap_distance := fposmod(distance, _track_length)
	var lane := float(snapshot.get("lane", 0.0))
	for marker: Dictionary in TrackFactoryType.gameplay_markers(_track):
		var longitudinal := absf(float(marker.get("progress", 0.0)) - lap_distance)
		longitudinal = minf(longitudinal, _track_length - longitudinal)
		if longitudinal > RepairStrip.HALF_LENGTH:
			continue
		var service := String(marker.kind) == "repair"
		if not service and (longitudinal > 2.8 or not _config.get("items_enabled", true)):
			continue
		if absf(float(marker.get("lane", 0.0)) - lane) > (RepairStrip.HALF_LANE if service else 0.28):
			continue
		var key := "%s:%s" % [snapshot.racer_id, marker.id]
		if _marker_cooldowns.has(key):
			continue
		_marker_cooldowns[key] = 2.4
		if service:
			if _contract != null and racer == _player:
				_contract.scan(marker.lane)
			if bool(racer.call(&"service_drive")) and racer == _player:
				_audio.play_event("repair")
		elif String(marker.get("kind", "pickup")) == "pickup":
			var racer_id := String(snapshot.get("racer_id", "0"))
			var granted := _collect_cell(racer as RacerState)
			if granted and racer == _player:
				_audio.play_event("pickup")
			elif granted:
				# Stable ID staggering avoids a whole pack firing on the same tick.
				var stagger := AI_ITEM_PICKUP_DELAY + float(posmod(racer_id.hash(), 4)) * 0.05
				_ai_item_cooldowns[racer_id] = maxf(stagger,_ai_item_cooldowns.get(racer_id,0.0))
		else:
			# Dedicated reactor recharge: a pad never consumes the held item.
			var activated := bool(racer.call(&"apply_boost_pad"))
			if racer == _player and activated:
				_audio.play_event("boost")


func _resolve_close_contacts() -> void:
	_sync_collision_transforms()
	_update_contact_cooldowns(FIXED_STEP)
	var contact_applied := false
	for first_index in range(_racers.size()):
		var first := _racers[first_index] as RacerState
		if first.finished or first.dnf or first.eliminated:
			continue
		var first_visual: RacerVisual = _visuals.get(first.racer_id)
		if first_visual == null:
			continue
		# All hits on this body use the same incoming speed. Avoid building
		# full telemetry dictionaries for all 28 pair checks at 120 Hz.
		var incoming_speed := first.speed
		for second_index in range(first_index + 1, _racers.size()):
			var second := _racers[second_index] as RacerState
			if second.finished or second.dnf or second.eliminated:
				continue
			if _pits and (_pits.busy(first) or _pits.busy(second)): continue
			if _session_clock and (_session_clock.launching(first.racer_id,_elapsed) or _session_clock.launching(second.racer_id,_elapsed)): continue
			var pair_key := _contact_pair_key(first.racer_id, second.racer_id)
			if float(_contact_cooldowns.get(pair_key, 0.0)) > 0.0:
				continue
			var second_visual: RacerVisual = _visuals.get(second.racer_id)
			if second_visual == null:
				continue
			var contact := RaceCollisionSystemType.contact_between(first_visual, second_visual)
			if not bool(contact.get("colliding", false)):
				continue

			var middle_distance := (first.distance + second.distance) * 0.5
			var track_pose := TrackFactoryType.sample_pose(_track, middle_distance)
			var side_axis := track_pose.basis.x.normalized()
			var normal: Vector3 = contact.get("normal", side_axis)
			var side_projection := normal.dot(side_axis)
			var first_direction := -signf(side_projection)
			if is_zero_approx(first_direction):
				first_direction = -1.0 if first.lane <= second.lane else 1.0
			var penetration := clampf(float(contact.get("penetration", 0.0)), 0.0, 4.0)
			var relative_speed := absf(incoming_speed - second.speed)
			var base_damage := clampf(0.22 + relative_speed * 0.025 + penetration * 0.14, 0.22, 2.2)
			var shove := clampf(0.16 + penetration * 0.08, 0.16, 0.48)
			var first_strength := first.contact_damage_multiplier()
			var second_strength := second.contact_damage_multiplier()
			first.apply_hit(base_damage * second_strength, first_direction * shove * second_strength, true)
			second.apply_hit(base_damage * first_strength, -first_direction * shove * first_strength, true)
			if _changes: _changes.contact(first,second,_elapsed,base_damage)
			if _session_clock: _session_clock.incident(_elapsed,first.distance,base_damage)
			if first==_player or second==_player:
				var guest := second if first==_player else first
				var side := -first_direction if first==_player else first_direction
				telemetry.impact("traffic",_player as RacerState,_elapsed,guest.racer_id,side)
			first_visual.notify_impact(clampf(base_damage / 2.2, 0.18, 1.0), first_direction)
			second_visual.notify_impact(clampf(base_damage / 2.2, 0.18, 1.0), -first_direction)
			_contact_cooldowns[pair_key] = 0.10
			contact_applied = true
	if contact_applied:
		_refresh_snapshots_from_racers()


func _sync_collision_transforms() -> void:
	if _track == null:
		return
	for racer: RacerState in _racers:
		var visual: RacerVisual = _visuals.get(racer.racer_id)
		if visual == null:
			continue
		visual.transform = TrackFactoryType.sample_pose(_track, racer.distance, racer.lane)
		if racer.support.pose.w>0.0: visual.translate_object_local(Vector3.UP*racer.support.pose.w)
		visual.force_update_transform()


func _refresh_snapshots_from_racers() -> void:
	_snapshots.clear()
	for racer: RefCounted in _racers:
		_snapshots.append(racer.call(&"snapshot"))


func _update_contact_cooldowns(delta: float) -> void:
	for key: String in _contact_cooldowns.keys():
		var remaining := maxf(0.0, float(_contact_cooldowns.get(key, 0.0)) - delta)
		if remaining <= 0.0:
			_contact_cooldowns.erase(key)
		else:
			_contact_cooldowns[key] = remaining


func _contact_pair_key(first_id: String, second_id: String) -> String:
	var ids: Array[String] = [first_id, second_id]
	ids.sort()
	return "%s|%s" % [ids[0], ids[1]]



func _sort_and_rank_snapshots() -> void:
	_snapshots.sort_custom(Callable(self, "_classification_precedes"))
	for index in range(_snapshots.size()):
		_snapshots[index]["position"] = index + 1


func _classification_precedes(a: Dictionary, b: Dictionary) -> bool:
	var a_id := String(a.get("racer_id", ""))
	var b_id := String(b.get("racer_id", ""))
	var a_ineligible := bool(a.get("dnf", false)) or bool(a.get("eliminated", false))
	var b_ineligible := bool(b.get("dnf", false)) or bool(b.get("eliminated", false))
	if a_ineligible != b_ineligible:
		return not a_ineligible
	var a_distance := float(a.get("distance", 0.0))
	var b_distance := float(b.get("distance", 0.0))
	if a_ineligible:
		if not is_equal_approx(a_distance, b_distance):
			return a_distance > b_distance
		return a_id.naturalnocasecmp_to(b_id) < 0

	var a_finish_index := _finish_order.find(a_id)
	var b_finish_index := _finish_order.find(b_id)
	var a_finished := a_finish_index >= 0 or bool(a.get("finished", false))
	var b_finished := b_finish_index >= 0 or bool(b.get("finished", false))
	if a_finished != b_finished:
		return a_finished
	if a_finished:
		if a_finish_index >= 0 and b_finish_index >= 0 and a_finish_index != b_finish_index:
			return a_finish_index < b_finish_index
		if (a_finish_index >= 0) != (b_finish_index >= 0):
			return a_finish_index >= 0
		var a_finish_time := maxf(0.0, float(a.get("finish_time", a.get("elapsed", 0.0))))
		var b_finish_time := maxf(0.0, float(b.get("finish_time", b.get("elapsed", 0.0))))
		if a_finish_time > 0.0 and b_finish_time > 0.0 and not is_equal_approx(a_finish_time, b_finish_time):
			return a_finish_time < b_finish_time
		if (a_finish_time > 0.0) != (b_finish_time > 0.0):
			return a_finish_time > 0.0
	if not is_equal_approx(a_distance, b_distance):
		return a_distance > b_distance
	if _chart and a_distance <= 0.0 and b_distance <= 0.0 and a.has("xz") and b.has("xz"):
		var first := _chart.route[1]
		return Vector2(a.xz).distance_squared_to(first)<Vector2(b.xz).distance_squared_to(first)
	return a_id.naturalnocasecmp_to(b_id) < 0


func _handle_elimination_mode() -> void:
	if String(_config.get("mode", "quick")) != "elimination" or _elapsed < _next_elimination:
		return
	_next_elimination += float(_config.get("elimination_interval", ELIMINATION_INTERVAL))
	var candidates: Array = []
	for racer in _racers:
		var state: Dictionary = racer.call(&"snapshot")
		if not bool(state.get("eliminated", false)) and not bool(state.get("finished", false)) and not bool(state.get("dnf", false)):
			candidates.append(racer)
	if candidates.size() <= 1:
		return
	candidates.sort_custom(func(a: RefCounted, b: RefCounted) -> bool: return float(a.call(&"race_distance")) < float(b.call(&"race_distance")))
	var eliminated: RefCounted = candidates[0]
	eliminated.call(&"eliminate", "last_at_gate")
	if eliminated == _player:
		_audio.play_event("impact")


func _check_end_conditions() -> void:
	if _player == null:
		return
	var driver:=_player as RacerState
	if _session_clock:
		if _session_clock.done(_elapsed): _finish_race(driver.snapshot())
		return
	if _config.has("outing") and _config.outing.segment and driver.distance>=float(_config.outing.end):
		_finish_race(driver.snapshot())
		return
	var active_count := 0
	if _config.get("mode") == "elimination":
		for racer: RacerState in _racers:
			if not racer.eliminated and not racer.dnf and not racer.finished:
				active_count += 1
	if _config.get("mode","quick") == "elimination" and active_count<=1 and not driver.eliminated:
		var winner:=driver.snapshot()
		winner["finished"] = true
		_finish_race(winner)
	elif driver.finished or driver.dnf or driver.eliminated:
		_finish_race(driver.snapshot())
	elif _elapsed >= float(_config.get("time_limit", MAX_RACE_SECONDS)):
		_player.call(&"mark_dnf", "timeout")
		_finish_race(_player.call(&"snapshot"))


## Freezes an official classification when the player's session ends. Racers
## still on track are classified by their live order without being mislabeled
## as finish-line crossers; DNF and eliminated entries remain ineligible.
func _prepare_official_classification(player_state: Dictionary) -> void:
	var player_finished := bool(player_state.get("finished", false)) \
		and not bool(player_state.get("dnf", false)) \
		and not bool(player_state.get("eliminated", false))
	var player_finish_time := maxf(0.0, float(player_state.get("finish_time", 0.0)))
	if player_finished and player_finish_time <= 0.0:
		player_finish_time = _elapsed
	for index in range(_snapshots.size()):
		var entry: Dictionary = _snapshots[index]
		if not bool(entry.get("is_player", false)) and String(entry.get("racer_id", "")) != "player":
			continue
		entry["finished"] = player_finished
		entry["dnf"] = bool(player_state.get("dnf", false)) or bool(player_state.get("eliminated", false))
		entry["eliminated"] = bool(player_state.get("eliminated", false))
		entry["reason"] = String(player_state.get("reason", entry.get("reason", "")))
		entry["finish_time"] = player_finish_time
		_snapshots[index] = entry
		var racer_id := String(entry.get("racer_id", "player"))
		if player_finished and not racer_id in _finish_order:
			_finish_order.append(racer_id)
		break
	_sort_and_rank_snapshots()
	var allow_podium := String(_config.get("mode", "quick")) != "time_trial"
	for index in range(_snapshots.size()):
		var entry: Dictionary = _snapshots[index]
		entry["classified"] = allow_podium and not bool(entry.get("dnf", false)) and not bool(entry.get("eliminated", false))
		_snapshots[index] = entry
	_decorate_classification()


func _decorate_classification() -> void:
	if _snapshots.is_empty():
		return
	var leader_index := -1
	var leader_distance := 0.0
	var leader_finish_time := 0.0
	for index in range(_snapshots.size()):
		var candidate: Dictionary = _snapshots[index]
		if bool(candidate.get("dnf", false)) or bool(candidate.get("eliminated", false)):
			continue
		leader_index = index
		leader_distance = float(candidate.get("distance", 0.0))
		leader_finish_time = maxf(0.0, float(candidate.get("finish_time", 0.0)))
		if leader_finish_time <= 0.0:
			leader_finish_time = maxf(0.0, float(candidate.get("elapsed", 0.0)))
		break
	for index in range(_snapshots.size()):
		var entry: Dictionary = _snapshots[index]
		var finish_time := maxf(0.0, float(entry.get("finish_time", 0.0)))
		if finish_time <= 0.0:
			finish_time = maxf(0.0, float(entry.get("elapsed", 0.0)))
		entry["position"] = index + 1
		entry["finish_time"] = finish_time
		entry["elapsed"] = finish_time
		var delta_text := ""
		if bool(entry.get("eliminated", false)):
			delta_text = "ÉLIMINÉ"
		elif bool(entry.get("dnf", false)):
			delta_text = "DNF"
		elif index == leader_index:
			delta_text = "—" if leader_finish_time > 0.0 else "LEADER"
		elif finish_time > 0.0 and leader_finish_time > 0.0:
			delta_text = "+%.3f s" % maxf(0.0, finish_time - leader_finish_time)
		elif leader_index >= 0:
			delta_text = "+%.0f m" % maxf(0.0, leader_distance - float(entry.get("distance", 0.0)))
		entry["delta"] = delta_text
		entry["gap"] = delta_text
		_snapshots[index] = entry


func _finish_race(player_state: Dictionary) -> void:
	if _finished:
		return
	_finished = true
	if _config.has("outing"):
		_running = false
		_release_mobile_controls()
		var result_card := telemetry.outcome(_player as RacerState,_config.outing,_elapsed,_player_position())
		if _session_clock: _session_clock.report(result_card)
		# Never call complete_race or overwrite the user's TV film for free trials.
		race_finished.emit({"outing":_config.outing,"report":result_card})
		return
	if _tape:
		_tape.record(_elapsed, _snapshots, true)
		if not _tape.clock.is_empty():
			for id: String in _visuals:
				var track := _visuals[id].impact_rig.residue.finish_track(_tape.clock[-1])
				if not track.is_empty():
					_tape.coats[id] = track
	if _atmosphere != null:
		_atmosphere.hide()
	if _audio:
		_audio.weather_level = 0.0
		_audio.thunder = 0.0
	if _echo != null and _echo.visual != null:
		_echo.visual.hide()
	_running = false
	_finish_cinematic = true
	_cinematic_elapsed = 0.0
	_release_mobile_controls()
	_prepare_official_classification(player_state)
	var result := player_state.duplicate(true)
	if not _chart:
		result["debrief"] = telemetry.logbook(_player as RacerState,_config,_elapsed,_track_length)
		result["disputes"] = telemetry.disputes.duplicate()
	if _pits:
		result["pit_stops"]=_pits.stops
		result["pit_seconds"]=_pits.seconds
	if _contract != null:
		result["k17_report"] = _contract.report()
	var run := (_player as RacerState).convoy
	if run:
		result["convoy_hits"] = run.hits
		result["convoy_gates"] = run.gates
	if _config.get("drive_damage", false):
		var driver := _player as RacerState
		result["drive_peak_loss"] = driver.drive.peak_loss
		result["drive_repairs"] = driver.drive.repairs
	result["position"] = _player_position()
	result["elapsed"] = _elapsed
	result["track_id"] = String(_config.get("track_id", "foundry"))
	result["mode"] = String(_config.get("mode", "quick"))
	result["finished"] = bool(player_state.get("finished", false)) \
		and not bool(player_state.get("dnf", false)) \
		and not bool(player_state.get("eliminated", false))
	result["dnf"] = not bool(result["finished"])
	result["record_valid"] = bool(result["finished"])
	if _echo != null and result.finished:
		result["echo"] = _echo.finish()
	result["classification"] = _snapshots.duplicate(true)
	var session := get_node_or_null("/root/GameSession")
	if session != null and session.has_method(&"complete_race"):
		var normalized: Variant = session.call(&"complete_race", result)
		if normalized is Dictionary:
			result = normalized
	# Cosmetics stay outside official scores and the championship save.
	for row: Dictionary in result.get("classification", []):
		row["appearance"] = _appearances.get(row.get("racer_id", ""), {})
	result["ruleset_id"] = String(_config.get("ruleset_id", "division_locked"))
	result["performance_class_id"] = String(_config.get("performance_class_id", "tuned"))
	_audio.play_event("finish" if bool(result.get("finished", false)) else "impact")
	if _contract == null:
		_commentary.finish(result)
	if _hud != null and _hud.has_method(&"show_finish"):
		_hud.call(&"show_finish", result)
	await get_tree().create_timer(FINISH_BROADCAST_SECONDS, true, false, true).timeout
	_finish_cinematic = false
	race_finished.emit(result)


func _player_position() -> int:
	for index in range(_snapshots.size()):
		if bool(_snapshots[index].get("is_player", false)):
			return index + 1
	return maxi(1, _racers.size())


func _race_context() -> Dictionary:
	var difficulty := GameDatabase.get_difficulty(String(_config.get("difficulty", "pilot")))
	return {
		"elapsed": _elapsed,
		"race_active": _running,
		"grip": _track_grip() * (_weather.grip if _weather else 1.0),
		"curvature": 0.0,
		"hazard": "",
		"speed_multiplier": float(difficulty.get("speed", 1.0)),
		"difficulty_skill": float(difficulty.get("skill", 0.69)),
		"difficulty_aggression": float(difficulty.get("aggression", 0.50)),
		"racers": [] if _config.get("mode") == "time_trial" else _snapshots.duplicate(),
	}


func _simulation_speed_multiplier(state: Dictionary, base_multiplier: float) -> float:
	# Difficulty authors rival pace only. Applying it to the player's travelled
	# distance made records and identical inputs depend on the selected AI tier.
	if bool(state.get("is_player", false)):
		return 1.0
	return clampf(base_multiplier * _bounded_ai_catchup(state), 0.25, 1.75)


func _bounded_ai_catchup(state: Dictionary) -> float:
	if _session_clock: return 1.0
	if _player == null or _racers.size() <= 1:
		return 1.0
	var gap := (_player as RacerState).distance - float(state.get("distance", 0.0))
	var normalized_gap := clampf(gap / maxf(220.0, _track_length * 0.55), -1.0, 1.0)
	var race_progress := clampf(float(state.get("distance", 0.0)) / maxf(1.0, _track_length * int(_config.get("laps", 3))), 0.0, 1.0)
	var late_race_falloff := lerpf(1.0, 0.55, race_progress)
	return 1.0 + normalized_gap * 0.035 * late_race_falloff


func _rank_in_snapshots(racer_id: String, racers: Array) -> int:
	for index in range(racers.size()):
		var value: Variant = racers[index]
		if value is Dictionary and String(Dictionary(value).get("racer_id", "")) == racer_id:
			return index + 1
	return maxi(1, _racers.size())


func _track_grip() -> float:
	var track := GameDatabase.get_track(String(_config.get("track_id", "foundry")))
	if track.has("base_grip"):
		return clampf(float(track.get("base_grip", 1.0)), 0.65, 1.2)
	match String(_config.get("track_id", "foundry")):
		"glacier": return 0.82
		"dunes": return 0.91
		"orbital": return 0.88
		"canopy": return 0.86
		"tempest": return 0.90
		"abyss": return 0.84
		"caldera": return 0.92
		_: return 1.0


func _curvature_at(distance: float, surface: Dictionary = {}) -> float:
	var current := TrackFactoryType.sample_pose(_track, distance)
	var future := TrackFactoryType.sample_pose(_track, distance + 18.0)
	var current_forward := -current.basis.z.normalized()
	var future_forward := -future.basis.z.normalized()
	if not surface.is_empty(): surface["relief"] = Vector3(current_forward.y,current.basis.x.y,future_forward.y-current_forward.y)
	return clampf(current_forward.signed_angle_to(future_forward, Vector3.UP) * 2.2, -1.0, 1.0)


func _hazard_sample(distance: float, lane: float) -> Dictionary:
	# All racers query three points per physics tick. Only the point changes.
	var id := String(_config.get("track_id", "foundry"))
	if _hazard_track_id != id or _hazard_length != _track_length:
		_hazard_track_id = id
		_hazard_length = _track_length
		_hazards = TrackHazardSystemType.zones(Variants.spec(id,int(_config.get("variant",0))), _track_length)
	return TrackHazardSystemType.sample_zones(_hazards, _track_length, distance, lane)


func _hazard_at(distance: float, lane: float = INF) -> String:
	var sample_data := _hazard_sample(distance, lane)
	if is_inf(lane):
		return String(sample_data.get("hazard_id", ""))
	return String(sample_data.get("active_hazard", ""))


func _track_spec() -> Dictionary:
	var spec := Variants.spec(String(_config.get("track_id", "foundry")),int(_config.get("variant",0)))
	if spec.has("frontier"):
		spec["roam"] = _roam
		if _config.has("special"):
			spec["special"] = _config.special
		spec["tides"] = not _config.has("tape_sun") or _config.get("tide_version",0)==Frontier.Tide.VERSION
	# Old MOR1 tapes store a normalized lane. Keep the recorded offset, deck
	# ratios and barriers. K-17 missions retain their original reference geometry.
	if spec.has("legacy_width") and (_config.has("k17_id") or (_config.has("tape_sun") and int(_config.get("route_version", 0))<2)):
		spec.width = spec.legacy_width
	spec["junction"] = FoundryJunction.enabled(_config)
	spec["reduced_motion"] = _reduced_motion
	var options: Dictionary = _profile().get("settings", {})
	spec["dynamic_shadows"] = options.get("dynamic_shadows", not OS.has_feature("web"))
	return spec


func _build_track() -> void:
	_track = TrackFactoryType.build(_track_spec())
	add_child(_track)
	_finish_track()


const Warmup := preload("res://scripts/visual/grid_warmup.gd")


func _has_wake() -> bool:
	return _weather.id in ["tempest","canopy","glacier","abyss","dunes","caldera"]


func _finish_track() -> void:
	_track_length = TrackFactoryType.track_length(_track)
	if _track.has_meta("frontier"):
		_chart = _track.get_meta("frontier") as Frontier
		_territory = _track.get_node("Territory") as Territory
	_junction = _track.get_node_or_null("FoundryJunction") as FoundryJunction
	_lines = TrackLines.new() if TrackLines.enabled(_config) else null
	if _lines:
		_lines.install(_track)
	_shortcut = TrackShortcut.new() if TrackShortcut.enabled(_config) else null
	if _shortcut:
		_shortcut.install(_track, float(_config.get("cut_at", -1.0)))
	_changes = Changes.new() if Changes.enabled(_config) else null
	if _changes: _changes.install(_track,_config,_reduced_motion)
	_pits = PitLane.new() if PitLane.enabled(_config) else null
	if _pits: _pits.install(_track,_config,_profile(),_reduced_motion)
	if _weather and is_inside_tree():
		var preferences: Dictionary = _profile().get("settings", {})
		_weather.phase = str(_config.get("tape_sun", preferences.get("sun_phase", "cycle")))
		_weather.attach(_track, get_viewport())
		if not _chart:
			_living = LivingWorld.new()
			_track.add_child(_living)
			_living.setup(_track, _weather.id, _reduced_motion, _weather.quality)
		if _has_wake():
			_wake = Wake.new()
			_track.add_child(_wake)
			_wake.territory = _chart != null
			_wake.setup(_weather, _reduced_motion)
		if _chart and not _reduced_motion:
			_trails = Trails.new()
			_track.add_child(_trails)
			_trails.build(_chart)
	if _chart or not (_track.get_node("KeyLight") as DirectionalLight3D).shadow_enabled:
		_road_surface = (_track.get_node("Road") as MeshInstance3D).material_override as ShaderMaterial
		_footprints.resize(GRID_SIZE)
		if _territory: _crop_wakes.resize(GRID_SIZE)
		if not _chart:
			_road_surface.set_shader_parameter("lap_meters", _track_length)
	_workshops.clear()
	if _config.get("drive_damage", false):
		if _config.has("k17_id") or (_config.has("convoy") and not _config.get("items_enabled", false)):
			# Free Relay only commissions the workshops. Hide inactive items
			# before installing the two live strips in the same holder.
			for marker: Node in _track.get_node("GameplayMarkers").get_children():
				(marker as Node3D).hide()
		RepairStrip.install(_track)
		for marker: Dictionary in TrackFactoryType.gameplay_markers(_track):
			if marker.kind == "repair":
				_workshops.append(marker)
	_track_width = maxf(TrackSafetyType.minimum_road_width(), float(_track.get_meta("width", TrackSafetyType.MIN_ROAD_WIDTH)))


## The start gantry already marks each lap's last sector. Add the two
## intermediate timing lines without collision shapes or new pickups.
func _mark_relay(bonus: float) -> void:
	var stripe := BoxMesh.new()
	stripe.size = Vector3(_track_width, 0.06, 0.42)
	var amber := StandardMaterial3D.new()
	amber.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	amber.albedo_color = Color("ffc24a")
	stripe.material = amber
	for index: int in [1, 2]:
		var pose := TrackFactoryType.sample_pose(_track, _track_length * index / 3.0)
		var line := MeshInstance3D.new()
		line.name = "RelayGate%d" % index
		line.mesh = stripe
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		line.transform = pose.translated_local(Vector3.UP * 0.12)
		_track.add_child(line)
		var sign := Label3D.new()
		sign.transform = pose.translated_local(Vector3.UP * 9.5)
		sign.font_size = 82
		sign.outline_size = 16
		sign.pixel_size = 0.021
		sign.modulate = amber.albedo_color
		sign.text = "RELAIS   +%.1f s" % bonus
		_track.add_child(sign)


func _grid_size() -> int:
	return 1 if _roam or _config.get("mode") == "time_trial" else clampi(int(_config.get("racer_count", GRID_SIZE)), 1, GRID_SIZE)


func _build_racers(only_index: int = -1) -> void:
	var profile := _profile()
	var selected_id := String(profile.get("selected_chassis", "biped"))
	var selected_chassis := GameDatabase.get_chassis(selected_id)
	var selected_division := String(selected_chassis.get("division_id", "command"))
	var grid_policy := "mixed" if String(_config.get("grid_policy", "division")) == "mixed" else "division"
	var division_id := String(_config.get("division_id", selected_division))
	if GameDatabase.get_division(division_id).is_empty():
		division_id = selected_division
	var category_chassis_id := String(_config.get("category_chassis_id", selected_chassis.get("id", "biped")))
	if not GameDatabase.has_chassis(category_chassis_id):
		category_chassis_id = selected_id
	var chassis_pool: Array[Dictionary] = []
	if grid_policy == "mixed":
		chassis_pool.assign(GameDatabase.get_all_chassis())
	else:
		chassis_pool.append(GameDatabase.get_chassis(category_chassis_id))
	if chassis_pool.is_empty():
		chassis_pool.append(selected_chassis)
	var pilots := GameDatabase.get_all_pilots()
	var roster_value: Variant = _config.get("roster", [])
	var roster: Array = roster_value if roster_value is Array else []
	var performance_class_id := String(_config.get("performance_class_id", "tuned"))
	var performance_class := GameDatabase.get_performance_class(performance_class_id)
	if performance_class.is_empty():
		performance_class_id = "tuned"
		performance_class = GameDatabase.get_performance_class("tuned")
	for index in range(maxi(0, only_index), only_index + 1 if only_index >= 0 else _grid_size()):
		var entrant: Dictionary = roster[index] if index < roster.size() and roster[index] is Dictionary else {}
		var is_player := bool(entrant.get("is_player", entrant.get("player", index == 0))) or String(entrant.get("racer_id", entrant.get("id", ""))) == "player"
		# A dedicated grid is authoritative even when the roster is incomplete or
		# tampered with: every fallback, including the player, stays in category.
		var fallback_chassis := chassis_pool[index % chassis_pool.size()]
		if grid_policy == "mixed" and is_player:
			fallback_chassis = selected_chassis
		var chassis_id := String(entrant.get("chassis_id", fallback_chassis.get("id", "biped")))
		var chassis := GameDatabase.get_chassis(chassis_id)
		if chassis.is_empty() or (grid_policy == "division" and chassis_id != category_chassis_id):
			chassis = fallback_chassis
			chassis_id = String(chassis.get("id", "biped"))
		var pilot_id := String(entrant.get("pilot_id", "player" if is_player else pilots[(index - 1) % pilots.size()].get("id", "vex")))
		var pilot := GameDatabase.get_pilot(pilot_id)
		if pilot.is_empty() and not is_player:
			pilot = pilots[(index - 1) % pilots.size()]
		var racer_id := "player" if is_player else String(entrant.get("racer_id", entrant.get("id", pilot.get("id", "rival_%02d" % index))))
		var fallback_loadout := _player_loadout(profile, chassis_id) if is_player else _default_loadout(chassis_id)
		var requested_loadout: Variant = entrant.get("loadout", fallback_loadout)
		var fallback_locomotion := _player_locomotion(profile, chassis_id) if is_player else LocomotionCatalog.get_default_configuration_id(chassis_id)
		var requested_locomotion := String(entrant.get("locomotion_id", fallback_locomotion))
		var locomotion := LocomotionCatalog.homologate_configuration(chassis, requested_locomotion, performance_class)
		var locomotion_id := String(locomotion.get("id", fallback_locomotion))
		if is_player and requested_locomotion != locomotion_id:
			_config["homologation_notice"] = "HOMOLOGATION // %s REFUSÉ EN %s — MONTAGE CONSTRUCTEUR APPLIQUÉ" % [
				String(LocomotionCatalog.get_configuration(requested_locomotion).get("short_name", "MONTAGE")),
				String(performance_class.get("name", performance_class_id)).to_upper(),
			]
		var loadout := _loadout_for_class(requested_loadout, chassis_id, performance_class_id, int(locomotion.get("power_draw", 0)))
		var tuning_stats := _module_stats(loadout)
		if entrant.has("heritage"): Salvage.tune(entrant.heritage,tuning_stats)
		if not is_player and entrant.has("factory_tune"):
			preload("res://scripts/data/league_teams.gd").tune(entrant.factory_tune,tuning_stats)
		var locomotion_stats: Dictionary = locomotion.get("stats", {}) if locomotion.get("stats", {}) is Dictionary else {}
		for stat_id: String in tuning_stats.keys():
			tuning_stats[stat_id] = float(tuning_stats[stat_id]) + float(locomotion_stats.get(stat_id, 0.0))
		var paint_text := String(entrant.get("paint", _player_paint(profile, chassis) if is_player else pilot.get("paint", chassis.get("paint", "#5EE7FF"))))
		if not Color.html_is_valid(paint_text):
			paint_text = String(chassis.get("paint", "#5EE7FF"))
		var racer := RacerStateType.new()
		var spec := {
			"racer_id": racer_id,
			"display_name": String(entrant.get("name", profile.get("pilot_name", "PILOTE 01") if is_player else pilot.get("callsign", pilot.get("name", "RIVAL")))),
			"chassis_id": chassis_id,
			"pilot_id": pilot_id,
			"is_player": is_player,
			"difficulty": String(_config.get("difficulty", "pilot")),
			"track_length": _track_length,
			"track_width": _track_width,
			"total_laps": int(_config.get("laps", 3)),
			"upgrades": _player_upgrades(profile, chassis_id, performance_class_id) if is_player and Dictionary(_config.get("outing",{})).get("kind")!="loan" else {},
			"module_stats": tuning_stats,
			"drive_damage": _config.get("drive_damage", false),
			"locomotion_id": locomotion_id,
			"grid_index": int(entrant.get("grid_slot",index)),
			"seed": String(_config.get("track_id", "foundry")).hash() + index * 733,
		}
		if _chart:
			spec["frontier"] = _chart
			spec["roam"] = _roam
		if is_player and _config.has("convoy"):
			spec["convoy"] = _config.convoy
		racer.call(&"configure", spec)
		_racers.append(racer)
		if is_player:
			_player = racer
			if _chart and _config.has("bearing") and _config.bearing is String:
				racer.frontier.plan(_config.bearing)
			if racer.convoy and racer.convoy.total_gates > 0:
				_mark_relay(racer.convoy.bonus)
		var customization := loadout.duplicate(true)
		customization["locomotion_id"] = locomotion_id
		var style := Workshop.for_chassis(profile, chassis_id) if is_player else Workshop.rival(racer_id)
		if entrant.has("identity"):
			style = Workshop.sanitize(entrant.identity)
		# A borrowed machine retains its owner's livery in the contract.
		# Record the real occupant in the film and at the finish.
		var appearance := {"paint": paint_text, "loadout": loadout, "locomotion_id": locomotion_id, "style": style}
		if is_player and (entrant.has("heritage") or Dictionary(_config.get("outing",{})).get("kind")=="loan"):
			style = Workshop.with_driver(style,Workshop.for_chassis(profile,selected_id))
			appearance["occupied_style"] = style
		customization["style"] = style
		_appearances[racer_id] = appearance
		_film_roster.append({
			"racer_id": racer_id, "name": spec.display_name, "pilot_id": pilot_id,
			"is_player": is_player, "chassis_id": chassis_id, "paint": paint_text,
			"locomotion_id": locomotion_id, "loadout": loadout,
			"identity": customization.get("style", {}),
		})
		var visual: RacerVisual = MechaFactoryType.build(chassis, Color(paint_text), is_player, customization)
		if _wake:
			_wake.register(visual, Color(paint_text))
		visual.name = racer_id
		visual.set_accessibility(_reduced_motion)
		if not is_player:
			_set_rival_detail(visual)
		# Animate limbs first, then reapply the authored track elevation.
		# This prevents visual bounce from flattening vertical circuits.
		visual.process_priority = -10
		add_child(visual)
		_visuals[racer_id] = visual
		var state: Dictionary = racer.call(&"snapshot")
		if _track:
			visual.transform = _pose(state)
		var collision_size := Vector3(
			float(state.get("vehicle_width", 3.5)),
			float(state.get("vehicle_height", 3.5)),
			float(state.get("vehicle_length", 4.0))
		)
		RaceCollisionSystemType.install_vehicle_collider(visual, racer_id, collision_size)
		visual.set_meta("race_collision_size", collision_size)


func _grid_preview() -> Array[Dictionary]:
	var grid: Array[Dictionary] = []
	for racer: RefCounted in _racers:
		var snapshot: Dictionary = racer.call(&"snapshot")
		grid.append({
			"grid_slot": (racer as RacerState).grid_index,
			"racer_id": String(snapshot.get("racer_id", "")),
			"display_name": String(snapshot.get("display_name", "PILOTE")),
			"chassis_id": String(snapshot.get("chassis_id", "")),
			"division_id": String(snapshot.get("division_id", "")),
			"is_player": bool(snapshot.get("is_player", false)),
			"starting_place": _rank_in_snapshots(snapshot.racer_id,_snapshots) if _chart else grid.size()+1,
		})
	if _config.has("weekend"):
		grid.sort_custom(func(a: Dictionary,b: Dictionary)->bool: return a.grid_slot<b.grid_slot)
	return grid


func _player_paint(profile: Dictionary, chassis: Dictionary) -> String:
	var paints: Dictionary = profile.get("paints", {}) if profile.get("paints", {}) is Dictionary else {}
	var chassis_id := String(chassis.get("id", "biped"))
	return String(paints.get(chassis_id, chassis.get("paint", "#5EE7FF")))


func _player_loadout(profile: Dictionary, chassis_id: String) -> Dictionary:
	var loadouts: Dictionary = profile.get("loadouts", {}) if profile.get("loadouts", {}) is Dictionary else {}
	var value: Variant = loadouts.get(chassis_id, {})
	return Dictionary(value).duplicate(true) if value is Dictionary else _default_loadout(chassis_id)


func _player_locomotion(profile: Dictionary, chassis_id: String) -> String:
	var locomotions: Dictionary = profile.get("locomotions", {}) if profile.get("locomotions", {}) is Dictionary else {}
	var requested := String(locomotions.get(chassis_id, LocomotionCatalog.get_default_configuration_id(chassis_id)))
	var configuration := LocomotionCatalog.get_configuration(requested)
	if configuration.is_empty() or String(configuration.get("family_id", "")) != chassis_id:
		return LocomotionCatalog.get_default_configuration_id(chassis_id)
	return requested


func _default_loadout(chassis_id: String = "") -> Dictionary:
	return RaceRules.defaults(chassis_id)


func _loadout_for_class(value: Variant, chassis_id: String, performance_class_id: String, reserved_power: int = 0) -> Dictionary:
	return RaceRules.modules(value,chassis_id,performance_class_id,reserved_power)


func _module_stats(loadout: Dictionary) -> Dictionary:
	var output := {"speed": 0.0, "acceleration": 0.0, "handling": 0.0, "armor": 0.0, "stability": 0.0, "reactor": 0.0}
	for slot_id: String in loadout.keys():
		var option := GameDatabase.get_module_option(slot_id, String(loadout[slot_id]))
		var stats: Dictionary = option.get("stats", {}) if option.get("stats", {}) is Dictionary else {}
		for stat_id: String in output.keys():
			output[stat_id] = float(output[stat_id]) + float(stats.get(stat_id, 0.0))
	return output


func _player_upgrades(profile: Dictionary, chassis_id: String, performance_class_id: String) -> Dictionary:
	return RaceRules.upgrades(profile,chassis_id,performance_class_id)


func _set_rival_detail(visual: RacerVisual) -> void:
	visual.adaptive_pose = true
	# Keep animated silhouettes, tyres and burners. Retire trim that projects
	# to a handful of pixels before spending a shadow draw on every fastener.
	for part in visual.find_children("*", "MeshInstance3D", true, false):
		var mesh := part as MeshInstance3D
		if mesh.mesh == null:
			continue
		var dimensions := mesh.get_aabb().size * mesh.scale.abs()
		var span := dimensions[dimensions.max_axis_index()]
		if span < 0.24:
			mesh.visibility_range_end = 31.0
			mesh.visibility_range_end_margin = 3.0
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif mesh.is_in_group(&"mecha_chassis_detail_part") or span < 0.58:
			mesh.visibility_range_end = 48.0 if span < 0.58 else 75.0
			mesh.visibility_range_end_margin = 4.0
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif span < 1.0:
			mesh.visibility_range_end = 112.0
			mesh.visibility_range_end_margin = 6.0


func _set_start_lights(seconds: int) -> void:
	if _chart:
		_territory.lights(seconds)
		return
	var gantry := _track.get_meta("start_complex", null) as Node3D
	if gantry == null:
		return
	for index in 5:
		var lamp := gantry.get_node_or_null("StartSignal_%d" % index) as MeshInstance3D
		if lamp == null:
			continue
		var mat := lamp.material_override as StandardMaterial3D
		var lit := seconds == 0 or absi(index - 2) >= seconds - 1
		mat.albedo_color = Color("50ffac") if seconds == 0 else Color("ff3524") if lit else Color("261929")
		mat.emission = mat.albedo_color
		mat.emission_energy_multiplier = 2.2 if lit else 0.05


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "RaceCamera"
	_camera.current = true
	_camera.near = 0.06
	_camera.fov = 72.0
	add_child(_camera)


func _update_grid_camera(delta: float) -> void:
	if _camera == null or _track == null:
		return
	if _chart and _briefing_remaining<=0 and _countdown<2.1:
		_update_camera(delta,true)
		return
	var chart := _chart
	var origin := float(Dictionary(_config.get("outing",{})).get("start",0.0))
	var pose := chart.gate_pose(0) if chart else TrackFactoryType.sample_pose(_track, origin, PitLane.LINE if _session_clock else 0.0)
	var forward := -pose.basis.z.normalized()
	var side := pose.basis.x.normalized()
	var progress := 0.5 if _reduced_motion else clampf(1.0 - _briefing_remaining / GRID_BRIEFING_SECONDS, 0.0, 1.0)
	var target_position := pose.origin - forward * 15.0 + side * lerpf(-10.5, 7.0, progress) + pose.basis.y.normalized() * 7.6
	if chart:
		target_position = pose.origin - forward * 56.0 + side * lerpf(-18,10,progress) + Vector3.UP*17
	var look_target := pose.origin + forward * 3.5 + pose.basis.y.normalized() * 1.7
	var weight := 1.0 - exp(-delta * 3.8)
	_camera.global_position = _camera.global_position.lerp(target_position, weight)
	var next_basis := _camera.global_transform.looking_at(look_target, Vector3.UP, false).basis
	_camera.global_basis = _camera.global_basis.slerp(next_basis, weight)
	_camera.fov = lerpf(_camera.fov, 64.0, weight)


func _update_finish_camera(delta: float) -> void:
	if _camera == null or _player == null or _track == null:
		return
	var state: Dictionary = _player.call(&"snapshot")
	var pose := _pose(state)
	var player_visual: RacerVisual = _visuals.get("player")
	if player_visual != null and player_visual.has_method(&"set_camera_mode"):
		player_visual.call(&"set_camera_mode", "tps")
	var forward := -pose.basis.z.normalized()
	var side := pose.basis.x.normalized()
	var orbit := 0.0 if _reduced_motion else sin(_cinematic_elapsed * 0.85)
	var center := pose.origin + pose.basis.y.normalized() * 1.8
	var target_position := center - forward * (10.5 - orbit * 1.2) + side * (5.8 + orbit * 2.2) + pose.basis.y.normalized() * 3.8
	var weight := 1.0 - exp(-delta * 4.4)
	_camera.global_position = _camera.global_position.lerp(target_position, weight)
	var next_basis := _camera.global_transform.looking_at(center + forward * 2.5, Vector3.UP, false).basis
	_camera.global_basis = _camera.global_basis.slerp(next_basis, weight)
	_camera.fov = lerpf(_camera.fov, 57.0, weight)


func camera_mode() -> String:
	return _camera_mode


func switch_camera_view() -> String:
	if _session_clock and _session_clock.watching():
		_session_clock.target(_elapsed,true)
		return "tps"
	_set_camera_mode("fps" if _camera_mode == "tps" else "tps", true)
	return _camera_mode


func _set_camera_mode(mode: String, persist: bool) -> void:
	_camera_mode = mode if mode in ["tps", "fps"] else "tps"
	_config["camera_view"] = _camera_mode
	_apply_player_camera_mode()
	if persist:
		var save := get_node_or_null("/root/SaveSystem")
		if save != null and save.has_method(&"set_camera_view"):
			save.call(&"set_camera_view", _camera_mode)


func _apply_player_camera_mode() -> void:
	var player_visual: RacerVisual = _visuals.get("player")
	if player_visual != null and player_visual.has_method(&"set_camera_mode"):
		player_visual.call(&"set_camera_mode", _camera_mode if _running else "tps")


func _build_feedback() -> void:
	if not _reduced_motion:
		_atmosphere = Atmosphere.new()
		_atmosphere.configure(_weather.id, OS.has_feature("mobile") or DisplayServer.is_touchscreen_available())
		_camera.add_child(_atmosphere)
	_audio = AudioDirectorType.new()
	add_child(_audio)
	_audio.configure(_profile().get("settings", {}))
	if _player and _weather:
		_audio.set_world(_chart.zone if _chart else _weather.id,(_player as RacerState).drive_id)
	_audio.engine_voice = int(_appearances.player.style.sfx) if _appearances.has("player") else 0
	_hud = RaceHUDType.new()
	var hud_layer := CanvasLayer.new()
	hud_layer.layer = 20
	add_child(hud_layer)
	hud_layer.add_child(_hud)
	_hud.pit_requested.connect(_choose_pit)
	_hud.pause_requested.connect(_on_hud_pause)
	_hud.retry_requested.connect(_request_retry)
	_hud.explore_requested.connect(explore_here)
	_hud.field_photo_requested.connect(_open_field_camera)
	_hud.menu_requested.connect(_request_menu)
	_hud.mobile_control_changed.connect(_on_mobile_control_changed)
	_hud.mobile_action_triggered.connect(_on_mobile_action_triggered)


func _open_field_camera() -> void:
	if not _roam or not _paused or _studio:
		return
	var original := _camera.global_transform
	var lens := _camera.fov
	var phase := _weather.phase
	_hud.hide()
	_hud.set_process_unhandled_input(false)
	_territory.photo_mode(true)
	_visuals["player"].set_camera_mode("tps")
	_update_camera(2.0,true)
	_territory.courier(_guide.mail,_visuals["player"].transform,_elapsed,false)
	if _atmosphere:
		_atmosphere.hide()
	_studio = FieldCamera.new()
	_hud.get_parent().add_child(_studio)
	_studio.closed.connect(_close_field_camera.bind(original,lens,phase))
	_studio.light_changed.connect(_compose_light)
	_studio.open(_camera,_chart,_pose(_player.call(&"snapshot")),_weather.phase,_territory.flight)


func _compose_light(phase: String, front: String) -> void:
	if not _studio:
		return
	_weather.phase = phase
	_weather.filter = front
	_weather.advance(_elapsed)
	_weather.present(_elapsed)
	_territory.present(_elapsed,(_player as RacerState).snapshot(),_weather.strength)


func _close_field_camera(original: Transform3D, lens: float, phase: String) -> void:
	_studio.get_parent().remove_child(_studio)
	_studio.queue_free()
	_studio = null
	_camera.global_transform = original
	_camera.fov = lens
	_apply_player_camera_mode()
	_territory.photo_mode(false)
	_weather.phase=phase
	_weather.filter="auto"
	_weather.advance(_elapsed)
	_weather.present(_elapsed)
	_territory.courier(_guide.mail,_visuals["player"].transform,_elapsed,_camera_mode=="fps")
	if _atmosphere:
		var state: Dictionary = _player.call(&"snapshot")
		_atmosphere.present(_elapsed,state,_camera_mode=="fps",_weather.strength,_weather.quality,_chart.shelter(state.xz))
	_hud.show()
	_hud.set_process_unhandled_input(true)
	_hud.photo_button.grab_focus()


func _on_hud_pause(paused: bool) -> void:
	_paused = paused
	if _audio:
		_audio.suspend(paused)
	if paused:
		_commentary.stop()
	if paused and _audio:
		_audio.weather_level = 0.0
		_audio.thunder = 0.0
	# Visuals run on the display clock while the race uses fixed physics.
	for visual: RacerVisual in _visuals.values():
		visual.set_process(not paused)
	if _echo != null and _echo.visual != null:
		_echo.visual.set_process(not paused)
	if paused:
		_release_mobile_controls()


func _on_mobile_control_changed(action: StringName, strength: float) -> void:
	if action not in MobileTouchControls.HOLD_ACTIONS and action not in Bindings.POD_ACTIONS:
		return
	_mobile_control_strengths[action] = clampf(strength, 0.0, 1.0)


func _on_mobile_action_triggered(action: StringName) -> void:
	match action:
		&"race_item":
			if _running and not _paused:
				if _chart and (_roam or _chart.rush):
					_navigate()
				else:
					_mobile_item_pending = true
		&"race_camera":
			if not _paused:
				switch_camera_view()
		&"race_reset":
			if _running and not _paused:
				_try_reset_player()
		&"race_pause":
			_on_hud_pause(not _paused)
			if _hud != null:
				_hud.show_pause(_paused)


func _toggle_trail(enabled: bool) -> void:
	var service:=get_node_or_null("/root/SaveSystem") as SaveSystemService
	if service and service.update_settings({"terrain_guide":enabled}):
		_guide.trail=enabled
		_update_feedback()
		_hud.journal.set_guidance(enabled)
	else:
		_hud.journal.set_guidance(not enabled,true)


func _select_waypoint(index: int) -> void:
	if _roam:
		var mail := _guide.mail
		var fleet := _guide.fleet
		if index>=Guide.Wind.FIRST:
			if index>=Guide.Wind.FIRST+4 or fleet.active or mail.active() or fleet.notice>0.0 or mail.notice>0.0: return
			_guide.select(index)
		elif index>=Gates.FIRST:
			if fleet.active or mail.active() or fleet.notice>0.0 or mail.notice>0.0 or index>Gates.STORY:
				return
			var state:=_player as RacerState
			var slot:=index-Gates.FIRST
			if index==Gates.STORY:
				_guide.follow_chapter()
			elif _paused and Gates.nearby(_chart.zone,state.frontier.p)==slot and state.frontier.deck<0 and state.frontier.flight<0 and not state.frontier.edge:
				_cross_gate(slot)
				return
			else:
				_guide.select(index)
		elif index==Guide.Escort.CANCEL:
			fleet.cancel()
			_guide.nearest((_player as RacerState).frontier.p)
		elif index==Guide.Escort.FIRST:
			if not mail.active() and not fleet.active:
				mail.cancel()
				_guide.select(0)
				_guide.nearest((_player as RacerState).frontier.p)
				fleet.accept((_player as RacerState).frontier.resets)
				_audio.play_event("signal")
		elif fleet.active:
			return
		elif index==Guide.Mail.CANCEL:
			mail.cancel()
			_guide.nearest((_player as RacerState).frontier.p)
		elif index>=Guide.Mail.FIRST and index<Guide.Escort.FIRST:
			fleet.cancel()
			if not mail.active():
				_guide.select(0)
				_guide.signal_index=-1
				_guide.waypoint=""
				mail.accept(index-Guide.Mail.FIRST,(_player as RacerState).frontier.resets)
				_audio.play_event("signal")
		elif not mail.active():
			fleet.cancel()
			mail.cancel()
			if index==Guide.Survey.SITES[_chart.zone][0]:
				_guide.observe()
			else:
				_guide.select(index)
	elif _chart and _chart.rush and _paused:
		var drive := (_player as RacerState).frontier
		if not drive.hunt.guide(index,drive.p):
			return
		_audio.play_event("pickup")
	else:
		return
	_hud._resume()
	_update_feedback()


func _cross_gate(slot: int) -> void:
	var service:=get_node_or_null("/root/SaveSystem") as SaveSystemService
	var session:=get_node_or_null("/root/GameSession") as GameSessionService
	var source:=_chart.zone
	var other:=Gates.destination(source,slot)
	if not service or not session or other.is_empty() or _finished or session.config.get("session_id")!=_config.get("session_id"):
		_hud._resume()
		return
	var craft:=_player as RacerState
	var first:=not Gates.read(source,service.profile)
	if not service.record_passage(source,slot):
		_guide.callout="Écriture impossible    •    Restez sous la porte et réessayez"
		_guide._until=_elapsed+5.0
		_hud._resume()
		_update_feedback()
		return
	var chapter:=_guide.chapter and slot==0 and Gates.count(service.profile)<6
	var next_grid:=session.configure({
		"mode":"quick","track_id":Guide.Atlas.routes_for(other)[0],"roam":true,
		"difficulty":_config.difficulty,"performance_class_id":_config.performance_class_id,
		"category_chassis_id":craft.chassis_id,"division_id":_config.division_id,
		"chapter":other if chapter else "",
	})
	if next_grid.is_empty():
		_hud._resume()
		return
	next_grid["camera_view"]=_camera_mode
	next_grid["arrival"]=Gates.arrival(source,slot,_elapsed)
	next_grid["crossing"]={"from":source,"clock":_elapsed,"speed":craft.speed,"heat":craft.heat,
		"energy":craft.boost_energy,"travelled":craft.frontier.travelled,
		"revealed":first and Gates.read(source,service.profile),"stories":Gates.count(service.profile)}
	_release_mobile_controls()
	set_process(false)
	set_process_unhandled_input(false)
	_finished=true
	retry_requested.emit(next_grid)


func _navigate() -> void:
	if not _guide or _paused or _finished:
		return
	if not _roam:
		var drive := (_player as RacerState).frontier
		if drive.hunt and drive.hunt.cycle():
			_audio.play_event("pickup")
			_update_feedback()
		return
	if _guide.fleet.active or _guide.fleet.notice>0.0 or _guide.mail.active() or _guide.mail.notice>0.0:
		_on_hud_pause(true)
		_hud.show_pause(true)
		_hud._open_chart()
		return
	if _hud.radar.car.has("at_gate"):
		_on_hud_pause(true)
		_hud.show_pause(true)
		_hud._chart_from_race=true
		_hud._open_chart()
		return
	if _hud.radar.car.get("freight_offer",false):
		_on_hud_pause(true)
		_hud.show_pause(true)
		_hud._open_chart()
		_hud.journal.show_freight()
		return
	if _guide.launch == "":
		_guide.cycle()
		_audio.play_event("pickup")
		return
	var session := get_node_or_null("/root/GameSession") as GameSessionService
	if not session:
		return
	var chosen := _config.duplicate(true)
	chosen["roam"] = false
	chosen["track_id"] = _guide.launch
	chosen["grid_policy"] = "division"
	chosen.erase("mail")
	chosen.erase("visit")
	chosen.erase("observation")
	chosen.erase("seed")
	var ready_grid := session.configure(chosen)
	if not ready_grid.is_empty():
		_release_mobile_controls()
		set_process(false)
		retry_requested.emit(ready_grid)


func _try_reset_player() -> bool:
	if _player == null or (_pits and _pits.busy(_player as RacerState)) or not bool(_player.call(&"can_reset")):
		return false
	var snapshot: Dictionary = _player.call(&"snapshot")
	var checkpoint := maxf(0.0, float(snapshot.distance) - 15.0)
	var lane := _junction.reset_lane(checkpoint, snapshot.lane) if _junction else 0.0
	var reset := bool(_player.call(&"reset_to_checkpoint", checkpoint, lane))
	if reset:
		_audio.play_event("shield")
	return reset


func _release_mobile_controls() -> void:
	_mobile_control_strengths.clear()
	_mobile_item_pending = false
	if _hud != null and _hud.has_method(&"release_mobile_controls"):
		_hud.call(&"release_mobile_controls")


# In-memory hand-off only. An official stage, archive or competitive retry
# never inherits a coordinate, velocity, clock or collected gate from this.
func explore_here() -> void:
	if not _chart or _roam or _config.get("mode")!="quick" or not (_paused or _finished):
		return
	var session := get_node_or_null("/root/GameSession") as GameSessionService
	if not session or session.config.get("session_id")!=_config.get("session_id"):
		return
	if not _finished:
		session.abort_race()
	var pilot := _player as RacerState
	var request := {
		"mode":"quick", "track_id":_chart.id, "roam":true,
		"difficulty":_config.difficulty, "performance_class_id":_config.performance_class_id,
		"category_chassis_id":pilot.chassis_id, "division_id":_config.division_id,
	}
	var next_grid := session.configure(request)
	if next_grid.is_empty():
		return
	var point := pilot.frontier.p
	next_grid["arrival"] = Vector4(point.x,point.y,pilot.frontier.yaw,_elapsed)
	next_grid["arrival_deck"] = pilot.frontier.deck
	_release_mobile_controls()
	set_process(false)
	retry_requested.emit(next_grid)


func _request_retry() -> void:
	if _config.has("outing"):
		retry_requested.emit(_config.duplicate(true))
		return
	if _config.has("convoy"):
		return
	var next_config := _config.duplicate(true)
	if _roam:
		# An invitation only applies on first entry. Returning to camp ends guidance.
		next_config.erase("mail")
		next_config.erase("escort")
		next_config.erase("chapter")
		next_config.erase("observation")
		next_config.erase("visit")
	var session := get_node_or_null("/root/GameSession")
	if session != null and session.has_method(&"configure"):
		var configured: Variant = session.call(&"configure", next_config)
		if configured is Dictionary:
			next_config = configured
	retry_requested.emit(next_config)


func _request_menu() -> void:
	if _config.has("outing"):
		_on_hud_pause(false)
		menu_requested.emit()
		return
	if _config.has("convoy"):
		# Resolve the loss on the usual results screen, including save retries.
		_on_hud_pause(false)
		_hud.show_pause(false)
		_player.call(&"mark_dnf", "abandoned")
		_refresh_snapshots_from_racers()
		_finish_race(_player.call(&"snapshot"))
		return
	var session := get_node_or_null("/root/GameSession")
	if session != null and session.has_method(&"abort_race"):
		session.call(&"abort_race", "abandoned")
	menu_requested.emit()


func _soil_armor(racer: RacerState, dt: float, context: Dictionary) -> void:
	if not _weather or not _visuals.has(racer.racer_id):
		return
	var climate := _weather.id
	var strength := _weather.strength
	var road := _weather.wetness
	var loose := smoothstep(racer.offroad_lane, racer.lane_limit, absf(racer.lane))
	var lift := 0.0
	var water := 0.0
	if _chart:
		strength *= 1.0 - _chart.shelter(racer.frontier.p)
		loose = racer.frontier.rough
		lift = racer.frontier.lift
		water = racer.frontier.current
	else:
		var intensity := float(context.get("hazard_intensity", 0.0))
		match String(context.get("hazard", "")):
			"mud", "sand": loose = maxf(loose, intensity)
			"rain": road = maxf(road, intensity)
			"ice", "eruption", "vent", "spores": strength = maxf(strength, intensity)
	_visuals[racer.racer_id].impact_rig.residue.advance(dt, climate, strength, road,
		racer.speed / maxf(racer.top_speed, 1.0), racer.heat, loose, lift, water,
		_chart != null and _chart.zone == "ione", _elapsed if _tape and _elapsed <= FinishTape.MAX_SECONDS else -1.0)


func finish_residue() -> Dictionary:
	var visual: RacerVisual = _visuals.get("player")
	if visual:
		var layers := visual.impact_rig.residue.snapshot()
		if not layers.is_empty():
			return {String(visual.get_meta("chassis_id")): layers}
	return {}


func _update_racer_visuals(_delta: float, replay: Dictionary = {}, grid: Array[Dictionary] = []) -> Dictionary:
	var shadows := 0
	var near_ground := 0
	var player_sample:={}
	var rows: Array = grid if not grid.is_empty() else _racers if replay.is_empty() else replay.values()
	for racer: Variant in rows:
		var state: Dictionary = (racer as RacerState).snapshot() if racer is RacerState else racer
		var id := String(state.get("racer_id", ""))
		if id=="player": player_sample=state
		var visual: RacerVisual = _visuals.get(id)
		if visual == null:
			continue
		var distance := float(state.get("distance", 0.0))
		var lane := float(state.get("lane", 0.0))
		visual.transform = _pose(state)
		visual.set_road_motion(_track,distance,float(state.speed),state.get("reverse",false))
		visual.footing.course(_track,_chart,distance,lane,int(state.get("deck",-1)))
		visual.visible = not bool(state.get("eliminated", false))
		if _session_clock: visual.visible=_session_clock.visible(id,_elapsed)
		if _road_surface and visual.visible and shadows < GRID_SIZE and int(state.get("deck",-1))<0:
			# The road UVs are arc length and lateral position. Project the
			# footprint directly there, including banked turns and lap seams.
			if _chart:
				var pos: Vector2 = state.xz
				var radius := (1.52+float(state.get("lift",0))*0.25)/maxf(state.vehicle_width,state.vehicle_length)
				_footprints[shadows] = Vector4(pos.x,pos.y,radius,radius)
				if float(state.get("lift",0))<1.6:
					var v:=Vector2.from_angle(state.heading)*float(state.speed)*0.27778
					_crop_wakes[near_ground]=Vector4(pos.x,pos.y,v.x,v.y)
					near_ground+=1
			else:
				_footprints[shadows] = Vector4(lane * _track_width * TrackSafetyType.LANE_SCALE, fposmod(distance, _track_length), 1.45 / float(state.vehicle_width), 1.37 / float(state.vehicle_length))
			shadows += 1
		visual.set_drive_condition(state.drive_wear, state.drive_heat, bool(state.get("drive_repaired", false)))
		visual.set_module_inputs(float(state.throttle), float(state.heat), bool(state.drifting), float(state.shield_time), float(state.emp_time))
		visual.set_support(state.get("support",Vector4.ZERO),float(state.get("lift",0.0)))
		visual.set_motion(float(state.get("speed_ratio", 0.0)), float(state.get("steer", 0.0)), bool(state.get("boosting", false)), 1.0 - float(state.get("armor_ratio", 1.0)), float(state.get("brake", 0.0)))
		if not replay.is_empty():
			visual._process(_delta)


	if _road_surface:
		_road_surface.set_shader_parameter("footprints", _footprints)
		_road_surface.set_shader_parameter("racers", shadows)
		if _territory and _territory.plants:
			_territory.plants.coat.set_shader_parameter("wakes",_crop_wakes)
			_territory.plants.coat.set_shader_parameter("count",near_ground)
		if _junction:
			_junction.footprints(_footprints, shadows)
	return player_sample


func _update_camera(delta: float, prestart := false, sample: Dictionary = {}) -> void:
	if _camera == null or _player == null or _track == null:
		return
	if _session_clock and _session_clock.watching():
		_session_clock.stand_camera(_camera,_track,_elapsed,_reduced_motion)
		return
	var view := "tps" if prestart else _camera_mode
	var state: Dictionary = sample if not sample.is_empty() else _player.call(&"snapshot")
	var player_visual: RacerVisual = _visuals.get("player")
	var pose := _pose(state)
	var forward := -pose.basis.z.normalized()
	var target_position := pose.origin - forward * 12.5 + Vector3.UP * 6.1
	var look_target := pose.origin + forward * (10.0 + float(state.get("speed_ratio", 0.0)) * 7.0) + Vector3.UP * 1.8
	var response := 6.5
	var target_fov := 72.0 if _reduced_motion else 72.0 + minf(10.0, float(state.get("speed_ratio", 0.0)) * 5.5)
	var anchor: Marker3D = player_visual.camera_anchor(view) if player_visual != null and player_visual.has_method(&"camera_anchor") else null
	if anchor != null:
		target_position = anchor.global_position
		forward = -anchor.global_basis.z.normalized()
		if view == "fps":
			look_target = target_position + forward * 28.0 + anchor.global_basis.y.normalized() * 0.12
			var first_person_fov := _first_person_fov(String(state.get("chassis_id", "biped")))
			response = 15.0
			target_fov = first_person_fov if _reduced_motion else first_person_fov + minf(5.0, float(state.get("speed_ratio", 0.0)) * 3.0)
		else:
			look_target = pose.origin + forward * (11.0 + float(state.get("speed_ratio", 0.0)) * 7.0) + pose.basis.y.normalized() * 1.7
			response = 7.5
	if view == "fps":
		_camera_collision_adjusted = false
	else:
		# Look into the bend from the player's actual lane, keeping the vehicle in frame.
		var speed := clampf(float(state.get("speed_ratio", 0.0)), 0.0, 1.2)
		if not _chart:
			var ahead := TrackFactoryType.sample_pose(_track, float(state.distance) + 10.0 + 11.0 * speed, float(state.lane))
			look_target = look_target.lerp(ahead.origin + ahead.basis.y * 1.7, 0.40)
		else:
			target_position += Vector3.UP * 1.5
			look_target = pose.origin + forward * (12.0 + 6.0*speed) + Vector3.UP*1.3
		response = 12.0
		if not _reduced_motion:
			var rush := 1.0 if bool(state.get("boosting", false)) else 0.0
			target_position -= pose.basis.y * (0.44 * speed + 0.18 * rush)
			target_fov = 69.0 + speed * 7.0 + rush * 5.0
		var camera_origin := pose.origin + pose.basis.y.normalized() * 2.1
		target_position = _resolve_tps_camera_collision(camera_origin, target_position)
	var weight := 1.0 - exp(-delta * (3.3 if prestart else response))
	# A cockpit is rigidly attached to its camera anchor. Positional smoothing
	# that is correct in TPS creates metres of lag at race speed and makes the
	# interior slide around the player. Keep only FOV easing in first person.
	var lock_to_anchor := anchor != null and view == "fps"
	_camera.global_position = target_position if lock_to_anchor else _camera.global_position.lerp(target_position, weight)
	# Camera3D looks along -Z; `use_model_front` would turn its view away from the track.
	if _chart and view=="tps":
		# Second pass catches an interpolated camera swinging behind a cliff.
		_camera.global_position = _resolve_tps_camera_collision(pose.origin + pose.basis.y * 2.1, _camera.global_position)
	var up := Vector3.UP
	if view == "tps" and not _reduced_motion:
		var steer := clampf(float(state.get("steer", 0.0)), -1.0, 1.0)
		var intensity := clampf(float(state.get("speed_ratio", 0.0)), 0.0, 1.0)
		up = up.rotated(forward, 0.03 * steer * intensity)
	var next_basis := _camera.global_transform.looking_at(look_target, up, false).basis
	_camera.global_basis = next_basis if lock_to_anchor else _camera.global_basis.slerp(next_basis, weight)
	_camera.fov = lerpf(_camera.fov, target_fov, weight)


func _resolve_tps_camera_collision(origin: Vector3, desired_position: Vector3) -> Vector3:
	_camera_collision_adjusted = false
	if _chart:
		var arm := desired_position-origin
		var safe := desired_position
		var rocks := _chart.nearby(Vector2(origin.x,origin.z))
		for step in 12:
			var sample := origin+arm*((step+1)/12.0)
			var xz := Vector2(sample.x,sample.z)
			for rock in rocks:
				if xz.distance_to(Vector2(rock.x,rock.y)) < rock.z+0.65:
					_camera_collision_adjusted = true
					safe = origin+arm*(step/12.0)
					break
			if _camera_collision_adjusted:
				break
		if _camera_collision_adjusted:
			# Rise above the rear of the chassis instead of entering it.
			safe.y += clampf(7.5-origin.distance_to(safe),0,7.5)
		safe.y = maxf(safe.y,_chart.height(Vector2(safe.x,safe.z))+1.35)
		return safe
	if not is_inside_tree() or get_world_3d() == null:
		return desired_position
	var query := PhysicsRayQueryParameters3D.create(
		origin,
		desired_position,
		RaceCollisionSystemType.CAMERA_COLLISION_MASK
	)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.hit_back_faces = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		if _camera != null:
			_camera.set_meta("collision_adjusted", false)
		return desired_position
	var hit_position: Vector3 = hit.get("position", desired_position)
	var hit_normal: Vector3 = hit.get("normal", Vector3.ZERO)
	if hit_normal.length_squared() <= 0.0001:
		hit_normal = (origin - desired_position).normalized()
	_camera_collision_adjusted = true
	if _camera != null:
		_camera.set_meta("collision_adjusted", true)
		_camera.set_meta("collision_body", String((hit.get("collider") as Node).name) if hit.get("collider") is Node else "physics")
	return hit_position + hit_normal.normalized() * 0.55


func _present_world(time: float, replay: Dictionary = {}, sample: Dictionary = {}) -> void:
	if _changes: _changes.present(time)
	if _pits: _pits.present(time)
	if _shortcut:
		_shortcut.present(time)
	if not _weather or (not _living and not _territory):
		return
	_weather.advance(time)
	_weather.present(time)
	if _territory:
		var frame: Dictionary = replay.player if replay.has("player") else sample if not sample.is_empty() else _player.call(&"snapshot")
		_territory.present(time,frame,_weather.strength)
		if _chart and frame.has("xz"): _weather.adapt_to_roof(time,_chart.shelter(frame.xz))
	else:
		_living.present(time, _weather.strength, _weather.quality)
	if _trails:
		_trails.present(time, _racers, _weather.quality, _tape if not replay.is_empty() else null)
	if _wake:
		_wake.present(time, _weather, _racers, replay)


func _present_junction(distance: float) -> void:
	if _junction:
		_junction.present(distance)


func _update_feedback(sample: Dictionary = {}) -> void:
	if _player == null:
		return
	if _session_clock and _session_clock.watching(): sample=_session_clock.target(_elapsed).snapshot()
	var player_state: Dictionary = sample if not sample.is_empty() else _player.call(&"snapshot")
	_present_junction(float(player_state.distance))
	var cover := _chart.shelter(player_state.xz) if _chart else 0.0
	if _weather and _running:
		_present_world(_elapsed,{},player_state)
		_audio.weather_level = _weather.strength * (1.0-0.84*cover)
		_audio.canopy = cover
		_audio.thunder = _weather.burst
		_audio.rain = _weather.id in ["tempest", "canopy"]
	if _atmosphere != null and _running:
		_atmosphere.present(_elapsed, player_state, _camera_mode == "fps", _weather.strength, _weather.quality,cover)
	if _hud != null and _hud.has_method(&"update_race"):
		var hud_snapshot := player_state.duplicate(true)
		if _weather and _running:
			hud_snapshot["weather"] = _weather.notice()
			if _audio.rain and _weather.quality > 0 and not _reduced_motion:
				hud_snapshot["visor_rain"] = _weather.strength*(1.0-cover)
			if cover>0.62:
				hud_snapshot["weather"] = _chart.shelter_name(player_state.xz).to_upper()+"   /   À COUVERT"
		if _contract != null:
			hud_snapshot["k17_goal"] = _contract.guide(_player as RacerState, _workshops)
			hud_snapshot["k17_score"] = _contract.score()
			hud_snapshot["k17_radio"] = _contract.callout if _contract.call_time > 0 else ""
		var run := (_player as RacerState).convoy
		if run:
			hud_snapshot.merge(run.telemetry(player_state.distance))
			var stage: Dictionary = _config.convoy
			if stage.get("objective") in ["duel", "final"] and not _snapshots.is_empty():
				hud_snapshot["convoy_rival"] = _rank_for_racer(stage.pilot)
		_service_approach(player_state, hud_snapshot)
		hud_snapshot["elapsed"] = _elapsed
		hud_snapshot["speed"] = float(player_state.get("speed", 0.0)) * 3.6
		hud_snapshot["position"] = _player_position()
		hud_snapshot["racer_count"] = _racers.size()
		hud_snapshot["mode"] = String(_config.get("mode", "quick"))
		hud_snapshot["next_elimination"] = maxf(0.0, _next_elimination - _elapsed)
		hud_snapshot["camera_view"] = _camera_mode
		if _camera_mode == "fps" and _visuals.has("player"):
			hud_snapshot["modules"] = _visuals["player"].module_telemetry()
			for key: String in ["drive_wear", "drive_heat", "drive_output"]:
				hud_snapshot.modules[key] = player_state[key]
			CockpitVisuals.drive_instruments(_visuals["player"], hud_snapshot["modules"])
		if _echo != null:
			if not _finished:
				_echo.draw_ghost(_track, _visuals["player"].position)
			hud_snapshot["ghost_active"] = _echo.display_reference
			hud_snapshot["sector_label"] = _echo.sector_label()
			hud_snapshot["objective"] = "ÉCART AU FANTÔME" if _echo.display_reference else "TEMPS DU SECTEUR"
		var hazard_sample := {} if _chart else _hazard_sample(float(player_state.get("distance", 0.0)), float(player_state.get("lane", 0.0)))
		hud_snapshot["hazard_id"] = String(hazard_sample.get("hazard_id", ""))
		hud_snapshot["hazard_active"] = bool(hazard_sample.get("active", false))
		hud_snapshot["hazard_intensity"] = float(hazard_sample.get("intensity", 0.0))
		hud_snapshot["hazard_lane_center"] = float(hazard_sample.get("lane_center", 0.0))
		if _junction and _running:
			hud_snapshot["warning"] = _junction.notice(player_state.distance, player_state.lane)
		if _shortcut and _running and hud_snapshot.get("warning", "") == "":
			hud_snapshot["warning"] = _shortcut.notice(player_state)
		if _lines and _running and hud_snapshot.get("warning", "") == "" and player_state.drive_output == Vector2.ONE and float(player_state.heat) < 0.92 and float(player_state.armor_ratio) > 0.25:
			var powered := not bool(player_state.boosting) and float(player_state.throttle) > 0.05 and float(player_state.brake) < 0.1
			hud_snapshot["warning"] = _lines.notice(player_state.distance, player_state.lane, powered)
		if absf(float(player_state.lane)) > float(player_state.offroad_lane) + 0.04 and float(player_state.speed) > 12.0:
			hud_snapshot["warning"] = "BORD DE PISTE   ·   REVENEZ À GAUCHE" if float(player_state.lane) > 0 else "BORD DE PISTE   ·   REVENEZ À DROITE"
		if bool(hazard_sample.get("active", false)):
			var danger := String(DANGER_NAMES.get(hud_snapshot["hazard_id"], "DANGER"))
			hud_snapshot["warning"] = "%s  ·  CHANGEZ DE VOIE" % danger
		if _guide:
			var before := _guide.found.size()
			_guide.update(hud_snapshot,_elapsed)
			if before < _guide.found.size():
				_audio.play_event("pickup")
				_territory.show_relays(_guide.found)
			if _roam:
				_territory.carriers(_guide.fleet,_elapsed)
				_territory.directions(hud_snapshot.xz,hud_snapshot.get("guidance",PackedVector2Array()))
				var lit:=(_guide.fleet.active or _guide.well>=0) and Vector2(hud_snapshot.xz).distance_to(_guide.target)<105.0
				_territory.guide_to(Frontier.VOID if lit else _guide.target,_guide.mail.active(),_guide.fleet.active)
				_territory.courier(_guide.mail,_visuals["player"].transform,_elapsed,_camera_mode=="fps")
			_hud.radar.update_state(hud_snapshot,_snapshots,_guide.found,_guide.target,hud_snapshot.guide)
		if _start_penalty_remaining > 0.0:
			hud_snapshot["warning"] = "PÉNALITÉ FAUX DÉPART // PROPULSEURS %.1f S" % _start_penalty_remaining
		if _running and _pits:
			hud_snapshot["pit_label"] = _pits.caption(_player as RacerState,_elapsed)
		if _running and _changes and hud_snapshot.get("warning","")=="":
			hud_snapshot["warning"]=_changes.notice(player_state,_elapsed)
		if _running and _contract == null and not _chart:
			if _engineer.enabled and not _config.has("outing") and not _config.has("convoy") and _config.mode!="time_trial":
				var advice := _changes.forecast(player_state,_elapsed,_engineer.active("zay")) if _changes else ""
				var bend := _curvature_at(float(player_state.distance)+clampf(float(player_state.speed)*1.8,25,120))
				var service := _pits!=null and _pits.requested==0 and not _pits.busy(_player as RacerState)
				hud_snapshot.engineer=_engineer.update(hud_snapshot,_snapshots,_track_length,service,advice,bend)
				if not _engineer.spoken.is_empty(): _commentary._say(_engineer.spoken)
			if not _session_clock and not hud_snapshot.get("engineer",""):
				hud_snapshot["tv"] = _commentary.update(hud_snapshot)
		if _config.has("outing"):
			hud_snapshot["run_status"] = telemetry.indicator(_config.outing,player_state.distance)
			if _session_clock:
				_session_clock.instruments(_elapsed,hud_snapshot)
				hud_snapshot.position=_rank_for_racer(player_state.racer_id)
				if _session_clock.observing: hud_snapshot.racer_count=_racers.size()-1
		_hud.call(&"update_race", hud_snapshot)
	if _audio.surface:
		if _chart: _audio.surface.wind(player_state.xz,player_state.heading,player_state.speed,_elapsed,_weather.strength,cover)
		if _roam: _audio.surface.freight(_guide.fleet.ships,_guide.fleet.pace,player_state.xz,player_state.heading,player_state.speed,_guide.fleet.aligned)
		_audio.surface.motion(player_state.speed_ratio,player_state.get("loose",0.30),1.0 if player_state.drifting else absf(player_state.steer)*0.28,player_state.steer,_camera_mode=="fps")
	_audio.drive_power = player_state.drive_output
	_audio.set_motion(float(player_state.get("speed_ratio", 0.0)), bool(player_state.get("boosting", false)), 1.0 - float(player_state.get("armor_ratio", 1.0)), AudioDirectorType.chassis_pitch(String(player_state.get("chassis_id", "biped"))))


func _update_marker_cooldowns(delta: float) -> void:
	for key: String in _marker_cooldowns.keys():
		var remaining := float(_marker_cooldowns[key]) - delta
		if remaining <= 0.0:
			_marker_cooldowns.erase(key)
		else:
			_marker_cooldowns[key] = remaining


func _update_ai_item_cooldowns(delta: float) -> void:
	for racer_id: String in _ai_item_cooldowns.keys():
		var remaining := float(_ai_item_cooldowns[racer_id]) - delta
		if remaining <= 0.0:
			_ai_item_cooldowns.erase(racer_id)
		else:
			_ai_item_cooldowns[racer_id] = remaining


func _first_person_fov(chassis_id: String) -> float:
	var chassis := GameDatabase.get_chassis(chassis_id)
	var first_person: Dictionary = chassis.get("first_person", {}) if chassis.get("first_person", {}) is Dictionary else {}
	return clampf(float(first_person.get("fov", 79.0)), 55.0, 110.0)




func _profile() -> Dictionary:
	# Track inspections can build an isolated controller without a SceneTree.
	if not is_inside_tree():
		return {}
	var save := get_node_or_null("/root/SaveSystem")
	if save == null:
		return {}
	var value: Variant = save.get("profile")
	return value if value is Dictionary else {}


const K17 := preload("res://scripts/race/k17_contract.gd")
var _contract: K17


func close_feedback() -> void:
	_commentary.stop()
	if is_instance_valid(_audio):
		_audio.close()


func _exit_tree() -> void:
	close_feedback()


func has_replay() -> bool:
	return _finished and _tape != null and _tape.duration() >= 0.5


func park_for_results() -> void:
	# Keep the already loaded grid for review. Only the overlay can process
	# input. No race step, inventory or reward operation runs behind results.
	close_feedback()
	_hud.hide()
	_hud.set_process_unhandled_input(false)
	hide()
	process_mode = Node.PROCESS_MODE_DISABLED


func open_recording(tape: FinishTape, back: Callable) -> void:
	# A restored scene never participates in GameSession.
	_tape = tape
	for id: String in tape.coats:
		if _visuals.has(id):
			_visuals[id].impact_rig.residue.load_track(tape.coats[id])
	_elapsed = tape.clock[-1]
	_finished = true
	_set_start_lights(0)
	if _echo and _echo.visual:
		_echo.visual.hide()
	park_for_results()
	open_replay(back, true)


func open_replay(return_to_board: Callable, archived := false) -> void:
	if not has_replay() or is_instance_valid(_replay):
		return
	show()
	_visuals["player"].set_camera_mode("tps")
	# Stay on the same side of the action when the pilot crosses the centre line.
	var first_frame: Dictionary = _tape.frames[0].player
	_replay_side = -1.0 if float(first_frame.lane) > 0 else 1.0
	_replay = ReplayConsole.new()
	_hud.get_parent().add_child(_replay)
	_replay.seek.connect(_seek_replay)
	_replay.closed.connect(_close_replay.bind(return_to_board))
	_replay.open(_tape, _camera, _profile().get("settings", {}), archived)
	if archived and _config.has("incident_time"):
		_replay.review_incident(float(_config.incident_time))


func _seek_replay(time: float, angle: int, delta: float) -> void:
	var replay := _tape.at(time)
	if _changes: _changes.present(time)
	for id: String in _visuals:
		_visuals[id].impact_rig.residue.seek(time)
		_visuals[id].visible = replay.has(id)
	_update_racer_visuals(delta, replay)
	var state: Dictionary = replay.player
	_present_junction(float(state.distance))
	var pose := _visuals["player"].global_transform
	var above := pose.basis.y
	var focus := pose.origin + above * 1.55
	const OFFSETS := [Vector3(3.0, 4.2, 11.5), Vector3(3.4, 2.0, -11.8),
			Vector3(0, 20.0, 6.0), Vector3(9.7, 2.9, 3.8)]
	var arm: Vector3 = OFFSETS[angle]
	arm.x *= _replay_side
	var position_wanted := focus + pose.basis * arm
	_camera.global_position = _resolve_tps_camera_collision(focus, position_wanted)
	_camera.look_at(focus, above)
	_camera.fov = [49.0, 40.0, 61.0, 47.0][angle]
	_present_world(time, replay)
	if _atmosphere:
		_atmosphere.present(time, state, false, _weather.strength, _weather.quality,_chart.shelter(state.xz) if _chart else 0.0)
	_replay.telemetry(float(state.speed))


func _close_replay(return_to_board: Callable) -> void:
	_replay.set_process(false)
	_replay = null
	if _atmosphere:
		_atmosphere.hide()
	_update_racer_visuals(0.0)
	_present_world(_elapsed)
	hide()
	return_to_board.call()
