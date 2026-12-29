class_name RacerState
extends RefCounted
## Deterministic, rendering-agnostic racer simulation.
##
## The race controller owns the fixed timestep and feeds normalized controls:
## `throttle`, `brake`, `steer`, `drift`, `boost`. Context accepts `elapsed`,
## `race_active`, `grip`, `curvature`, `hazard`, and `speed_multiplier`.

const TrackSafetyType := preload("res://scripts/world/track_safety.gd")
const TrackHazardSystemType := preload("res://scripts/world/track_hazard_system.gd")
const DriveCondition := preload("res://scripts/race/drive_condition.gd")
const GroundResponse := preload("res://scripts/race/ground_response.gd")
const ConvoyDrive := preload("res://scripts/race/convoy_drive.gd")

const FrontierDrive := preload("res://scripts/race/frontier_drive.gd")

var frontier: FrontierDrive
var support := GroundResponse.new()

const BASE_TOP_SPEED := 56.0
const BASE_ACCELERATION := 25.0
const BASE_ARMOR := 100.0
const MAX_LANE := 1.12
const RESET_STUCK_DELAY := 2.25
const RESET_COOLDOWN := 7.0
const QUADRUPED_RECOVERY_DURATION := 0.85
const MONOWHEEL_EXIT_THRUST_DURATION := 0.32
const BOOST_PAD_COOLING := 0.38
const BIPED_CONTROL_FACTOR := 0.60
const TRIPOD_CONTROL_FACTOR := 0.42

var racer_id := "racer"
var display_name := "RACER"
var chassis_id := "biped"
var race_category_id := "biped"
var _division_id := "command"
var locomotion_id := "biped__mecha_legs__balanced"
var drive_id := "mecha_legs"
var mount_id := "balanced"
var pilot_id := "vex"
var is_player := false
var difficulty_id := "pilot"
var seed := 1
var ai_trait := "adaptive"
var ai_aggression := 0.50
var ai_precision := 0.70
var ai_risk := 0.50

var track_length := 1000.0
var track_width := TrackSafetyType.MIN_ROAD_WIDTH
var total_laps := 3
var grid_index := 0
var vehicle_width := 3.5
var vehicle_length := 4.0
var vehicle_height := 3.5
var lane_limit := MAX_LANE
var offroad_lane := 0.82
var distance := 0.0
var lane := 0.0
var lane_velocity := 0.0
var speed := 0.0
var top_speed := BASE_TOP_SPEED
var acceleration := BASE_ACCELERATION
var handling := 1.0
var mass := 1.0
var offroad_efficiency := 1.0
var armor_max := BASE_ARMOR
var armor := BASE_ARMOR
var heat := 0.0
var heat_generation := 1.0
var boost_energy := 0.55
var boosting := false
var drafting := false
var brake_input := 0.0
var drift_active := false
var throttle_response := 1.0
var steer_response := 6.8
var high_speed_steer := 1.0
var drift_grip := 1.0
var brake_factor := 1.0
var item := ""
var position := 1
var lap := 1
var laps_completed := 0
var finish_time := 0.0
var finished := false
var dnf := false
var eliminated := false
var reason := ""

var _shield_time := 0.0
var _emp_time := 0.0
var _impact_velocity := 0.0
var _stuck_time := 0.0
var _reset_cooldown := 0.0
var _last_elapsed := 0.0
var _recovery_time := 0.0
var _was_drifting := false
var _drift_exit_thrust_time := 0.0
var _last_impact_thrust := 0.0
var _ai_steer_memory := 0.0
var _throttle_memory := 0.0
var drive := DriveCondition.new()
var drive_enabled := false
var convoy: ConvoyDrive
var _rail_cooldown := 0.0
var _contact_cooldown := 0.0
var _last_charge := -1.0
var _plate_thrust := 0.0


