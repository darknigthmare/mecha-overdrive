extends Control
## Free movement, a tap-to-walk map and interactions use the same deck coordinates.
signal review_requested(stage: Dictionary, at: Vector2)
signal town_requested(at: Vector2)
signal ship_requested(at: Vector2)
signal frontier_requested(at: Vector2)
signal office_requested(page: String, at: Vector2)
signal back_requested
signal port_requested
signal garage_requested(at: Vector2)
signal race_requested(config: Dictionary, at: Vector2)

const Salvage := preload("res://scripts/data/salvage.gd")
const Variants := preload("res://scripts/data/track_variants.gd")
const Run := preload("res://scripts/race/paddock_run.gd")
const Activity := preload("res://scripts/ui/dock_activity.gd")
const TeamUI := preload("res://scripts/ui/dock_team_panel.gd")
const Wash := preload("res://scripts/world/service_bay.gd")
const Repair := preload("res://scripts/world/dock_repair.gd")
const Ports := preload("res://scripts/data/dock_ports.gd")
const Landmarks := preload("res://scripts/world/dock_landmarks.gd")
const Recon := preload("res://scripts/ui/dock_recon.gd")
const Factory := preload("res://scripts/mecha/mecha_factory.gd")
const Deck := preload("res://scripts/world/dock_deck.gd")
const Pilot := preload("res://scripts/world/dock_pilot.gd")
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const Shop := preload("res://scripts/ui/dock_shop.gd")
const Styles := preload("res://scripts/data/workshop_style.gd")
const Lines := preload("res://scripts/world/track_lines.gd")
const UI := preload("res://scripts/ui/ui_theme.gd")
const Visor := preload("res://scripts/ui/visor_hud.gd")
const CYAN := Visor.ICE
const GOLD := Visor.AMBER
const INK := Color("071525ef")
const RAD := 0.34
const START := Vector2(-11, 3.8)
const ROUTES := ["foundry","foundry","tempest","caldera"]
const WORDS := [
	"Le châssis de l’atelier t’attend au départ. Depuis cette cabine, tu peux choisir n’importe quelle piste.",
	"Je garde la charge pour doubler à la sortie du palan. Si tu as déjà le plein, tente la ligne jaune.",
	"Je coupe avant les pylônes. Les autres épuisent leur réserve en corrigeant la deuxième courbe.",
	"À la sortie du Creuset, je veux un moteur froid. Si tu me suis dans la lave, garde un œil sur ta jauge."
]
const TEAM := ["HANGAR 08","FREE RELAY","ARGON VECTOR","MERIDIAN APEX"]
const MAP := [2,0,4,6,8,9,10]
const SERVICE := Deck.PAD+Vector2(0,6.1)
var resume: Dictionary = {}
var _activity: Activity
var _variant := 0
var _mixed := false
var _extra: Button
var wash: Wash
var repair: Repair
var road_film: Dictionary = {}
var _chart: Recon
var _save_warning := ""
var at := START
var deck := Deck.new()
var pilot := Pilot.new()
var camera := Camera3D.new()
var _grid := AStarGrid2D.new()
var _path := PackedVector2Array()
var _waypoint := 0
var _target := -1
var _near := -1
var _tick := 0.0
var _high := false
var _shoulder := preload("res://scripts/visual/walk_camera.gd").new()
var _parked: RacerVisual
var _park_config: Dictionary
var _quiet := false
var _hud := Control.new()
var _visor := Visor.new()
var _overlay := Control.new()
var _shop := Shop.new()
var _zone: Label
var _sub: Label
var _prompt: Button
var _bar: Label
var _marker: Node3D
var _track_idx := 0
var _speaker := -1
var _tracks := GameDatabase.get_all_tracks()
@onready var _save := get_node("/root/SaveSystem") as SaveSystemService

