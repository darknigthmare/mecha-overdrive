extends RefCounted
## Planar motion for the open territories. Race distance is *derived* from
## cleared gates and never determines the racer's position or heading.

const Course := preload("res://scripts/world/frontier_course.gd")
const Rush := preload("res://scripts/race/frontier_rush.gd")
var hunt: Rush
# A staggered front three and a second row leave a central line for the
# player. The first 34 m are part of the actual drive, including draft.
const COLUMNS := [0.0,-15.0,0.0,15.0,-22.5,-7.5,7.5,22.5]
const ROWS := [2,0,0,0,1,1,1,1]

var course: Course
var roam: bool
var p: Vector2
var yaw: float
var motion: float
var turn := 0.0
var next := 1
var last_pad := 0
var rough := 0.0
var current := 0.0
var _ford_choice := -1
var choices := 0
var _selected := -1
var _bearing := ""
var reversing := false
var resets := 0
var hit := 0.0
var edge := false
var travelled := 0.0
var ground_speed := 0.0
var deck := -1
var from_end := 0
var crossings := 0
var last_deck := -1
var used_lanes := 0
var _time_stalled := 0.0
var _closest := INF
var _reverse_speed := 0.0
var _boost_run := false
var _hit_delay := 0.0
var _pad_skipped := 0
var _grade_from := Vector2.INF
var _grade_yaw := 0.0
var _grade_deck := -2
var _relief := Vector3.ZERO

# Induction launch. In a territory the magnetic field follows the ground.
# The resulting clearance is a parabola above that local datum. Peak < 6.3 m.
const GRAVITY := 24.0
const MIN_LAUNCH := 24.0
var lift := 0.0
var vertical := 0.0
var flight := -1
var takeoff := Vector2.ZERO
var flight_m := 0.0
var jumps := 0
var landing := 0.0
var last_flight := -1
var clean := true
var _lock := -1


func _init(chart: Course, free: bool, grid: int) -> void:
	course = chart
	roam = free
	if course.rush and not free:
		hunt = Rush.new(chart,grid)
	var forward := course.route[0].direction_to(course.route[1])
	var row: int = ROWS[grid%8]
	var column: float = COLUMNS[grid%8]
	p = course.route[0] if roam else course.route[0] - forward * (row * 17.0) - forward.orthogonal() * column
	yaw = forward.angle()
	motion = yaw


## One wheelbase per sample. Do not mistake a reset or entering a bridge
## for a crest, and refresh after steering even if pivoting on the spot.
func relief() -> Vector3:
	var gap := p.distance_squared_to(_grade_from)
	if _grade_deck != deck or gap > 9.0 or absf(angle_difference(_grade_yaw, yaw)) > 0.12:
		var axes := course.raised(p, yaw, deck).basis
		var rise := -axes.z.y
		var change := rise - _relief.x if _grade_deck == deck and gap < 25.0 else 0.0
		_relief = Vector3(rise, axes.x.y, change)
		_grade_from = p
		_grade_yaw = yaw
		_grade_deck = deck
	return _relief


func surface_factor(seconds := 0.0) -> float:
	current = 0.0
	if deck>=0:
		rough=0.0
		return 1.12
	rough = course.loose(p,course.bed(p))
	if not course.fords.is_empty():
		var wet := course.inundation(p,seconds,rough)
		rough = wet.x
		current = wet.y*(1.0-smoothstep(0.1,1.5,lift))
		return 1.10-rough*0.23-current*0.16
	match course.climate_index:
		0: return 1.07 - rough * 0.18
		1: return 1.10 - rough * 0.23
		3: return 1.16 - rough * 0.31
		4: return 1.14 - rough * 0.24
		5: return 1.09 - rough * 0.32
		_: return 1.12 - rough * 0.40


