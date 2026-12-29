extends SceneTree
const Town := preload("res://scripts/ui/dock_town.gd")
const Race := preload("res://scripts/race/town_race.gd")
const Ports := preload("res://scripts/data/dock_ports.gd")
const Life := preload("res://scripts/data/town_life.gd")

var failures := 0
var save: SaveSystemService
var town: Town

func _initialize() -> void:
	call_deferred("_exercise")

func _check(value: bool,why: String) -> void:
	if not value:
		failures += 1
		push_error(why)

func _press(id: String) -> void:
	var b := town._overlay.find_child(id,true,false) as Button
	_check(b!=null and not b.disabled, "Commande "+id)
	if b: b.pressed.emit()

func _layout() -> void:
	for node in town._overlay.get_children():
		var line := node as Label
		if line:
			_check(line.get_line_count()*line.get_line_height()<=line.size.y+2,"Lignes de "+line.text)
		var b := node as Button
		if b:
			var text := b.get_theme_font("font").get_multiline_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,b.get_theme_font_size("font_size"))
			_check(text.x<=b.size.x-26 and text.y<=b.size.y-6,"Bouton "+b.text)

func _clearance(r: Race) -> void:
	_check(r.point(0).distance_to(r.point(r.length-0.01))<0.02,"Fermeture de la rue")
	_check(r.forward(0).dot(r.forward(-0.2))>0.98,"Axe du départ")
	for marker in r.stops:
		_check(town._walkable(marker),"Repérage possible")
	var low := INF
	var extrema := 0.0
	for d in ceili(r.length*2):
		for edge: float in [-5.35,-3,0,3,5.35]:
			var p := r.point(d*0.5,edge)
			var ground := Vector2(p.x,p.z)
			extrema = maxf(extrema,absf(p.x))
			for box: Rect2 in town.square.obstacles:
				if box.grow(0.1).has_point(ground): low = minf(low,p.y)
	_check(low>6.71 and extrema<48.0,"Toits et rues %s • hauteur %.1f / emprise %.1f" % [r.name,low,extrema])

func _auto(r: Race) -> Dictionary:
	var rider := r.field[0]
	var door := r.next_plate(rider.distance)
	var aim := -r.bend(rider.distance+5.0)*0.43
	if r.offset(rider.distance,door)<23: aim = r.goals[door]*0.76
	return {"throttle":1.0,"steer":clampf((aim-rider.lane)*4.8,-1.0,1.0),
		"drift":absf(r.bend(rider.distance))>0.2,"boost":r.bend(rider.distance)==0.0}

