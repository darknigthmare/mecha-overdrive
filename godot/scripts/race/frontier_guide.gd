extends RefCounted
## Exploration progress belongs to the profile, never to the race standings.
## The radar uses a chosen relay until it is found or the pilot cycles it.

const Navigator := preload("res://scripts/race/frontier_navigation.gd")
var navigator: Navigator
var trail:=true
const Gates := preload("res://scripts/data/frontier_gates.gd")
var portal := -1
const Wind := preload("res://scripts/data/wind_wells.gd")
const Sensor := preload("res://scripts/race/frontier_anemometer.gd")
var weather: Sensor
var well := -1
const Survey:=preload("res://scripts/data/migration.gd")
var watching:=false
var chapter := false
var stamps: Array = []
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const Course := preload("res://scripts/world/frontier_course.gd")
const Mail := preload("res://scripts/race/frontier_mail.gd")
const Escort := preload("res://scripts/race/frontier_escort.gd")
var fleet: Escort
var mail: Mail
var course: Course
var free_mode: bool
var found: Array = []
var signal_index := -1
var skyway := -1
var cleared: Array = []
var _traversals := 0
var _awarded := 0
var ramp := -1
var records := {}
var _logged_jump := 0
var waypoint := ""
var target := Course.VOID
var hint := ""
var callout := ""
var launch := ""
var _ignore_launch := ""
var _until := 0.0
var _next_save := 0.0
var _gate := 1
var _pad := 0
var _save: SaveSystemService


func _init(chart: Course, roam: bool, save: SaveSystemService) -> void:
	course = chart
	free_mode = roam
	_save = save
	if roam:
		navigator=Navigator.new(chart)
		mail=Mail.new(chart.zone,save)
		fleet=Escort.new(chart.zone,save)
		weather=Sensor.new(chart.zone,save,chart.route[0])
	if save and roam:
		trail=bool(Dictionary(save.profile.get("settings",{})).get("terrain_guide",true))
		stamps = Array(save.profile.get("passages",[])).duplicate()
		cleared = Array(Dictionary(save.profile.get("skyways",{})).get(chart.zone,[])).duplicate()
		records = Dictionary(Dictionary(save.profile.get("jump_records",{})).get(chart.zone,{})).duplicate()
		found = Array(Dictionary(save.profile.get("relays",{})).get(chart.zone,[])).duplicate()


func advance_wind(pilot: RacerState, dt:float) -> void:
	var busy:=mail.active() or mail.notice>0.0 or fleet.active or fleet.notice>0.0
	weather.advance(pilot,dt,busy)
	if weather.completed>=0 and well==weather.completed:
		# Keep the marker ahead of a successful pass. Gold entries do not
		# need revisiting, but a pilot can still choose them manually.
		for j in range(1,4):
			var other:=(well+j)%4
			if int(weather.scores.get(str(other),0))<Wind.gold(course.zone,other):
				well=other
				return
		well=-1
		nearest(pilot.frontier.p)


func observe() -> void:
	select(Survey.SITES[course.zone][0])
	watching=true


func follow_chapter() -> void:
	var goal:=Gates.missing(course.zone,found,stamps)
	select(goal if goal>=0 else Gates.FIRST)
	chapter=true


func select(index: int) -> void:
	var count := Array(course.world.sites).size()
	var first_ramp := count+course.starts.size()
	var first_lane := first_ramp+Array(Atlas.FLIGHTS[course.zone]).size()
	var transit:=index>=Gates.FIRST and index<Gates.STORY
	var survey:=index>=Wind.FIRST and index<Wind.FIRST+4
	if not free_mode or index<0 or (index>=first_lane+course.lanes.size() and not transit and not survey):
		return
	chapter=false
	watching=false
	well=index-Wind.FIRST if survey else -1
	portal=index-Gates.FIRST if transit else -1
	skyway = index-first_lane if index>=first_lane and not transit and not survey else -1
	ramp = index-first_ramp if index>=first_ramp and skyway<0 and not transit and not survey else -1
	waypoint = course.starts.keys()[index-count] if index>=count and index<first_ramp else ""
	if launch!="":
		_ignore_launch = launch
	if _ignore_launch==waypoint:
		_ignore_launch = ""
	signal_index = -1 if index>=count else index


func cycle() -> void:
	chapter=false
	watching=false
	if well>=0:
		well=(well+1)%4
		return
	if portal>=0:
		portal=(portal+1)%3
		return
	var count := Array(course.world.sites).size()
	if skyway>=0:
		skyway=(skyway+1)%course.lanes.size()
		return
	if ramp>=0:
		ramp = (ramp+1)%Array(Atlas.FLIGHTS[course.zone]).size()
		return
	if found.size() == count:
		signal_index = -1
		var ids := course.starts.keys()
		var current: int = ids.find(waypoint)
		waypoint = ids[(current+1)%ids.size()]
		return
	waypoint = ""
	for i in count:
		signal_index = (signal_index + 1) % count
		if not signal_index in found:
			return
	signal_index = -1