func configure(spec: Dictionary) -> RacerState:
	drive = DriveCondition.new()
	support = GroundResponse.new()
	drive_enabled = bool(spec.get("drive_damage", false))
	_rail_cooldown = 0.0
	_contact_cooldown = 0.0
	_last_charge = -1.0
	_plate_thrust = 0.0
	racer_id = String(spec.get("racer_id", "racer"))
	display_name = String(spec.get("display_name", racer_id)).to_upper()
	chassis_id = String(spec.get("chassis_id", "biped"))
	if not GameDatabase.has_chassis(chassis_id):
		chassis_id = "biped"
	pilot_id = String(spec.get("pilot_id", "vex"))
	is_player = bool(spec.get("is_player", false))
	difficulty_id = String(spec.get("difficulty", "pilot"))
	if not GameDatabase.has_difficulty(difficulty_id):
		difficulty_id = "pilot"
	var pilot := GameDatabase.get_pilot(pilot_id)
	ai_trait = String(spec.get("ai_trait", pilot.get("trait", "adaptive")))
	var difficulty := GameDatabase.get_difficulty(difficulty_id)
	var personality := _ai_personality(ai_trait)
	ai_aggression = clampf(float(difficulty.get("aggression", 0.50)) + float(personality.get("aggression", 0.0)), 0.08, 0.96)
	ai_precision = clampf(float(difficulty.get("skill", 0.69)) + float(personality.get("precision", 0.0)), 0.28, 0.98)
	ai_risk = clampf(0.34 + ai_aggression * 0.48 + float(personality.get("risk", 0.0)), 0.12, 0.94)
	seed = int(spec.get("seed", 1))
	track_length = maxf(100.0, float(spec.get("track_length", 1000.0)))
	track_width = maxf(TrackSafetyType.minimum_road_width(), float(spec.get("track_width", TrackSafetyType.MIN_ROAD_WIDTH)))
	total_laps = clampi(int(spec.get("total_laps", 3)), 1, 9)
	grid_index = maxi(0, int(spec.get("grid_index", 0)))

	var chassis := GameDatabase.get_chassis(chassis_id)
	_division_id = String(chassis.get("division_id", "command"))
	var race_category := GameDatabase.get_race_category_for_chassis(chassis_id)
	race_category_id = String(race_category.get("id", chassis_id))
	var motion: Dictionary = race_category.get("motion", {}) if race_category.get("motion", {}) is Dictionary else {}
	throttle_response = clampf(float(motion.get("throttle_response", 1.0)), 0.35, 2.50)
	steer_response = clampf(float(motion.get("steer_response", 6.8)), 2.5, 10.0)
	high_speed_steer = clampf(float(motion.get("high_speed_steer", 1.0)), 0.45, 1.35)
	drift_grip = clampf(float(motion.get("drift_grip", 1.0)), 0.55, 1.35)
	brake_factor = clampf(float(motion.get("brake_factor", 1.0)), 0.70, 1.35)
	var locomotion := LocomotionCatalog.resolve_configuration(chassis, {
		"locomotion_id": String(spec.get("locomotion_id", "")),
	})
	locomotion_id = String(locomotion.get("id", LocomotionCatalog.get_default_configuration_id(chassis_id)))
	drive_id = String(locomotion.get("drive_id", "mecha_legs"))
	mount_id = String(locomotion.get("mount_id", "balanced"))
	var footprint := TrackSafetyType.vehicle_footprint(chassis_id, locomotion)
	vehicle_width = footprint.x
	vehicle_length = footprint.y
	var collision_size := TrackSafetyType.vehicle_collision_size(chassis_id, locomotion)
	vehicle_height = collision_size.y
	lane_limit = minf(MAX_LANE, TrackSafetyType.safe_lane_limit(track_width, vehicle_width))
	offroad_lane = minf(lane_limit - 0.04, TrackSafetyType.offroad_lane_threshold(track_width, vehicle_width))
	var physics: Dictionary = chassis.get("physics", {})
	var upgrades: Dictionary = spec.get("upgrades", {}) if spec.get("upgrades", {}) is Dictionary else {}
	var engine_level := clampi(int(upgrades.get("engine", 0)), 0, 4)
	var servo_level := clampi(int(upgrades.get("servos", 0)), 0, 4)
	var reactor_level := clampi(int(upgrades.get("reactor", 0)), 0, 4)
	var armor_level := clampi(int(upgrades.get("armor", 0)), 0, 4)
	var module_stats: Dictionary = spec.get("module_stats", {}) if spec.get("module_stats", {}) is Dictionary else {}
	var module_speed := clampf(float(module_stats.get("speed", 0.0)) / 100.0, -0.25, 0.25)
	var module_acceleration := clampf(float(module_stats.get("acceleration", 0.0)) / 100.0, -0.25, 0.25)
	var module_handling := clampf(float(module_stats.get("handling", 0.0)) / 100.0, -0.25, 0.25)
	var module_armor := clampf(float(module_stats.get("armor", 0.0)) / 100.0, -0.25, 0.25)
	var module_stability := clampf(float(module_stats.get("stability", 0.0)) / 100.0, -0.25, 0.25)
	var module_reactor := clampf(float(module_stats.get("reactor", 0.0)) / 100.0, -0.25, 0.25)

	top_speed = BASE_TOP_SPEED * float(physics.get("top_speed", 1.0)) * (1.0 + engine_level * 0.035) * (1.0 + module_speed)
	acceleration = BASE_ACCELERATION * float(physics.get("acceleration", 1.0)) * (1.0 + servo_level * 0.045) * (1.0 + module_acceleration)
	handling = float(physics.get("handling", 1.0)) * (1.0 + servo_level * 0.035) * (1.0 + module_handling)
	mass = maxf(0.45, float(physics.get("mass", 1.0)))
	offroad_efficiency = clampf(float(physics.get("offroad", 1.0)) * (1.0 + module_stability), 0.65, 1.60)
	heat_generation = maxf(0.55, float(physics.get("heat", 1.0))) / ((1.0 + reactor_level * 0.055) * (1.0 + module_reactor))
	armor_max = BASE_ARMOR * float(physics.get("armor", 1.0)) * (1.0 + armor_level * 0.060) * (1.0 + module_armor)
	armor = armor_max
	convoy = null
	if is_player and spec.has("convoy"):
		convoy = ConvoyDrive.new(spec.convoy, track_length, top_speed, total_laps)
	boost_energy = clampf(float(spec.get("boost_energy", 0.55 + reactor_level * 0.07)), 0.0, 1.0)

	distance = float(spec.get("distance", TrackSafetyType.grid_distance(grid_index)))
	lane = clampf(float(spec.get("lane", _grid_lane(grid_index))), -lane_limit, lane_limit)
	lane_velocity = 0.0
	speed = 0.0
	heat = 0.0
	position = grid_index + 1
	lap = 1
	laps_completed = 0
	finish_time = 0.0
	brake_input = 0.0
	drift_active = false
	drafting = false
	boosting = false
	finished = false
	dnf = false
	eliminated = false
	reason = ""
	item = ""
	_shield_time = 0.0
	_emp_time = 0.0
	_impact_velocity = 0.0
	_stuck_time = 0.0
	_reset_cooldown = 0.0
	_last_elapsed = 0.0
	_recovery_time = 0.0
	_was_drifting = false
	_drift_exit_thrust_time = 0.0
	_last_impact_thrust = 0.0
	_ai_steer_memory = 0.0
	_throttle_memory = 0.0
	frontier = null
	if spec.has("frontier"):
		frontier = FrontierDrive.new(spec.frontier, spec.get("roam", false), grid_index)
		lane = 0.0
		distance = 0.0
		track_length = frontier.course.length
		total_laps = 1
	return self