func _ready() -> void:
	name = "DockWalk"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = UI.create_theme(_save.profile.settings)
	_quiet = bool(Dictionary(_save.profile.settings).get("reduced_motion", false))
	add_child(deck)
	deck.port = Ports.get_port(_save.profile.port_id)
	var settings: Dictionary = _save.profile.settings
	deck.lit = settings.get("render_quality","auto")!="eco"
	deck.shadows = deck.lit and settings.get("dynamic_shadows",not OS.has_feature("web"))
	deck.make(_quiet)
	(deck.get_node("Quai1/Tender") as Deck.Ship).install_team(_save)
	Landmarks.install(deck)
	var stamp := _save.shipment_stamp()
	deck.delivery_completed.connect(_receive.bind(stamp))
	deck.start_shift(_save.profile.dock_visit,_save.get_dock_offers(true),Dictionary(_save.profile.deliveries).get(deck.port.id) != stamp)
	_setup_routes()
	if not _walkable(at): at = START
	var craft := String(_save.profile.selected_chassis)
	var style := Styles.for_chassis(_save.profile, craft)
	var paint := Color(String(Dictionary(_save.profile.paints).get(craft, GameDatabase.get_chassis(craft).paint)))
	add_child(pilot)
	pilot.fit(style.pilot, style.suit, paint, _quiet)
	if deck.shadows:
		for node: MeshInstance3D in pilot.find_children("*","MeshInstance3D",true,false):
			if node.name != "Appui":
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var circle := Batch.new()
	circle.piston(Vector3(0,0.038,0),0.50,0.017,Color("142235"))
	for i in 16:
		var a := i*TAU/16.0
		circle.box(Vector3(sin(a)*0.51,0.052,cos(a)*0.51),Vector3(0.17,0.016,0.055),GOLD,Vector3(0,a,0))
	circle.mount(pilot,"PiloteActif",Batch.coating(true)).hide()
	var mark := Batch.new()
	for i in 4:
		var a := i*PI/2.0
		mark.box(Vector3(sin(a)*0.32,0.10,cos(a)*0.32),Vector3(0.45,0.014,0.11),CYAN,Vector3(0,a,0))
	_marker = mark.mount(deck, "Destination", Batch.coating(true))
	add_child(camera)
	camera.current = true
	camera.far = 185
	for layer: Control in [_hud,_overlay]:
		add_child(layer)
		layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		layer.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_shop)
	_shop.closed.connect(_close)
	_shop.salvage_requested.connect(func()->void: office_requested.emit("salvage",at))
	_shop.trial.connect(_trial)
	_overlay.hide()
	_build_hud()
	_refresh()
	if not resume.is_empty():
		_variant = int(resume.get("variant",0))
		_activity_open(resume)

func _receive(stamp: String) -> void:
	if not _save.receive_shipment(deck.port.id,stamp):
		_save_warning = "Arrivage reçu. La livraison n’a pas pu être enregistrée."

func _repaired(report: Dictionary) -> void:
	if not _save.finish_repairs(report):
		_save_warning = "Mécha réparé. Le rapport n’a pas pu être enregistré."

func _show_mecha() -> void:
	var report: Dictionary = _save.profile.dock_repair
	var craft := String(report.get("craft",_save.profile.selected_chassis))
	var chassis := GameDatabase.get_chassis(craft)
	var kit := _save.get_loadout(craft)
	kit.locomotion_id = _save.get_locomotion(craft)
	kit.craft = craft
	kit.style = Styles.for_chassis(_save.profile,craft)
	var edition := Salvage.selected(_save.profile)
	if edition!="" and craft==_save.profile.selected_chassis: kit.style=Salvage.series(edition)
	if _park_config == kit: return
	_park_config = kit.duplicate(true)
	if is_instance_valid(_parked):
		if is_instance_valid(wash) and not wash.clean and craft == _parked.get_meta("chassis_id",""):
			road_film[craft] = _parked.impact_rig.residue.snapshot()
		_parked.free()
		repair = null
		wash = null
	var paint := Color(String(Dictionary(_save.profile.paints).get(craft,chassis.paint)))
	if edition!="" and craft==_save.profile.selected_chassis: paint=Color(Salvage.SITES[edition][2])
	_parked = Factory.build(chassis,paint,false,kit)
	_parked.impact_rig.close_up(true)
	if road_film.has(craft):
		_parked.impact_rig.residue.restore(road_film[craft])
	else:
		road_film = {}
	deck.pad.add_child(_parked)
	_parked.set_accessibility(_quiet)
	if deck.shadows:
		for piece: MeshInstance3D in _parked.find_children("*","MeshInstance3D",true,false):
			if piece.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and not piece.material_override is ShaderMaterial:
				piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_parked.set_motion(0.0,0.0,false,0.0)
	_parked.set_camera_mode("tps")
	var driver := _parked.get_node_or_null("CockpitCanopy/Headset") as MeshInstance3D
	if driver: driver.hide()
	_parked.rotation.y = PI-0.44
	var bounds := AABB()
	for part: Node in _parked.find_children("*","MeshInstance3D",true,false):
		var mesh := part as MeshInstance3D
		if mesh.mesh and mesh.visible:
			var box: AABB = (deck.pad.global_transform.affine_inverse()*mesh.global_transform)*mesh.get_aabb()
			bounds = bounds.merge(box) if bounds.has_volume() else box
	var factor := minf(1,8.2/maxf(0.001,maxf(bounds.size.z,bounds.size.x)))
	_parked.scale *= factor
	_parked.position = Vector3(0,0.355-bounds.position.y*factor,0)
	if not report.is_empty():
		repair = Repair.new()
		_parked.add_child(repair)
		repair.setup(_parked,report,_quiet)
		repair.completed.connect(_repaired.bind(report))
	if not road_film.is_empty():
		wash = Wash.new()
		_parked.add_child(wash)
		wash.setup(_parked,_quiet,true)