func advance(racer: RacerState, dt: float, steer: float, grip: float, multiplier: float, throttle: float) -> void:
	hit = 0.0
	_hit_delay = maxf(0.0,_hit_delay - dt)
	var speed: float = racer.speed
	var ratio := clampf(speed / racer.top_speed,0,1.2)
	var airborne_drive: bool = racer.drive_id in ["hover_skids","twin_antigrav","ducted_fans"]
	var steer_grip := lerpf(grip,maxf(0.90,grip),0.64 if airborne_drive else 0.18) * racer.support.traction
	# Pivot even at rest. The mass and servos affect both initial turn-in
	# and how far the velocity vector continues to slide after release.
	var authority := lerpf(2.42,1.64,minf(1,ratio))
	authority *= clampf(0.7 + 0.3 * racer.handling,0.84,1.18) * lerpf(1.0, racer.high_speed_steer,0.36 * ratio)
	authority *= lerpf(1.0,steer_grip,0.50 * ratio)
	# Tight low-speed reversals after a hand-off use differential thrust.
	# Full lock diverts idle drive power to yaw until the pilot accelerates.
	var pivot := smoothstep(0.76,1.0,absf(steer)) * (1.0-smoothstep(19.0,31.0,speed))
	authority *= 1.0 + 0.34 * pivot * (1.0 - throttle)
	if racer.drift_active:
		authority *= 1.45 * lerpf(1.0, racer.drift_grip,0.44)
	if lift>0.0:
		authority *= lerpf(1.0,0.78 if airborne_drive else 0.65,smoothstep(0,2.4,lift))
	var response := clampf(racer.steer_response * 1.95 / sqrt(racer.mass),6.5,23)
	turn = lerpf(turn,steer * authority,1.0-exp(-response*dt*racer.support.response))
	yaw = wrapf(yaw + turn * dt,-PI,PI)
	var adhesion := lerpf(22.0,8.0,minf(1,ratio)) * steer_grip / (sqrt(racer.mass)*racer.support.slide)
	if racer.drift_active:
		adhesion *= 0.50
	motion = wrapf(lerp_angle(motion,yaw,1.0-exp(-maxf(2.6,adhesion)*dt)),-PI,PI)
	var drag: float = rough * racer.offroad_drag_factor() / maxf(0.65,racer.offroad_efficiency)
	var resistance: float = [0.175,0.1125,0.05,0.16,0.139,0.081][course.climate_index]
	drag *= (1.0 - smoothstep(0.0,1.3,lift)) * racer.support.soft_drag
	var velocity := speed * multiplier * clampf(1.0-drag*resistance,0.74,1.0)
	velocity *= 1.0-current*(0.17 if airborne_drive else 0.32)
	if speed < 0.1 and racer.brake_input > 0.55 and throttle < 0.05:
		_reverse_speed = move_toward(_reverse_speed,12.0,dt*11.0)
	else:
		_reverse_speed = move_toward(_reverse_speed,0.0,dt*32.0)
	reversing = _reverse_speed > 0.1
	var old := p
	p += Vector2.from_angle(motion) * ((velocity-_reverse_speed) * dt)
	_collide(racer,old)
	_road_level(old,racer.vehicle_width,racer)
	# Count actual motion, excluding corrections, recoveries and grid pushes.
	var meters := minf(old.distance_to(p),absf(velocity-_reverse_speed)*dt)
	ground_speed = meters / maxf(dt,0.00001)
	travelled += meters
	_fly(dt,racer)
	racer.lane_velocity = clampf(turn / authority,-1,1) * 1.65
	if roam:
		if flight<0 and deck<0:
			_roam_launch(racer)
		if not racer.boosting:
			racer.boost_energy = minf(1,racer.boost_energy + dt * 0.10)
		return
	if next >= course.route.size():
		return
	if deck<0 and last_pad < next and course.pads[next] != Course.VOID and p.distance_squared_to(course.pads[next]) <= Course.PAD * Course.PAD:
		last_pad = next
		_charge(racer,course.springs[next])
	if hunt:
		_hunt_step(racer,old,dt)
		return
	_gate_step(racer,old,dt)


