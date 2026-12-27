extends SceneTree

const Walk:=preload("res://scripts/ui/ship_walk.gd")
const Fleet:=preload("res://scripts/data/ship_fleet.gd")
const Salvage:=preload("res://scripts/data/salvage.gd")
var ship: Walk
var errors:=0
var garage:=Vector2.ZERO
var salvage:=Vector2.ZERO
var weekend:=false
var left:=false


func _initialize() -> void:
	call_deferred("_exercise")


func _check(ok: bool, what: String) -> void:
	if not ok:
		errors+=1
		push_error(what)


func _press(key: String) -> void:
	var b:=ship._sheet.get_node_or_null(key) as Button
	_check(b!=null and not b.disabled and b.is_visible_in_tree(),"Action "+key+" sur "+ship._page)
	if b and not b.disabled: b.pressed.emit()


func _layout() -> void:
	for node: Node in ship._sheet.get_children():
		if node is Label:
			var line:=node as Label
			_check(line.get_line_count()*line.get_line_height()<=line.size.y+2,"Hauteur de "+line.text)
		if node is Button:
			var b:=node as Button
			var text:=b.get_theme_font("font").get_multiline_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,b.get_theme_font_size("font_size"))
			_check(text.x<=b.size.x-22,"Largeur de "+b.text)


func _follow() -> void:
	for step in 230:
		ship._drive(Vector2.ZERO,.096,false)
		if ship.route.is_empty(): break
	ship._refresh()


func _access() -> void:
	for i in 8:
		var here:=ship.deck.stations[i]
		_check(ship._walkable(here),"Sol de la salle %d"%i)
		for j in 8:
			if j==i: continue
			ship.at=here
			ship._go(ship.deck.stations[j],j)
			_follow()
			_check(ship.near==j and ship._walkable(ship.at),"Chemin %d vers %d bloqué en %s"%[i,j,ship.at])


func _visit(index: int) -> void:
	ship._map()
	_press("Room%d"%index)
	_follow()
	_check(ship.near==index,"Arrivée en salle %d"%index)
	ship._button.pressed.emit()
	_layout()


