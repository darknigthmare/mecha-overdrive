extends Node3D
## A shift only presents the standings and stock provided by the game. It
## never awards items or changes the price while a crate is in motion.
signal delivery_completed

const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const Pilot := preload("res://scripts/world/dock_pilot.gd")
const IDS := ["", "rook", "iris", "vex"]
const GOLD := Color("ffcb51")
const STEEL := Color("a6c1d5")
const INK := Color("12233a")
const SLOT_TINT := {"core":Color("ffb849"), "mobility":Color("61e4fe"), "utility":Color("94ec8b")}
const CARRY := 3.65
const DROP := CARRY + 1.15
const STAGGER := 1.45
const EXIT := DROP + 4.4
const TASKS := [
	[],
	["Serrage", "Victoire", "Salut au stand", "Contrôle du moyeu", "Assistance"],
	["Télémétrie", "Tour de référence", "Temps de secteur", "Analyse des écarts", "Observation"],
	["Échauffement", "Victoire", "Podium", "Retour au calme", "Reconnaissance"]
]
enum { PREP, WIN, PODIUM, FINISH, OBSERVE }
var rivals: Array[Pilot] = []
var roles: Array[int] = [PREP, PREP, PREP, PREP]
var ranks: Array[int] = [0,0,0,0]
var boxes: Array[Node3D] = []
var couriers: Array[Pilot] = []
var awaiting := false
var delivered := false
var elapsed := 0.0
var _clock := 0.0
var _quiet := false
var _shop := Vector2.ZERO
var _scanner: MeshInstance3D
var _wheel: MeshInstance3D
var _worn: Array[MeshInstance3D] = []


func setup(workers: Array[Pilot], colors: Array, result: Dictionary, offers: Array[Dictionary], delivery: bool, quiet: bool, shop: Vector2) -> void:
	_quiet = quiet
	_shop = shop
	var standings: Dictionary = result.get("positions", {})
	rivals = workers.slice(0,4)
	for index in range(1,4):
		var place := int(standings.get(IDS[index], 0))
		ranks[index] = place
		if place == 1: roles[index] = WIN
		elif place in [2,3]: roles[index] = PODIUM
		elif place > 3: roles[index] = FINISH
		elif not result.is_empty(): roles[index] = OBSERVE
		var text := String(TASKS[index][roles[index]])
		if place > 0: text = "%s   •   %s" % [_ordinal(place,index),text]
		var height := 2.92 if roles[index] in [WIN,PODIUM] else 2.43
		_sign(self, text, rivals[index].position+Vector3.UP*height, colors[index])
		_gesture(index,index*0.61)
	_tools()
	for i in mini(2,offers.size()):
		_consignment(i,offers[i])
	awaiting = delivery and not _quiet and not boxes.is_empty()
	delivered = not awaiting
	if awaiting:
		for i in boxes.size():
			var person := Pilot.new()
			person.name = "Coursier%d" % (i+1)
			add_child(person)
			person.fit(2+i, 2, GOLD, false)
			person.hide()
			couriers.append(person)
			boxes[i].hide()
	elif delivery and not boxes.is_empty():
		delivery_completed.emit()


func _ordinal(rank: int, index: int) -> String:
	if rank==1: return "1er" if index==1 else "1re"
	return "%de" % rank


func line(index: int) -> String:
	if index < 1 or index > 3: return ""
	var place := _ordinal(ranks[index],index)
	var lines: Array = [
		[],
		["J’ai resserré le moyeu. À la Fonderie, garde du boost pour doubler juste après le palan.",
		"Première place. Mon équipe a gagné sa journée. La prochaine fois, attaque-moi sous le palan.",
		"Je termine %s. Le stand a bien travaillé. Sous le palan, je garde un peu de charge pour la sortie." % place,
		"Je finis %s. Je contrôle le jeu au moyeu avant de repartir. Laisse-moi la clé une minute." % place,
		"J’ai suivi la course depuis le stand. Essaie la Fonderie avec une réserve pleine à la sortie du palan."],
		["Je compare les temps de secteur. Entre les pylônes, commence à tourner avant de voir la seconde courbe.",
		"J’ai gagné. Je conserve ces temps comme référence. Sur Couronne Tempête, passe entre les pylônes.",
		"Je finis %s. Regarde le secteur central. C’est le premier changement de direction qui compte." % place,
		"Je termine %s. Je superpose les passages pour retrouver les dixièmes perdus. Tu veux voir la ligne ?" % place,
		"Je suis restée à la télémétrie. Sur Couronne Tempête, coupe de droite à gauche avant les pylônes."],
		["J’échauffe mes poignets. Au Creuset, garde un moteur froid et attends la sortie pour relancer.",
		"J’ai gagné ! Retrouve-moi au Creuset. La plaque de gauche refroidit le réacteur avant la lave.",
		"Je termine %s. Sur le podium, cette fois. Au prochain départ, je défends la corde." % place,
		"Je finis %s. Laisse-moi souffler. Ensuite, je retravaille la sortie du Creuset." % place,
		"J’ai observé la grille depuis le quai. Sur Circuit Zero, prépare ton refroidissement avant la lave."]
	]
	return String(lines[index][roles[index]])