func _setup_routes() -> void:
	_grid.region = Rect2i(-93,-45,275,97)
	_grid.cell_size = Vector2(0.5,0.5)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	for rect: Rect2 in deck.obstacles:
		var safe := rect.grow(RAD+0.04)
		var lo := Vector2i((safe.position*2).ceil())
		var hi := Vector2i((safe.end*2).floor())
		_grid.fill_solid_region(Rect2i(lo,hi-lo+Vector2i.ONE))

func _walkable(p: Vector2) -> bool:
	if not Deck.BOUNDS.grow(-RAD).has_point(p): return false
	for rect: Rect2 in deck.obstacles:
		if rect.grow(RAD).has_point(p): return false
	return true

func _cell(p: Vector2) -> Vector2i:
	var cell := Vector2i((p*2.0).round()).clamp(_grid.region.position,_grid.region.end-Vector2i.ONE)
	if not _grid.is_point_solid(cell): return cell
	var best := INF
	var found := cell
	for x in range(-9,10):
		for z in range(-9,10):
			var c := cell + Vector2i(x,z)
			var d := Vector2(c).distance_squared_to(p*2.0)
			if d < best and _grid.is_in_boundsv(c) and not _grid.is_point_solid(c):
				best = d
				found = c
	return found

func _go(p: Vector2, dest := -1) -> void:
	var start := _cell(at)
	var end := _cell(p)
	_path = _grid.get_point_path(start, end)
	_waypoint = 0
	_target = dest if not _path.is_empty() else -1
	_marker.position = Vector3(end.x*0.5,deck.floor_at(Vector2(end)*0.5),end.y*0.5)
	if _overlay.visible: _close()

func _drive(axis: Vector2, delta: float, run: bool) -> void:
	var prev := at
	if axis.length_squared() > 0.035:
		_path.clear()
		_target = -1
		var shift := axis.limit_length() * (7.4 if run else 4.45) * delta
		# Substeps keep a low frame rate from tunnelling through the railings.
		var slices := maxi(1, ceili(shift.length()/0.18))
		for n in slices:
			var step := shift/slices
			if _walkable(at + Vector2(step.x,0)): at.x += step.x
			if _walkable(at + Vector2(0,step.y)): at.y += step.y
	elif _waypoint < _path.size():
		var length := delta * 6.4
		while _waypoint < _path.size() and length > 0.0:
			var next := at.move_toward(_path[_waypoint],length)
			if not _walkable(next):
				_path.clear()
				break
			length -= at.distance_to(next)
			at = next
			if at.distance_squared_to(_path[_waypoint]) < 0.00001: _waypoint += 1
			else: break
		if _waypoint >= _path.size():
			_path.clear()
			_target = -1
			pilot.rotation.y = 0
	pilot.pose(at-prev, at.distance_to(prev),_tick)

func _process(delta: float) -> void:
	var dt := minf(delta,0.12)
	_tick += dt
	if _hud.visible:
		var axis := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
		var keys := Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_Q) or Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_Z) or Input.is_key_pressed(KEY_W)))
		if keys != Vector2.ZERO: axis = keys
		_drive(_shoulder.motion(axis,dt),dt,Input.is_key_pressed(KEY_SHIFT) or Input.is_action_pressed("race_boost"))
		_refresh()
	deck.advance(dt,at,_hud.visible)
	if deck.pad.visible and _park_config.is_empty(): _show_mecha()
	if _hud.visible and at.distance_to(Deck.PAD)<9.0:
		if is_instance_valid(wash) and not wash.finished:
			wash.advance(dt)
			if wash.clean and not road_film.is_empty(): road_film = {}
		if is_instance_valid(repair) and not repair.done:
			repair.advance(dt)

