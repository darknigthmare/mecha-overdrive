extends SceneTree

const Dock := preload("res://scripts/ui/dock_walk.gd")
const Ports := preload("res://scripts/data/dock_ports.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_exercise")

func _check(condition: bool, issue: String) -> void:
	if not condition:
		failures += 1
		push_error(issue)

func _layout(sheet: Control) -> void:
	for node: Node in sheet.find_children("*","Button",true,false):
		var button := node as Button
		var text := button.get_theme_font("font").get_multiline_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,-1,button.get_theme_font_size("font_size"))
		_check(text.x<=button.size.x-22 and text.y<=button.size.y-6,"Lecture de "+button.text)

func _exercise() -> void:
	var save := root.get_node("SaveSystem") as SaveSystemService
	var key := "user://ports_%d" % Time.get_ticks_usec()
	save._save_path = key+".json"
	save._temp_path = key+".tmp"
	save._backup_path = key+".bak"
	save.profile = save._default_profile()
	save.profile.settings.large_text = true
	save.profile.settings.reduced_motion = true
	var corrupt := save._sanitize_profile({"port_id":"other","dock_visit":false,"deliveries":{"abyss":[]}})
	_check(corrupt.port_id=="foundry" and Dictionary(corrupt.deliveries).is_empty(),"Migration du port")
	_check(not save.choose_port("other"),"Escale inconnue refusée")
	for track: Dictionary in GameDatabase.get_all_tracks():
		var id := String(track.id)
		_check(save.choose_port(id),"Voyage vers "+id)
		var dock := Dock.new()
		root.add_child(dock)
		dock.set_process(false)
		await process_frame
		_check(dock.deck.port.id==id and dock.deck.has_node("Industrie"),"Escale construite")
		var before := save.profile.duplicate(true)
		_check(before.deliveries[id]==save.shipment_stamp(),"Livraison enregistrée")
		for chassis: Dictionary in GameDatabase.get_all_chassis():
			save.profile.selected_chassis = chassis.id
			var fresh := save.get_dock_offers(false)
			var used := save.get_dock_offers(true)
			_check(fresh[0].slot==dock.deck.port.slot,"Spécialité de "+id+" / "+String(chassis.id))
			for part: Dictionary in fresh:
				var percent := int(dock.deck.port.rebate) if part.slot==dock.deck.port.slot else 0
				_check(part.price==roundi(int(part.cost)*(100-percent)/100.0),"Prix local")
			for part: Dictionary in used:
				_check(part.price==roundi(int(part.cost)*0.7),"Remises sans cumul")
				var ref := fresh.find_custom(func(x: Dictionary) -> bool: return x.id==part.id)
				_check(ref>=0 and part.new_price==fresh[ref].price,"Comparaison avec le prix local")
		save.profile.selected_chassis = before.selected_chassis
		dock._ports()
		_layout(dock._overlay)
		dock._close()
		for place: Dictionary in dock.deck.locations:
			dock._go(place.pos)
			for i in 200:
				dock._drive(Vector2.ZERO,0.12,false)
				if dock._path.is_empty(): break
			_check(dock.at.distance_to(place.pos)<0.4,"Accès "+id+" / "+String(place.label))
		dock.at=dock.deck.locations[0].pos
		dock._refresh()
		dock._interact()
		dock._recon()
		_layout(dock._overlay)
		_check(dock._tracks[dock._track_idx].id==id,"Cabine locale")
		var chart := dock._chart
		var end := 0.0
		for i in 3:
			var sector := chart.sectors[chart.sector]
			_check(sector.start>=end and sector.end>sector.start and sector.end<=chart.length,"Secteur "+id+" / "+String(sector.title))
			end=sector.end
			dock._play()
			chart._process(0.1)
			_check(chart.fraction>0 and chart.fraction<1,"Lecture du secteur")
			var tap := InputEventMouseButton.new()
			tap.position = chart.ROAD.get_center()
			tap.button_index = MOUSE_BUTTON_LEFT
			tap.pressed = true
			chart._gui_input(tap)
			_check(is_equal_approx(chart.fraction,0.5),"Curseur tactile")
			await process_frame
			dock._step(1)
		_check(save.profile==before,"Reconnaissance sans écriture de profil")
		dock.free()
		save.load_profile()
		_check(save.profile.port_id==id and save.profile.deliveries[id]==save.shipment_stamp(),"Reprise "+id)
	var item := save.get_dock_offers(false)[0]
	var budget := int(save.profile.credits)
	_check(item.discount>0 and save.buy_dock_module("biped",item.id,false),"Achat spécialisé")
	_check(save.profile.credits==budget-int(item.price),"Remise réelle au paiement")
	var report := {"track_id":"dunes","finished":true,"classification":[{"racer_id":"rook","position":2},{"racer_id":"iris","position":5}]}
	_check(save.record_race_result(report),"Résultat aux quais")
	save.load_profile()
	_check(save.profile.port_id=="dunes" and save.profile.dock_visit.positions=={"rook":2,"iris":5},"Classement persistant")
	var old := save.profile.duplicate(true)
	save._temp_path="user://missing-directory/ports.tmp"
	_check(not save.choose_port("abyss") and save.profile==old,"Retour arrière du voyage")
	save._temp_path=key+".tmp"
	_check(save.choose_port("glacier") and Dictionary(save.profile.dock_visit).is_empty(),"Nouvel avant-course")
	for file: String in [save._save_path,save._temp_path,save._backup_path]:
		if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	print("ESCALES • 8 quais, 80 inventaires, 24 secteurs, %d erreur(s)" % failures)
	quit(1 if failures else 0)