func _sign(parent: Node3D, words: String, at: Vector3, tint: Color) -> Label3D:
	var label := Label3D.new()
	label.text = words
	label.position = at
	label.font_size = 48
	label.outline_size = 11
	label.pixel_size = 0.0058
	label.modulate = tint
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.visibility_range_end = 23.0
	parent.add_child(label)
	return label


func release() -> void:
	# Hand-mounted tools belong to the pilots, who outlive a shift change.
	for accessory in _worn:
		if is_instance_valid(accessory):
			accessory.free()
	_worn.clear()


func _tools() -> void:
	# Hand-mounted spanner, tread on the adjacent service crate.
	var tool := Batch.new()
	tool.piston(Vector3(0,0,-0.106),0.017,0.35,STEEL,Vector3(PI/2,0,0))
	tool.piston(Vector3(0,0,-0.29),0.057,0.038,GOLD,Vector3(0,0,PI/2))
	var wrench := tool.mount(rivals[1].arms[0],"Cle",Batch.coating())
	wrench.position = Pilot.Grip.socket(-1.0)
	wrench.rotation.x = 0.56
	_worn.append(wrench)
	var hub := Batch.new()
	hub.piston(Vector3.ZERO,0.382,0.23,INK,Vector3(0,0,PI/2))
	hub.piston(Vector3.ZERO,0.282,0.255,STEEL,Vector3(0,0,PI/2))
	for j in 6:
		var theta := j*TAU/6
		hub.piston(Vector3(0.13,0.2*sin(theta),0.2*cos(theta)),0.036,0.06,GOLD,Vector3(0,0,PI/2))
	_wheel = hub.mount(self,"Moyeu",Batch.coating())
	_wheel.position = rivals[1].position+Vector3(-1.16,1.31,0.35)
	# Iris reads the display while the scan cursor moves across a sector plot.
	var panel := Batch.new()
	panel.box(Vector3.ZERO,Vector3(0.552,0.034,0.325),INK)
	for j in 9:
		panel.box(Vector3(0.057*j-0.228,0.024,0.114*sin(j)),Vector3(0.048,0.018,0.047),Color("ff76dc"))
	var tablet := panel.mount(rivals[2].arms[1],"Telemetrie",Batch.coating(true))
	_worn.append(tablet)
	tablet.position = Pilot.Grip.socket(1.0)-Vector3(0.261,0,0)
	tablet.rotation.x = 0.56-PI*0.5
	var beam := Batch.new()
	beam.box(Vector3.ZERO,Vector3(0.03,0.025,0.38),Color("72faff"))
	_scanner = beam.mount(tablet,"Releve",Batch.coating(true))
	_scanner.position.y = 0.043
	var cuffs := Batch.new()
	var wrist := Vector3(0,-0.33,0)+Vector3.DOWN.rotated(Vector3.RIGHT,0.56)*0.209
	cuffs.piston(wrist,0.054,0.027,Color("be4859"),Vector3(0.56,0,0))
	_worn.append(cuffs.mount(rivals[3].arms[0],"Gant",Batch.coating(true)))


func _lean(actor: Pilot, pitch: float) -> void:
	# Keep the boot soles planted when bending over the hub or the counter.
	var hips := Vector3.UP*actor.thighs[0].position.y
	actor.body.rotation.x = pitch
	actor.body.position = hips-actor.body.basis*hips
	for thigh in actor.thighs:
		thigh.rotation.x = -pitch


