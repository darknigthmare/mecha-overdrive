extends SceneTree

const Deck := preload("res://scripts/world/dock_deck.gd")
const Ports := preload("res://scripts/data/dock_ports.gd")
const Shift := preload("res://scripts/world/dock_shift.gd")
const START := Vector2(-11,3.8)
var failures := 0
var receipts := 0


func _initialize() -> void:
	call_deferred("_exercise")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func _deck(quiet: bool, locale: String) -> Deck:
	var deck := Deck.new()
	root.add_child(deck)
	deck.port = Ports.get_port(locale)
	deck.make(quiet)
	var signs: Array[String] = []
	for node in deck.find_children("*","Label3D",true,false):
		signs.append((node as Label3D).text)
	_check(deck.port.vendor in signs and deck.port.breaker in signs,"Noms des deux commerçants locaux")
	_check(deck.locations.size()==12 and deck.workers.size()==7,"Douze accès et sept postes fixes")
	var visitors := {}
	for traveller in deck.traffic:
		if traveller.xeno:
			visitors[traveller.xeno.species] = true
			_check(traveller.arms.is_empty() and traveller.xeno.get_child_count()==1,"Passant compact sans bras humains")
	_check(visitors.size()==4,"Quatre voyageurs distincts sur le quai")
	deck.delivery_completed.connect(func() -> void: receipts+=1)
	return deck


func _cargo(shift: Shift, offers: Array[Dictionary], settled: bool) -> void:
	_check(shift.boxes.size()==2,"Les deux colis sont modélisés")
	for i in 2:
		var box := shift.boxes[i]
		var label := box.get_node("Reference") as Label3D
		_check(box.visible and box.get_meta("module")==offers[i].id,"Pièce du stock réel")
		_check(label.text.contains(offers[i].name),"Référence lisible sur le colis")
		if settled:
			_check(box.position.is_equal_approx(shift._counter_point(i)),"Colis déposé au comptoir")


func _rivals(deck: Deck, offers: Array[Dictionary]) -> void:
	var gestures: Array[Vector3] = []
	for i in range(1,4):
		gestures.append(deck.workers[i].arms[0].rotation)
	_check(deck.shift.roles==[Shift.PREP,Shift.PREP,Shift.PREP,Shift.PREP],"Préparation avant la première course")
	deck.advance(0.39,START)
	for i in range(1,4):
		_check(not deck.workers[i].arms[0].rotation.is_equal_approx(gestures[i-1]),"Geste de préparation du pilote %d"%i)
	_check(deck.rival_line(0).is_empty() and deck.rival_line(-1).is_empty(),"Accueil et PC inchangés")
	var fixed := deck.obstacles.duplicate()
	for role: int in [Shift.WIN,Shift.PODIUM,Shift.FINISH,Shift.OBSERVE]:
		var positions := {}
		var rank := int([0,1,3,7,0][role])
		for i in range(1,4):
			if rank: positions[Shift.IDS[i]] = rank
		deck.start_shift({"positions":positions},offers,false)
		deck.advance(0.26,START)
		for i in range(1,4):
			_check(deck.shift.roles[i]==role,"Routine du pilote %d au rang %d"%[i,rank])
			_check(not deck.rival_line(i).is_empty() and not deck.rival_line(i).contains("0e"),"Dialogue sans faux rang")
			if rank>=2: _check(deck.rival_line(i).contains("%de"%rank),"Rang du pilote dans son dialogue")
			var worker := deck.workers[i]
			var arm := worker.arms[1 if i==2 else 0]
			_check(arm.get_child_count()==2,"Les accessoires ne s’accumulent pas")
			var pad: Vector2 = deck.locations[2*i+1].pos
			_check(pad.distance_to(Vector2(worker.position.x,worker.position.z)) < 1.4,"Pilote accessible à la rampe")
	_check(deck.obstacles==fixed,"Les routines ne modifient pas les chemins")


func _exercise() -> void:
	var save := root.get_node("SaveSystem") as SaveSystemService
	save.profile = save._default_profile()
	var before := save.profile.duplicate(true)
	var offers := save.get_dock_offers(true)
	var deck := _deck(false,"foundry")
	var counter: Vector2 = deck.locations[10].pos
	deck.start_shift({},offers,true)
	var crew := deck.shift
	deck.advance(40.0,START)
	_check(crew.awaiting and not crew.boxes[0].visible and receipts==0,"Pas d’arrivage hors champ")
	_check(not deck.delivery_hint().is_empty(),"Indication avant livraison")
	deck.advance(2.0,counter)
	_cargo(crew,offers,false)
	_check(crew.couriers.size()==2 and crew.couriers[0].visible and crew.couriers[1].visible,"Deux manutentionnaires")
	var x := crew.couriers[0].position.x
	deck.advance(0.5,counter)
	_check(crew.couriers[0].position.x>x and crew.boxes[0].position.x>x,"Approche du premier colis")
	deck.advance(2.5,counter)
	_check(crew.boxes[0].position==crew._counter_point(0) and crew.boxes[1].position!=crew._counter_point(1),"Dépose en décalé")
	_check(receipts==0 and deck.delivery_hint().contains(offers[1].name),"En attente du second colis")
	deck.advance(1.3,counter)
	_cargo(crew,offers,true)
	_check(receipts==1 and deck.delivery_hint().is_empty(),"Réception des deux colis")
	deck.advance(20.0,counter)
	_check(receipts==1 and crew.couriers.is_empty(),"Départ définitif des manutentionnaires")
	_check(before==save.profile,"Aucun achat ni débit automatique")
	save.profile.stats.credits_earned=500
	var fresh := save.get_dock_offers(true)
	_check(fresh[0].id!=offers[0].id,"L’arrivage a changé")
	deck.start_shift({"positions":{"rook":1,"iris":2,"vex":7}},fresh,true)
	_check(deck.shift.roles==[Shift.PREP,Shift.WIN,Shift.PODIUM,Shift.FINISH],"Réactions individuelles au classement")
	deck.advance(20.0,counter)
	_cargo(deck.shift,fresh,true)
	_check(receipts==2,"Une réception pour la nouvelle sélection")
	deck.start_shift({},fresh,false)
	_cargo(deck.shift,fresh,true)
	_check(deck.shift.couriers.is_empty() and receipts==2,"Arrivage déjà reçu")
	_rivals(deck,fresh)
	deck.free()
	var still := _deck(true,"caldera")
	still.start_shift({"positions":{"vex":1}},fresh,true)
	_cargo(still.shift,fresh,true)
	_check(still.shift.couriers.is_empty() and receipts==3,"Réception immédiate en mouvement réduit")
	var pose := still.workers[3].arms[0].rotation
	still.advance(1.23,counter)
	_check(still.workers[3].arms[0].rotation==pose and receipts==3,"Pose de victoire immobile")
	still.free()
	await process_frame
	print("DOCK LIFE ", "PASS" if failures==0 else "FAIL", " • deux colis, rotation, trois rivaux, commerçants et mouvement réduit")
	quit(0 if failures==0 else 1)
