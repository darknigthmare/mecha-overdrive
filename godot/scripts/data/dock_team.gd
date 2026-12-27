extends RefCounted

## Independent of the league sponsor and the chassis paint crew. Only a
## signed specialist on duty advances a contract. Race prizes stay untouched.
const SIGNS := {
	"port":"Hangar 08", "north":"Boussole", "kiln":"Forge bleue", "arc":"Arc Solaire",
}
const COLORS := {"port":Color("74eaff"),"north":Color("83f7b0"),"kiln":Color("85aaff"),"arc":Color("ffba59")}
const CREW := {
	"ines":{"name":"Inès Kall", "role":"Motoriste", "tool":"wrench", "price":450, "species":0, "suit":2,
		"job":"Finir 2 courses de trois tours ou plus.", "goal":2,
		"advice":"Garde une poussée pour le dernier tour. Si la jauge chauffe, relâche les gaz avant de relancer."},
	"lenn":{"name":"Lenn Dor", "role":"Châssis", "tool":"gauge", "price":620, "species":3, "suit":0,
		"job":"Finir 2 fois avec au moins 80 % de blindage.", "goal":2,
		"advice":"Si le peloton se referme, retarde le dépassement. Un contact de moins peut sauver le blindage en fin de course."},
	"siva":{"name":"Siva Mir", "role":"Télémétrie", "tool":"tablet", "price":540, "species":5, "suit":1,
		"job":"Monter 2 fois sur le podium.", "goal":2,
		"advice":"Revois le premier point de freinage dans Nexus TV. Compare ta sortie à celle du pilote qui te précède."},
	"orin":{"name":"Orin Tal", "role":"Transmission", "tool":"wrench", "price":680, "species":2, "suit":3,
		"job":"Finir 2 fois sans usure résiduelle des moteurs, avaries activées.", "goal":2,
		"advice":"Si la machine tire d’un côté, cherche la clé verte. Un moteur réparé en piste revient intact à bord."},
	"zay":{"name":"Zay Cort", "role":"Cartographie", "tool":"tablet", "price":590, "species":4, "suit":0,
		"job":"Finir 3 courses sur un tracé court, long ou technique.", "goal":3,
		"advice":"Avant une variante, repère la sortie du premier passage étroit. Utilise le curseur de la table de navigation."},
	"anya":{"name":"Anya Li", "role":"Stratégie", "tool":"gauge", "price":780, "species":1, "suit":2,
		"job":"Gagner une course avec au moins huit partants.", "goal":1,
		"advice":"À huit, laisse le pilote de tête ouvrir la grille puis profite du passage. Garde le boost pour sortir du virage."},
}
const BONUS := 320
const Routes := preload("res://scripts/data/track_variants.gd")
const METALS := ["","Or","Argent","Bronze"]
const MEDALS := [Color.WHITE,Color("ffcd56"),Color("cbe9ff"),Color("f29461")]


static func _integer(value: Variant, low: int, high: int, fallback: int) -> int:
	if (value is int or value is float) and value>=low and value<=high and int(value)==value:
		return int(value)
	return fallback


static func read(value: Variant) -> Dictionary:
	var source: Dictionary = value if value is Dictionary else {}
	var team := {"sign":"port", "staff":{}, "active":[], "awards":{}, "display":""}
	if source.get("sign") is String and SIGNS.has(source.sign):
		team.sign = source.sign
	var staff: Dictionary = source.staff if source.get("staff") is Dictionary else {}
	for id: String in CREW:
		if staff.get(id) is Dictionary:
			var member: Dictionary = staff[id]
			var progress := _integer(member.get("progress"),0,CREW[id].goal,0)
			team.staff[id] = {"progress":progress, "paid":member.get("paid")==true and progress==CREW[id].goal}
	var active: Array = source.active if source.get("active") is Array else []
	for id: Variant in active:
		if id is String and id in team.staff and id not in team.active:
			(team.active as Array).append(id)
			if (team.active as Array).size()==2: break
	var awards: Dictionary = source.awards if source.get("awards") is Dictionary else {}
	for key: String in award_keys():
		var place := _integer(awards.get(key),1,3 if "/" in key else 1,0)
		if place: team.awards[key] = place
	if source.get("display") is String and source.display in team.awards:
		team.display = source.display
	elif not (team.awards as Dictionary).is_empty():
		team.display = (team.awards as Dictionary).keys()[0]
	return team


