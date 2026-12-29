extends SceneTree

const Dock := preload("res://scripts/ui/dock_walk.gd")
const Town := preload("res://scripts/ui/dock_town.gd")
const Lens := preload("res://scripts/ui/visor_hud.gd")
const Ports := preload("res://scripts/data/dock_ports.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_exercise")

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _layout(layer: Control) -> void:
	var hitboxes: Array[Rect2] = []
	for n in layer.get_children():
		var b := n as Button
		if b and b.visible:
			var shape := b.get_theme_stylebox("normal")
			var measured := b.get_theme_font("font").get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,b.get_theme_font_size("font_size"))
			_check(measured.x+shape.get_minimum_size().x<=b.size.x,"Légende et raccourci de "+b.text)
			_check(Rect2(0,0,1920,1080).encloses(b.get_rect()),"Zone tactile de "+b.text)
			for box in hitboxes: _check(not box.intersects(b.get_rect()),"Commandes séparées "+b.text)
			hitboxes.append(b.get_rect())
		var label := n as Label
		if label and label.visible:
			_check(label.get_line_count()*label.get_line_height()<=label.size.y+2,"Lignes de "+label.text)

func _exercise() -> void:
	var save := root.get_node("SaveSystem") as SaveSystemService
	save.profile = save._default_profile()
	save.profile.settings.large_text = true
	save.profile.settings.reduced_motion = true
	save.profile.settings.high_contrast = true
	save.profile.settings.bindings = {"key.camera": KEY_B,"key.item": KEY_F}
	preload("res://scripts/input/pilot_bindings.gd").install(save.profile.settings.bindings)
	var walk := Dock.new()
	root.add_child(walk)
	walk.set_process(false)
	await process_frame
	var lens := walk._visor
	_check(lens.contrast and lens.large and lens.mouse_filter==Control.MOUSE_FILTER_IGNORE,"Accès au sol et réglages de confort")
	lens._input(InputEventJoypadButton.new())
	_check(lens.pad_active,"Légendes de manette")
	lens._input(InputEventKey.new())
	_check(not lens.pad_active,"Retour au clavier")
	for i in walk.deck.locations.size():
		walk.at = walk.deck.locations[i].pos
		walk._refresh()
		_check(walk._prompt.visible and walk._prompt.accessibility_name==walk._prompt.text,"Action de proximité %d"%i)
		_check(lens._contact.is_finite(),"Point du quai projeté %d"%i)
		_layout(walk._hud)
	walk.at = Dock.START
	walk._go(walk.deck.locations[14].pos,14)
	walk._refresh()
	_check(lens._nav and lens._trace.size()>=2 and lens._trace.size()<=34,"Guidage borné sur le quai")
	for sample in lens._trace: _check(Lens.SAFE.has_point(sample),"Repère dans la visière")
	var stay := walk._path.duplicate()
	walk._elevate()
	walk._elevate()
	walk._shoulder.yaw = 0.6
	walk._refresh()
	_check(lens._nav and walk._path==stay and absf(lens._heading)>0.3,"Orientation indépendante de l’itinéraire")
	walk._drive(Vector2.LEFT,0.07,false)
	walk._refresh()
	_check(not lens._nav and lens._trace.is_empty(),"Reprise manuelle")
	var behind := walk.camera.position+walk.camera.basis.z*40.0
	_check(not Lens.project(walk.camera,Vector2(behind.x,behind.z),Callable(),behind.y).is_finite(),"Projection derrière l’épaule")
	walk.free()
	var town := Town.new()
	root.add_child(town)
	town.set_process(false)
	for id: String in Ports.PORTS:
		town.square.port = Ports.get_port(id)
		town._region = Town.Life.CITIES[id]
		for i in town.square.positions.size():
			town.at = town.square.positions[i]
			town._refresh()
			_layout(town._hud)
	town.square.port = Ports.get_port(town._id)
	town._region = Town.Life.CITIES[town._id]
	town._street_menu()
	town._launch_street()
	var race := town._course.route
	var before := race.elapsed
	var hud := town._telemetry
	_check(hud.camera==town.camera and hud.route==race and hud.high,"Même caméra et même simulation")
	_check(hud._paints.size()==4 and hud._path.size()==145,"Radar de quatre pilotes")
	hud.queue_redraw()
	await process_frame
	_check(race.elapsed==before,"Aucun pas physique depuis la visière")
	town._course.motors.close()
	town.free()
	print("VISOR | touch bounds, large text, bearings, route projection and radar | ",failures," errors")
	quit(1 if failures>0 else 0)