func _refresh() -> void:
	pilot.position = Vector3(at.x,deck.floor_at(at)+0.06,at.y)
	_marker.visible = not _path.is_empty()
	var inside := -1
	for i in 4:
		if absf(at.x-Deck.SHIPS[i]) < 3.56 and at.y < -4.4 and at.y > -21.2:
			inside = i
	var blend := 1.0-smoothstep(-7.3,-4.4,at.y) if inside>=0 else 0.0
	var aim := pilot.position + Vector3(0,0.8,-1.7).lerp(Vector3(0,0.85,-0.75),blend)
	var offset := Vector3(0,6.65,10.05).lerp(Vector3(0,5.22,5.13),blend)
	if _high:
		offset = Vector3(0,17.4,6.8)
		aim = pilot.position
	# Look down past the back wall instead of hiding a solid shop or platform.
	var overhead := 0.0
	for x: int in Deck.COUNTERS:
		if at.y < 12.52:
			overhead = maxf(overhead, smoothstep(5.7,11.0,at.y)*(1.0-smoothstep(6.11,9.5,absf(at.x-x))))
	if at.y < 10.51:
		overhead = maxf(overhead,smoothstep(4.5,9.75,at.y)*(1.0-smoothstep(4.65,7.85,absf(at.x-Deck.PAD.x))))
	if overhead>0.0:
		aim = aim.lerp(pilot.position,overhead)
		offset = offset.lerp(Vector3(0,17.4 if _high else 13.8,0.65),overhead)
	camera.position = aim+offset
	camera.look_at(aim)
	camera.fov = 55.0
	if _shoulder.active: _shoulder.frame(camera,pilot.position,Deck.BOUNDS,deck.obstacles)
	deck.frame_district(camera,at,_high,_shoulder.active)
	_near = -1
	var closest := 2.45
	for i in deck.locations.size():
		var dest: Vector2 = deck.locations[i].pos
		var dist := dest.distance_to(at)
		if dist < closest:
			_near = i
			closest = dist
	var region := "QUAIS DE COURSE" if at.y<9.0 else "RUE DES ATELIERS"
	var service := at.distance_to(Deck.PAD)<9.0 and not Array(Dictionary(_save.profile.debrief).get("events",[])).is_empty()
	_extra.visible = inside==0 or service
	_extra.text = "Débrief mécanique" if service else "Mon écurie"
	if at.x>47: region = String(deck.port.site).to_upper()
	if inside >= 0:
		region = ("CABINE" if at.y < -15 else "SOUTE") + "   /   " + Deck.OWNERS[inside]
	_zone.text = region if inside>=0 or at.x>47 else String(deck.port.name).to_upper()+"   /   "+region
	_sub.text = "%s     /     %s CR" % [GameDatabase.get_chassis(_save.profile.selected_chassis).name,_save.profile.credits]
	_prompt.visible = _near>=0 and not _marker.visible
	if _prompt.visible:
		var loc: Dictionary = deck.locations[_near]
		var tip := String(loc.label)
		if loc.kind == "cab": tip = "Console de bord"
		elif loc.kind == "ramp" and loc.index != 0: tip = "Parler à "+tip.capitalize()
		_prompt.text = tip
		_prompt.accessibility_name = tip
	var contact: Vector2 = deck.locations[_near].pos if _prompt.visible else at
	_visor.guide(camera,pilot.position,_path,_waypoint,_prompt,contact,deck.floor_at,_extra.visible)
	if _target>=0:
		_bar.text = "%s    /    %d m    •    Marchez pour interrompre le guidage" % [deck.locations[_target].label,ceili(at.distance_to(deck.locations[_target].pos))]
	elif _save_warning:
		_bar.text = _save_warning
	elif not road_film.is_empty() and is_instance_valid(_parked) and at.distance_to(Deck.PAD)<9.0:
		_bar.text = _parked.impact_rig.residue.status()
	elif is_instance_valid(repair) and at.distance_to(Deck.PAD)<9.0:
		_bar.text = repair.status()
	elif not Dictionary(_save.profile.dock_repair).is_empty() and _near<0:
		_bar.text = "Réparations en attente    /    Plan   ›   Voir mon mécha au sol"
	elif deck.delivery_hint() != "" and (_near==10 or _near<0):
		_bar.text = deck.delivery_hint()
	elif _prompt.visible:
		_bar.text = "Touchez la commande ambre ou validez pour interagir"
	elif _shoulder.active:
		_bar.text = "Glissez ou utilisez J et L pour regarder autour de vous    •    Changez de vue pour sortir"
	elif inside >= 0:
		_bar.text = "Avancez vers le cercle lumineux pour consulter la console de bord."
	else:
		_bar.text = "Touchez le sol ou utilisez les flèches    •    Maj pour courir"