func step(delta: float, controls: Dictionary, context: Dictionary) -> Dictionary:
	var dt := clampf(delta, 0.0, 0.05)
	if dt <= 0.0:
		return snapshot()
	_last_elapsed = maxf(_last_elapsed, float(context.get("elapsed", _last_elapsed + dt)))
	_shield_time = maxf(0.0, _shield_time - dt)
	_plate_thrust = maxf(0.0, _plate_thrust - dt)
	_emp_time = maxf(0.0, _emp_time - dt)
	_reset_cooldown = maxf(0.0, _reset_cooldown - dt)
	_recovery_time = maxf(0.0, _recovery_time - dt)
	_drift_exit_thrust_time = maxf(0.0, _drift_exit_thrust_time - dt)
	_last_impact_thrust = move_toward(_last_impact_thrust, 0.0, dt * acceleration * 2.0)
	boosting = false
	drafting = false
	brake_input = 0.0
	drift_active = false

	if finished or dnf or eliminated:
		speed = move_toward(speed, 0.0, acceleration * 0.45 * dt)
		if support.pose.w > 0.0:
			support.advance(self, dt, context, 0, 0, false)
		return snapshot()

	var race_active := bool(context.get("race_active", true))
	var throttle := clampf(float(controls.get("throttle", 0.0)), 0.0, 1.0) if race_active else 0.0
	var brake := clampf(float(controls.get("brake", 0.0)), 0.0, 1.0)
	var steer := clampf(float(controls.get("steer", 0.0)), -1.0, 1.0)
	var drifting := bool(controls.get("drift", false)) and speed > top_speed * 0.25 and (not frontier or frontier.lift<0.3)
	brake_input = brake
	drift_active = drifting
	var grip := clampf(float(context.get("grip", 1.0)), 0.35, 1.35)
	if frontier:
		grip *= frontier.surface_factor(float(context.get("elapsed",0.0)))
	var hazard_value: Variant = context.get("hazard", "")
	var hazard_intensity := clampf(float(context.get("hazard_intensity", 1.0 if not String(hazard_value).is_empty() else 0.0)), 0.0, 1.0)
	var curvature := clampf(float(context.get("curvature", 0.0)), -1.0, 1.0)
	var speed_multiplier := clampf(float(context.get("speed_multiplier", 1.0)), 0.25, 1.75)
	# Use actual input for the repair, before inertia or hazards alter demand.
	if convoy and drive_enabled:
		var coast := race_active and speed > 1.0 and throttle < 0.05 and not bool(controls.get("boost", false))
		convoy.coasting = convoy.coasting + dt if coast and drive.power != Vector2.ONE else 0.0
		if convoy.coasting + 0.000001 >= convoy.repair_delay and service_drive():
			speed *= 0.88
	_throttle_memory = move_toward(_throttle_memory, throttle, dt * throttle_response)
	throttle = _throttle_memory
	var boost_button := bool(controls.get("boost", false))
	var boost_requested := boost_button and race_active and boost_energy > 0.015 and heat < 0.96
	if context.get("boost_isolated", false):
		boost_requested = false
	support.advance(self, dt, context, steer, throttle, boost_requested, boost_button)
	var hazard_drag := _hazard_drag(hazard_value) * hazard_intensity
	if String(hazard_value) == "debris":
		hazard_drag *= support.debris
	if chassis_id == "centurion" and String(hazard_value) in ["debris", "gravity"]:
		grip = maxf(grip, 0.98)
	# Every authored circuit hazard changes the deterministic vehicle model.
	match String(hazard_value):
		"mud":
			grip *= lerpf(1.0, 0.82, hazard_intensity)
		"spores":
			grip *= lerpf(1.0, 0.92, hazard_intensity)
			heat = minf(1.0, heat + dt * 0.025 * hazard_intensity)
		"rain":
			grip *= lerpf(1.0, 0.78, hazard_intensity)
		"crosswind":
			lane_velocity += sin(distance * 0.055 + seed * 0.13) * dt * 0.78 * hazard_intensity
		"current":
			lane_velocity += sin(distance * 0.041 + seed * 0.17) * dt * 1.05 * hazard_intensity
		"pressure":
			throttle *= lerpf(1.0, 0.88, hazard_intensity)
		"lava":
			heat = minf(1.0, heat + dt * 0.22 * hazard_intensity)
			armor = maxf(0.0, armor - dt * 1.5 * hazard_intensity)
		"eruption":
			heat = minf(1.0, heat + dt * 0.14 * hazard_intensity)
			_impact_velocity += sin(distance * 0.09 + seed) * dt * 0.32 * hazard_intensity
	if context.has("road_hit"):
		var hit: Vector2 = context.road_hit
		# A broken bridge still slows a jumping pilot. Only loose debris
		# can be cleared, structural shock at the gap remains unchanged.
		if String(hazard_value) == "debris" and context.get("loose_debris",false):
			hit *= support.debris
		if not hit.is_zero_approx():
			apply_hit(hit.x, hit.y)
	if _emp_time > 0.0:
		grip *= 0.55
		throttle *= 0.72

	if drive_id == "mono_gyro":
		if _was_drifting and not drifting:
			_drift_exit_thrust_time = MONOWHEEL_EXIT_THRUST_DURATION
			speed = minf(top_speed * 1.06, speed + acceleration * 0.16)
		_was_drifting = drifting

	var steering_power := handling * grip * support.traction * (1.25 * drift_grip if drifting else 0.92)
	var current_speed_ratio := speed / maxf(1.0, top_speed)
	var pair := Vector2.ONE
	if drive_enabled and race_active:
		_rail_cooldown = maxf(0.0, _rail_cooldown - dt)
		_contact_cooldown = maxf(0.0, _contact_cooldown - dt)
		drive.advance(dt, throttle, brake, steer, boost_requested, current_speed_ratio)
		pair = drive.power
	var power := (pair.x + pair.y) * 0.5
	steering_power *= lerpf(1.0, high_speed_steer, clampf(current_speed_ratio, 0.0, 1.0))
	if chassis_id == "hexapod" and current_speed_ratio < 0.45:
		steering_power *= 1.30
	var arc_ratio := 1.0
	if not frontier:
		# The bend is the signed angle over 18 m scaled by 2.2. The
		# inside arc is shorter but requires more lateral acceleration.
		# Cap the approximation in hairpins and at the edge of the road.
		var offset := clampf(lane, -offroad_lane, offroad_lane) * track_width * TrackSafetyType.LANE_SCALE
		arc_ratio += clampf(curvature * offset / (18.0 * 2.2), -0.07, 0.07)
		var desired_lane_velocity := steer * steering_power * (1.2 + speed / maxf(1.0, top_speed))
		if context.has("road_current"):
			desired_lane_velocity += float(context.road_current) * 0.26 * support.slide
		# The stronger side yaws the craft toward the weaker drive. The pilot
		# can always countersteer, including on a low-grip circuit.
		desired_lane_velocity += (pair.x - pair.y) * minf(steering_power * 0.40, 0.38) * minf(current_speed_ratio, 1.0) * (1.0 if boost_requested else throttle)
		# Left turns are positive around UP, positive lanes point right. Above
		# walking speed the vehicle runs wide unless the pilot steers into the bend.
		# Scale with lateral load, keeping enough steering authority on wet roads.
		var lateral_load := curvature * current_speed_ratio * current_speed_ratio / arc_ratio
		var push := lateral_load * 0.91 * support.slide / maxf(grip * handling, 0.70)
		var steering_limit := steering_power * (1.2 + current_speed_ratio) * 0.64 * minf(1.0, current_speed_ratio * current_speed_ratio)
		desired_lane_velocity += clampf(push, -steering_limit, steering_limit) * (0.50 if drifting else 1.0)
		desired_lane_velocity += support.bank_pull
		lane_velocity = move_toward(lane_velocity, desired_lane_velocity, (steer_response * 0.65 if drifting else steer_response) * dt * support.response)
		lane_velocity += _impact_velocity * dt
		_impact_velocity = move_toward(_impact_velocity, 0.0, 5.0 * dt)
		var was_at_rail := absf(lane) >= lane_limit - 0.001
		lane = clampf(lane + lane_velocity * dt, -lane_limit, lane_limit)
		if context.has("median"):
			var median := float(context.median)
			if lane * signf(median) < absf(median):
				lane = clampf(median, -lane_limit, lane_limit)
				lane_velocity = 0.0
		if drive_enabled and race_active and _rail_cooldown <= 0.0 and not was_at_rail and absf(lane) >= lane_limit - 0.001 and speed > 15.0:
			var severity := clampf(0.08 + absf(lane_velocity) * 0.23 + 0.12 * current_speed_ratio, 0.10, 0.68)
			if _shield_time <= 0.0:
				drive.strike(severity, signf(lane))
			_rail_cooldown = 0.85

	var offroad_amount := clampf((absf(lane) - offroad_lane) / maxf(0.04, lane_limit - offroad_lane), 0.0, 1.0)
	if chassis_id == "quadruped" and brake > 0.45 and speed > top_speed * 0.15:
		_recovery_time = maxf(_recovery_time, QUADRUPED_RECOVERY_DURATION)
	# The marked line assists the motor while accelerating. Regular boost
	# still has the higher cap, and both respect propulsion damage.
	var induction := float(context.get("induction", 0.0)) if throttle > 0.05 and brake < 0.1 and not boost_requested else 0.0
	var drive_force := acceleration * throttle * power * (1.0 + induction * 2.0)
	if convoy:
		drive_force *= convoy.thrust
	drive_force *= 1.22 if chassis_id == "quadruped" and _recovery_time > 0.0 else 1.0
	var brake_force := acceleration * (1.5 + 0.25 / mass) * brake * brake_factor
	var aerodynamic_drag := (0.012 + 0.010 * hazard_drag) * speed * speed / maxf(1.0, top_speed)
	var rolling_drag := 1.2 + offroad_amount * (13.0 / offroad_efficiency) * offroad_drag_factor() * support.soft_drag
	# Friction rises progressively near the barrier. A slow chassis can
	# always drive back out. The same rule applies to players and rivals.
	rolling_drag += smoothstep(0.0, 1.0, offroad_amount) * speed * 0.51
	var corner_drag := absf(curvature) * speed * (0.055 if drifting else 0.085) / maxf(0.65, handling)
	var previous_speed := speed
	speed += (drive_force + support.slope_force - brake_force - aerodynamic_drag - rolling_drag - corner_drag * support.corner_loss) * dt

	if boost_requested:
		boosting = true
		boost_energy = maxf(0.0, boost_energy - dt * 0.22 * heat_generation * (convoy.boost_cost if convoy else 1.0))
		heat = minf(1.0, heat + dt * 0.19 * heat_generation * (convoy.boost_heat if convoy else 1.0))
		speed += acceleration * 1.38 * dt * power
	else:
		var cooling := 0.105 if throttle < 0.6 else 0.055
		if drifting and absf(steer) > 0.25:
			boost_energy = minf(1.0, boost_energy + dt * 0.028)
			cooling = 0.145 if drive_id == "mono_gyro" else 0.075
		heat = maxf(0.0, heat - dt * cooling * (convoy.cooling if convoy else 1.0) / heat_generation)

	# All entrants read the same previous-step snapshots. The bonus feeds
	# the next pass and never cancels boost consumption or engine heat.
	if race_active and speed >= 22.0 and brake < 0.1 and offroad_amount <= 0.0 and not boosting and not drifting and _emp_time <= 0.0 and boost_energy < 1.0:
		drafting = _inside_wake(context)
		if drafting:
			boost_energy = minf(1.0, boost_energy + dt * 0.075 * (convoy.wake if convoy else 1.0))

	if heat >= 0.985:
		speed = minf(speed, top_speed * 0.72)
	var ability_speed_factor := 1.06 if drive_id == "mono_gyro" and _drift_exit_thrust_time > 0.0 else 1.0
	var allowed_speed := top_speed * maxf(1.23 if boosting or _plate_thrust > 0 else 1.0 + induction, ability_speed_factor)
	if context.get("boost_isolated", false):
		# The induction field bleeds excess speed smoothly. A charged pilot
		# can beat the short line on the viaduct by spending boost.
		allowed_speed = minf(allowed_speed, maxf(top_speed * 0.90, previous_speed - acceleration * dt))
	if power < 1.0:
		# Ease down to the damaged limit. A hit never teleports speed to a
		# lower cap and a repair never supplies free acceleration.
		var damaged_limit := allowed_speed * lerpf(0.44, 1.0, power)
		allowed_speed = minf(allowed_speed, maxf(damaged_limit, previous_speed - dt * 7.0))
	speed = clampf(speed, 0.0, allowed_speed)
	if frontier:
		frontier.advance(self, dt, steer, grip, speed_multiplier, throttle)
	else:
		distance += speed * speed_multiplier * dt / arc_ratio
		if context.has("shutter") and distance >= float(context.shutter_at):
			(context.shutter as Callable).call(self, context)
	if context.has("charge_distance") and distance >= float(context.charge_distance) and float(context.charge_distance) > _last_charge:
		_last_charge = float(context.charge_distance)
		context["charge_fired"] = _cross_service_plate(context.get("charge_kind", "CHARGE"))
	if convoy and convoy.total_gates > 0 and race_active and not convoy.on_time(dt, distance):
		mark_dnf("convoy_timeout")
		return snapshot()
	_update_lap_and_finish()

	if speed < 1.0 and throttle > 0.55:
		_stuck_time += dt
	elif offroad_amount > 0.9:
		_stuck_time += dt * 0.65
	else:
		_stuck_time = maxf(0.0, _stuck_time - dt * 1.5)
	if armor <= 0.0:
		mark_dnf("destroyed")
	return snapshot()