func nearest(p: Vector2) -> void:
	signal_index = -1
	var closest := INF
	var sites: Array = course.world.sites
	for i in sites.size():
		if i not in found:
			var dist := p.distance_to(sites[i][0])
			if dist < closest:
				closest = dist
				signal_index = i


func _explore(p: Vector2, seconds: float) -> void:
	var sites: Array = course.world.sites
	for i in sites.size():
		if i in found:
			continue
		var site: Array = sites[i]
		if seconds >= _next_save and p.distance_to(site[0]) < Atlas.RELAY_RANGE:
			if _save and _save.discover_relay(course.zone,i):
				found.append(i)
				callout = "%s   /   %s" % [site[1],site[2]]
				if found.size() == sites.size():
					callout = "Tous les relais trouvés  •  Peinture %s disponible au hangar" % course.world.beacon
				_until = seconds + 6.0
				if chapter and i==Gates.STORYLINE[course.zone][0]:
					follow_chapter()
					callout="Plaque des Douze    /    Passage vers "+String(Atlas.WORLDS[Gates.destination(course.zone,0)].name)
					if Gates.missing(course.zone,found,stamps)==-1:
						callout="Chapitre retrouvé    /    "+String(Gates.STORYLINE[course.zone][1])
				elif well<0 and not watching and portal<0 and skyway<0 and ramp<0 and waypoint.is_empty() and (signal_index == i or signal_index<0):
					nearest(p)
			else:
				callout = "Écriture impossible  •  restez près du relais pour réessayer"
				_until = seconds + 3.0
				_next_save = seconds + 3.0
			break
	launch = ""
	if portal>=0:
		target=Gates.point(course.zone,portal)
		hint="PORTE   /   "+String(Atlas.WORLDS[Gates.destination(course.zone,portal)].name)
		return
	var nearest := ""
	var start_dist := INF
	for id: String in course.starts:
		var gap := p.distance_to(course.starts[id])
		if gap < start_dist:
			nearest = id
			start_dist = gap
	if start_dist>=37 or _ignore_launch!=nearest:
		_ignore_launch = ""
	if start_dist < 37 and _ignore_launch=="":
		launch = nearest
	if well>=0:
		target=Wind.point(course.zone,well)
		hint="MÉTÉO    /    "+String(Wind.WELLS[course.zone][well][1])
		return
	if skyway>=0:
		var lane:=course.lanes[skyway]
		target=lane.station(p)
		hint=lane.name
		return
	if ramp>=0:
		var jump: Array = Atlas.FLIGHTS[course.zone][ramp]
		target = jump[0]
		hint = "%s   /   %d M"%[jump[1],jump[2]]
		return
	if watching:
		# An active observation keeps its bearing, but the normal start
		# action must remain available inside every green circle.
		target=Survey.goal(course.zone)
		hint=String(Survey.SITES[course.zone][1])
		return
	if signal_index<0 and waypoint.is_empty():
		waypoint = nearest
	if not waypoint.is_empty():
		nearest = waypoint
	target = sites[signal_index][0] if signal_index >= 0 else course.starts[nearest]
	hint = String(sites[signal_index][1]) if signal_index >= 0 else String(Atlas.ROUTES[nearest][1])


func _land(data: Dictionary, seconds: float) -> void:
	var number := int(data.get("jumps",0))
	var id := int(data.get("last_flight",-1))
	if number<=_logged_jump or data.get("flight",-1)>=0 or id<0:
		return
	_logged_jump = number
	var metres := floori(data.flight_m)
	_until = seconds+2.7
	if not data.clean:
		callout = "Réception manquée   •   Évitez les obstacles et la limite"
		return
	if not free_mode:
		callout = "Saut de %d m    /    +12 %% de boost" % metres
		return
	var jump: Array = Atlas.FLIGHTS[course.zone][id]
	var best := int(records.get(str(id),0))
	var status := "VALIDÉ" if metres>=jump[2] else "CIBLE %d M"%jump[2]
	callout = "%s    /    %d m    •    %s" % [jump[1],metres,status]
	_until = seconds+4.5
	if metres<=best:
		return
	var old_paints: Array = _save.profile.unlocked_paints if _save else []
	if not _save or not _save.record_jump(course.zone,id,metres):
		callout = "%d m    /    Record non enregistré" % metres
		return
	records[str(id)] = metres
	if Atlas.HALO_PAINT not in old_paints and Atlas.HALO_PAINT in _save.profile.unlocked_paints:
		callout = "36 tremplins réussis    /    Peinture Halo débloquée"
	elif Atlas.GLIDE_PAINT not in old_paints and Atlas.GLIDE_PAINT in _save.profile.unlocked_paints:
		callout = "24 tremplins réussis    /    Peinture Pulsar débloquée"
	elif metres>=jump[2] and best<jump[2]:
		callout += "    •    %d / 6" % Atlas.marks(course.zone,records)
	else:
		callout += "    •    Record"