# Decide once per fork for a rival. A pack always contains both
# conservative pilots and charge hunters, even on identical chassis.
func _pick(racer: RacerState, index: int) -> bool:
	var style := posmod(racer.grid_index * 3 + course.climate_index + index,8)
	var need := (1.0-racer.boost_energy)*2.1 + racer.heat + racer.ai_risk
	return style < floori(clampf(1.7+need,2,6))


func plan(value: String) -> void:
	if roam or next!=1 or not Course.Atlas.bearing_valid(course.id,value): return
	_bearing=value
	if hunt: hunt.plan(value)


func _plan_fork() -> void:
	if _bearing.is_empty() or not course.forks.has(next): return
	_selected=next
	choices=(choices & 7) | (8 if _bearing[floori(next/3.0)]=="O" else 0)


# Looking at a gate changes the suggested line. Both gates stay active
# until the swept chassis hits either one, including during a drift.
func _suggest() -> void:
	var a := course.route[next]-p
	var b: Vector2 = course.forks[next]-p
	var nose := Vector2.from_angle(yaw)
	var score := absf(nose.angle_to(a))-absf(nose.angle_to(b))
	# Treat range as a tie-break only on the final approach. A close
	# shortcut must never steal the compass from a distant gold gate.
	score += (1.0-smoothstep(45.0,265.0,minf(a.length(),b.length())))*clampf((a.length()-b.length())/315.0,-0.59,0.59)
	if score>0.08:
		choices |= 8
	elif score< -0.08:
		choices &= 7


func _gate_step(racer: RacerState, old: Vector2, dt: float) -> void:
	var split := course.forks.has(next)
	if split and _selected!=next:
		_suggest()
	var target := course.route[next]
	var direct := Geometry2D.get_closest_point_to_segment(target,old,p).distance_to(target) <= Course.GATE
	var golden := false
	if split and not direct:
		var other: Vector2 = course.forks[next]
		golden = Geometry2D.get_closest_point_to_segment(other,old,p).distance_to(other) <= Course.GATE
	if direct or golden:
		choices &= 7
		if golden:
			choices |= Course.fork_bit(next)
			_charge(racer,-1)
		else:
			racer.boost_energy = minf(1.0,racer.boost_energy + 0.145)
		racer.distance = course.prefix[next]
		next += 1
		_plan_fork()
		_time_stalled = 0
		_closest = INF
		return
	var leg := course.prefix[next] - course.prefix[next-1]
	var span := leg
	if not course.forks.is_empty():
		target = course.point(next,choices,true)
		span = course.point(next-1,choices).distance_to(target)
	var gap := p.distance_to(target)
	# Scale both branches to the same race distance. A longer charging
	# lane cannot buy positions simply by accumulating metres.
	var progress := clampf((span-gap)/(span-Course.GATE),0.0,0.999)
	if split:
		# Compare the two angles from the junction, never the steering
		# angle. Blend only in a narrow sector along the bisector.
		var other:=course.point(next,choices ^ 8,true)
		var start:=course.route[next-1]
		var total:=start.distance_to(other)
		var travel:=start.direction_to(p)
		var align:=start.direction_to(target).dot(travel)-start.direction_to(other).dot(travel)
		var ratio:=clampf((total-p.distance_to(other))/(total-Course.GATE),0.0,0.999)
		progress=lerpf(ratio,progress,smoothstep(-0.09,0.09,align))
	racer.distance = course.prefix[next-1] + leg * progress
	_watchdog(racer,gap,dt)


func clearance() -> float:
	if deck<0:
		return lift
	var high := course.lanes[deck]
	return high.rise(high.along(p))+0.095


