extends "res://tests/town_circuit_test.gd"

const Tape := preload("res://scripts/race/street_tape.gd")

func _touch_film() -> void:
	var box := town._scrub.get_global_rect()
	var press := InputEventScreenTouch.new()
	press.index = 3
	press.pressed = true
	press.position = box.position+box.size*0.25
	town._input(press)
	_check(is_equal_approx(town._course.route.elapsed,town._film.duration*0.25),"Accès tactile direct")
	var drag := InputEventScreenDrag.new()
	drag.index = 4
	drag.position = box.position+box.size*0.75
	town._input(drag)
	_check(is_equal_approx(town._course.route.elapsed,town._film.duration*0.25),"Second doigt indépendant")
	drag.index = 3
	town._input(drag)
	_check(is_equal_approx(town._course.route.elapsed,town._film.duration*0.75),"Glissement tactile")
	press.pressed = false
	town._input(press)
	_check(town._scrubbing==-1 and town._paused,"Relâchement sur image fixe")

func _key(code: Key) -> void:
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = code
	town._input(key)

func _trackside_views() -> void:
	var shown := town._course
	var camera := town.camera
	var r := shown.route
	var at := r.elapsed
	var previous := camera.transform
	var normal_fov := camera.fov
	var button := town._overlay.get_node_or_null("FilmTV") as Button
	_key(KEY_T)
	if town._quiet:
		_check(not button and not shown.television and camera.transform==previous and camera.fov==normal_fov,"TV désactivée en mouvements réduits")
		_layout()
		return
	_check(button!=null and shown.television and shown.director.positions.size()==8,"T active les huit postes")
	if not button or shown.director.positions.size()!=8: return
	_check(not button.get_global_rect().intersects(town._scrub.get_global_rect()),"TV hors du curseur")
	_check(not button.accessibility_name.is_empty(),"Nom accessible de la commande TV")
	for pilot in 4:
		var station := shown.director.station
		var frame := camera.transform
		var lens := camera.fov
		var racer := r.field[pilot]
		var target := r.point(racer.distance,3.15*racer.lane)+Vector3.UP*1.56
		_check(shown.focus==pilot and frame.origin==shown.director.positions[station],"Poste de prise de vue du pilote %d"%pilot)
		_check((-frame.basis.z).dot(frame.origin.direction_to(target))>0.98 and lens>=34.0 and lens<=87.0,"Pilote dans le champ")
		_check(button.text.ends_with("%02d"%(station+1)) and not shown._locator.visible,"Repère du poste TV")
		_layout()
		# Cross a real cut, then return to the same subframe without playing.
		for step in range(1,11):
			town._jump(at+step*0.5)
			if shown.director.station!=station: break
		_check(shown.director.station!=station and camera.position!=frame.origin,"Changement de poste")
		town._jump(at)
		_check(shown.director.station==station and camera.transform==frame and camera.fov==lens,"Cadrage et focale identiques en retour arrière")
		_key(KEY_P)
	_check(shown.focus==0 and r.elapsed==at and town._paused,"Changement de pilote sur image fixe")
	_key(KEY_V)
	_check(not shown.television and camera.transform==previous and camera.fov==normal_fov,"V restaure le suivi")
	_check(button.text=="T   /   TV" and button.modulate==Color.WHITE,"Commande TV réinitialisée")
	_layout()
	for i in 2:
		_press("FilmAngle")
		var pose := camera.transform
		var fov := camera.fov
		_press("FilmTV")
		_check(shown.television and camera.transform!=pose,"Activation TV par bouton")
		_layout()
		if i==0: _press("FilmTV")
		else: _key(KEY_V)
		_check(not shown.television and camera.transform==pose and camera.fov==fov,"Retour au plan ou au drone")
		_layout()
	_press("FilmAngle")
	_check(camera.transform==previous and camera.fov==normal_fov,"Cycle des vues préservé")