func _skyway(data: Dictionary, seconds: float) -> void:
	var current:=int(data.get("deck",-1))
	var total:=int(data.get("crossings",0))
	if total>_traversals and data.get("last_deck",-1)>=0:
		var index:=int(data.last_deck)
		var lane:=course.lanes[index]
		callout=lane.name+"   /   "+("+38 % de boost" if _awarded!=data.used_lanes else "Voie franchie")
		_until=seconds+3.0
		if free_mode and index not in cleared:
			var old_paints: Array = _save.profile.unlocked_paints if _save else []
			if _save and _save.cross_skyway(course.zone,index):
				cleared.append(index)
				if Atlas.CANOPY_PAINT not in old_paints and Atlas.CANOPY_PAINT in _save.profile.unlocked_paints:
					callout="24 voies franchies    /    Peinture Canopée débloquée"
				elif Atlas.SKY_PAINT not in old_paints and Atlas.SKY_PAINT in _save.profile.unlocked_paints:
					callout="16 voies franchies    /    Peinture Aurore débloquée"
				else:
					callout+="    •    %d / 4"%cleared.size()
			else:
				callout="Traversée non enregistrée   /   Reprenez la voie haute"
		_traversals=total
		_awarded=int(data.used_lanes)
	if not free_mode:
		return
	data["skyway"]=skyway
	data["skyways"]=cleared
	if current>=0:
		var lane:=course.lanes[current]
		data["trip_label"]=lane.name
		# During exploration, show the matching exit only when the pilot
		# asked for guidance. Leave a relay or jump marker intact.
		if skyway==current:
			var forward: bool = data.from_end>0 if data.from_end!=0 else Vector2.from_angle(data.heading).dot(lane.forward)>0
			target=lane.end if forward else lane.start
	elif skyway>=0:
		var high:=course.lanes[skyway]
		var at:=high.along(data.xz)
		# Aim across only inside an entry funnel and heading onto the ramp.
		# Someone leaving it, or passing underneath, still sees the run-up.
		var facing:=Vector2.from_angle(data.heading).dot(high.forward)
		if absf(high.across(data.xz))<10:
			if facing>0.63 and at>=-36 and at<=0:
				target=high.end
			elif facing< -0.63 and at>=high.length and at<=high.length+36:
				target=high.start