func _road_level(old: Vector2, width: float, racer: RacerState) -> void:
	if deck<0:
		if flight>=0 or reversing or old.is_equal_approx(p):
			return
		for i in course.lanes.size():
			var bridge := course.lanes[i]
			var drive := bridge.entry(old,p,width)
			if drive!=0:
				deck=i
				from_end=drive
				_closest=INF
				break
		return
	var lane := course.lanes[deck]
	var at := lane.along(p)
	if at<0.0 or at>lane.length:
		if (at<0.0 and from_end<0) or (at>lane.length and from_end>0):
			crossings+=1
			last_deck=deck
			# Crossing a whole span grants one energy refill per structure.
			# A U-turn at the entry never counts as a traverse.
			var bit := 1<<deck
			if not used_lanes & bit:
				used_lanes |= bit
				racer.boost_energy=minf(1.0,racer.boost_energy+0.38)
		deck=-1
		from_end=0
		_closest=INF
		return
	_hold_lane(width)


func _hold_lane(width: float) -> void:
	var lane := course.lanes[deck]
	var u := lane.across(p)
	var safe := Course.Skyway.HALF - width*0.49
	p += lane.right*(clampf(u,-safe,safe)-u)


func _roam_launch(racer: RacerState) -> void:
	var springs: Array = Course.Atlas.FLIGHTS[course.zone]
	if _lock>=0:
		if p.distance_squared_to(springs[_lock][0]) < 27.0*27.0:
			return
		_lock = -1
	if ground_speed<MIN_LAUNCH or reversing:
		return
	for i in springs.size():
		if p.distance_squared_to(springs[i][0]) <= Course.PAD * Course.PAD:
			_lock = i
			_charge(racer,i)
			return


func _charge(racer: RacerState, spring: int) -> void:
	racer.apply_boost_pad()
	racer._plate_thrust = 1.05
	racer.speed = minf(racer.top_speed * 1.19, racer.speed + 14.0)
	if spring < 0 or ground_speed < MIN_LAUNCH or reversing or flight>=0:
		return
	flight = spring
	jumps += 1
	takeoff = p
	clean = true
	vertical = clampf(10.0+ground_speed*0.085-0.8*(racer.mass-1.0)+racer.support.launch(racer),11.7,17.2)


func _fly(dt: float, racer: RacerState) -> void:
	landing = 0.0
	if flight<0:
		return
	lift += dt * (vertical - GRAVITY * dt * 0.5)
	vertical -= GRAVITY * dt
	if hit>0.0 or edge:
		clean = false
	if lift>0.0:
		return
	lift = 0.0
	landing = absf(vertical)
	vertical = 0.0
	flight_m = takeoff.distance_to(p)
	last_flight = flight
	flight = -1
	if clean:
		racer.boost_energy = minf(1.0,racer.boost_energy+0.12)


func _hunt_step(racer: RacerState, old: Vector2, dt: float) -> void:
	if hunt.collect(old,p):
		next += 1
		racer.boost_energy = minf(1.0,racer.boost_energy+0.29)
		_time_stalled = 0.0
		_closest = INF
	if next == course.route.size():
		racer.distance = course.length
		return
	# Count confirmed signals, then distance to the nearest available
	# signal. Changing the selected compass bearing never changes rank.
	var gap := hunt.closest(p)
	var earned := 1.0-clampf((gap-Course.GATE)/1800.0,0.001,1.0)
	racer.distance = course.length * (next-1+earned)/float(course.route.size()-1)
	_watchdog(racer,p.distance_to(course.route[hunt.target]),dt)


func _watchdog(racer: RacerState, gap: float, dt: float) -> void:
	if deck>=0:
		# The gate may lie to one side. Track progress towards the exit
		# until steering is unrestricted on the ground again.
		var lane := course.lanes[deck]
		gap = lane.length-lane.along(p) if from_end>0 else lane.along(p)
	if gap + 1.0 < _closest:
		_time_stalled = 0.0
		_closest = gap
	elif not racer.is_player:
		_time_stalled += dt
		if _time_stalled > 5.0:
			racer.reset_to_checkpoint(0)


