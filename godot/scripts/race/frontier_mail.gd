extends RefCounted
## Active deliveries exist only in solo exploration. The first hand-off
## starts the clock. A missed condition only loses the optional seal.
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const FIRST := 21
const CANCEL := -2
const TINT := Color("44ffce")
const RADIUS := Atlas.RELAY_RANGE
const RECORD := 5.5

var zone: String
var job: Dictionary
var way: PackedVector2Array
var slot := -1
var leg := 0
var loaded := false
var sealed := true
var elapsed := 0.0
var message := ""
var event := ""
var notice := 0.0
var _save: SaveSystemService
var _retry := 0.0
var _pending := false
var _resets := 0


func _init(id: String, save: SaveSystemService) -> void:
	zone = id
	_save = save


func active() -> bool:
	return slot>=0


func accept(index: int, resets: int) -> void:
	if active() or index<0 or index>=Array(Atlas.MAIL[zone]).size():
		return
	slot=index
	job=Atlas.MAIL[zone][slot]
	way=Atlas.itinerary(zone,job)
	_resets=resets
	_restart()
	message="Rejoignez le dépôt   /   "+site()
	notice=3.0


func _restart() -> void:
	leg=0
	elapsed=0.0
	sealed=true
	loaded=false
	_pending=false
	_retry=0.0


func cancel() -> void:
	slot=-1
	_restart()
	notice=0.0
	message=""
	event=""


func site() -> String:
	return Atlas.WORLDS[zone].sites[job.sites[leg]][1]


func _deliver() -> void:
	var prize := _save.deliver_mail(zone,job.id,sealed) if _save else -1
	if prize<0:
		_retry=2.5
		message="Livraison en attente    /    Nouvelle tentative dans 3 s"
		notice=3.0
		return
	event="finish"
	notice=RECORD
	message=("Sceau obtenu" if sealed else "Colis livré")+"    •    "+("+%d CR"%prize if prize>0 else "Déjà récompensé")
	_pending=false
	loaded=false
	slot=-1


func advance(pilot: RacerState, dt: float) -> void:
	event=""
	notice=maxf(0,notice-dt)
	if not active():
		return
	if _pending:
		_retry-=dt
		if _retry<=0:
			_deliver()
		return
	var f := pilot.frontier
	if f.resets!=_resets:
		_resets=f.resets
		_restart()
		notice=3.0
		message="Colis replacé au dépôt    /    "+site()
		return
	if loaded:
		elapsed+=dt
		if sealed:
			if job.seconds>0:
				sealed=roundi(elapsed*1000)<=int(job.seconds)*1000
			elif job.seconds==0:
				sealed=f.hit<=0
			else:
				sealed=not pilot.boosting
			if not sealed:
				event="impact"
				notice=3.0
				message="Sceau perdu    /    Livraison toujours possible"
	if f.deck>=0 or f.lift>0.15 or f.p.distance_squared_to(way[leg])>RADIUS*RADIUS:
		return
	if leg==way.size()-1:
		_pending=true
		_deliver()
		return
	leg+=1
	loaded=true
	event="pickup" if leg==1 else "signal"
	notice=2.8
	message=("Colis chargé" if leg==1 else "Transfert confirmé")+"    /    "+site()


func describe(state: Dictionary) -> void:
	state["mail_log"]=_save.profile.get("mail",{}) if _save else {}
	if active():
		state["mail"]=slot
		state["manifest"]=job.id
		state["leg"]=leg
		state["loaded"]=loaded
		state["sealed"]=sealed
		state["mail_time"]=elapsed
		state["launch"]=""
		state["trip_label"]=("DÉPÔT" if leg==0 else "LIVRER" if leg==way.size()-1 else "TRANSFERT")+"   /   "+site()
		if _pending:
			state["trip_label"]="ENREGISTREMENT"
		state["terrain"]=job.cargo if loaded else "COURRIER"
	elif notice>0.0 and not job.is_empty():
		state["receipt"]=job.id
		state["trip_label"]=String(job.name).to_upper()
		state["launch"]=""
	if notice>0 and not state.edge:
		state["warning"]=message


static func total(earned: Dictionary) -> Vector2i:
	var result := Vector2i.ZERO
	for id: String in Atlas.MAIL:
		result+=Atlas.mail_progress(id,earned)
	return result
