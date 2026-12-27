extends SceneTree
const Dock := preload("res://scripts/ui/dock_walk.gd")
var fails := 0
var launched: Dictionary
var garage := Vector2.ZERO
var town := Vector2.ZERO

func _initialize() -> void:
	call_deferred("_exercise")

func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		push_error(what)

func _layout(sheet: Control) -> void:
	for node: Node in sheet.find_children("*","Label",true,false):
		var line := node as Label
		_check(line.position.y+line.size.y<=960,"Cadre de "+line.text)
		_check(line.get_line_count()*line.get_line_height() <= line.size.y+2,"Hauteur de "+line.text)
	for node: Node in sheet.find_children("*","Button",true,false):
		var button := node as Button
		for sibling: Node in sheet.get_children():
			var other := sibling as Button
			if other and other!=button and button.visible and other.visible:
				_check(not button.get_rect().intersects(other.get_rect()),"Chevauchement %s et %s" % [button.name,other.name])
		var text := button.get_theme_font("font").get_multiline_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,-1,button.get_theme_font_size("font_size"))
		_check(text.x<=button.size.x-22,"Largeur de "+button.text)

func _exercise() -> void:
	var save := root.get_node("SaveSystem") as SaveSystemService
	var key := "user://walk_%d" % Time.get_ticks_usec()
	save._save_path = key+".json"
	save._temp_path = key+".tmp"
	save._backup_path = key+".bak"
	save.profile = save._default_profile()
	save.profile.settings.large_text = true
	save.profile.settings.reduced_motion = true
	var dock := Dock.new()
	root.add_child(dock)
	dock.set_process(false)
	dock.race_requested.connect(func(cfg: Dictionary,_point: Vector2)->void: launched = cfg)
	dock.town_requested.connect(func(point: Vector2)->void: town = point)
	dock.garage_requested.connect(func(point: Vector2)->void: garage = point)
	await process_frame
	_check(dock.deck.locations.size()==15,"Quinze points de contact")
	dock._map()
	await process_frame
	_layout(dock._overlay)
	dock._close()
	for i in dock.deck.locations.size():
		var origin: Vector2 = dock.deck.locations[i].pos
		_check(dock._walkable(origin),"Emplacement accessible %d"%i)
		for j in dock.deck.locations.size():
			if i==j: continue
			dock.at = origin
			dock._go(dock.deck.locations[j].pos,j)
			for k in 320:
				dock._drive(Vector2.ZERO,0.10,false)
				if dock._path.is_empty(): break
			dock._refresh()
			_check(dock._near==j and dock._walkable(dock.at),"Chemin %d vers %d bloqué en %s" % [i,j,dock.at])
		dock.at=origin
		dock._refresh()
		dock._interact()
		if i in [1,11]:
			_check(garage==origin,"Retour à l’atelier")
		elif i==14:
			_check(town==origin,"Passage vers la ville")
		elif i in [8,10,13]:
			_check(dock._shop.visible and dock._shop._scrap==(i==10),"Commerce %d"%i)
			dock._shop._close()
		else:
			_check(dock._overlay.visible,"Dossier de course %d"%i)
			for k in 8:
				await process_frame
				_layout(dock._overlay)
				dock._cycle(1)
			if i==6:
				dock._launch()
				_check(launched.grid_policy=="division","Course de quai fermée par défaut")
				for pilot: Dictionary in launched.roster:
					_check(pilot.chassis_id==launched.category_chassis_id,"Aucun intrus dans la catégorie")
				dock._toggle_grid()
				dock._launch()
				_check(launched.grid_policy=="mixed","Open volontaire au quai")
				dock._toggle_grid()
				_check(launched.get("track_id")=="caldera" and launched.get("mode")=="quick","Course de Mara")
			dock._close()
	for chassis: Dictionary in GameDatabase.get_all_chassis():
		save.profile.selected_chassis=chassis.id
		dock._show_mecha()
		var driver := dock._parked.get_node_or_null("CockpitCanopy/Headset") as MeshInstance3D
		_check(driver==null or not driver.visible,"Pas de pilote en double sur le podium")
		_check(dock._parked.get_meta("chassis_id")==chassis.id,"Châssis de l’atelier")
	dock.at=Dock.START
	dock._go(dock.deck.locations[4].pos,4)
	dock._drive(Vector2.LEFT,0.1,false)
	_check(dock._path.is_empty() and dock.at.x < Dock.START.x,"Reprise de la marche manuelle")
	for k in 120: dock._drive(Vector2.UP,0.12,true)
	_check(dock._walkable(dock.at) and dock.at.y > -21.0,"La console arrête la traversée")
	dock.queue_free()
	await process_frame
	print("DOCK WALK ", "PASS" if fails==0 else "FAIL", " • 210 trajets, 15 interactions, 8 circuits, grands caractères")
	quit(1 if fails else 0)