func _finger(idx: int,control: String,state: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = (town._overlay.get_node(NodePath(control)) as Button).get_global_rect().get_center()
	event.index = idx
	event.pressed = state
	town._input(event)

func _exercise() -> void:
	preload("res://scripts/input/pilot_bindings.gd").install({})
	save = root.get_node("SaveSystem") as SaveSystemService
	var key := "user://urban_%d" % Time.get_ticks_usec()
	save._save_path = key+".json"
	save._temp_path = key+".tmp"
	save._backup_path = key+".bak"
	save.profile = save._default_profile()
	save.profile.settings.large_text = true
	var cash: int = save.profile.credits
	_check(Life.change({},"foundry",cash,"street",0,3).is_empty(),"Pas de temps nul")
	_check(Life.change({},"foundry",cash,"street",10,8).is_empty(),"Pas de place hors grille")
	var sample := Life.change({},"foundry",cash,"street",20000,2)
	var later := Life.change(sample.town,"foundry",cash,"street",22000,1)
	_check(later.town.visits.foundry.street_ms==20000 and later.town.visits.foundry.street_place==1,"Meilleurs résultats indépendants")
	var routes := {}
	var gates := 0
	var wins := 0
	for id: String in Ports.PORTS:
		var city := Ports.get_port(id)
		save.profile.settings.reduced_motion = int(city.index)%2==1
		_check(save.choose_port(id),"Voyage "+id)
		town = Town.new()
		root.add_child(town)
		town.set_process(false)
		await process_frame
		var town_node := town.square
		town._map()
		_press("Urban")
		_layout()
		for marker in 4:
			_press("Scout%d"%marker)
			for i in 200:
				town._walk(Vector2.ZERO,0.1,false)
				if town._path.is_empty(): break
			town._refresh()
			_check(town._near==11,"Repère %d à %s" % [marker,id])
			town._enter()
		_press("StreetStart")
		var track := town._course
		var r := track.route
		var shade := town.square._merchant.position
		_clearance(r)
		routes[roundi(r.length*100)] = true
		_layout()
		for i in 40: town._run_street(0.1)
		_check(not town.pilot.visible and track.sections.size()==6 and track.machines.size()==4 and track.stages[0].visible,"Fermeture")
		_check(town.square._merchant.position.z>30.0,"Marchand hors de la piste")
		_press("PauseStreet")
		var stopped := r.elapsed
		town._process(0.12)
		_check(town._paused and r.elapsed==stopped,"Pause")
		_press("Resume")
		if city.index==0:
			_finger(0,"race_left",true)
			_finger(1,"race_boost",true)
			_check(town._strength("race_left")==1 and town._strength("race_boost")==1,"Deux commandes simultanées")
			for i in 16: town._run_street(0.1)
			_check(r.field[0].lane<0.65 and r.field[0].lane_velocity<0.0 and r.field[0].boosting,"Direction et boost du joueur")
			_finger(1,"race_boost",false)
			_check(town._strength("race_left")==1 and town._strength("race_boost")==0,"Relâchement indépendant")
			_finger(0,"race_left",false)
			for side: float in [-1.0,1.0]:
				var driver := r.field[0]
				driver.distance = r.length*0.52
				driver.lane = side
				driver.speed = 0.0
				driver.lane_velocity = 0.0
				var direction := "race_left" if side>0 else "race_right"
				_finger(0,direction,true)
				for frame in 6: town._run_street(0.1)
				_finger(0,direction,false)
				_check(absf(driver.lane)<driver.offroad_lane and driver.speed>0.0,"Redémarrage après contact")
			_press("PauseStreet")
			_press("QuitStreet")
			_check(town.pilot.visible and town._life.street_ms==0 and town.square._merchant.position==shade,"Abandon sans résultat")
			_press("StreetStart")
			track = town._course
			r = track.route
		_check(town._strength("race_left")==0.0,"Direction relâchée après retour")
		if not town._quiet: _press("StreetView")
		for i in 850:
			if track.advance(0.1,_auto(r),save.profile,town.camera): break
		_check(r.field[0].finished and r.finish<80.0 and r.finish>15.0,"Trois tours "+id)
		for k in range(1,4):
			_check(r.field[k].distance>r.length*1.7,"Progression du rival")
		_check(r.order.size()==4 and r.charge_count<=6,"Classement et recharges")
		_check(not track.sections[0].visible and town.square._merchant.position==shade,"Réouverture")
		gates += r.charge_count
		if r.order[0]==0: wins+=1
		print(id," ",snappedf(r.finish,0.01)," P",1+r.order.find(0)," portes ",r.charge_count," contacts ",r.contacts)
		town._end_street()
		_layout()
		_check(town.pilot.visible and town.square==town_node and town._scars.get_child_count()>0,"Retour à pied et impacts")
		_check(town._life.street_ms==roundi(r.finish*1000),"Record de ville")
		_check(save.profile.credits==cash and save.profile.stats.races==0 and Dictionary(save.profile.records).is_empty(),"Aucune récompense de Ligue")
		town.queue_free()
		await process_frame
	_check(routes.size()==8 and gates>12,"Huit parcours et recharges réalisables")
	_check(wins>0,"Victoire accessible")
	var profile := save.load_profile()
	for id: String in Ports.PORTS:
		_check(profile.town.visits[id].street_ms>0,"Persistance "+id)
	for p: String in [save._save_path,save._temp_path,save._backup_path]:
		if FileAccess.file_exists(p): DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	# Drain the real-time audio mixer after the last simulated finish.
	await create_timer(0.38).timeout
	print("RUES  ",failures," erreurs. ",routes.size()," parcours, ",gates," recharges et ",wins," victoires")
	quit(1 if failures else 0)