# Project back to accessible ground, including when a rival pushes us
# into the rim of a rock or the rock overlaps the perimeter of the map.
func constrain(width: float) -> void:
	if deck>=0:
		_hold_lane(width)
		return
	var limit := Course.EDGE - 0.52 * width
	p = p.clampf(-limit,limit)
	for rock in course.nearby(p):
		var center := Vector2(rock.x,rock.y)
		var radius := rock.z + width * 0.54
		if center.distance_squared_to(p) >= radius*radius:
			continue
		var normal := center.direction_to(p)
		if normal.is_zero_approx():
			normal = -center.normalized() if not center.is_zero_approx() else Vector2.RIGHT
		var projected := center + normal * radius
		p = projected.clampf(-limit,limit)
		if projected != p:
			# Circle/edge intersection on the side where we approached.
			var axis := 1 if projected.x != p.x else 0
			var offset := p[1-axis] - center[1-axis]
			var dir := signf(normal[axis]) if absf(normal[axis])>0.001 else -signf(center[axis])
			p[axis] = center[axis] + (dir if dir!=0 else 1.0) * sqrt(maxf(0,radius*radius-offset*offset))
			if absf(p[axis]) > limit:
				p[axis] = 2.0 * center[axis] - p[axis]
	edge = maxf(absf(p.x),absf(p.y)) > limit - 40.0


func _collide(racer: RacerState, old: Vector2) -> void:
	if deck>=0:
		return
	var goal := p
	constrain(racer.vehicle_width)
	if p.is_equal_approx(goal):
		return
	var intended := old.direction_to(goal)
	var actual := old.direction_to(p)
	var dot := intended.dot(actual)
	if dot < 0.91 and racer.speed > 2.0 and _hit_delay <= 0.0:
		hit = clampf((1.0-dot)*racer.speed/36.0,0.1,1.0)
		racer.speed *= 1.0 - hit * 0.66
		_hit_delay = 0.42
	if dot < 0.08:
		racer.speed = minf(racer.speed,1.2)


func reset(racer: RacerState) -> float:
	var idx := hunt.last if hunt else maxi(0,next - 1)
	p = course.point(idx,choices)
	var dir := p.direction_to(course.point(hunt.target if hunt else mini(idx+1,course.route.size()-1),choices,true))
	if not roam:
		p -= dir.orthogonal() * ((racer.grid_index % 4) - 1.5) * 12.0
	yaw = dir.angle()
	motion = yaw
	turn = 0.0
	ground_speed = 0.0
	deck = -1
	from_end = 0
	reversing = false
	_reverse_speed = 0.0
	lift = 0.0
	vertical = 0.0
	flight = -1
	last_flight = -1
	flight_m = 0.0
	landing = 0.0
	_lock = -1
	_time_stalled = 0.0
	_closest = INF
	_pad_skipped = next
	_ford_choice = -1
	resets += 1
	return racer.distance if hunt else course.prefix[idx]


func in_wake(id: String, traffic: Array) -> bool:
	var forward := Vector2.from_angle(yaw)
	for lead: Dictionary in traffic:
		if lead.racer_id == id or lead.speed < 22 or lead.finished or not lead.has("xz"):
			continue
		if absi(int(lead.get("deck",-1))-deck)>0 and absf(float(lead.get("elevation",0))-clearance())>3:
			continue
		var offset: Vector2 = lead.xz - p
		var gap := offset.dot(forward)
		if gap > 7 and gap < 33 and absf(offset.cross(forward)) <= lead.vehicle_width * 0.54 + 0.7 and cos(lead.heading - yaw) > 0.92:
			return true
	return false