func _gui_input(event: InputEvent) -> void:
	if not _hud.visible: return
	if _shoulder.handle(event):
		accept_event()
		return
	var mouse := event as InputEventMouseButton
	if mouse and mouse.pressed!=_shoulder.active and mouse.button_index==MOUSE_BUTTON_LEFT:
		var pos: Vector2 = mouse.position
		var hit: Variant = Plane(Vector3.UP,0).intersects_ray(camera.project_ray_origin(pos),camera.project_ray_normal(pos))
		for i in 3:
			if hit==null: break
			var height := deck.floor_at(Vector2(hit.x,hit.z))
			hit = Plane(Vector3.UP,height).intersects_ray(camera.project_ray_origin(pos),camera.project_ray_normal(pos))
		if hit != null: _go(Vector2(hit.x,hit.z))
		accept_event()

func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if _shop.visible: return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if is_instance_valid(_activity): _activity.back()
		elif is_instance_valid(_chart) and _chart.is_inside_tree(): _brief()
		elif _overlay.visible: _close()
		else: back_requested.emit()
		return
	if _overlay.visible: return
	if key and key.pressed and not key.echo and key.keycode==KEY_G and _extra.visible:
		_context()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("race_item") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if _prompt.visible: _interact()
		elif _path.is_empty(): _map()
	elif event.is_action_pressed("race_camera"):
		_elevate()
		get_viewport().set_input_as_handled()
	elif (key != null and key.pressed and not key.echo and key.keycode == KEY_M) or event.is_action_pressed("ui_select") or event.is_action_pressed("race_map"):
		_map()
		get_viewport().set_input_as_handled()

func _elevate() -> void:
	_high = _shoulder.cycle(_high)
	(pilot.get_node("PiloteActif") as MeshInstance3D).visible = _high
	(_hud.get_node("View") as Button).text = "Proche" if _shoulder.active else ("Haut" if _high else "Vue")
	_refresh()

func _put(node: Control, rect: Rect2, parent: Control) -> void:
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size

func _panel(rect: Rect2, parent: Control, col := INK) -> void:
	var panel := ColorRect.new()
	panel.color = col
	panel.mouse_filter = MOUSE_FILTER_IGNORE
	_put(panel,rect,parent)

func _label(words: String, rect: Rect2, parent: Control, size_px: int, color := Color.WHITE) -> Label:
	var text := Label.new()
	text.clip_text = true
	text.mouse_filter = MOUSE_FILTER_IGNORE
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_color_override("font_color", color)
	text.add_theme_font_size_override("font_size",size_px + (2 if Dictionary(_save.profile.settings).get("large_text",false) else 0))
	_put(text,rect,parent)
	text.text = words
	return text

func _btn(id: String, words: String, rect: Rect2, parent: Control, action: Callable, accent := Color.WHITE) -> Button:
	var btn := Button.new()
	btn.name = id
	btn.text = words
	btn.clip_text = true
	btn.add_theme_font_size_override("font_size",28)
	btn.add_theme_color_override("font_color", accent)
	if parent == _hud: btn.focus_mode = Control.FOCUS_NONE
	btn.pressed.connect(action)
	_put(btn,rect,parent)
	_visor.skin(btn,_save.profile.settings,parent==_hud,accent)
	return btn

func _build_hud() -> void:
	_visor.mount(_hud,_save.profile.settings,deck.port.color)
	_zone = _label("",Rect2(135,37,561,54),_hud,27,Visor.WHITE)
	_sub = _label("",Rect2(135,85,550,43),_hud,24,CYAN)
	_extra = _btn("Context","",Rect2(741,34,431,86),_hud,_context,CYAN)
	_btn("View","Vue",Rect2(1178,34,208,92),_hud,_elevate)
	_btn("Map","Plan",Rect2(1394,34,233,92),_hud,_map,GOLD)
	_btn("Exit","‹   Retour",Rect2(1644,34,240,92),_hud,back_requested.emit)
	_prompt = _btn("Use","",Rect2(658,829,604,94),_hud,_interact,GOLD)
	_bar = _label("",Rect2(62,968,1790,78),_hud,26)
	_bar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _clear_overlay() -> void:
	_activity = null
	_chart = null
	for child in _overlay.get_children():
		_overlay.remove_child(child)
		child.queue_free()