func ai_controls(context: Dictionary) -> Dictionary:
	if frontier:
		return frontier.controls(self,context.get("racers", []),float(context.get("elapsed",0.0)))
	var skill := float(GameDatabase.get_difficulty(difficulty_id).get("skill", 0.69))
	var curvature := clampf(float(context.get("curvature", 0.0)), -1.0, 1.0)
	var curvature_ahead := clampf(float(context.get("curvature_ahead", curvature)), -1.0, 1.0)
	var curvature_far := clampf(float(context.get("curvature_far", curvature_ahead)), -1.0, 1.0)
	var personality := _ai_personality(ai_trait)
	var position_value := maxi(1, int(context.get("position", position)))
	var adaptive_push := clampf((position_value - 1) * 0.018, 0.0, 0.10) if ai_trait in ["adaptive", "opportunist"] else 0.0
	var anticipation := clampf(0.48 + ai_precision * 0.42 + float(personality.get("anticipation", 0.0)), 0.45, 0.96)
	var planned_curvature := lerpf(curvature, curvature_ahead, anticipation)
	planned_curvature = lerpf(planned_curvature, curvature_far, anticipation * 0.24)

	# Outside/inside/outside racing line: prepare on the opposite side of the
	# upcoming bend, then converge smoothly toward its apex.
	var entry_weight := clampf((absf(planned_curvature) - absf(curvature)) * 2.2 + 0.45, 0.16, 0.86)
	var target_lane := planned_curvature * entry_weight * (0.64 + ai_precision * 0.20)
	target_lane -= curvature * (1.0 - entry_weight) * 0.46
	if chassis_id in ["hover", "orb", "tracked"]:
		target_lane += (planned_curvature - curvature) * 0.12
	elif chassis_id in ["quadruped", "hexapod", "monowheel"]:
		target_lane -= curvature * 0.09
	if context.has("line_target"):
		target_lane = float(context.line_target)
	var wave_amplitude := maxf(0.018, (0.17 - skill * 0.10) * float(personality.get("line_noise", 1.0)))
	target_lane += sin(distance * 0.0105 + seed * 0.731) * wave_amplitude

	var ai_lane_limit := maxf(0.46, lane_limit - 0.05)
	var hazard_now := _hazard_drag(context.get("hazard", ""))
	var hazard_ahead := _hazard_drag(context.get("hazard_ahead", ""))
	var hazard_far := _hazard_drag(context.get("hazard_far", ""))
	var hazard_load := maxf(hazard_now, maxf(hazard_ahead * 0.88, hazard_far * 0.62))
	if hazard_ahead > 0.18 or hazard_far > 0.28:
		var avoidance_sample: Dictionary = context.get("hazard_sample_ahead", {})
		if hazard_ahead <= 0.18:
			avoidance_sample = context.get("hazard_sample_far", {})
		var safe_lane := TrackHazardSystemType.avoidance_target(avoidance_sample, lane, ai_lane_limit, seed)
		target_lane = lerpf(target_lane, safe_lane, clampf(0.58 + ai_precision * 0.26, 0.58, 0.84))

	var traffic := _traffic_ahead(context)
	var blocked := false
	if bool(traffic.get("found", false)):
		var traffic_gap := float(traffic.get("gap", 999.0))
		var traffic_lane := float(traffic.get("lane", 0.0))
		var traffic_width := float(traffic.get("vehicle_width", vehicle_width))
		var lane_gap := traffic_lane - lane
		var required_pass_delta := ((vehicle_width + traffic_width) * 0.5 + TrackSafetyType.PASSING_GAP_METERS) / (track_width * TrackSafetyType.LANE_SCALE)
		# When side by side, a trailing driver squeezed against a rival
		# should lift until the two bodies have separated laterally.
		var lateral_clearance := absf(lane_gap) * track_width * TrackSafetyType.LANE_SCALE - (vehicle_width + traffic_width) * 0.5
		blocked = traffic_gap < vehicle_length and lateral_clearance < 0.25
		if ai_trait == "rammer" and traffic_gap < 12.0 and ai_aggression > 0.62:
			target_lane = lerpf(target_lane, traffic_lane, 0.30)
		elif traffic_gap < 34.0 and absf(lane_gap) < required_pass_delta:
			target_lane = _passing_target_lane(traffic_lane, required_pass_delta, ai_lane_limit, position_value)
			if traffic.left <= traffic.right and traffic_gap < vehicle_length + 7.0:
				var room := absf(clampf(target_lane, traffic.left, traffic.right) - traffic_lane)
				blocked = blocked or room < required_pass_delta * 0.88

	if drive_enabled and context.has("service_lane") and hazard_now < 0.45:
		var service_lane := clampf(float(context.service_lane), -ai_lane_limit, ai_lane_limit)
		var distance_to_pad := float(context.service_distance)
		var reachable := absf(service_lane - lane) * 0.64 * speed <= distance_to_pad + 18.0
		if reachable and not (traffic.get("found", false) and absf(float(traffic.lane) - service_lane) < 0.21):
			target_lane = lerpf(target_lane, service_lane, smoothstep(0.0, 42.0, 95.0 - distance_to_pad))
	if context.has("junction_target"):
		target_lane = float(context.junction_target)
	# Don't cut back to the apex or a repair strip before the rear clears.
	# A boxed-in driver holds its line, then lifts to let the pack separate.
	if float(traffic.left) > float(traffic.right):
		target_lane = lane
		blocked = true
	else:
		target_lane = clampf(target_lane, traffic.left, traffic.right)
	target_lane = clampf(target_lane, -ai_lane_limit, ai_lane_limit)
	var compensation := curvature * pow(speed / top_speed, 2.0) * (0.22 + ai_precision * 0.13)
	var compromised := false
	var ease_off := false
	if drive_enabled:
		var pair := drive.power
		compensation += (pair.x - pair.y) * (0.08 + ai_precision * 0.06)
		compromised = minf(pair.x, pair.y) < 0.83
		ease_off = minf(pair.x, pair.y) < 0.60 or maxf(drive.thermal.x, drive.thermal.y) > 0.80
	var raw_steer := clampf((target_lane - lane) * (1.70 + ai_precision * 1.20) - compensation, -1.0, 1.0)
	_ai_steer_memory = move_toward(_ai_steer_memory, raw_steer, 0.085 + ai_precision * 0.11)
	var steer := clampf(_ai_steer_memory, -1.0, 1.0)
	var corner_load := maxf(absf(curvature), maxf(absf(curvature_ahead) * 0.92, absf(curvature_far) * 0.70))
	var conservative_factor := 0.12 if ai_trait == "defensive" else 0.0
	var target_speed_ratio := 1.04 + float(personality.get("pace", 0.0)) + adaptive_push
	target_speed_ratio -= corner_load * (0.55 - skill * 0.25 - ai_risk * 0.08)
	target_speed_ratio -= hazard_load * (0.22 + conservative_factor - ai_risk * 0.07)
	if bool(traffic.get("found", false)) and float(traffic.get("gap", 999.0)) < 10.0 and ai_trait != "rammer":
		target_speed_ratio -= 0.08
	if blocked:
		target_speed_ratio -= 0.12
	target_speed_ratio = clampf(target_speed_ratio, 0.46, 1.075)
	var speed_ratio := speed / maxf(1.0, top_speed)
	var throttle := 1.0 if speed_ratio < target_speed_ratio else clampf(0.16 + ai_risk * 0.24, 0.16, 0.40)
	var brake := clampf((speed_ratio - target_speed_ratio) * (3.0 + ai_precision * 0.9), 0.0, 1.0)
	if hazard_load > 0.4:
		throttle *= 0.78 + skill * 0.15
	var drift_threshold := 0.50 + (1.0 - skill) * 0.12 - (0.10 if ai_trait == "drifter" else 0.0)
	var boost_heat_limit := 0.70 + ai_risk * 0.16
	if ease_off and speed_ratio > 0.45:
		throttle = minf(throttle, 0.23 + 0.12 * ai_risk)
	return {
		"throttle": throttle,
		"brake": brake,
		"steer": steer,
		"drift": corner_load > drift_threshold and speed_ratio > 0.42 and hazard_now < 0.48,
		"boost": not blocked and not compromised and (context.get("shutter_boost", false) or (corner_load < 0.18 and absf(curvature_ahead) < 0.22 and speed_ratio > 0.58 and boost_energy > (0.19 + (1.0 - ai_risk) * 0.13) and heat < boost_heat_limit)),
	}


