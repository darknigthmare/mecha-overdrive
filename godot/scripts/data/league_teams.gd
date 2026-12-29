extends RefCounted

## Each seat belongs to a constructor. Its money, engineers and chassis stay
## with the constructor when two pilots trade seats. Points stay with pilots.
const SPONSORS := ["Atlas Fret","Prisme","Nadir","Aube","Oxyde"]
const ENGINEERS := ["Jo Véga","Dara Sol","Oleg Tan","Mika Vol","Soren Ixe","Nell Rho","Jia Kaan"]
const EVENTS := ["Installation","Révision","Nouveau sponsor","Renfort atelier","Prototype en essai",
	"Prototype validé","Châssis de réserve","Retour du titulaire","Relais indépendant","Retour en Ligue","Achat de machine"]
const ROLES := ["Motoriste","Châssis","Télémétrie"]
const SPARES := ["quadruped","monowheel","biped","hover","tripod","centurion","tracked"]

static func tune(pack: Dictionary, stats: Dictionary) -> void:
	for key: String in ["speed","handling","armor","stability"]:
		stats[key] = float(stats.get(key,0.0)) + clampf(float(pack.get(key,0)), -6, 6)

static func _n(v: Variant, fallback: int, maximum: int) -> int:
	if typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and v>=0 and v<=maximum:
		return int(v)
	return fallback

static func read(value: Variant, drivers: Array, machines: Array) -> Array[Dictionary]:
	var list: Array = value if value is Array else []
	var seats: Array[Dictionary] = []
	var signed: Array = []
	for i in drivers.size():
		var d: Dictionary = list[i] if i<list.size() and list[i] is Dictionary else {}
		var driver: String = d.driver if d.get("driver") in drivers else drivers[i]
		signed.append(driver)
		var history: Array[int] = []
		if d.get("news") is Array:
			for tag: Variant in Array(d.news).slice(-4):
				var event := _n(tag,-1,EVENTS.size()-1)
				if event>=0: history.append(event)
		if history.is_empty(): history.append(0)
		var swap: String = d.previous if d.get("previous") in drivers else ""
		seats.append({"driver":driver, "funds":_n(d.get("funds"),360+90*(i%4),9000),
			"sponsor":_n(d.get("sponsor"),i%5,4),"mechanics":_n(d.get("mechanics"),0,3),
			"test":_n(d.get("test"),0,2),"upgrade":_n(d.get("upgrade"),0,2),
			"damage":_n(d.get("damage"),0,100),"losses":_n(d.get("losses"),0,8),
			"place":_n(d.get("place"),0,8),"news":history,"previous":swap,
			"leased":d.get("leased")==true,"spare":d.get("spare")==true,
			"machine":d.machine if d.get("machine") in machines else machines[i]})
	for id: String in drivers:
		if id not in signed:
			for i in seats.size():
				seats[i].driver=drivers[i]
				seats[i].previous=""
			break
	return seats

static func find(w: Dictionary,id: String) -> int:
	return Array(w.teams).find_custom(func(s: Dictionary)->bool: return s.driver==id)

static func vehicle(s: Dictionary,index: int) -> String:
	return SPARES[index] if s.spare or s.leased else s.machine

static func kit(s: Dictionary) -> Dictionary:
	if s.leased: return {"speed":-5,"stability":-3}
	var crew := int(s.mechanics)
	return {"speed":(1 if crew>0 else 0)+2*int(s.upgrade)-(3 if s.spare else 0),
		"armor":3 if crew>1 else 0,"handling":2 if crew>2 else 0,
		"stability":-2 if s.test>0 else int(s.upgrade)}

static func _record(s: Dictionary,event: int) -> void:
	(s.news as Array).append(event)
	if Array(s.news).size()>4: (s.news as Array).pop_front()

static func advance(w: Dictionary,grid: Array,drivers: Array) -> void:
	var teams: Array=w.teams
	for i in teams.size():
		var s: Dictionary=teams[i]
		var j:=grid.find_custom(func(r: Dictionary)->bool:return r.racer_id==s.driver)
		var row: Dictionary=grid[j]
		var out: bool=row.get("dnf",false) or row.get("eliminated",false)
		var loss:=clampi(roundi(100.0*(1.0-float(row.get("armor_ratio",1.0)))),0,100)
		if out: loss=maxi(loss,85)
		s.damage=loss
		s.place=0 if out else j+1
		s.previous=""
		s.losses=mini(8,int(s.losses)+1) if out or j>=5 else 0
		var income:=0 if out else 260+(7-j)*62+(140 if j<=2 else 0)
		var bill:=174+int(s.mechanics)*28+loss*7
		s.funds=clampi(int(s.funds)+income-bill,0,9000)
		if s.leased:
			s.leased=false
			s.funds=maxi(460,s.funds)
			s.losses=0
			s.spare=false
			s.sponsor=(int(s.sponsor)+1)%5
			_record(s,9)
			continue
		if s.funds==0:
			s.leased=true
			s.test=0
			s.mechanics=maxi(0,int(s.mechanics)-1)
			_record(s,8)
			continue
		if s.spare and loss<56: _record(s,7)
		s.spare=loss>=56
		if s.spare: _record(s,6)
		else: _record(s,1)
		if s.losses>=2 or (w.round==7 and j<3):
			s.sponsor=(int(s.sponsor)+1+i%3)%5
			s.funds=mini(9000,int(s.funds)+290)
			s.losses=0
			_record(s,2)
		if s.spare: continue
		if s.test>0:
			s.test-=1
			if s.test==0:
				s.upgrade=mini(2,int(s.upgrade)+1)
				_record(s,5)
		elif s.funds>=750 and s.mechanics<3 and (s.mechanics==0 or i%2==w.round%2):
			s.funds-=420
			s.mechanics+=1
			_record(s,3)
		elif s.funds>=860 and s.upgrade<2:
			s.test=1
			s.funds-=520
			_record(s,4)
		elif s.funds>=1250 and s.machine!=SPARES[i]:
			s.machine=SPARES[i]
			s.funds-=860
			_record(s,10)
	# Two transfer windows. Never transfer both seats within the same team.
	if w.round not in [3,7]: return
	var order: Array=teams.duplicate()
	order.sort_custom(func(a:Dictionary,b:Dictionary)->bool: return int(w.standings[a.driver])>int(w.standings[b.driver]))
	var first: Dictionary=order[0]
	var owner:=drivers[teams.find(first)] as String
	for j in range(order.size()-1,0,-1):
		var other: Dictionary=order[j]
		var partner:=drivers[teams.find(other)] as String
		if GameDatabase.get_pilot(owner).team==GameDatabase.get_pilot(partner).team: continue
		first.previous=first.driver
		other.previous=other.driver
		first.driver=other.previous
		other.driver=first.previous
		break