func _close() -> void:
	if not _overlay.visible: _park_config.clear()
	_clear_overlay()
	_overlay.hide()
	_hud.show()
	_refresh()

func _show_sheet() -> void:
	_clear_overlay()
	_hud.hide()
	_overlay.show()
	_panel(Rect2(0,0,1920,1080),_overlay,Color("030b1770"))
	Visor.sheet(_overlay,Rect2(256,126,1408,848),_visor.contrast)
	_btn("Close","‹   Retour",Rect2(1400,161,210,77),_overlay,_close)

func _map() -> void:
	_show_sheet()
	_label("PLAN DES QUAIS",Rect2(315,159,440,80),_overlay,40)
	_btn("Expedition","Terres libres",Rect2(776,161,319,77),_overlay,frontier_requested.emit.bind(at),CYAN)
	_btn("Ports","Escales",Rect2(1120,161,248,77),_overlay,_ports,deck.port.color)
	_label("Quai de %s     /     %s    •    %s" % [deck.port.name,deck.port.site,Ports.specialty(deck.port)],Rect2(317,248,1290,57),_overlay,27,deck.port.color)
	var best: Button
	var distance := INF
	for n in MAP.size():
		var loc: Dictionary = deck.locations[MAP[n]]
		var cabin := n<4
		var x := 316+(n if cabin else n-4)*(326 if cabin else 435)
		var z := 345 if cabin else 635
		var width := 311 if cabin else 420
		var title := String(loc.label)
		if cabin: title = "0%d    /    CABINE\n%s" % [loc.index+1,title]
		var button := _btn("Stop%d" % MAP[n],title,Rect2(x,z,width,159 if cabin else 135),_overlay,_go.bind(loc.pos,MAP[n]),loc.tint)
		var meters := at.distance_to(loc.pos)
		_label("%d m" % ceili(meters),Rect2(x,z + (156 if cabin else 136),width,59),_overlay,23,loc.tint).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if meters<distance:
			distance=meters
			best=button
	_panel(Rect2(316,585,1288,3),_overlay,Color("35566e"))
	_btn("Bench","Atelier",Rect2(316,822,298,61),_overlay,_go.bind(deck.locations[1].pos,1),GOLD)
	_btn("Showcase","Voir mon mécha au sol",Rect2(629,822,530,61),_overlay,_go.bind(deck.locations[11].pos,11),GOLD)
	_btn("Stop12","Belvédère   ›",Rect2(1174,822,430,61),_overlay,_go.bind(deck.locations[12].pos,12),deck.port.color)
	_btn("Stop14","Ville   ›",Rect2(316,890,309,62),_overlay,_go.bind(deck.locations[14].pos,14),deck.port.color)
	_btn("Board","Mon vaisseau",Rect2(640,890,309,62),_overlay,func()->void: ship_requested.emit(at),CYAN)
	_btn("Salvage","Épaves",Rect2(964,890,309,62),_overlay,func()->void: office_requested.emit("salvage",at),GOLD)
	_btn("Weekend","Championnat",Rect2(1288,890,316,62),_overlay,func()->void: office_requested.emit("weekend",at),GOLD)
	best.grab_focus()

func _interact() -> void:
	if _near<0: return
	var loc: Dictionary = deck.locations[_near]
	_path.clear()
	_target = -1
	if loc.kind=="town":
		town_requested.emit(at)
	elif loc.kind == "stall" and loc.index != 1:
		_hud.hide()
		_shop.open_shop(loc.index == 2)
	elif loc.kind == "pad" or (loc.kind == "ramp" and loc.index==0):
		garage_requested.emit(at)
	else:
		_speaker = -1 if loc.kind in ["stall","lookout"] else int(loc.index)
		_track_idx = 0
		if _speaker<=0:
			_track_idx = _tracks.find_custom(func(t: Dictionary)->bool: return t.id == deck.port.id)
		else:
			_track_idx = _tracks.find_custom(func(t: Dictionary)->bool: return t.id == ROUTES[_speaker])
		_brief()

func _cycle(step: int) -> void:
	_track_idx = posmod(_track_idx+step,_tracks.size())
	_brief()

