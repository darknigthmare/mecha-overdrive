extends SceneTree

const Dock := preload("res://scripts/ui/dock_walk.gd")
const District := preload("res://scripts/world/dock_district.gd")
const Ports := preload("res://scripts/data/dock_ports.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_test")

func _check(ok: bool, issue: String) -> void:
	if ok: return
	failures += 1
	push_error(issue)

func _test() -> void:
	var save := root.get_node("SaveSystem") as SaveSystemService
	var key := "user://district_%d" % Time.get_ticks_usec()
	save._save_path = key+".json"
	save._temp_path = key+".tmp"
	save._backup_path = key+".bak"
	save.profile = save._default_profile()
	var footprints := {}
	for id: String in Ports.PORTS:
		var quiet := id=="abyss"
		save.profile.port_id = id
		save.profile.settings.reduced_motion = quiet
		var dock := Dock.new()
		root.add_child(dock)
		dock.set_process(false)
		await process_frame
		var site := dock.deck.district
		var ring := site.trials
		_check(ring.racers.is_empty(),"Assemblage différé "+id)
		_check(dock.deck.locations[12].pos==District.LOOKOUT,"Repère du balcon "+id)
		_check(dock.deck.locations[13].pos==site.counter,"Comptoir local "+id)
		var pattern := str(site.pits)
		_check(not footprints.has(pattern),"Plan distinct "+id)
		footprints[pattern] = true
		for gap in site.pits:
			_check(not dock._walkable(gap.get_center()),"Vide protégé "+id)
		dock.at = Vector2(48.9,8.2)
		dock._refresh()
		_check(dock.camera.position.z<9 and dock.camera.position.y>12,"Caméra au passage de la porte "+id)
		for post: Node3D in site._buildings:
			var door := Vector2(post.position.x,post.position.z+2.56)
			_check(not dock._walkable(door-Vector2(0,2.56)),"Volume bâti "+id)
			dock.at = Vector2(59,5)
			dock._go(door)
			for i in 150:
				dock._drive(Vector2.ZERO,0.12,false)
				if dock._path.is_empty(): break
			_check(dock.at.distance_to(door)<0.36,"Desserte des ateliers "+id+" / "+String(post.name))
			if door==site.counter:
				var reached := dock.at
				var behind := door-Vector2(0,5.12)
				if dock._walkable(behind):
					dock.at = behind
					dock._refresh()
					_check(not post.visible,"Opérateur masqué en contrechamp "+id)
					dock.at = reached
				dock._refresh()
				_check(dock._near==13 and post.visible,"Proximité du marchand "+id)
				dock._interact()
				_check(dock._shop.visible and not dock._shop._scrap,"Marchand de pièces "+id)
				dock._shop._close()
		var height := dock.deck.floor_at(District.LOOKOUT)
		_check(absf(height)>=1.0 and is_zero_approx(dock.deck.floor_at(Dock.START)),"Altitude "+id)
		_check(is_equal_approx(dock.deck.floor_at(Vector2(55.5,5)),height*0.5),"Pente "+id)
		for index in 12:
			var start: Vector2 = dock.deck.locations[index].pos
			for turn in 2:
				var end := District.LOOKOUT if turn==0 else start
				dock.at = start if turn==0 else District.LOOKOUT
				dock._go(end)
				var crossed := false
				for n in 340:
					var was := dock.deck.floor_at(dock.at)
					dock._drive(Vector2.ZERO,0.1,false)
					_check(absf(was-dock.deck.floor_at(dock.at))<0.27,"Pente continue "+id)
					if dock.at.x>49 and dock.at.x<51:
						crossed = true
						_check(dock.at.y>1.3 and dock.at.y<8.7,"Porte Est "+id)
					if dock._path.is_empty(): break
				_check(crossed and dock.at.distance_to(end)<0.42,"Accès %s / %d / %d" % [id,index,turn])
		dock.at = District.LOOKOUT
		dock._refresh()
		for i in 3: dock.deck.advance(0.1,dock.at)
		_check(ring.racers.size()==3 and ring.is_visible_in_tree(),"Essais visibles "+id)
		for actor in ring.racers:
			_check(actor.get_meta("web_mesh_budget_ok") and actor.get_meta("visual_triangle_budget_ok"),"Budget Web "+id+" / "+String(actor.name))
		_check(is_equal_approx(dock.pilot.position.y,height+0.06),"Pieds au sol "+id)
		var pose := ring.racers[1].position
		dock.deck.advance(0.12,dock.at)
		_check((pose==ring.racers[1].position)==quiet,"Mouvements réduits "+id)
		_check(dock.camera.is_position_in_frustum(ring.racers[1].global_position+Vector3.UP),"Angle d’observation "+id)
		dock.deck.advance(0.1,Dock.START)
		_check(not ring.visible and not ring.racers[0].is_processing(),"Simulation en veille "+id)
		dock.free()
	for path: String in [save._save_path,save._temp_path,save._backup_path]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Quartiers • 8 plans, 192 chemins, 32 ateliers, 24 méchas, %d erreur(s)" % failures)
	quit(1 if failures else 0)