func _passing_target_lane(traffic_lane: float, required_delta: float, ai_lane_limit: float, position_value: int) -> float:
	var safe_limit := maxf(0.05, ai_lane_limit)
	var separation := maxf(0.02, required_delta)
	var left_target := clampf(traffic_lane - separation, -safe_limit, safe_limit)
	var right_target := clampf(traffic_lane + separation, -safe_limit, safe_limit)
	var pass_side := -1.0
	if lane > traffic_lane + 0.04:
		pass_side = 1.0
	elif absf(lane - traffic_lane) <= 0.04:
		pass_side = -1.0 if posmod(seed + position_value, 2) == 0 else 1.0
		var left_clearance := traffic_lane - left_target
		var right_clearance := right_target - traffic_lane
		if pass_side < 0.0 and left_clearance + 0.0001 < right_clearance:
			pass_side = 1.0
		elif pass_side > 0.0 and right_clearance + 0.0001 < left_clearance:
			pass_side = -1.0
	var explicit_target := left_target if pass_side < 0.0 else right_target
	# Once committed to a side, never steer back toward the obstacle merely
	# because the authored racing line is closer to the track centre.
	if pass_side < 0.0:
		explicit_target = minf(lane, explicit_target)
	else:
		explicit_target = maxf(lane, explicit_target)
	return clampf(explicit_target, -safe_limit, safe_limit)


