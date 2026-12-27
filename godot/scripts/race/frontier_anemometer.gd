extends RefCounted
## Peak ground speed inside a wind well. Physics steps, never render ticks.
## It takes a fresh approach from outside the rim for a second attempt.
const Wind := preload("res://scripts/data/wind_wells.gd")
var zone: String
var scores: Dictionary
var _save: SaveSystemService
var _previous: Vector2
var _entry: Vector2
var _core := -1
var _peak := 0.0
var _eligible := false
var _timer := 0.0
var _cooldown := 0.0
var _last := -1
var message := ""
var event := ""
var completed := -1
var result := 0


func _init(region: String, save: SaveSystemService, start: Vector2) -> void:
	zone = region
	_save = save
	_previous = start
	scores = Dictionary(Dictionary(save.profile.get("wind_records",{})).get(zone,{})).duplicate() if save else {}


func _inside(p: Vector2) -> int:
	for i in 4:
		if p.distance_squared_to(Wind.point(zone,i))<=Wind.RADIUS*Wind.RADIUS: return i
	return -1


func advance(pilot: RacerState, dt:float, busy:bool) -> void:
	event = ""
	completed = -1
	_timer = maxf(0.0,_timer-dt)
	_cooldown = maxf(0.0,_cooldown-dt)
	if _timer<=0.0: message=""
	var drive := pilot.frontier
	var p := drive.p
	var slot := _inside(p)
	var allowed := not busy and not drive.edge and drive.flight<0 and drive.deck<0 and not drive.reversing and drive.hit==0.0
	# Discontinuities include a reset, a landing and return from a portal.
	allowed = allowed and p.distance_squared_to(_previous)<pow(1.0+dt*155.0,2.0)
	if _core>=0 and slot!=_core:
		if _eligible and allowed and p.distance_to(_entry)>=Wind.RADIUS:
			_finish(pilot)
		_core = -1
	if slot>=0:
		if slot!=_core:
			_core = slot
			_entry = _previous
			_peak = 0.0
			_eligible = _inside(_previous)<0 and (_cooldown<=0.0 or slot!=_last)
		_eligible = _eligible and allowed
		_peak = maxf(_peak,drive.ground_speed)
	if busy:
		_timer=0.0
		message=""
	_previous = p


func _finish(pilot: RacerState) -> void:
	var speed := floori(_peak*3.6)
	var target := Wind.gold(zone,_core)
	_timer = 3.65
	_last = _core
	_cooldown = 2.0
	result = speed
	var title: String = Wind.WELLS[zone][_core][1]
	if speed<Wind.MINIMUM:
		message = "%s   /   %d km/h   •   Visez %d km/h"%[title,speed,Wind.MINIMUM]
		return
	var before := int(scores.get(str(_core),0))
	if speed>before:
		if _save and not _save.record_wind(zone,_core,speed):
			message = "Mesure non enregistrée   •   Retraversez la colonne"
			return
		scores[str(_core)] = speed
	completed = _core
	event = "capacitor"
	pilot.boost_energy = minf(1.0,pilot.boost_energy+0.38)
	var suffix := "Or" if speed>=target else "Or à %d km/h"%target
	var mark := "Record" if speed>before else title
	message = "%s   /   %d km/h   •   %s   •   +38 %% boost"%[mark,speed,suffix]
	if _save and speed>before:
		var all := Wind.tally(_save.profile.wind_records)
		if all.y==24 and before<target:
			message="24 passages en or   •   Peinture Boréale disponible au hangar"
		elif all.x==24 and before==0:
			message="24 passages mesurés   •   Peinture Cuivre disponible au hangar"
