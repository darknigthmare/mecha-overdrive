extends RefCounted

## Independent eight-round meeting. Only the main race sends a classification
## to the shared profile. The last press conference is part of the save.
const Teams := preload("res://scripts/data/league_teams.gd")
const Variants := preload("res://scripts/data/track_variants.gd")
const Heritage := preload("res://scripts/data/salvage.gd")
const VENUES := ["foundry","dunes","glacier","orbital","canopy","tempest","abyss","caldera"]
const FORMATS := [0,1,3,2,1,3,0,2]
const FIELD := ["rook","iris","vex","nyx","tao","sable","brakk"]
const RIDES := ["biped","hover","tracked","tripod","monowheel","quadruped","centurion"]
const STEPS := ["arrival","camp","practice","inspect","qualify","parade","race","press","travel","final"]
const TITLES := ["Arrivée","Installation","Essais libres","Contrôle technique","Qualifications","Présentation","Course","Podium et presse","Prochaine escale","Fin de saison"]
const DEALS := ["Sillage","Fulgur","Bastion"]
const TERMS := ["Finir la course   •   180 CR","Finir dans les trois premiers   •   420 CR","Finir avec 75 % de blindage   •   310 CR"]
const PRESS := ["Remercier l’équipe","Saluer les rivaux","Viser la victoire"]
const POINTS := [25,18,15,12,10,8,6,4]

static func _num(v: Variant,hi: int) -> int:
	if typeof(v) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(v)): return 0
	return clampi(int(v),0,hi)

# A completed session has seven measured times. Zero is an explicit retirement.
static func _laps(raw: Variant) -> Dictionary:
	if not raw is Dictionary: return {}
	var src: Dictionary=raw
	if src.size()!=FIELD.size(): return {}
	var valid := {}
	for id: String in FIELD:
		var value: Variant=src.get(id)
		if typeof(value) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(value)): return {}
		if value<0 or value>300000 or value!=int(value): return {}
		valid[id]=int(value)
	return valid

static func read(raw: Variant) -> Dictionary:
	var src: Dictionary=raw if raw is Dictionary else {}
	var out:={"stage":"arrival","year":maxi(1,_num(src.get("year"),9999)),"round":_num(src.get("round"),7),
		"points":_num(src.get("points"),200),"fame":_num(src.get("fame"),999),"sponsor":"",
		"standings":{},"best":_num(src.get("best"),300000),"laps":_num(src.get("laps"),999),
		"qual":_num(src.get("qual"),300000),"seal":"","last":{},"titles":_num(src.get("titles"),9999),
		"respect":_num(src.get("respect"),99),"promise":src.get("promise")==true}
	out.practice_times=_laps(src.get("practice_times"))
	out.qual_times=_laps(src.get("qual_times"))
	if src.get("sponsor") in DEALS: out.sponsor=src.sponsor
	if src.get("stage") in STEPS: out.stage=src.stage
	if src.get("seal") is String: out.seal=String(src.seal).left(260)
	out.teams=Teams.read(src.get("teams"),FIELD,RIDES)
	var tables: Dictionary=src.standings if src.get("standings") is Dictionary else {}
	for id: String in FIELD: out.standings[id]=_num(tables.get(id),200)
	var last: Dictionary=src.last if src.get("last") is Dictionary else {}
	if last.get("track") in VENUES:
		var podium: Array[String]=[]
		if last.get("podium") is Array:
			for id: Variant in last.podium:
				if (id=="player" or id in FIELD) and id not in podium and podium.size()<3: podium.append(id)
		out.last={"track":last.track,"place":_num(last.get("place"),8),"qual":_num(last.get("qual"),8),
			"award":_num(last.get("award"),25),"sponsor":_num(last.get("sponsor"),500),"podium":podium,
			"interview":last.get("interview","") if last.get("interview") in PRESS else "",
			"stops":_num(last.get("stops"),9),"time":_num(last.get("time"),90000)}
	if out.sponsor=="" and out.stage!="arrival": out.stage="arrival"
	if out.stage in ["press","travel","final"]:
		if Dictionary(out.last).get("track","")!=VENUES[out.round]: out.stage="arrival"
		elif out.stage!="press": out.stage="final" if out.round==7 else "travel"
	out.legacy=[]
	if out.stage in ["qualify","parade","race","press","travel","final"] and out.qual>0 and Dictionary(out.qual_times).is_empty():
		if not src.has("qual_times") or (src.get("legacy") is Array and Array(src.legacy).size()==8):
			out.legacy=_legacy_grid(out)
		elif out.stage in ["qualify","parade","race"]:
			out.stage="qualify"
			out.qual=0
	if out.stage in ["parade","race"] and out.qual<=0: out.stage="inspect"
	return out

