extends SceneTree
const Town := preload("res://scripts/ui/dock_town.gd")
const Life := preload("res://scripts/data/town_life.gd")
const Ports := preload("res://scripts/data/dock_ports.gd")
var errors := 0
var town: Town
var salvage := false
var home := false
var save: SaveSystemService
var paths := 0

func _initialize() -> void:
	call_deferred("_exercise")

func _check(test: bool, label: String) -> void:
	if not test:
		errors+=1
		push_error(label)

func _press(id: String) -> void:
	var b := town._overlay.find_child(id,true,false) as Button
	_check(b!=null and not b.disabled, "Commande "+id)
	if b: b.pressed.emit()

func _layout() -> void:
	for node: Node in town._overlay.find_children("*","Label",true,false):
		var line := node as Label
		_check(line.position.y+line.size.y<=998 and line.get_line_count()*line.get_line_height()<=line.size.y+2,"Lignes de "+line.text)
	for node: Node in town._overlay.find_children("*","Button",true,false):
		var b := node as Button
		var text := b.get_theme_font("font").get_multiline_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,b.get_theme_font_size("font_size"))
		_check(text.x<=b.size.x-26 and text.y<=b.size.y-6,"Bouton "+b.text)

func _arrive(i: int) -> void:
	town._hide()
	town.at = town.square.positions[i]
	town._refresh()
	_check(town._near==i,"Arrivée %d" % i)
	town._enter()