func _exercise() -> void:
	preload("res://scripts/input/pilot_bindings.gd").install({})
	save = root.get_node("SaveSystem") as SaveSystemService
	var key := "user://film_%d" % Time.get_ticks_usec()
	save._save_path = key+".json"
	save._temp_path = key+".tmp"
	save._backup_path = key+".bak"
	save.profile = save._default_profile()
	save.profile.settings.large_text = true
	var idle := Race.new(0)
	idle.start(save.profile)
	var long_tape := Tape.new()
	long_tape.record(idle,save.profile)
	idle.advance(180,{"throttle":0.0,"brake":1.0})
	_check(long_tape.duration>=Race.LAP_LIMIT and long_tape.frames.size()<=Tape.MAX_FRAMES*Tape.STRIDE,"Limite réelle de 150 secondes")
	var count := long_tape.frames.size()
	idle.advance(100,{})
	_check(count==long_tape.frames.size(),"Capture close après le délai")
	var poses := 0
	var hits := 0
	for id: String in Ports.PORTS:
		var city := Ports.get_port(id)
		save.profile.settings.reduced_motion = int(city.index)%2==1
		_check(save.choose_port(id),"Voyage "+id)
		town = Town.new()
		root.add_child(town)
		town.set_process(false)
		await process_frame
		var walker := town.at
		town._street_menu()
		_check(not town._overlay.has_node("StreetReplay"),"Aucun film sans arrivée")
		_press("StreetStart")
		var track := town._course
		var race := track.route
		var sample := -1.0
		var positions := PackedVector3Array()
		var order: Array[int]
		for frame in 850:
			var controls := _auto(race)
			if race.elapsed<2.8: controls.steer = 1.0
			if track.advance(0.1,controls,save.profile,town.camera): break
			if sample<0 and race.elapsed>7:
				sample = race.elapsed
				order = race.order.duplicate()
				for actor in track.machines: positions.append(actor.position)
		_check(race.finish>sample,"Arrivée "+id)
		town._end_street()
		await process_frame
		_layout()
		var tape := town._film
		_check(tape.duration==race.finish,"Durée")
		_check(tape.frames.size()==(roundi(race.finish/Race.STEP)+1)*Tape.STRIDE,"Chaque pas fixe")
		_check(tape.frames.size()<=Tape.MAX_FRAMES*Tape.STRIDE and tape.traces.size()<=16 and tape.hits.size()<=144,"Mémoire bornée")
		_check(tape.hits.size()>0 and tape.moments.size()>=race.contacts+race.charge_count+1,"Événements réels")
		_check(tape.coats.size()==4 and not tape.coats[0].is_empty(),"Couches de surface")
		if city.index==0: _check(town._write("rest"),"Changement d’heure entre deux lectures")
		var profile := save.profile.duplicate(true)
		var data := FileAccess.get_file_as_bytes(save._save_path)
		var scars := town._scars.get_children()
		_press("StreetReplay")
		_layout()
		_check(town.square.radiance.night==tape.night,"Heure d’origine du film")
		var shown := town._course
		var r := shown.route
		_check(shown.replaying and shown.machines.size()==4 and r.elapsed==0 and not town._scars.visible,"Grille et traces isolées")
		_press("FilmPlay")
		town._process(0.12)
		_check(town._paused and r.elapsed==0 and shown.motors.suspended,"Pause")
		_press("FilmRate")
		_press("FilmRate")
		_layout()
		_key(KEY_SPACE)
		town._process(0.12)
		_check(is_equal_approx(r.elapsed,0.03),"Ralenti ×0,25")
		_press("FilmForward")
		_check(is_equal_approx(r.elapsed,5.03) and town._paused,"Avance")
		_key(KEY_LEFT)
		_check(is_equal_approx(r.elapsed,0.03),"Retour")
		_touch_film()
		town._jump(sample)
		_check(r.order==order,"Classement à l’image")
		for i in 4:
			_check(shown.focus==i and shown.machines[i].position.distance_to(positions[i])<0.001,"Position de %d à %s" % [i,id])
			_layout()
			_press("FilmFollow")
			poses += 1
		if town._quiet:
			_key(KEY_V)
			_check(shown._wide and not town._overlay.has_node("FilmAngle"),"Vue fixe")
		else:
			var before := town.camera.position
			_press("FilmAngle")
			_check(shown._wide and before.distance_to(town.camera.position)>1.0,"Plan large")
			_key(KEY_V)
			_check(shown._aerial and not shown._wide and town.camera.fov==52.0,"Vue drone")
			_layout()
			_press("FilmAngle")
			_check(not shown._aerial and not shown._wide and town.camera.position.is_equal_approx(before),"Retour au suivi")
		_trackside_views()
		town._jump(0.0)
		_press("FilmNext")
		_check(is_equal_approx(r.elapsed,tape.moments[0].x),"Temps fort suivant")
		_press("FilmPrevious")
		_check(is_equal_approx(r.elapsed,tape.duration),"Boucle des temps forts")
		var decor := shown.furniture
		if tape.hits.size()>0:
			var time := tape.hits[0].z
			town._jump(time+0.12)
			_check(decor.hits[0]==tape.hits[0],"Graine de projection")
			if town._quiet: _check(not decor._chips,"Débris désactivés")
			else:
				_check(decor._chips.visible_instance_count>0,"Projection")
				town._jump(time+1)
				town._jump(time+0.12)
				_check(decor._chips.visible_instance_count>0,"Réapparition")
			town._jump(time-0.1)
			_check(decor.hits.is_empty() and decor._marks.visible_instance_count==0,"Réparation en retour arrière")
		town._jump(tape.duration+12)
		_check(town._paused and r.field[0].finished and r.order==race.order and r.finish==race.finish,"Fin bornée")
		_check(r.contacts==race.contacts and r.charge_count==race.charge_count,"Bilan identique")
		_check(decor.hits==tape.hits and shown._replay_marks.size()==tape.traces.size(),"Mobilier et freinages")
		hits += tape.hits.size()
		for mark in shown._replay_marks: _check(mark.visible,"Trace finale")
		_press("FilmPlay")
		_check(r.elapsed==0 and not town._paused and r.contacts==0 and r.charge_count==0,"Nouvelle lecture")
		for mark in shown._replay_marks: _check(not mark.visible,"Pas de trace future")
		_press("FilmBack")
		_check(not town._course and town._overlay.has_node("StreetReplay"),"Retour résultats")
		_press("StreetReplay")
		_key(KEY_ESCAPE)
		_key(KEY_ESCAPE)
		_check(not town._overlay.visible and town.at==walker and town.pilot.visible,"Retour à pied à la même adresse")
		_check(town._scars.visible and town._scars.get_children()==scars,"Même mobilier et marques au sol")
		_check(town._life.night==town.square.radiance.night,"Heure de la visite restaurée")
		_check(save.profile==profile and data==FileAccess.get_file_as_bytes(save._save_path),"Lecture seule")
		if city.index==0:
			town._street_menu()
			_press("StreetStart")
			_press("PauseStreet")
			_press("QuitStreet")
			_check(not town._film and not town._overlay.has_node("StreetReplay"),"Nouveau départ puis abandon")
		town.queue_free()
		await process_frame
	for p: String in [save._save_path,save._temp_path,save._backup_path]:
		if FileAccess.file_exists(p): DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	await create_timer(0.38).timeout
	print("REPLAY URBAIN  ",failures," erreurs. ",poses," positions et ",hits," plaques.")
	quit(1 if failures else 0)