static func track(w: Dictionary) -> Dictionary:
	return Variants.spec(VENUES[w.round],FORMATS[w.round])

static func label(id: String) -> String:
	return "Vous" if id=="player" else String(GameDatabase.get_pilot(id).name)

static func seal(profile: Dictionary) -> String:
	var id:=String(profile.selected_chassis)
	var kit: Dictionary=profile.loadouts[id]
	var boosts: Dictionary=profile.upgrades[id]
	return "%s/%s/%s/%s/%s/%s/%s/%s/%s/%s"%[id,kit.core,kit.mobility,kit.utility,profile.locomotions[id],
		boosts.get("engine",0),boosts.get("servos",0),boosts.get("armor",0),boosts.get("reactor",0),Heritage.selected(profile)]

static func inspection(profile: Dictionary) -> Dictionary:
	var id:=String(profile.selected_chassis)
	var kit: Dictionary=profile.loadouts[id]
	var craft:=GameDatabase.get_chassis(id)
	var leg:=LocomotionCatalog.get_configuration(profile.locomotions[id])
	var limit:=int(GameDatabase.get_performance_class("unlimited").module_power_budget)
	var power:=int(leg.get("power_draw",0))
	var approved: bool=leg.get("family_id")==id and profile.locomotions[id] in profile.owned_locomotions
	for slot: String in ["core","mobility","utility"]:
		var part:=GameDatabase.get_module_option(slot,kit[slot])
		if part.is_empty() or kit[slot] not in profile.owned_modules or not GameDatabase.is_module_allowed_for_division(kit[slot],craft.division_id): approved=false
		power+=int(part.get("power_draw",0))
	return {"ok":approved and power<=limit,"power":power,"limit":limit,"name":craft.name}

# 2.24 stored only a standing-start time. Recover its original order, without
# exposing old benchmarks as measured laps or carrying them into new sessions.
static func _legacy_grid(w: Dictionary) -> Array:
	var spec:=track(w)
	var length:=float(String(spec.tags[2]).trim_suffix(" M"))
	var keys:={"player":int(w.qual)}
	for j in FIELD.size():
		var speed:=float([41.3,46.6,48.2,43.2,44.1,45.8,40.5][j])
		var target:=1.52+length/speed+0.23*float(spec.difficulty)+0.085*((j*13+int(w.round)*7)%19)
		keys[FIELD[j]]=roundi(target*1000)
	var order:=FIELD.duplicate()
	order.append("player")
	order.sort_custom(func(a: String,b: String)->bool: return keys[a]<keys[b])
	return order

static func table(w: Dictionary,by_points := false,practice := false) -> Array[Dictionary]:
	var list: Array[Dictionary]=[]
	var times: Dictionary=w.practice_times if practice else w.qual_times
	for id: String in FIELD:
		list.append({"id":id,"points":int(w.standings[id]),"ms":int(times.get(id,0))})
	list.append({"id":"player","points":int(w.points),"ms":int(w.best if practice else w.qual)})
	list.sort_custom(func(a: Dictionary,b: Dictionary)->bool:
		if by_points and a.points!=b.points: return a.points>b.points
		var archived: Array=w.legacy
		if not practice and not archived.is_empty(): return archived.find(a.id)<archived.find(b.id)
		if a.ms==b.ms: return FIELD.find(a.id)<FIELD.find(b.id)
		return a.ms>0 and (b.ms==0 or a.ms<b.ms))
	return list