func _inside_wake(context: Dictionary) -> bool:
	if frontier:
		return frontier.in_wake(racer_id, context.get("racers", []))
	var traffic: Variant = context.get("racers", [])
	if not traffic is Array:
		return false
	for value: Variant in traffic:
		if not value is Dictionary:
			continue
		var lead: Dictionary = value
		if lead.get("racer_id", "") == racer_id or float(lead.get("speed", 0.0)) < 22.0:
			continue
		if lead.get("finished", false) or lead.get("dnf", false) or lead.get("eliminated", false):
			continue
		var gap := float(lead.get("distance", 0.0)) - distance
		var clearance := (vehicle_length + float(lead.get("vehicle_length", vehicle_length))) * 0.5
		if gap < clearance + 1.0 or gap > 30.0:
			continue
		var offset := absf(lane - float(lead.get("lane", 0.0))) * track_width * TrackSafetyType.LANE_SCALE
		if offset <= 0.52 * float(lead.get("vehicle_width", vehicle_width)) + 0.45:
			return true
	return false


func _traffic_ahead(context: Dictionary) -> Dictionary:
	var racers_value: Variant = context.get("racers", [])
	if not racers_value is Array:
		return {"found": false, "left": -lane_limit, "right": lane_limit}
	var best_gap := INF
	var best_lane := 0.0
	var best_width := vehicle_width
	var left := -lane_limit
	var right := lane_limit
	var metres_per_lane := track_width * TrackSafetyType.LANE_SCALE
	for value: Variant in racers_value:
		if not value is Dictionary:
			continue
		var state: Dictionary = value
		if String(state.get("racer_id", "")) == racer_id or bool(state.get("finished", false)) or bool(state.get("dnf", false)) or bool(state.get("eliminated", false)):
			continue
		var gap := float(state.get("distance", 0.0)) - distance
		var clearance := (vehicle_length + float(state.get("vehicle_length", vehicle_length))) * 0.5
		if absf(gap) <= clearance + TrackSafetyType.PASSING_GAP_METERS:
			var other_lane := float(state.get("lane", 0.0))
			var spacing := (vehicle_width + float(state.get("vehicle_width", vehicle_width))) * 0.5
			var margin := (spacing + TrackSafetyType.PASSING_GAP_METERS) / metres_per_lane
			if other_lane > lane or (other_lane == lane and String(state.get("racer_id", "")) > racer_id):
				right = minf(right, other_lane - margin)
			else:
				left = maxf(left, other_lane + margin)
		if gap > 0.0 and gap < best_gap and gap <= 42.0:
			best_gap = gap
			best_lane = float(state.get("lane", 0.0))
			best_width = maxf(1.0, float(state.get("vehicle_width", vehicle_width)))
	return {"found": best_gap < INF, "gap": best_gap, "lane": best_lane, "vehicle_width": best_width, "left": left, "right": right}


func _ai_personality(trait_id: String) -> Dictionary:
	match trait_id:
		"aggressive": return {"aggression": 0.18, "risk": 0.12, "precision": -0.03, "pace": 0.012, "line_noise": 1.15}
		"technical": return {"aggression": -0.03, "risk": -0.02, "precision": 0.09, "anticipation": 0.10, "line_noise": 0.55}
		"defensive": return {"aggression": -0.18, "risk": -0.14, "precision": 0.04, "anticipation": 0.08, "pace": -0.012, "line_noise": 0.65}
		"opportunist": return {"aggression": 0.07, "risk": 0.05, "precision": 0.03, "anticipation": 0.04, "line_noise": 0.80}
		"clean_line": return {"aggression": -0.05, "risk": -0.04, "precision": 0.11, "anticipation": 0.09, "line_noise": 0.28}
		"rammer": return {"aggression": 0.24, "risk": 0.15, "precision": -0.06, "pace": 0.008, "line_noise": 1.20}
		"strategist": return {"aggression": -0.01, "risk": 0.00, "precision": 0.08, "anticipation": 0.14, "line_noise": 0.48}
		"drifter": return {"aggression": 0.08, "risk": 0.10, "precision": 0.01, "pace": 0.010, "line_noise": 0.82}
		_: return {"aggression": 0.0, "risk": 0.0, "precision": 0.02, "anticipation": 0.05, "line_noise": 0.72}


func apply_hit(damage: float, lateral_impulse: float = 0.0, contact: bool = false, mechanical: bool = true) -> void:
	if finished or dnf or eliminated:
		return
	var shield_factor := 0.15 if _shield_time > 0.0 else 1.0
	var applied_damage := maxf(0.0, damage)
	var control_factor := 1.0
	var momentum_loss_factor := 1.0
	match chassis_id:
		"biped":
			control_factor = BIPED_CONTROL_FACTOR
		"tripod":
			control_factor = TRIPOD_CONTROL_FACTOR
			applied_damage *= 0.88
		"octopod":
			control_factor = 0.72
			momentum_loss_factor = 0.45
		"orb":
			control_factor = 0.36
	# Sustained rubbing already slows both drivers and can wear a drive.
	# Spare the hull on glancing contacts, keep full damage on heavy rams.
	var hull_damage := applied_damage
	if drive_enabled and contact:
		hull_damage *= lerpf(0.25, 1.0, smoothstep(0.32, 1.30, applied_damage))
	var collision_factor := convoy.impact if convoy and contact else 1.0
	armor = maxf(0.0, armor - hull_damage * shield_factor * collision_factor)
	if drive_enabled and mechanical and _shield_time <= 0.0 and applied_damage > 0.0:
		# A physical shove points away from the contact. Ignore light rubbing
		# and debounce sustained contacts separately from weapons and rails.
		var side := -signf(lateral_impulse)
		if not contact:
			drive.strike(applied_damage / 35.0, side)
		elif applied_damage > 0.52 and _contact_cooldown <= 0.0:
			if convoy:
				convoy.hits += 1
			drive.strike(clampf((applied_damage - 0.32) * 0.37, 0.0, 0.48) * collision_factor, side)
			_contact_cooldown = 0.65
	_impact_velocity += lateral_impulse / maxf(0.5, mass) * shield_factor * control_factor
	speed *= clampf(1.0 - applied_damage * 0.003 / mass * momentum_loss_factor, 0.68, 1.0)
	if chassis_id == "quadruped":
		_recovery_time = maxf(_recovery_time, QUADRUPED_RECOVERY_DURATION)
	elif chassis_id == "orb" and not is_zero_approx(lateral_impulse):
		_last_impact_thrust = absf(lateral_impulse) * acceleration * 0.42 * shield_factor
		speed = minf(top_speed * 1.08, speed + _last_impact_thrust)
	_stuck_time = 0.0


