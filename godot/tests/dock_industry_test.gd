extends SceneTree

const Dock := preload("res://scripts/ui/dock_walk.gd")
const Hoist := preload("res://scripts/world/dock_hoist.gd")
const Ports := preload("res://scripts/data/dock_ports.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_exercise")

func _check(ok: bool, why: String) -> void:
	if not ok:
		failures += 1
		push_error(why)

func _exercise() -> void:
	preload("res://scripts/input/pilot_bindings.gd").install({})
	var save := root.get_node("SaveSystem") as SaveSystemService
	save.profile = save._default_profile()
	save.profile.settings.dynamic_shadows = false
	for port: String in Ports.PORTS:
		var quiet := port in ["dunes","canopy"]
		var eco := port in ["glacier","orbital"]
		save.profile.port_id = port
		save.profile.settings.reduced_motion = quiet
		save.profile.settings.render_quality = "eco" if eco else "ultra"
		root.set_meta(&"weather_quality",0 if eco else 2)
		var walk := Dock.new()
		root.add_child(walk)
		walk.set_process(false)
		var deck := walk.deck
		var grid := deck.obstacles.duplicate()
		_check(deck.hoists.size()==4 and deck.locations.size()==15,"%s, accès"%port)
		var visible_lamps := 0
		for i in 4:
			var crane := deck.hoists[i]
			var x := crane.position.x
			_check(x==float(deck.SHIPS[i]),"Ancrage du pont")
			_check(grid.has(Rect2(x-4.77,-1.89,1.3,1.18)),"Emprise du piédestal")
			for side: int in [-1,1]:
				var foot := Vector2(x+side*Hoist.WIDTH,-1.7)
				var fixed := false
				for area: Rect2 in grid:
					if area.get_center().is_equal_approx(foot) and area.encloses(Rect2(foot-Vector2(1.07,1.07),Vector2(2.14,2.14))):
						fixed = true
				_check(fixed,"Appui sur le socle")
			var meshes := crane.find_children("*","MeshInstance3D",true,false)
			_check(meshes.size()==(1 if quiet or eco else 6),"Nombre de lots par palan")
			if crane.lamp and crane.lamp.visible: visible_lamps+=1
			if quiet or eco:
				_check(crane.lamp==null,"Aucun éclairage mobile en mode fixe")
				var still := crane.load_frame.global_transform
				crane.advance(8,Vector2(x,3),2)
				_check(crane.load_frame.global_transform==still,"Mode fixe")
			else:
				_cycle(crane)
		_check(visible_lamps==(0 if quiet or eco else 1),"Une seule lampe mobile près de l’allée")
		if not quiet and not eco: _visit(walk)
		_check(grid==deck.obstacles,"Aucun changement des chemins")
		walk.free()
	print("DOCK INDUSTRY | 8 ports, 32 gantries, ropes, clearance, route, pause and quality | %d errors"%failures)
	quit(1 if failures>0 else 0)

func _cycle(crane: Hoist) -> void:
	var point := Vector2(crane.position.x,4)
	crane.advance(30.0-crane._offset,point,2)
	var origin := crane.load_frame.global_position
	_check(origin.is_equal_approx(crane.position+Hoist.START),"Prise à gauche")
	for i in 300:
		crane.advance(0.1,point,2)
		var here := crane.load_frame.global_position
		var length := crane.cable.scale.y
		var hook := crane.cable.global_position.y-length
		_check(length>Hoist.RADIUS*2.0 and is_equal_approx(hook,here.y+Hoist.GRIP),"Tension des quatre brins")
		if absf(here.x-point.x)<Hoist.END-0.001:
			_check(is_equal_approx(here.y,Hoist.CLEAR),"Prise en hauteur avant translation")
		if i==149: _check(here.is_equal_approx(crane.position+Hoist.STOP),"Berceau sur le rack")
	_check(origin.is_equal_approx(crane.load_frame.global_position),"Retour sur le socle")

func _visit(walk: Dock) -> void:
	var deck := walk.deck
	var crane := deck.hoists[0]
	deck.advance(3.0,walk.at)
	var loaded := crane.load_frame.global_transform
	walk._map()
	walk._process(0.1)
	_check(crane.load_frame.global_transform==loaded,"Arrêt à l’ouverture du plan")
	walk._close()
	root.set_meta(&"weather_quality",0)
	deck.advance(2.0,walk.at)
	_check(crane.load_frame.global_transform==loaded and not crane.lamp.visible,"Pause et extinction en Éco")
	root.set_meta(&"weather_quality",1)
	deck.advance(0.1,walk.at)
	_check(crane.load_frame.global_transform!=loaded and crane.lamp.visible,"Reprise de la montée")
	deck.advance(0.1,Vector2(crane.position.x,-1.2))
	_check(not crane.visible,"Vue dégagée sous le pont")
	deck.advance(0.1,Vector2(70.0,0))
	for gantry in deck.hoists: _check(not gantry.visible,"Pas de pont rendu sur la piste d’essai")