static func rank(w: Dictionary,by_points := false) -> int:
	return 1+table(w,by_points).find_custom(func(row: Dictionary)->bool: return row.id=="player")

static func transact(profile: Dictionary,action: String,choice := 0) -> bool:
	var w:=read(profile.weekend)
	var here: String=VENUES[w.round]
	match action:
		"arrive":
			if w.stage!="arrival" or choice<0 or choice>2: return false
			w.sponsor=DEALS[choice]
			w.stage="camp"
		"camp":
			if w.stage!="camp": return false
			w.stage="practice"
		"inspect":
			if w.stage!="practice": return false
			w.stage="inspect"
		"pass":
			if w.stage!="inspect" or not inspection(profile).ok: return false
			w.seal=seal(profile)
			w.stage="qualify"
		"reset":
			if w.stage not in ["qualify","parade","race","inspect"]: return false
			w.qual=0
			w.qual_times={}
			w.legacy=[]
			w.seal=""
			w.stage="practice"
		"retry_qual":
			if w.stage!="parade" or w.seal!=seal(profile): return false
			w.stage="qualify"
		"keep_qual":
			if w.stage!="qualify" or w.qual<=0 or w.seal!=seal(profile): return false
			w.stage="parade"
		"parade":
			if w.stage!="parade" or w.seal!=seal(profile): return false
			w.stage="race"
		"press":
			if w.stage!="press" or choice<0 or choice>=PRESS.size() or (choice==2 and w.round==7): return false
			w.last.interview=PRESS[choice]
			w.fame=mini(999,w.fame+[2,1,0][choice])
			if choice==1: w.respect=mini(99,w.respect+1)
			w.promise=choice==2
			w.stage="travel" if w.round<7 else "final"
			if w.stage=="final" and rank(w,true)==1: w.titles+=1
		"travel":
			if w.stage!="travel" or w.round>=7: return false
			w.round+=1
			here=VENUES[w.round]
			w.stage="arrival"
			w.qual=0
			w.seal=""
			w.best=0
			w.laps=0
			w.practice_times={}
			w.qual_times={}
			w.legacy=[]
		"again":
			if w.stage!="final": return false
			w=read({"teams":w.teams,"year":w.year+1,"titles":w.titles,"fame":w.fame,"respect":w.respect,"last":w.last})
			here=VENUES[0]
		_: return false
	if profile.port_id!=here:
		profile.port_id=here
		profile.dock_visit={}
	profile.weekend=w
	return true

static func timed(profile: Dictionary,stage: Dictionary,result: Dictionary) -> bool:
	var w:=read(profile.weekend)
	if w.stage!=stage.kind or stage.track!=VENUES[w.round] or stage.variant!=FORMATS[w.round]: return false
	if result.get("done")!=true: return false
	var observed: bool=stage.get("observe",false)==true and stage.kind=="practice"
	if typeof(result.get("elapsed")) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(result.elapsed)): return false
	if result.elapsed>300 or (result.elapsed<=0 and not observed): return false
	var times:=_laps(result.get("rivals"))
	if times.is_empty(): return false
	var ms:=maxi(1,roundi(float(result.elapsed)*1000.0))
	var previous: Dictionary
	if stage.kind=="practice":
		if not observed:
			w.laps=mini(999,w.laps+1)
			w.best=ms if w.best==0 else mini(w.best,ms)
		previous=w.practice_times
	elif stage.kind=="qualify" and seal(profile)==w.seal and not stage.get("observe",false):
		w.qual=ms if w.qual==0 or not Array(w.legacy).is_empty() else mini(w.qual,ms)
		w.legacy=[]
		previous=w.qual_times
		w.stage="parade"
	else: return false
	for id: String in FIELD:
		var old:=int(previous.get(id,0))
		if old==0 or (times[id]>0 and times[id]<old): previous[id]=times[id]
	profile.weekend=w
	return true