func _brief() -> void:
	_show_sheet()
	var track := Variants.spec(_tracks[_track_idx].id,_variant)
	var title: String = "PC DE PISTE" if _speaker < 0 else Deck.OWNERS[_speaker]+"    /    "+TEAM[_speaker]
	if _speaker==0: title = "HANGAR 08    /    NAVIGATION"
	_label(title,Rect2(315,161,548 if _speaker==0 else 842,78),_overlay,29 if _speaker==0 else 34,CYAN)
	var phrase: String = "Retrouvez les chevrons jaunes et la zone de service bleue en course rapide. Retrouvez aussi les quatre tracés en contre-la-montre." if _speaker<0 else WORDS[_speaker]
	if _speaker>0 and deck.rival_line(_speaker)!="": phrase = deck.rival_line(_speaker)
	if _speaker==0: _btn("Board","Mon vaisseau",Rect2(876,161,281,77),_overlay,func()->void: ship_requested.emit(at),CYAN)
	if _speaker>0 and _save.profile.weekend.respect>0 and deck.rival_line(_speaker)=="":
		phrase="J’ai apprécié tes mots en conférence. On se retrouve sur la grille ?   •   Respect %d"%_save.profile.weekend.respect
	_label(phrase,Rect2(315,252,1278,114),_overlay,29)
	_btn("Prev","‹",Rect2(316,404,103,114),_overlay,_cycle.bind(-1))
	_label(track.name,Rect2(425,374,1070,98),_overlay,43,GOLD).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var board := "quick" if _variant==0 else "quick/v%d" % _variant
	var best := float(Dictionary(Dictionary(_save.profile.records).get(track.id,{})).get(board,0.0))
	var summary := "%02d / 08    •    %s    /    %s    •    Difficulté %d/5" % [_track_idx+1,track.region,track.tags[2],track.difficulty]
	if best>0.0: summary += "    •    Record rapide   %.3f s" % best
	_label(summary,Rect2(425,468,1070,57),_overlay,24).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_btn("Next","›",Rect2(1501,404,103,114),_overlay,_cycle.bind(1))
	_label(Lines.briefing(track.id),Rect2(315,546,1280,118),_overlay,31,CYAN)
	var step := 324 if _speaker<0 else 248
	for i in 4:
		var words := ("•  " if _variant==i else "")+String(Variants.TITLES[i])
		_btn("Layout%d"%i,words,Rect2(316+i*step,681,step-10,85),_overlay,_layout_choice.bind(i),GOLD if _variant==i else Color.WHITE)
	if _speaker>=0:
		_btn("Visit","Écurie" if _speaker==0 else "Invitations",Rect2(1308,681,296,85),_overlay,_team if _speaker==0 else _rivals,CYAN)
	_btn("Garage","Atelier",Rect2(1175,161,210,77),_overlay,garage_requested.emit.bind(at))
	var grid_name := "Open • mixte" if _mixed else "Catégorie"
	var policy := _btn("Grid",grid_name,Rect2(316,798,237,100),_overlay,_toggle_grid,GOLD if _mixed else CYAN)
	policy.tooltip_text = "Toutes les catégories" if _mixed else "Uniquement des "+String(GameDatabase.get_race_category_for_chassis(_save.profile.selected_chassis).name)
	policy.accessibility_description = policy.tooltip_text
	_btn("Recon","Reconnaissance",Rect2(569,798,319,100),_overlay,_recon,CYAN)
	var here: bool = track.id==deck.port.id
	_btn("Travel","Escales" if here else "Voyager ici",Rect2(904,798,271,100),_overlay,_ports if here else _travel.bind(track.id),deck.port.color)
	_btn("Race","Grille Open   ›" if _mixed else "Même catégorie   ›",Rect2(1191,798,413,100),_overlay,_launch,GOLD).grab_focus()

func _ports() -> void:
	_show_sheet()
	_label("HANGAR 08    /    ESCALES",Rect2(315,161,1050,77),_overlay,40,CYAN)
	_label("Voyage gratuit. La remise locale concerne le neuf. À la casse, les pièces sont à −30 %.",Rect2(315,244,1290,76),_overlay,25)
	for i in _tracks.size():
		var port := Ports.get_port(_tracks[i].id)
		var x := 316+(i%2)*654
		var y := 343+floori(i/2.0)*143
		var here: bool = deck.port.id==port.id
		var title := "%s%s    /    %s
%s    •    %s" % ["•  " if here else "",port.name,port.site,port.vendor,Ports.specialty(port)]
		var button := _btn("Port%d"%i,title,Rect2(x,y,634,125),_overlay,_travel.bind(port.id),port.color)
		button.add_theme_font_size_override("font_size",26)
		if here: button.grab_focus()