func write(state: Dictionary) -> void:
	if not course.forks.is_empty() and not roam:
		state["choices"] = choices
	if hunt:
		state["rush_mask"] = hunt.mask
		state["rush_target"] = hunt.target
	state["deck"] = deck
	state["from_end"] = from_end
	state["crossings"] = crossings
	state["last_deck"] = last_deck
	state["used_lanes"] = used_lanes
	state["elevation"] = clearance()
	state["lift"] = lift
	state["vertical"] = vertical
	state["flight"] = flight
	state["flight_m"] = takeoff.distance_to(p) if flight>=0 else flight_m
	state["last_flight"] = last_flight
	state["jumps"] = jumps
	state["clean"] = clean
	state["xz"] = p
	state["heading"] = yaw
	state["gate"] = next
	state["pad"] = last_pad
	state["loose"] = rough
	state["reverse"] = reversing
	state["edge"] = edge
	state["travelled"] = travelled


# A contact can push a racer well off an otherwise clear leg. Steer along
# a tangent to the first obstructing footprint and return to the desired
# line once clear. The projected gate centre breaks a head-on tie.
func _clear_angle(aim: Vector2, width: float, speed: float, origin: Vector2) -> float:
	var heading := aim.normalized()
	var limit := minf(aim.length(),clampf(35.0+speed*1.07,42,113))
	var adjust := 0.0
	for rock in course.nearby(p):
		var center := Vector2(rock.x,rock.y)
		var offset := center - p
		var forward := heading.dot(offset)
		if forward<=0 or forward>limit:
			continue
		var lateral := heading.cross(offset)
		var clearance := rock.z + width*0.68 + 6.2
		if absf(lateral)>clearance:
			continue
		limit = forward
		var side := signf(lateral)
		if absf(lateral)<1.5:
			side = 1.0 if heading.cross(center-origin)>=0.0 else -1.0
		var tangent := asin(minf(1,clearance/maxf(0.01,offset.length())))
		adjust = atan2(lateral,forward)-side*tangent
	return adjust