static func race_config(w: Dictionary,profile: Dictionary) -> Dictionary:
	if w.stage!="race" or seal(profile)!=w.seal: return {}
	return {"mode":"quick","track_id":VENUES[w.round],"variant":FORMATS[w.round],"weekend":w.round,
		"laps":4 if FORMATS[w.round]==2 else 3,"grid_policy":"mixed","drive_damage":true,"performance_class_id":"unlimited",
		"category_chassis_id":profile.selected_chassis,"seed":1910+int(w.round),"racer_count":8}

static func ride(w: Dictionary,id: String) -> String:
	var seat:=Teams.find(w,id)
	return Teams.vehicle(w.teams[seat],seat) if seat>=0 else ""

static func assign(w: Dictionary,roster: Array) -> void:
	var order:=table(w)
	for j in roster.size():
		var entry: Dictionary=roster[j]
		if j>0:
			var id: String=FIELD[j-1]
			var rival:=GameDatabase.get_pilot(id)
			var craft:=GameDatabase.get_chassis(ride(w,id))
			var seat:=Teams.find(w,id)
			entry.factory_tune=Teams.kit(w.teams[seat])
			entry.merge({"id":id,"racer_id":id,"pilot_id":id,"name":rival.name,"paint":GameDatabase.get_pilot(FIELD[seat]).paint,
				"chassis_id":craft.id,"division_id":craft.division_id,"loadout":craft.default_loadout,
				"locomotion_id":LocomotionCatalog.get_default_configuration_id(craft.id)},true)
		entry.grid_slot=order.find_custom(func(row: Dictionary)->bool: return row.id==entry.racer_id)

static func reward(w: Dictionary,r: Dictionary) -> int:
	if not r.finished: return 0
	var bonus:=0
	match w.sponsor:
		"Sillage": bonus=180
		"Fulgur": bonus=420 if r.position<=3 else 0
		"Bastion": bonus=310 if float(Dictionary(r.dock_repair).get("hull",0.0))<=0.25 else 0
	if bonus: bonus+=mini(80,int(w.fame)*3)
	return bonus

static func score(profile: Dictionary,r: Dictionary) -> bool:
	var w:=read(profile.weekend)
	if r.weekend!=w.round or w.stage!="race" or VENUES[w.round]!=r.track_id or r.variant!=FORMATS[w.round]: return false
	if w.seal!=seal(profile) or int(r.sponsor_bonus)!=reward(w,r): return false
	var podium: Array[String]=[]
	var seen: Array[String]=[]
	for row: Dictionary in r.classification:
		var id:=String(row.racer_id)
		if (id!="player" and id not in FIELD) or id in seen: return false
		seen.append(id)
		var place:=seen.size()
		if row.get("dnf",false) or row.get("eliminated",false) or (id=="player" and not r.finished): continue
		if place<=3: podium.append(id)
		if id!="player": w.standings[id]+=POINTS[place-1]
	if seen.size()!=8 or seen.find("player")+1!=r.position: return false
	var award:=int(POINTS[int(r.position)-1]) if r.finished else 0
	w.points+=award
	w.fame=clampi(int(w.fame)+int(award/4)+(7 if w.promise and r.position==1 and r.finished else (-2 if w.promise else 0)),0,999)
	w.last={"track":r.track_id,"place":r.position if r.finished else 0,"qual":rank(w),"podium":podium,"award":award,
		"sponsor":r.sponsor_bonus,"interview":"","stops":r.pit_stops,"time":roundi(r.pit_seconds*1000.0)}
	Teams.advance(w,r.classification,FIELD)
	w.stage="press"
	profile.weekend=w
	return true