func apply_emp(duration: float = 1.8) -> void:
	if _shield_time <= 0.0:
		_emp_time = maxf(_emp_time, maxf(0.0, duration))


# Service plates work in item-free events too. They never consume a held
# item and _last_charge prevents farming the same service after a reset.
func _cross_service_plate(kind: String) -> bool:
	if finished or dnf or eliminated:
		return false
	match kind:
		"FROID":
			heat = 0.0
			boost_energy = minf(1.0, boost_energy + 0.5)
		"BOUCLIER":
			_shield_time = maxf(_shield_time, 4.0)
		"RÉPARATION":
			armor = minf(armor_max, armor + armor_max * 0.34)
			service_drive()
		"POUSSÉE":
			_plate_thrust = 0.24
			speed = minf(top_speed * 1.23, speed + top_speed * 0.22)
			boost_energy = minf(1.0, boost_energy + 0.36)
		_:
			return apply_boost_pad()
	return true


## Boost pads recharge the reactor directly and never touch the held item slot.
func apply_boost_pad() -> bool:
	if finished or dnf or eliminated:
		return false
	boost_energy = 1.0
	heat = maxf(0.0, heat - BOOST_PAD_COOLING)
	return true


func apply_ground_mine(damage: float = 18.0, lateral_impulse: float = 0.48) -> bool:
	if _clears_mines() or finished or dnf or eliminated:
		return false
	apply_hit(damage, lateral_impulse)
	return true


func _clears_mines() -> bool:
	return drive_id in ["hover_skids", "twin_antigrav"] or support.pose.w > 0.34


func service_drive() -> bool:
	if not drive_enabled or finished or dnf or eliminated or drive.power == Vector2.ONE:
		return false
	drive.repair()
	if convoy:
		convoy.coasting = 0.0
	return true


func contact_damage_multiplier() -> float:
	var multiplier := 1.65 if chassis_id == "octopod" else 1.0
	match drive_id:
		"treads": multiplier = maxf(multiplier, 1.38)
		"multi_support": multiplier = maxf(multiplier, 1.08)
		"articulated_rail": multiplier = maxf(multiplier, 1.12)
	return multiplier


func offroad_drag_factor() -> float:
	match drive_id:
		"twin_antigrav": return 0.12
		"hover_skids": return 0.16
		"multi_support": return 0.38
		"treads": return 0.44
		"ducted_fans": return 0.68
		"sphere_drive": return 0.72
		"mecha_legs": return 0.82
		"mono_gyro": return 0.92
		"articulated_rail": return 1.05
		"wheels": return 1.10
		_: return 1.0


func chassis_ability_id() -> String:
	match chassis_id:
		"biped": return "heavy_step"
		"tripod": return "vector_anchor"
		"quadruped": return "predator_stride"
		"hexapod": return "adaptive_steps"
		"octopod": return "distributed_ram"
		"hover": return "magnetic_cushion"
		"tracked": return "twin_pod_thrust"
		"monowheel": return "lean_drift"
		"orb": return "inertial_rebound"
		"centurion": return "ground_effect"
		_: return "standard"


func chassis_ability_snapshot() -> Dictionary:
	var ability := {"id": chassis_ability_id(), "active": false}
	match chassis_id:
		"biped":
			ability.active = support.pose.w > 0.0
			ability.merge({"control_loss_factor": BIPED_CONTROL_FACTOR, "control_disruption": absf(_impact_velocity), "heavy_gait": true, "throttle_response": throttle_response}, true)
		"tripod":
			ability.merge({"control_loss_factor": TRIPOD_CONTROL_FACTOR, "control_disruption": absf(_impact_velocity)}, true)
		"quadruped":
			ability.merge({"active": _recovery_time > 0.0, "recovery_time": _recovery_time, "drive_factor": 1.22}, true)
		"hexapod":
			ability.merge({"low_speed_steering_factor": 1.30}, true)
		"octopod":
			ability.merge({"contact_damage_factor": contact_damage_multiplier(), "momentum_loss_factor": 0.45}, true)
		"hover":
			ability.merge({"stabilized_frame": true}, true)
		"tracked":
			ability.merge({"twin_pods": true, "high_speed_steer": high_speed_steer, "throttle_response": throttle_response}, true)
		"monowheel":
			ability.merge({"gyro_frame": true, "lean_steering": true, "drift_grip": drift_grip}, true)
		"orb":
			ability.merge({"active": _last_impact_thrust > 0.0, "impact_thrust": _last_impact_thrust, "control_loss_factor": 0.36}, true)
		"centurion":
			ability.merge({"ground_effect": true, "crosswind_drag": _hazard_drag("crosswind"), "high_speed_steer": high_speed_steer}, true)
	return ability


func locomotion_ability_snapshot() -> Dictionary:
	var mine_immune := _clears_mines()
	return {
		"id": "drive_%s" % drive_id,
		"drive_id": drive_id,
		"locomotion_id": locomotion_id,
		"mount_id": mount_id,
		"mine_immune": mine_immune,
		"offroad_drag_factor": offroad_drag_factor(),
		"contact_damage_factor": contact_damage_multiplier(),
		"sand_drag": _hazard_drag("sand"),
		"mud_drag": _hazard_drag("mud"),
		"debris_drag": _hazard_drag("debris"),
		"active": drive_id == "mono_gyro" and _drift_exit_thrust_time > 0.0,
		"exit_thrust_time": _drift_exit_thrust_time if drive_id == "mono_gyro" else 0.0,
		"drift_cooling": 0.145 if drive_id == "mono_gyro" else 0.075,
	}


func ability_profile_snapshot() -> Dictionary:
	var chassis_ability := chassis_ability_snapshot()
	var drive_ability := locomotion_ability_snapshot()
	var profile := chassis_ability.duplicate(true)
	profile["chassis"] = chassis_ability
	profile["locomotion"] = drive_ability
	profile["drive_id"] = drive_id
	profile["locomotion_id"] = locomotion_id
	profile["mine_immune"] = bool(drive_ability.get("mine_immune", false))
	profile["offroad_drag_factor"] = offroad_drag_factor()
	profile["contact_damage_factor"] = contact_damage_multiplier()
	profile["active"] = bool(chassis_ability.get("active", false)) or bool(drive_ability.get("active", false))
	return profile


