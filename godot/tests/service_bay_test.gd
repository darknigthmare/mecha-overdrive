extends SceneTree

const Walk := preload("res://scripts/ui/grid_walk.gd")
const Dock := preload("res://scripts/ui/dock_walk.gd")
const Workshop := preload("res://scripts/world/start_garage.gd")
const Rinse := preload("res://scripts/mecha/armor_residue.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_exercise")


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)


func _film() -> PackedVector4Array:
	return PackedVector4Array([Vector4(.48,.61,.09,.04),Vector4(.6,.11,.08,0)])


func _exercise() -> void:
	var save := root.get_node("SaveSystem") as SaveSystemService
	save.profile = save._default_profile()
	save.profile.settings.reduced_motion = false
	var snapshot := save.profile.duplicate(true)
	_bounds(save.profile)
	_return(save.profile.selected_chassis)
	_rivals()
	_check(snapshot == save.profile, "Aucune mutation du profil ni du classement")
	_dock(save.profile.selected_chassis)
	print("SERVICE BAY ", "PASS" if failures == 0 else "FAIL", " • dix châssis, box, concurrents, quai, mouvement réduit et trois paliers")
	quit(1 if failures else 0)


func _bounds(profile: Dictionary) -> void:
	root.set_meta(&"weather_quality",0)
	var garage := Workshop.new()
	root.add_child(garage)
	garage.build(profile,false)
	for spec: Dictionary in GameDatabase.get_all_chassis():
		garage.mount_machine(profile,spec.id)
		garage.vehicle.impact_rig.residue.restore(_film())
		garage.receive(true)
		var wash := garage.wash
		wash.advance(.55)
		_check(wash._rail.position.y > wash._bounds.end.y+.85, "Garde de la rampe "+spec.id)
		_check(wash._jets.visible and wash._drops == null,"Éco sans gouttes "+spec.id)
		_check(is_equal_approx(wash.global_position.y,.28),"Caniveaux sur dalle "+spec.id)
		var nose := wash._rail.position.z
		wash.advance(1.7)
		_check(wash._rail.position.z > nose,"Sens de passage "+spec.id)
	garage.quiet = true
	garage.mount_machine(profile,profile.selected_chassis)
	garage.vehicle.impact_rig.residue.restore(_film())
	garage.receive(true)
	garage.wash.advance(.02)
	_check(garage.wash.finished and garage.wash.get_child_count()==0, "Rinçage immédiat sans rampe")
	_check(garage.vehicle.impact_rig.residue.snapshot().is_empty(),"Pas de dépôt bloqué")
	garage.free()


func _return(craft: String) -> void:
	var home := Walk.new()
	home.phase = Walk.Phase.INBOUND
	home.damage = {"craft":craft,"track":"dunes","hull":.26,"left":.31,"right":.14}
	home.config = {"roster":[{"grid_slot":0}]}
	home.road_film[craft] = _film()
	root.add_child(home)
	home.set_process(false)
	home.act()
	for i in 160:
		_check(home.garage.wash == null,"Rampe absente en mouvement")
		home.advance(.1,Vector2.ZERO)
		if home.phase == Walk.Phase.BOX: break
	var wash := home.garage.wash
	var repair := home.garage.repair
	_check(wash != null and repair != null and home._hint.text.contains("Rinçage"),"Ordres simultanés")
	_check(not wash._spray.shader.get_shader_uniform_list().is_empty(),"Paramètres des buses")
	_check(not wash._runoff.shader.get_shader_uniform_list().is_empty(),"Paramètres du ruissellement")
	var technician := home.garage.crew[0]
	var start := technician.position
	root.set_meta(&"weather_quality",1)
	home.advance(1.1,Vector2.ZERO)
	_check(wash._drops.multimesh.visible_instance_count == 24,"Débit intermédiaire")
	_check(technician.position.distance_to(start)>.6,"Approche des mécaniciens")
	_check(not repair._crew[0].beam.visible and repair.progress>.1,"Torches isolées pendant le lavage")
	_check(is_equal_approx(wash.progress,1.1/Rinse.RINSE_SECONDS),"Même curseur sur la coque et la rampe")
	root.set_meta(&"weather_quality",2)
	home.advance(.95,Vector2.ZERO)
	_check(wash._drops.multimesh.visible_instance_count == 64,"Débit maximal")
	_check(technician._meter.scale.x > .7 and absf(technician.position.x)>4,"Lecture de la tablette à distance")
	root.set_meta(&"weather_quality",0)
	home.advance(.12,Vector2.ZERO)
	_check(not wash._drops.visible,"Repli à chaud")
	home.advance(.7,Vector2.ZERO)
	_check(home.road_film.is_empty() and not wash.finished and not wash._jets.visible,"Écoulement résiduel")
	_check(repair._crew[0].beam.visible and is_equal_approx(repair.progress,.287),"Reprise des torches sans délai supplémentaire")
	_check(repair._crew[0].sparks==null,"Soudure sans particules en mode éco")
	root.set_meta(&"weather_quality",2)
	home.advance(2.5,Vector2.ZERO)
	_check(repair._crew[0].sparks.multimesh.visible_instance_count==12,"Projection au contact de la torche")
	_check(wash.finished and wash._basin.is_queued_for_deletion(),"Sol sec et ressources libérées")
	home.free()


func _rivals() -> void:
	var tour := Walk.new()
	tour.phase = Walk.Phase.TOUR
	root.add_child(tour)
	tour.set_process(false)
	tour.advance(1.3,Vector2.ZERO)
	var tech := tour.garage.crew[0]
	_check(tour.garage.wash == null and tech._scanner != null and tech._scanner.visible,"Diagnostic à sec chez les concurrents")
	tour.advance(2.0,Vector2.ZERO)
	_check(tech._scanner == null or not tech._scanner.visible,"Fin de mesure")
	tour.free()


func _dock(craft: String) -> void:
	if not InputMap.has_action("race_boost"): InputMap.add_action("race_boost")
	var dock := Dock.new()
	dock.road_film[craft] = _film()
	root.add_child(dock)
	dock.set_process(false)
	dock.at = Dock.Deck.PAD + Vector2(0,10)
	dock._process(.1)
	_check(is_instance_valid(dock.wash) and dock.wash.progress==0,"Attente hors zone")
	dock.at = Dock.SERVICE
	for i in 8: dock._process(.1)
	var cursor := dock.wash.progress
	var rail := dock.wash._rail.position
	_check(cursor>0 and dock.wash._operator!=null,"Démarrage à proximité")
	dock._hud.hide()
	dock._process(.1)
	_check(dock.wash.progress==cursor and dock.wash._rail.position==rail,"Pause avec les menus")
	dock._hud.show()
	dock._park_config = {}
	dock._show_mecha()
	_check(dock.wash.progress == cursor,"Remontage sans recommencer le rinçage")
	for i in 52: dock._process(.1)
	_check(dock.wash.finished and dock.road_film.is_empty(),"Fin du service au quai")
	dock.free()