func _exercise() -> void:
	if not InputMap.has_action("race_boost"): InputMap.add_action("race_boost")
	var bad:=Fleet.read({"model":"freight","owned":[8,"unknown"],"kits":[[],"unknown"],"paint":"fire","crew_log":{"noor":"test"},"lineup":[4,"biped","biped",{}]})
	_check(bad==Fleet.read(null),"Profil incomplet rétabli")
	for pair: Array in [["kit","garden"],["model","freight"],["berth","-1/hover"],["berth","2/hover"],["berth","1/invalid"],["talk","noor/foundry"],["souvenir","abyss"]]:
		_check(Fleet.change(bad,pair[0],pair[1],0).is_empty(),"Action invalide "+pair[1])
	var save:=root.get_node("SaveSystem") as SaveSystemService
	var key:="user://ship_test_%d" % Time.get_ticks_usec()
	save._save_path=key+".json"
	save._temp_path=key+".tmp"
	save._backup_path=key+".bak"
	save.profile=save._default_profile()
	save.profile.settings.large_text=true
	save.profile.credits=15000
	var source:={"hulls":{}}
	for id: String in Salvage.SITES:
		source.hulls[id]={"stages":[2,2,2,2,2 if id!="dunes" else 1]}
	save.profile.salvage=Salvage.read(source)
	_check(save.manage_team("hire","ines") and save.manage_team("hire","lenn"),"Spécialistes en poste")
	_check(not save.manage_ship("exhibit","dunes"),"Pas d’exposition d’une carcasse en travaux")
	_check(not save.manage_ship("talk","noor/dunes") and not save.manage_ship("talk","orin/foundry"),"Vérification de l’escale et du service")
	var initial:=int(save.profile.credits)
	ship=Walk.new()
	root.add_child(ship)
	ship.set_process(false)
	ship.garage_requested.connect(func(p: Vector2)->void: garage=p)
	ship.salvage_requested.connect(func(p: Vector2)->void: salvage=p)
	ship.weekend_requested.connect(func()->void: weekend=true)
	ship.closed.connect(func()->void: left=true)
	await process_frame
	_check(ship.deck.stations.size()==8 and ship.deck.crew.size()==4,"Pont habité")
	_access()
	ship.at=Vector2.ZERO
	ship._map()
	_layout()
	_press("Room1")
	ship._drive(Vector2.LEFT,.1,true)
	_check(ship.route.is_empty() and ship.at.x<0,"Intervention manuelle")
	for i in 50: ship._drive(Vector2.UP,.12,true)
	_check(ship.at.y> -3,"Pas de traversée de cloison")
	_visit(0)
	_press("Garage")
	_press("Salvage")
	_check(garage==ship.deck.stations[0] and salvage==garage,"Sorties de l’atelier")
	_press("Back")
	_visit(1)
	_press("Weekend")
	_check(weekend,"Départ du week-end")
	_press("Port1")
	_check(ship._flight==0 and ship._exterior,"Décollage")
	for step in 44: ship._process(.1)
	_check(ship._flight<0 and save.profile.port_id=="dunes" and ship.near==1,"Arrivée")
	_visit(2)
	_press("Shipyard")
	_layout()
	_press("Model1")
	_check(save.profile.credits==initial,"Demande de confirmation")
	_press("Model1")
	_check(save.profile.ship.model=="skate" and Fleet.berths(save.profile.ship)==3,"Coque Manta")
	_access()
	_visit(2)
	_press("Shipyard")
	_press("Model2")
	_press("Model2")
	_press("Kit0")
	_press("Kit0")
	_press("Kit1")
	_press("Kit1")
	_press("Paint1")
	_layout()
	_check(Fleet.berths(save.profile.ship)==5 and ship.deck.bounds.size.x>80,"Deux extensions")
	_check(not save.manage_ship("kit","garden"),"Extension acquise une fois")
	_press("Model0")
	_press("Model2")
	_check(save.profile.credits==initial-8240,"Achats uniques et rééquipement gratuit")
	_press("Preview")
	_press("Back")
	await process_frame
	_access()
	_visit(3)
	_press("Berth4")
	_press("Inspect")
	_follow()
	for i in 6: ship._process(.05)
	_check(ship.at.x>35 and ship.deck._bay.get_child_count()==5,"Accès aux cinq méchas")
	_visit(3)
	_press("Berth0")
	_press("Machine1")
	_check(save.profile.ship.lineup[0]==GameDatabase.get_all_chassis()[1].id,"Attribution de châssis")
	_press("Select")
	_check(save.profile.selected_chassis==save.profile.ship.lineup[0],"Monture active du hangar")
	_visit(4)
	_press("Decor1")
	_press("Globe1")
	_press("Team")
	_check(ship._page=="team","Accès aux coupes")
	ship._close()
	ship._go(Vector2(-34,9))
	_follow()
	_check(ship.at.x< -32,"Accès au jardin de cabine")
	_visit(5)
	ship._process(.05)
	_check(ship.deck.crew[2].arms[1].has_node("wrench") and ship.deck.crew[3].arms[1].has_node("gauge"),"Outils des spécialistes")
	_press("Talk")
	_press("Tip")
	_layout()
	_press("Crew1")
	_press("Talk")
	_press("Tip")
	_layout()
	_check(not save.manage_ship("talk","noor/dunes"),"Un souvenir par personne et par port")
	_press("Back")
	_visit(6)
	_press("Study1")
	_press("Study2")
	_layout()
	_press("Back")
	_visit(7)
	_check((ship._sheet.get_node("Hull1") as Button).disabled,"Carcasse non exposable")
	_press("Hull2")
	ship._process(.05)
	_check(ship.deck._selected=="glacier" and ship.deck._cargo.get_child_count()==1,"Exposition d’un exemplaire restauré")
	_press("Salvage")
	_check(salvage==ship.deck.stations[7],"Chantier de soute")
	_press("Back")
	await process_frame
	ship._quiet=true
	_visit(1)
	_press("Port7")
	_check(ship._flight<0 and save.profile.port_id=="caldera" and not ship._exterior,"Voyage sans animation")
	var loaded:=save.load_profile()
	_check(loaded.ship.model=="freight" and Array(loaded.ship.kits).size()==2 and loaded.ship.paint=="gold" and loaded.ship.decor=="sun","Aménagement persistant")
	_check(loaded.ship.crew_log.ines==["dunes"] and loaded.ship.souvenir=="dunes" and loaded.ship.exhibit=="glacier","Souvenirs et exposition persistants")
	_visit(1)
	_press("Disembark")
	_check(left,"Débarquement")
	ship.queue_free()
	await process_frame
	for path: String in [save._save_path,save._temp_path,save._backup_path]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("SHIP WALK ","PASS" if errors==0 else "FAIL"," • 168 trajets, 8 salles, 3 coques, 2 extensions, voyages et persistance")
	quit(1 if errors else 0)