# Rivals choose between saving metres and taking an optional charge. A
# missed capacitor never triggers a U-turn. Steer against observed slip,
# brake before acute exits and rejoin in world space after a contact.
func controls(racer: RacerState, traffic: Array, seconds := 0.0) -> Dictionary:
	if next >= course.route.size():
		return {}
	var id := hunt.target if hunt else next
	if _selected!=next and course.forks.has(next):
		_selected=next
		choices = (choices & 7) | (8 if _pick(racer,next) else 0)
	var gate := course.point(id,choices,true)
	var origin := course.point(hunt.last if hunt else next-1,choices)
	var to_gate := gate - p
	var gap := to_gate.length()
	var delta := gate - origin
	var forward := delta.normalized()
	var target := gate
	var pad := course.pads[next]
	var choice: int = posmod(racer.seed * 13 + next * 23 + racer.grid_index * 11, 97)
	var wants_pad: bool = pad != Course.VOID and last_pad < next and _pad_skipped != next and choice < 12 + racer.ai_risk * 31
	var ford: Course.Tide
	if course.tide_leg>=0 and next==course.fords[course.tide_leg].gate:
		ford = course.fords[course.tide_leg]
		# Forecast the arrival once. A change of tide halfway through the
		# manoeuvre must not make a rival cut across the whole pack.
		if _ford_choice<0:
			var approach := p.distance_to(ford.center)/maxf(36,racer.speed)
			var high := ford.water(seconds+approach)
			_ford_choice = int(high>0.55+(racer.ai_risk-0.5)*0.35 or (high>0.36 and wants_pad))
		wants_pad = _ford_choice==1 and last_pad<next and _pad_skipped!=next
	if wants_pad:
		if (pad - p).dot(forward) < -1:
			_pad_skipped = next
			wants_pad = false
		else:
			target = pad
	var lateral := float(COLUMNS[racer.grid_index%8]) * 0.81 if next==1 else ((racer.grid_index % 4) - 1.5) * 9.5
	if not wants_pad:
		target -= forward.orthogonal() * lateral
	if ford and _ford_choice==1:
		var at := (p-ford.center).dot(ford.axis)
		if at<ford.reach-93.0:
			var lead := 49.0+0.38*racer.speed
			var ahead := minf(0.0,at+lead) if wants_pad and at<0 else at+lead
			target = ford.shoal(ahead)+ford.right*clampf(lateral,-6.0,6.0)
	var using_deck := false
	if deck>=0:
		var rail := course.lanes[deck]
		var total := rail.along(p)
		# Commit to the exit chosen on entry. A gate beside the middle
		# of a ribbon must never flip a driver's target while crossing.
		var sign_along := from_end if from_end!=0 else (1 if Vector2.from_angle(yaw).dot(rail.forward)>0 else -1)
		target=rail.start+rail.forward*(total+sign_along*48.0)+rail.right*clampf(lateral,-6,6)
		using_deck=true
	elif not hunt and course.bypass>=0 and not wants_pad and racer.grid_index%3==1:
		var rail := course.lanes[course.bypass]
		if rail.leg==next and rail.along(p)<0.0:
			target=rail.start+rail.forward*11.0+rail.right*clampf(lateral,-6,6)
			using_deck=true
	var bend := 0.0
	if next+1 < course.route.size() and not wants_pad and not using_deck:
		var following := hunt.following if hunt else next+1
		var via_gold := course.forks.has(following) and _pick(racer,following)
		var exit := gate.direction_to(course.point(following,8 if via_gold else 0,true))
		bend = absf(to_gate.angle_to(exit))
		if gap < Course.GATE + 43:
			target += exit * 17.0 * (1.0 - smoothstep(Course.GATE,Course.GATE+43,gap))
	var nose := Vector2.from_angle(yaw)
	var aim := target - p
	var avoid := 0.0
	for other: Dictionary in traffic:
		if other.racer_id == racer.racer_id or other.finished or not other.has("xz"):
			continue
		if other.get("deck",-1)!=deck and absf(float(other.get("elevation",0))-clearance())>3:
			continue
		var diff: Vector2 = other.xz - p
		var along := diff.dot(nose)
		var across := nose.cross(diff)
		if along > 1 and along < 27 and absf(across) < 10:
			avoid -= (1.0 if across > 0 else -1.0) * (1.0 - along/27.0) * 0.48
	var bypass := 0.0 if deck>=0 else _clear_angle(aim,racer.vehicle_width,racer.speed,origin)
	var error := wrapf(nose.angle_to(aim)+bypass,-PI,PI) + clampf(avoid,-0.43,0.43)*(1.0 if bypass==0.0 else 0.12)
	var lead: float = turn * 0.090 + angle_difference(motion,yaw) * 0.35
	var steer := clampf((error - lead) * (2.6 + racer.ai_precision * 1.3),-1,1)
	var speed: float = racer.speed
	var caution := 1.18 - racer.ai_precision * 0.43
	var entry := gap - Course.GATE
	var brake_distance := maxf(22.0,speed * (0.32 + 0.46 * bend) * caution)
	var target_ratio := 1.10
	if entry < brake_distance and bend > 0.57:
		target_ratio = minf(target_ratio,clampf(1.1 - bend * 0.295,0.38,1.0))
	if absf(error) > 0.46:
		target_ratio = minf(target_ratio,clampf(1.02 - 0.50 * absf(error),0.16,1.0))
	var braking: bool = speed > target_ratio * racer.top_speed and target_ratio < 1.0
	var straight := absf(error) < 0.16 and (entry > brake_distance + 24 or bend < 0.45)
	if not straight or racer.heat > 0.86 or racer.boost_energy < 0.035:
		_boost_run = false
	elif racer.boost_energy > 0.35 + (1.0-racer.ai_risk)*0.28 and racer.heat < 0.63:
		_boost_run = true
	return {
		"throttle": 0.0 if braking else 1.0, "brake": 0.96 if braking else 0.0,
		"steer": steer, "boost": _boost_run, "drift": absf(error) > 0.68 and speed > 26,
	}