func _gesture(index: int, t: float) -> void:
	var actor := rivals[index]
	var role := roles[index]
	var raised := role == WIN or role == PODIUM
	var clock := t * (1.42 if role==WIN else 1.0)
	var beat := sin(clock*2.15)
	var wave := sin(clock*3.23)
	var left := actor.arms[0]
	var right := actor.arms[1]
	actor.body.rotation = Vector3.ZERO
	var pitch := 0.0
	actor.head.rotation = Vector3.ZERO
	left.rotation = Vector3.ZERO
	right.rotation = Vector3.ZERO
	match index:
		1:
			actor.rotation.y = PI+0.2 if raised else PI/2
			if raised:
				left.rotation.x = (2.86 if role==WIN else 2.23)+wave*0.19
				left.rotation.z = -0.23
				right.rotation.x = 0.33+beat*0.29
				actor.head.rotation.y = beat*0.43
			elif role==OBSERVE:
				actor.rotation.y = PI-0.35
				actor.head.rotation.y = 0.39*beat
				right.rotation.x = 1.65+0.27*wave
				left.rotation.x = 0.35
			else:
				var inspection := role == FINISH
				pitch = -0.24 if inspection else -0.08
				actor.head.rotation.x = -0.39 if inspection else -0.17
				left.rotation.x = 1.34+0.21*(beat if inspection else wave)
				right.rotation.x = 0.63+0.17*beat
		2:
			actor.rotation.y = PI+0.43
			right.rotation.x = 0.95 if not raised else 1.11
			left.rotation.z = 0.43 if not raised else -0.14
			left.rotation.x = 1.32+0.17*wave
			actor.head.rotation.x = -0.48+0.08*beat
			actor.head.rotation.y = -0.24*beat
			if raised:
				left.rotation.x = (2.46 if role==WIN else 1.83)+0.25*beat
				actor.head.rotation.x = -0.08
			elif role==OBSERVE:
				left.rotation.x = 0.42
				right.rotation.x = 0.77
				actor.head.rotation.x = -0.16
				actor.head.rotation.y = 0.54*beat
			elif role==FINISH:
				pitch = -0.11
				left.rotation.x = 1.05+0.09*wave
				left.rotation.z = 0.79+0.14*beat
		3:
			actor.rotation.y = PI+0.13
			if raised:
				left.rotation.x = 2.61+0.14*beat
				right.rotation.x = 2.61+0.14*wave if role==WIN else 0.48
				actor.body.rotation.y = 0.39*beat
			elif role==FINISH:
				pitch = -0.33-0.06*beat
				left.rotation.x = 0.69
				right.rotation.x = 0.69
				actor.head.rotation.x = -0.46+0.07*beat
			elif role==OBSERVE:
				left.rotation.x = 0.94
				right.rotation.x = 1.15
				actor.head.rotation.y = 0.55*beat
			else:
				left.rotation.x = 1.25+0.36*wave
				right.rotation.x = 1.25-0.36*wave
				actor.body.rotation.y = 0.48*wave
				actor.head.rotation.y = -0.32*wave
	# Each prop stays on the same anatomical rail while the shoulder pivots.
	actor.set_grip(0,0.91 if index==1 else (0.32+0.16*wave if not raised else 0.84),-0.48 if index==2 and role==FINISH else 0.0)
	actor.set_grip(1,0.88 if index==2 or raised else 0.29+0.14*beat)
	_lean(actor,pitch)


func _counter_point(i: int) -> Vector3:
	return Vector3(_shop.x + (-2.47 if i==0 else 2.47),1.32,_shop.y-1.93)


func _consignment(i: int, item: Dictionary) -> void:
	var box := Node3D.new()
	box.name = "Colis%d" % (i+1)
	box.position = _counter_point(i)
	box.set_meta("module",item.id)
	add_child(box)
	boxes.append(box)
	var paint: Color = SLOT_TINT.get(item.slot,GOLD)
	var casing := Batch.new()
	casing.box(Vector3.ZERO,Vector3(0.82,0.5,0.57),INK)
	casing.box(Vector3(0,0.029,0),Vector3(0.84,0.36,0.59),STEEL)
	for s: float in [-1,1]:
		casing.box(Vector3(0.31*s,0,0),Vector3(0.08,0.51,0.615),paint)
		casing.piston(Vector3(0.215*s,0,0.352),0.016,0.164,INK)
		for y: float in [-0.082,0.082]:
			casing.box(Vector3(0.215*s,y,0.323),Vector3(0.037,0.026,0.074),STEEL)
	match item.slot:
		"core":
			casing.piston(Vector3(0,0,0.30),0.146,0.08,paint,Vector3(PI/2,0,0))
		"mobility":
			for j in 3:
				casing.box(Vector3(j*0.13-0.13,0,0.30),Vector3(0.08,0.28,0.06),paint,Vector3(0,0,-0.32))
		_:
			casing.box(Vector3(0,0,0.30),Vector3(0.22,0.22,0.06),paint,Vector3(0,0,PI/4))
	casing.mount(box,"Coque",Batch.coating())
	var tag := _sign(box,"%02d   /   %s" % [i+1,item.name],Vector3(0,0.56,0),paint)
	tag.name = "Reference"
	tag.pixel_size = 0.0052