func grant_item(item_id: String) -> bool:
	if not item.is_empty() or GameDatabase.get_item(item_id).is_empty():
		return false
	item = item_id
	return true


func use_item() -> String:
	var used_item := item
	item = ""
	match used_item:
		"shield":
			_shield_time = maxf(_shield_time, 4.0)
		"repair":
			armor = minf(armor_max, armor + armor_max * 0.34)
			if drive_enabled:
				drive.repair()
		"overdrive":
			boost_energy = 1.0
			heat = maxf(0.0, heat - 0.38)
	return used_item


func can_reset() -> bool:
	return not finished and not dnf and not eliminated and _reset_cooldown <= 0.0 and (frontier != null or _stuck_time >= RESET_STUCK_DELAY or absf(lane) >= lane_limit - 0.03)


func reset_to_checkpoint(checkpoint_distance: float, checkpoint_lane: float = 0.0) -> bool:
	if not can_reset():
		return false
	if frontier:
		checkpoint_distance = frontier.reset(self)
		checkpoint_lane = 0
		speed = 0.0
	support = GroundResponse.new()
	distance = clampf(checkpoint_distance, 0.0, track_length * total_laps)
	lane = clampf(checkpoint_lane, -0.7, 0.7)
	lane_velocity = 0.0
	speed = minf(speed, top_speed * 0.22)
	heat = minf(heat, 0.55)
	_stuck_time = 0.0
	_reset_cooldown = RESET_COOLDOWN
	if chassis_id == "quadruped":
		_recovery_time = maxf(_recovery_time, QUADRUPED_RECOVERY_DURATION)
	return true


func eliminate(elimination_reason: String = "eliminated") -> void:
	if finished or dnf:
		return
	eliminated = true
	dnf = true
	reason = elimination_reason
	boosting = false
	drafting = false


func mark_dnf(dnf_reason: String = "timeout") -> void:
	if finished:
		return
	dnf = true
	reason = dnf_reason
	boosting = false
	drafting = false


func set_position(value: int) -> void:
	position = maxi(1, value)


func race_distance() -> float:
	return maxf(0.0, distance)


func normalized_progress() -> float:
	return clampf(maxf(0.0, distance) / (track_length * total_laps), 0.0, 1.0)


func snapshot() -> Dictionary:
	var measured := frontier.ground_speed if frontier else speed
	var state := {
		"racer_id": racer_id,
		"display_name": display_name,
		"chassis_id": chassis_id,
		"race_category_id": race_category_id,
		"locomotion_id": locomotion_id,
		"drive_id": drive_id,
		"mount_id": mount_id,
		"support": support.pose,
		"division_id": _division_id,
		"pilot_id": pilot_id,
		"ai_trait": ai_trait,
		"ai_aggression": ai_aggression,
		"ai_precision": ai_precision,
		"is_player": is_player,
		"distance": distance,
		"lane": lane,
		"track_width": track_width,
		"steer": clampf(lane_velocity / 1.65, -1.0, 1.0),
		"vehicle_width": vehicle_width,
		"vehicle_length": vehicle_length,
		"lane_limit": lane_limit,
		"offroad_lane": offroad_lane,
		"vehicle_height": vehicle_height,
		"speed": measured,
		"speed_ratio": clampf(measured / maxf(1.0, top_speed), 0.0, 1.23),
		"lap": lap,
		"laps_completed": laps_completed,
		"total_laps": total_laps,
		"position": position,
		"armor": armor,
		"max_armor": armor_max,
		"armor_ratio": clampf(armor / maxf(1.0, armor_max), 0.0, 1.0),
		"heat": heat,
		"heat_ratio": heat,
		"drive_wear": drive.wear,
		"drive_heat": drive.thermal,
		"drive_output": drive.power,
		"drive_repaired": drive.confirmation > 0.0,
		"boost_energy": boost_energy,
		"item": item,
		"boosting": boosting,
		"drafting": drafting,
		"brake": brake_input,
		"drifting": drift_active,
		"throttle": _throttle_memory,
		"shield_time": _shield_time,
		"emp_time": _emp_time,
		"shielded": _shield_time > 0.0,
		"ability": ability_profile_snapshot(),
		"finished": finished,
		"finish_time": finish_time,
		"dnf": dnf,
		"eliminated": eliminated,
		"reason": reason,
		"can_reset": can_reset(),
	}
	if frontier:
		frontier.write(state)
	return state


func _update_lap_and_finish() -> void:
	var total_distance := track_length * total_laps
	laps_completed = clampi(floori(maxf(0.0, distance) / track_length), 0, total_laps)
	lap = clampi(laps_completed + 1, 1, total_laps)
	if distance >= total_distance:
		distance = total_distance
		laps_completed = total_laps
		lap = total_laps
		finished = true
		finish_time = _last_elapsed
		reason = "finished"
		boosting = false
		drafting = false


func _hazard_drag(hazard: Variant) -> float:
	if hazard is int or hazard is float:
		return clampf(float(hazard), 0.0, 1.0)
	if hazard is Dictionary:
		var hazard_data: Dictionary = hazard
		return clampf(float(hazard_data.get("drag", hazard_data.get("strength", 0.0))), 0.0, 1.0)
	var hazard_id := String(hazard)
	if drive_id == "treads" and hazard_id in ["sand", "debris", "mud"]:
		return 0.10 if hazard_id == "mud" else 0.0
	if drive_id == "hover_skids" and hazard_id in ["sand", "mud"]:
		return 0.03 if hazard_id == "sand" else 0.06
	if drive_id == "twin_antigrav" and hazard_id in ["sand", "mud", "debris"]:
		match hazard_id:
			"sand": return 0.02
			"mud": return 0.04
			_: return 0.08
	if drive_id == "multi_support" and hazard_id in ["sand", "mud", "debris"]:
		match hazard_id:
			"sand": return 0.34 / offroad_efficiency
			"mud": return 0.28 / offroad_efficiency
			_: return 0.16
	if drive_id == "ducted_fans" and hazard_id in ["rain", "current", "pressure"]:
		match hazard_id:
			"rain": return 0.08
			"current": return 0.10
			_: return 0.12
	if chassis_id == "centurion" and hazard_id in ["debris", "gravity", "crosswind"]:
		match hazard_id:
			"debris": return 0.06
			"gravity": return 0.09
			_: return 0.11
	match hazard_id:
		"sand": return 0.60 / offroad_efficiency
		"ice": return 0.28
		"gravity": return 0.36
		"debris": return 0.24
		"vent": return 0.20
		"mud": return 0.52 / offroad_efficiency
		"spores": return 0.16
		"rain": return 0.18
		"crosswind": return 0.27
		"current": return 0.34
		"pressure": return 0.23
		"lava": return 0.48
		"eruption": return 0.40
		_: return 0.0


func _grid_lane(index: int) -> float:
	return TrackSafetyType.grid_lane(index)