static func award_keys() -> Array[String]:
	var keys: Array[String] = []
	for track: Dictionary in GameDatabase.TRACKS:
		for v in 4:
			keys.append("%s/%d" % [track.id,v])
	for cup: Dictionary in GameDatabase.CHAMPIONSHIPS:
		keys.append(cup.id)
	return keys


static func award_name(key: String) -> String:
	if key=="": return "Aucun trophée exposé"
	if "/" not in key: return GameDatabase.get_championship(key).name
	var parts := key.split("/")
	return "%s   •   %s" % [Routes.spec(parts[0],int(parts[1])).name,Routes.TITLES[int(parts[1])]]


static func price(team: Dictionary, id: String) -> int:
	return 0 if (team.staff as Dictionary).is_empty() else int(CREW[id].price)


static func notice(team: Dictionary) -> String:
	for id: String in team.staff:
		var member: Dictionary = team.staff[id]
		if not member.paid and member.progress==CREW[id].goal:
			return "%s   •   %d CR à retirer dans Écurie" % [CREW[id].name,BONUS]
	return ""


static func change(current: Dictionary, action: String, id: String, credits: int) -> Dictionary:
	var team := read(current)
	var staff: Dictionary = team.staff
	var active: Array = team.active
	match action:
		"sign":
			if not SIGNS.has(id) or team.sign==id: return {}
			team.sign = id
		"display":
			if id not in team.awards or id==team.display: return {}
			team.display = id
		"hire":
			if id not in CREW or staff.has(id) or credits<price(team,id): return {}
			credits -= price(team,id)
			staff[id] = {"progress":0,"paid":false}
			if active.size()<2: active.append(id)
		"assign":
			if not staff.has(id) or id in active or active.size()>=2: return {}
			active.append(id)
		"bench":
			if id not in active: return {}
			active.erase(id)
		"claim":
			if not staff.has(id) or staff[id].paid or staff[id].progress!=CREW[id].goal: return {}
			if credits>99999999-BONUS: return {}
			credits += BONUS
			staff[id].paid = true
		_:
			return {}
	return {"team":team,"credits":credits}


static func after(current: Dictionary, result: Dictionary) -> Dictionary:
	var team := read(current)
	var track_id := String(result.get("track_id",""))
	if not GameDatabase.has_track(track_id) or result.get("mode") not in ["quick","grand_prix","elimination"]:
		return team
	if result.has("convoy_id") or result.has("k17_id") or result.has("trial") or result.has("rival_id"):
		return team
	var cup: Dictionary = result.championship if result.get("championship") is Dictionary else {}
	var cup_id := String(cup.get("championship_id",""))
	if result.get("mode")=="grand_prix" and result.get("championship_won") and cup.get("complete") and cup.get("champion_id")=="player" and not GameDatabase.get_championship(cup_id).is_empty():
		team.awards[cup_id] = 1
		if team.display=="": team.display = cup_id
	var count := _integer(result.get("racer_count"),2,24,0)
	var place := _integer(result.get("position"),1,count,0)
	var variant := _integer(result.get("variant",0),0,3,-1)
	if place==0 or variant<0 or not result.get("finished") or result.get("dnf") or result.get("eliminated") or float(result.get("elapsed",0.0))<=0.0:
		return team
	if place<=3:
		var key := "%s/%d" % [track_id,variant]
		team.awards[key] = mini(place,int((team.awards as Dictionary).get(key,4)))
		if team.display=="": team.display = key
	var damage: Dictionary = result.dock_repair if result.get("dock_repair") is Dictionary else {}
	var targets := {
		"ines":int(result.get("laps_completed",0))>=3,
		"lenn":result.has("dock_repair") and float(damage.get("hull",0.0))<=0.20001,
		"siva":place<=3,
		"orin":result.has("drive_peak_loss") and result.has("dock_repair") and damage.get("left",0)==0 and damage.get("right",0)==0,
		"zay":variant!=0,
		"anya":count>=8 and place==1,
	}
	for id: String in team.active:
		if targets[id]:
			team.staff[id].progress = mini(team.staff[id].progress+1,CREW[id].goal)
	return team
