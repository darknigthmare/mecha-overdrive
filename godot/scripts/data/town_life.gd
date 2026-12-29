extends RefCounted

## Each entry carries a name, food, favourite rider, local custom, souvenir,
## pavement, daylight, and a distinct station order around the avenue.
const Ports := preload("res://scripts/data/dock_ports.gd")
const CITIES := {
	"foundry":["Les Forges", "galette de braise", "rook", "Les fondeurs frappent trois fois leur moule au passage du leader.", "Enclume", Color("535666"), Color("eda675"), [0,1,2,3,4,5,6,7]],
	"dunes":["Les Cinq Voiles", "sorbet de dattes", "iris", "Les caravaniers retournent leurs voiles pour saluer le meilleur dépassement.", "Vent solaire", Color("b47f59"), Color("ffe6a5"), [2,0,1,4,3,7,5,6]],
	"glacier":["Rue du Givre", "bouillon de racines", "vex", "À la nuit tombée, les mineurs gravent le temps du vainqueur dans la glace.", "Cristal", Color("6385a2"), Color("baedff"), [4,2,3,0,1,6,7,5]],
	"orbital":["Arc des Pilotes", "perles d’agrumes", "iris", "La station fait clignoter une fenêtre par tour jusqu’au drapeau.", "Orbite", Color("584f81"), Color("2c2d60"), [1,2,4,3,0,5,7,6]],
	"canopy":["Bourg des Cimes", "fruit de la serre", "rook", "On tresse les couleurs du premier sur les passerelles du bourg.", "Feuille d’azur", Color("426b60"), Color("9bd7d1"), [3,0,2,4,1,7,6,5]],
	"tempest":["Le Paratonnerre", "crêpe ionisée", "vex", "Les antennistes allument leurs pylônes au premier éclair du départ.", "Double éclair", Color("5b526f"), Color("755799"), [2,4,1,0,3,6,5,7]],
	"abyss":["Les Écluses", "algues grillées", "iris", "Les plongeurs font sonner les cloches de pression à l’arrivée.", "Nautile", Color("296177"), Color("0d4667"), [3,4,0,1,2,5,6,7]],
	"caldera":["Place du Cratère", "pain d’obsidienne", "vex", "Les soudeurs lèvent leurs masques pour élire le pilote le plus audacieux.", "Magma", Color("564349"), Color("9d4c40"), [1,3,4,2,0,7,5,6]],
}
const PLACES := ["Cantine", "Hôtel", "Marché de nuit", "Arcade", "Résidences", "Sponsors", "Presse", "Supporters", "Tribunes", "Marchand ambulant", "Hangar 08"]
const JOBS := ["Sillage","Fulgur","Bastion"]
const TASKS := ["Passer 6 portes sur 10 au simulateur.", "Réagir en 450 ms au plus au feu vert de l’arcade.", "Trouver l’équipe gagnante depuis les tribunes."]
const STAMPS := ["table","night","fan","press","sprint","pennant","paid"]
const REWARD := 260
const PRICE := 75

static func _integer(raw: Variant,lo: int,hi: int,default_value: int) -> int:
	if (raw is int or raw is float) and is_finite(float(raw)) and raw>=lo and raw<=hi:
		return int(raw)
	return default_value

static func day(raw: Variant) -> Dictionary:
	var source: Dictionary = raw if raw is Dictionary else {}
	var data := {
		"job":_integer(source.get("job"),-1,2,-1),
		"reaction":_integer(source.get("reaction"),1,4000,0),
		"street_ms":_integer(source.get("street_ms"),1,150000,0),
		"street_place":_integer(source.get("street_place"),1,4,0),
		"slalom":_integer(source.get("slalom"),0,10,0),
		"season":_integer(source.get("season"),0,999999,0),
		"answer":_integer(source.get("answer"),0,2,0),
	}
	for stamp: String in STAMPS:
		data[stamp] = source.get(stamp) is bool and source[stamp]
	return data

static func read(raw: Variant) -> Dictionary:
	var source: Dictionary = raw if raw is Dictionary else {}
	var data := {"equipped":"","visits":{}}
	if source.get("visits") is Dictionary:
		for id: String in Ports.PORTS:
			if Dictionary(source.visits).get(id) is Dictionary:
				data.visits[id] = day(source.visits[id])
	var flag: Variant = source.get("equipped")
	if flag is String and Dictionary(data.visits).has(flag) and data.visits[flag].pennant:
		data.equipped = flag
	return data

static func achieved(city: Dictionary) -> bool:
	match city.job:
		0: return city.slalom>=6
		1: return city.reaction>0 and city.reaction<=450
		2: return city.sprint
	return false

## Return a copy so a failed profile write never equips an unpaid souvenir.
static func change(current: Dictionary, id: String, cash: int, action: String, value := 0, place := 0) -> Dictionary:
	if not CITIES.has(id): return {}
	var data := read(current)
	var city := day(Dictionary(data.visits).get(id))
	var delta := 0
	match action:
		"table","fan":
			city[action] = true
		"rest":
			city.night = not city.night
		"interview":
			if value not in [1,2]: return {}
			city.press = true
			city.answer = value
		"contract":
			if city.paid or value<0 or value>=JOBS.size(): return {}
			city.job = value
		"claim":
			if city.paid or not achieved(city): return {}
			city.paid = true
			delta = REWARD
		"clock":
			if value<1 or value>4000: return {}
			city.reaction = value if city.reaction==0 else mini(value,city.reaction)
		"gates":
			if value<0 or value>10: return {}
			city.slalom = maxi(city.slalom,value)
		"street":
			# One atomic score for both personal bests, independent of the
			# exhibition bets, Grand Tour and league economy.
			var millis := value
			if millis<1 or millis>150000 or place<1 or place>4: return {}
			city.street_ms = millis if city.street_ms==0 else mini(millis,city.street_ms)
			city.street_place = place if city.street_place==0 else mini(place,city.street_place)
		"finish":
			city.season = mini(999999, int(city.season)+1)
			if value==1: city.sprint = true
		"buy":
			if city.pennant: return {}
			delta = -PRICE
			if city.table: delta += 15
			if city.fan: delta += 15
			if cash+delta<0: return {}
			city.pennant = true
			data.equipped = id
		"wear":
			if not city.pennant: return {}
			data.equipped = "" if data.equipped==id else id
		_: return {}
	data.visits[id] = city
	return {"town":data,"credits":cash+delta}