func _transport(i: int, t: float, player: Vector2) -> void:
	var porter := couriers[i]
	var box := boxes[i]
	var dest := _counter_point(i)
	porter.visible = t>=0 and t<EXIT
	box.visible = t>=0
	var sign_x := -1.0 if i==0 else 1.0
	var carry := clampf(t/CARRY,0,1)
	var back := clampf((t-DROP-0.42)/(EXIT-DROP-0.42),0,1)
	var x := dest.x + sign_x*9.7*(1.0-carry+back)
	var lane := _shop.y-0.29
	var gap := 1.0-smoothstep(0.0,1.4,absf(x-player.x))
	var bypass := maxf(0,0.91-absf(lane-player.y))*(1.0 if lane>=player.y else -1.0)
	var straighten := smoothstep(DROP,DROP+0.42,t)
	var reach := smoothstep(CARRY-0.2,CARRY+0.55,t)*(1.0-straighten)
	var z := lane+gap*bypass-0.62*reach*(1.0-gap)
	var previous := porter.position
	porter.position = Vector3(x,0.015,z)
	var d := porter.position-previous
	porter.pose(Vector2(d.x,d.z),minf(d.length(),0.32),t)
	var turn := smoothstep(CARRY-0.32,CARRY+0.35,t)
	porter.rotation.y = sign_x*(PI/2)*(1-turn-smoothstep(DROP,DROP+0.45,t))
	var unload := smoothstep(CARRY+0.35,DROP,t)
	(box.get_node("Reference") as Label3D).position.y = lerpf(1.13,0.56,unload)
	if back<=0.0:
		for hand in 2:
			porter.arms[hand].rotation = Vector3((0.71+0.39*unload)*(1.0-straighten),0,0.048 if hand==1 else -0.048)
			porter.elbows[hand].rotation.x = 0.81
			porter.set_grip(hand,lerpf(0.94,0.13,smoothstep(0.76,1.0,unload)))
		if unload>0.0: _lean(porter,-0.27*unload*(1.0-straighten))
		porter.head.rotation.x = -0.32*(1.0-straighten)
	elif porter.body.rotation.x!=0.0:
		_lean(porter,0.0)
		porter.head.rotation.x = 0.0
	if t>=DROP:
		box.position = dest
		box.rotation.y = 0
	else:
		var middle := (porter.grip_position(0)+porter.grip_position(1))*0.5
		var hands := porter.transform*(middle+Vector3.FORWARD*0.352)
		box.position = hands.lerp(dest,unload)
		box.position.y += 0.22*sin(unload*PI)
		box.rotation.y = porter.rotation.y


func advance(delta: float, player: Vector2) -> void:
	if _quiet: return
	_clock += delta
	for i in range(1,4):
		_gesture(i,_clock+i*0.61)
	_wheel.rotation.x = 0.16*sin(_clock*3.23) if roles[1] in [PREP, OBSERVE, FINISH] else 0.0
	_scanner.position.x = 0.212*sin(_clock*1.74)
	if roles[2] in [PREP,FINISH]:
		rivals[2].touch_panel(_scanner.global_position,smoothstep(-0.45,0.43,cos(_clock*2.15)))
	if couriers.is_empty(): return
	if awaiting:
		if absf(player.x-_shop.x)>6.3 or player.y<_shop.y-1.40: return
		awaiting = false
	elapsed += delta
	for i in couriers.size():
		_transport(i,elapsed-i*STAGGER,player)
	var offset := (boxes.size()-1)*STAGGER
	var notify := not delivered and elapsed>=DROP+offset
	if elapsed >= EXIT+offset:
		for porter in couriers: porter.queue_free()
		couriers.clear()
	if notify:
		delivered = true
		delivery_completed.emit()


func hint() -> String:
	if awaiting: return "Arrivage à la casse    /    Rejoignez le comptoir pour voir les deux colis."
	if delivered or boxes.is_empty(): return ""
	var i := 1 if elapsed >= DROP and boxes.size()>1 else 0
	return "Livraison en cours    /    "+String((boxes[i].get_node("Reference") as Label3D).text)
