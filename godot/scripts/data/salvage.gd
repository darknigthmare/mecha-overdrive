extends RefCounted

## A serial number belongs to one site. Sale or dismantling retires that hull.
const Style := preload("res://scripts/data/workshop_style.gd")
const SITES := {
	"foundry":["Raptor 09 • Coulée","biped","F57942",280,"Ancienne machine de secours des fondeurs.","handling","speed"],
	"dunes":["Fenrir • Sirocco","quadruped","FBD767",340,"Quatre appuis calés pour les dunes mobiles.","stability","acceleration"],
	"glacier":["Mantis • Givre","hexapod","87F5EE",400,"Prototype cryogénique de la carrière.","reactor","armor"],
	"orbital":["Valkyr • Éclipse","monowheel","DE86FC",510,"Cycle de maintenance des anneaux de transfert.","speed","handling"],
	"canopy":["Wraith • Sylve","hover","65E899",550,"Patins issus des premières courses en canopée.","handling","armor"],
	"tempest":["Orbe • Dynamo","orb","6185FD",580,"Génératrice captant la charge des orages.","acceleration","stability"],
	"abyss":["Kraken • Abysse","octopod","27CFDE",610,"Cellule pressurisée venue des mines profondes.","armor","speed"],
	"caldera":["Lance • Basalte","tracked","FF5A6D",740,"Bi-nacelle des premières traversées de la lave.","speed","reactor"]
}
const PARTS:=["Cadre","Propulseur gauche","Propulseur droit","Blindage","Cœur de série"]
const FEE:=[74,95,95,83,145]
const RARE:=["Acier creux","Aube solaire","Pale polaire","Céramique","Noyau Série 0"]
const LABELS:={"speed":"pointe","acceleration":"relance","handling":"maniabilité","reactor":"refroidissement","armor":"blindage","stability":"stabilité"}

static func _count(v: Variant,limit: int) -> int:
	if typeof(v) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(v)): return 0
	return clampi(int(v),0,limit)

static func read(raw: Variant) -> Dictionary:
	var source: Dictionary=raw if raw is Dictionary else {}
	var out:={"parts":{},"hulls":{},"seen":[],"retired":[],"active":""}
	for key: String in PARTS:
		var old: Dictionary=source.parts if source.get("parts") is Dictionary else {}
		out.parts[key]=_count(old.get(key),99)
	for id: String in SITES:
		if source.get("seen") is Array and id in source.seen: Array(out.seen).append(id)
		if source.get("retired") is Array and id in source.retired:
			Array(out.retired).append(id)
			continue
		var ships: Dictionary=source.hulls if source.get("hulls") is Dictionary else {}
		if not ships.get(id) is Dictionary: continue
		var stages: Variant=Dictionary(ships[id]).get("stages")
		if not stages is Array or Array(stages).size()!=5: continue
		var spec: Array=SITES[id]
		var clean: Array[int]=[]
		# JSON decodes whole numbers as floats. A malformed status must
		# never grant a fitted component or a sellable machine.
		for stage: Variant in stages:
			if typeof(stage) not in [TYPE_FLOAT,TYPE_INT]: break
			var value:=float(stage)
			if not is_finite(value) or value<0 or value>2 or value!=floorf(value): break
			clean.append(int(stage))
		if clean.size()!=PARTS.size(): continue
		var progress:=clean.count(2)
		out.hulls[id]={"title":spec[0],"craft":spec[1],"paint":spec[2],"stages":clean,
			"progress":progress,"ready":progress==5}
		if source.get("active")==id and progress==5: out.active=id
	return out

static func series(id: String) -> Dictionary:
	var n:=SITES.keys().find(id)
	return Style.sanitize({"number":92+n,"hull":n%3+1,"sponsor":3,"accent":(n+3)%8,
		"core":3,"mobility":n%3+1,"utility":2,"livery":n%7+1,"finish":4,"decal":7,"vfx":n%6,"sfx":n%6})

static func selected(profile: Dictionary) -> String:
	var data: Dictionary=profile.get("salvage",{})
	var id:=String(data.get("active",""))
	return id if SITES.has(id) and SITES[id][1]==profile.selected_chassis else ""

static func identify(id: String) -> String:
	return "+6 %s    /    −3 %s"%[LABELS[SITES[id][5]],LABELS[SITES[id][6]]]

static func tune(id: String,stats: Dictionary) -> void:
	if not SITES.has(id): return
	var spec: Array=SITES[id]
	stats[spec[5]]=float(stats.get(spec[5],0))+6
	stats[spec[6]]=float(stats.get(spec[6],0))-3

static func decorate(roster: Array,profile: Dictionary) -> String:
	var id:=selected(profile)
	if not id.is_empty() and not roster.is_empty():
		var entry: Dictionary=roster[0]
		entry.heritage=id
		entry.paint=SITES[id][2]
		entry.identity=series(id)
		entry.name=profile.pilot_name
	return id

static func salvageable(id: String,i: int) -> bool:
	return (SITES.keys().find(id)+i)%3!=0

static func proceeds(id: String) -> int:
	return int(SITES[id][3])+850

static func transact(profile: Dictionary,id: String,action: String,i: int) -> bool:
	if not SITES.has(id) or i<0 or i>=5: return false
	var state:=read(profile.salvage)
	if id in state.retired: return false
	var local: bool=profile.port_id==id
	var hull: Dictionary=Dictionary(state.hulls).get(id,{})
	var key: String=PARTS[i]
	var price:=0
	match action:
		"scan":
			if not local or id in state.seen: return false
			Array(state.seen).append(id)
		"buy":
			if not local or id not in state.seen or not hull.is_empty(): return false
			price=int(SITES[id][3])
			state.hulls[id]={"stages":[0,0,0,0,0]}
		"remove":
			if hull.is_empty() or hull.stages[i]!=0: return false
			hull.stages[i]=1
			if salvageable(id,i): state.parts[key]+=1
		"fit":
			if hull.is_empty() or hull.stages[i]!=1: return false
			if state.parts[key]>0: state.parts[key]-=1
			else: price=int(FEE[i])
			hull.stages[i]=2
		"strip":
			if hull.is_empty() or hull.ready: return false
			for j in 5:
				if hull.stages[j]==2 or (hull.stages[j]==0 and salvageable(id,j)): state.parts[PARTS[j]]+=1
			Dictionary(state.hulls).erase(id)
			Array(state.retired).append(id)
		"sell":
			if hull.is_empty() or not hull.ready: return false
			price=-proceeds(id)
			Dictionary(state.hulls).erase(id)
			Array(state.retired).append(id)
			if state.active==id: state.active=""
			if profile.get("ship") is Dictionary and Dictionary(profile.ship).get("exhibit")==id:
				profile.ship.exhibit=""
		"race":
			if hull.is_empty() or not hull.ready: return false
			profile.selected_chassis=hull.craft
			state.active=id
		"stock":
			if state.active!=id: return false
			state.active=""
		_: return false
	if price>profile.credits: return false
	profile.credits-=price
	profile.salvage=read(state)
	return true