func update(data: Dictionary, seconds: float) -> void:
	var p: Vector2 = data.xz
	if seconds > _until:
		callout = ""
	if free_mode:
		_explore(p,seconds)
		var available:=not mail.active() and mail.notice<=0.0 and not fleet.active and fleet.notice<=0.0
		var near:=Gates.nearby(course.zone,p) if available and data.get("deck",-1)<0 and data.get("flight",-1)<0 and not data.edge else -1
		data["wind_scores"]=weather.scores
		data["well"]=well
		data["passages"]=stamps
		data["portal"]=portal
		data["on_plate"]=chapter
		if watching and available and launch=="" and near<0:
			data["observing"]=true
			data["in_sight"]=p.distance_to(Survey.goal(course.zone))<=Survey.DISTANCE
		if near>=0:
			launch=""
			data["at_gate"]=near
			target=Gates.point(course.zone,near)
			hint="PASSAGE   /   "+String(Atlas.WORLDS[Gates.destination(course.zone,near)].name)
		data["launch"] = launch
		data["trip_label"] = "DÉPART   /   " + String(Atlas.ROUTES[launch][1]) if launch != "" else hint
		data["ramp"] = ramp
		data["jump_records"] = records
		data["relay_count"] = found.size()
		data["all_relays"] = found.size()==Array(course.world.sites).size()
	elif course.rush:
		target = course.route[int(data.rush_target)]
		if data.gate>_gate:
			_gate = data.gate
			callout = "Tous les signaux   •   Arrivée ouverte" if data.gate==5 else "Signal capté   •   +29 % de boost"
			_until = seconds+1.6
		data["trip_label"] = "ARRIVÉE" if data.gate>=5 else "SIGNAL    " + "ABCD"[int(data.rush_target)-1]
	else:
		var gate := mini(data.gate,course.route.size()-1)
		var choices:=int(data.get("choices",0))
		target = course.point(gate,choices,true)
		if data.gate > _gate:
			_gate = data.gate
			callout = "Balise %02d   •   Réacteur rechargé" % (data.gate-1)
			if course.forks.has(gate-1):
				callout="Porte or   /   Réacteur à pleine charge" if choices & Course.fork_bit(gate-1) else "Voie courte   /   Retour en piste"
			_until = seconds + 1.4
		if data.pad > _pad:
			_pad = data.pad
			callout = "Condensateur   /   Poussée maximale"
			_until = seconds + 1.8
		hint = "ARRIVÉE" if gate == course.route.size()-1 else "BALISE %02d" % gate
		if course.forks.has(gate):
			hint = "PLEINE CHARGE" if choices & 8 else "VOIE COURTE"
		data["trip_label"] = hint
	_land(data,seconds)
	_skyway(data,seconds)
	if mail and (mail.active() or mail.notice>0.0):
		launch = ""
		data["launch"] = ""
		if mail.active():
			target = mail.way[mail.leg]
	if fleet and (fleet.active or fleet.notice>0.0):
		launch=""
		if fleet.active:
			target=fleet.target(p)
	var aim:=target
	var distance := p.distance_to(target)
	if free_mode:
		data["terrain_guide"]=trail
		if trail and not fleet.active and fleet.notice<=0.0 and data.get("flight",-1)<0 and data.get("deck",-1)<0:
			var route:=navigator.follow(p,target)
			if not route.is_empty():
				data["guidance"]=route
				aim=route[0]
				distance=Navigator.length_from(p,route)
	var turn := angle_difference(data.heading,p.angle_to_point(aim))
	var bearing := "DEVANT"
	if absf(turn)>2.38:
		bearing = "DEMI-TOUR"
	elif absf(turn)>0.26:
		bearing = "DROITE" if turn>0 else "GAUCHE"
	data["guide"] = "%s   %d M" % ["RELAIS" if free_mode and launch!="" and signal_index >= 0 else bearing if distance>50 else "ZONE",roundi(distance)]
	if free_mode and data.get("flight",-1)>=0:
		var spring: Array = Atlas.FLIGHTS[course.zone][data.flight]
		data["trip_label"] = String(spring[1]).to_upper()
		data["guide"] = "%d M   /   %d M" % [floori(data.flight_m),spring[2]]
		data["jump_goal"] = spring[2]
	if data.edge:
		data["warning"] = "Limite du territoire   /   demi-tour"
	elif data.get("flight",-1)>=0:
		data["warning"] = "VOL   /   %d M    •    %.1f M DE HAUT" % [floori(data.flight_m),data.lift]
	elif free_mode and weather.message!="":
		data["warning"]=weather.message
	elif data.get("in_sight",false):
		data["warning"]="Pause   ›   Studio photo   ›   Faune"
	elif free_mode and well>=0 and target==Wind.point(course.zone,well) and distance<138.0 and seconds>_until:
		data["warning"]="Traversez le cœur à %d km/h   •   Or à %d km/h"%[Wind.MINIMUM,Wind.gold(course.zone,well)]
	elif callout != "":
		data["warning"] = callout
	if data.get("deck",-1)>=0:
		data["terrain"]="VOIE HAUTE"
	elif data.reverse:
		data["terrain"] = "MARCHE ARRIÈRE"
	else:
		data["terrain"] = String(course.world.ground) if data.loose > 0.5 else ["GRÈS","CORAIL","GIVRE","BASALTE","RACINES","SEL VITRIFIÉ"][course.climate_index]
	if not course.fords.is_empty():
		data["tide_clock"] = seconds
		for ford in course.fords:
			if p.distance_squared_to(ford.center)>345.0*345.0:
				continue
			var area:=ford.field(p)
			if data.get("deck",-1)<0 and not data.reverse:
				if area.y>0.57: data["terrain"]="DIGUE SÈCHE"
				elif area.x>0.5: data["terrain"]="COURANT" if ford.water(seconds)>0.5 else "GUÉ"
			var ahead := Vector2.from_angle(data.heading).dot(ford.center-p)
			if ahead> -65.0 and (free_mode or course.special!="" or ford.course==course.id and data.gate==ford.gate):
				data["tide"] = "MARÉE "+ford.forecast(seconds)
				data["ford_tip"] = ford.advice(p,seconds,float(data.get("speed",0.0))/3.6)
			break
	if mail:
		mail.describe(data)
		fleet.describe(data,well<0 and portal<0 and not watching and not chapter and not data.has("at_gate") and launch=="" and not mail.active() and mail.notice<=0.0 and skyway<0 and ramp<0 and waypoint.is_empty())