func _exercise() -> void:
	save = root.get_node("SaveSystem") as SaveSystemService
	var key := "user://town_%d" % Time.get_ticks_usec()
	save._save_path = key+".json"
	save._temp_path = key+".tmp"
	save._backup_path = key+".bak"
	save.profile = save._default_profile()
	save.profile.settings.large_text = true
	var invalid := save._sanitize_profile({"town":{"equipped":"foundry","visits":{"foundry":{"slalom":"ff","job":7,"pennant":1},"other":{}}}})
	_check(invalid.town.equipped=="" and invalid.town.visits.foundry.slalom==0 and invalid.town.visits.foundry.job==-1 and Dictionary(invalid.town.visits).size()==1,"Nettoyage")
	var clean := Life.read(null)
	_check(Life.change(clean,"foundry",0,"buy").is_empty() and Life.change(clean,"foundry",42,"claim").is_empty(), "Aucun achat ni prime à crédit")
	var contract := Life.change(clean,"foundry",100,"contract",0)
	var score := Life.change(contract.town,"foundry",100,"gates",7)
	var earned := Life.change(score.town,"foundry",100,"claim")
	_check(earned.credits==360 and Life.change(earned.town,"foundry",360,"claim").is_empty(),"Pas de double prime")
	var betting := Life.change(clean,"foundry",30,"contract",2)
	var miss := Life.change(betting.town,"foundry",30,"finish")
	_check(Life.change(miss.town,"foundry",30,"claim").is_empty(),"Aucune prime sur pronostic manqué")
	var win := Life.change(miss.town,"foundry",30,"finish",1)
	_check(Life.change(win.town,"foundry",30,"claim").credits==290,"Prime de Bastion")
	var visited := {}
	var winners := {}
	for id: String in Ports.PORTS:
		var port := Ports.get_port(id)
		save.profile.settings.reduced_motion = int(port.index)%2==1
		_check(save.choose_port(id),"Voyage "+id)
		town = Town.new()
		town.salvage_requested.connect(func() -> void: salvage = true)
		town.closed.connect(func() -> void: home = true)
		root.add_child(town)
		town.set_process(false)
		await process_frame
		var square := town.square
		_check(square._shutter.visible and not town._life.night,"Rideau du marché fermé au soleil")
		save.profile.weekend.last={"track":id,"place":int(port.index),"qual":8}
		if int(port.index)==0:
			_check(town._race_news().contains("Abandon") and not town._race_news().contains("P0"),"Abandon au bulletin local")
		visited[str(square.positions)] = true
		_check(square.houses.size()==8 and square.walkers.size()==6 and square.citizens.size()==9,"Population à "+id)
		town._map()
		_layout()
		_press("Address9")
		_check(town._target==9,"Rendez-vous avec le marchand")
		for i in 11:
			for j in 11:
				if i==j: continue
				town.at = square.positions[i]
				town._go(square.positions[j],j)
				for k in 300:
					town._walk(Vector2.ZERO,0.10,false)
					if town._path.is_empty(): break
				town._refresh()
				_check(town._near==j and town._walkable(town.at),"Chemin %s %d → %d" % [id,i,j])
				paths+=1
			_arrive(i)
			_layout()
		_check(home,"Retour hangar")
		_arrive(1)
		_press("Rest")
		_check(town._life.night and not square._shutter.visible,"Hôtel et ouverture du marché")
		_arrive(2)
		_check(town._overlay.find_child("Salvage",true,false)!=null,"Marché ouvert de nuit")
		_press("Salvage")
		_check(salvage,"Transfert à la casse")
		_arrive(0)
		_press("Meal")
		_press("Talk")
		_layout()
		_arrive(7)
		_press("Fans")
		_arrive(6)
		_press("Crew")
		_check(town._life.answer==1,"Presse")
		_arrive(9)
		var cash := int(save.profile.credits)
		_press("Order")
		_press("Cancel")
		_check(save.profile.credits==cash,"Annulation")
		_press("Order")
		_press("Buy")
		_check(save.profile.credits==cash-45 and town._flag!=null,"Remises et achat")
		_press("Equip")
		_check(town._flag==null and save.profile.town.equipped=="","Retrait du fanion")
		_press("Equip")
		_check(save.profile.town.equipped==id,"Remise du fanion")
		_arrive(3)
		_press("Lights")
		_press("Fire")
		_check(town._life.reaction==0,"Faux départ")
		_press("Lights")
		town._arcade.green = maxi(1,Time.get_ticks_msec()-214)
		_press("Fire")
		_check(town._life.reaction>0 and town._life.reaction<=450,"Temps de réaction")
		_press("Sim")
		var game := town._arcade
		for k in 1700:
			var target := game._side*float(game.GATES[game.gates])
			var steer := clampf((target-game.rider.lane)*4.0,-1.0,1.0)
			game.advance(1.0/60,steer)
			if game.game=="": break
		_check(town._life.slalom>=6,"Slalom réalisable")
		_arrive(5)
		_press("Contract1")
		_press("Pay")
		_check(save.profile.credits==cash-45+260,"Prime du sponsor")
		_arrive(8)
		_press("Spectate")
		_check(town._overlay.has_node("Follow")!=town._quiet,"Caméra et réduction des mouvements")
		if not town._quiet: _press("Follow")
		town._watch(0.1)
		_press("Exit")
		_check(not town._watching and town._life.season==0,"Sortie anticipée des tribunes")
		_arrive(8)
		_press("Driver1")
		_check(town._watching and square.arena.racers.size()==3,"Départ du sprint")
		for k in 650:
			town._watch(0.1)
			if not town._watching: break
		_check(not town._watching and square.arena.finish.size()==3 and square.arena.stamps[0]<65,"Sprint terminé "+id)
		var winner:=square.arena.finish[0]
		winners[winner]=true
		_check(town._life.sprint==(winner==1),"Pronostic sur le classement réel")
		_check(save.profile.stats.races==0 and Dictionary(save.profile.records).is_empty(),"Pas de résultat officiel")
		_check(town._life.season==1,"Manche enregistrée")
		_layout()
		town.queue_free()
		await process_frame
	_check(visited.size()==8,"Huit plans de quartier distincts")
	_check(winners.size()==3,"Chaque écurie peut remporter le sprint")
	var reread: Dictionary = save.load_profile()
	_check(Dictionary(reread.town.visits).size()==8 and reread.town.visits.foundry.paid and reread.town.visits.caldera.pennant,"Persistance")
	for path: String in [save._save_path,save._temp_path,save._backup_path]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("VILLES ", "PASS" if errors==0 else "FAIL", " • ",paths," chemins, 8 sprints, slalom, départ, commerce, contrats, hôtels et presse")
	quit(1 if errors else 0)