func _travel(id: String) -> void:
	if id==deck.port.id:
		_close()
	elif _save.choose_port(id):
		port_requested.emit()
	else:
		_save_warning = "Voyage annulé. Enregistrement de l’escale impossible."
		_close()

func _recon() -> void:
	_show_sheet()
	var track := Variants.spec(_tracks[_track_idx].id,_variant)
	_label("RECO    /    "+String(track.name),Rect2(315,161,849,78),_overlay,32,CYAN)
	_btn("Practice","Piloter",Rect2(1175,161,210,77),_overlay,_run_sector,GOLD)
	_label("Touchez un secteur ou la ligne jaune pour le parcourir. Le bleu indique l’assistance.",Rect2(315,244,1290,60),_overlay,25)
	var close := _overlay.get_node("Close") as Button
	close.pressed.disconnect(_close)
	close.pressed.connect(_brief)
	_chart = Recon.new()
	_put(_chart,Rect2(316,321,1288,430),_overlay)
	_chart.survey(track,Dictionary(_save.profile.settings).get("large_text",false))
	_btn("Earlier","‹   Secteur",Rect2(316,798,260,100),_overlay,_step.bind(-1))
	_btn("Play","Lecture",Rect2(592,798,294,100),_overlay,_play,CYAN).grab_focus()
	_btn("Later","Secteur   ›",Rect2(902,798,273,100),_overlay,_step.bind(1))
	_btn("Race","Grille Open   ›" if _mixed else "Même catégorie   ›",Rect2(1191,798,413,100),_overlay,_launch,GOLD)

func _step(step: int) -> void:
	_chart.select(_chart.sector+step)
	(_overlay.get_node("Play") as Button).text = "Lecture"

func _play() -> void:
	_chart.playing = not _chart.playing
	(_overlay.get_node("Play") as Button).text = "Pause" if _chart.playing else "Lecture"

func _launch() -> void:
	var config := (get_node("/root/GameSession") as GameSessionService).configure({
		"mode":"quick","track_id":_tracks[_track_idx].id,"variant":_variant, "category_chassis_id":_save.profile.selected_chassis,
		"grid_policy":"mixed" if _mixed else "division","drive_damage":true,"difficulty":"pilot",
	})
	if not config.is_empty(): race_requested.emit(config,at)

func _toggle_grid() -> void:
	_mixed = not _mixed
	_brief()
	(_overlay.get_node("Grid") as Button).grab_focus()

func _layout_choice(i: int) -> void:
	_variant=i
	_brief()
	(_overlay.get_node("Layout%d"%i) as Button).grab_focus()

func _run_sector() -> void:
	var sector: Dictionary = _chart.sectors[_chart.sector]
	var stage := {"kind":"sector","track":_tracks[_track_idx].id,"variant":_variant,"section":sector.title,
		"start":maxf(0,float(sector.start)-112.0),"end":float(sector.end)+70.0}
	_drive_practice(Run.configure(_save.profile,stage))

func _drive_practice(config: Dictionary) -> void:
	if not config.is_empty(): race_requested.emit(config,at)

func _trial(item: Dictionary,scrap: bool) -> void:
	_activity_open({"kind":"sample","part":item.id,"slot":item.slot,"scrap":scrap,"track":deck.port.id,"variant":_variant})

func _rivals() -> void:
	_activity_open({"kind":"rivals","rival":Run.RIVALS[_speaker-1],"track":_tracks[_track_idx].id,"variant":_variant})

func _activity_open(data: Dictionary) -> void:
	_clear_overlay()
	_hud.hide()
	_overlay.show()
	_activity = Activity.new()
	_overlay.add_child(_activity)
	_activity.launch.connect(_drive_practice)
	_activity.review.connect(func(stage: Dictionary)->void: review_requested.emit(stage,at))
	_activity.shop.connect(_reopen_offer)
	_activity.leave.connect(_close)
	_activity.open(_save,data)

func _reopen_offer(scrap: bool,part: String) -> void:
	_clear_overlay()
	_overlay.hide()
	_hud.hide()
	_shop.return_to_offer(scrap,part)

func _context() -> void:
	if at.distance_to(Deck.PAD)<9.0:
		_activity_open({"kind":"incident","event":0})
	else: _team()

func _team() -> void:
	_clear_overlay()
	_hud.hide()
	_overlay.show()
	var panel := TeamUI.new()
	_overlay.add_child(panel)
	panel.closed.connect(_close)
