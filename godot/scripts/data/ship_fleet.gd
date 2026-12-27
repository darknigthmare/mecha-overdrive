extends RefCounted

## Hulls and extensions are permanent. A smaller refit keeps the other berths
## in the fleet manifest so returning to a larger vessel restores the line-up.
const Ports := preload("res://scripts/data/dock_ports.gd")
const HULLS := {
	"relay":{"name":"Relais 08","berths":2,"price":0,"shape":"Navette bimoteur à ailes courtes"},
	"skate":{"name":"Manta","berths":3,"price":2450,"shape":"Aile delta à quilles jumelles"},
	"freight":{"name":"Argonaute","berths":4,"price":4550,"shape":"Transporteur à quatre réacteurs"},
}
const EXTENSIONS := {
	"gallery":{"name":"Galerie de stockage","price":780,"detail":"Une place supplémentaire dans le hangar de chaque vaisseau."},
	"garden":{"name":"Jardin de cabine","price":460,"detail":"Une alcôve vitrée, deux bacs de culture et un banc."},
}
const PAINTS := {
	"ice":{"name":"Azur","color":Color("72eaff")},
	"gold":{"name":"Ambre","color":Color("ffbb52")},
	"mint":{"name":"Jade","color":Color("6df4af")},
	"rose":{"name":"Corail","color":Color("ff7e9f")},
}
const CABINS := {
	"calm":{"name":"Polaire","color":Color("81caff")},
	"sun":{"name":"Solaire","color":Color("ff9655")},
	"moss":{"name":"Canopée","color":Color("80f47d")},
}
const DEFAULTS := ["biped","hover","tracked","quadruped","orb"]


static func read(value: Variant) -> Dictionary:
	var raw: Dictionary = value if value is Dictionary else {}
	var ship := {"model":"relay","owned":["relay"],"kits":[],"paint":"ice","decor":"calm",
		"lineup":[],"visited":[],"souvenir":"","crew_log":{},"exhibit":""}
	for key: String in ["owned","kits","visited","lineup"]:
		var ids: Array = raw[key] if raw.get(key) is Array else []
		for id: Variant in ids:
			if not id is String or id in ship[key]: continue
			match key:
				"owned": if not HULLS.has(id): continue
				"kits": if not EXTENSIONS.has(id): continue
				"visited": if not Ports.PORTS.has(id): continue
				"lineup": if not GameDatabase.has_chassis(id): continue
			(ship[key] as Array).append(id)
			if key=="lineup" and (ship.lineup as Array).size()==5: break
	for id: String in DEFAULTS:
		if (ship.lineup as Array).size()==5: break
		if id not in ship.lineup: (ship.lineup as Array).append(id)
	for key: String in ["model","paint","decor","souvenir"]:
		if not raw.get(key) is String: continue
		var field := String(raw[key])
		if (key=="model" and field in ship.owned) or (key=="paint" and field in PAINTS) or (key=="decor" and field in CABINS) or (key=="souvenir" and field in ship.visited):
			ship[key] = field
	if raw.get("exhibit") is String and raw.exhibit in Ports.PORTS: ship.exhibit = raw.exhibit
	var logbook: Dictionary = raw.crew_log if raw.get("crew_log") is Dictionary else {}
	for who: String in ["ines","lenn","siva","orin","zay","anya","noor"]:
		if not logbook.get(who) is Array: continue
		var ports: Array[String] = []
		for id: String in Ports.PORTS:
			if id in logbook[who] and id in ship.visited: ports.append(id)
		ship.crew_log[who] = ports
	return ship


static func arrive(ship: Dictionary, port_id: String) -> void:
	if port_id in Ports.PORTS and port_id not in ship.visited:
		(ship.visited as Array).append(port_id)
		if ship.souvenir=="": ship.souvenir = port_id


static func berths(ship: Dictionary) -> int:
	return int(HULLS[ship.model].berths)+int("gallery" in ship.kits)


static func price(ship: Dictionary, action: String, id: String) -> int:
	if action=="model" and HULLS.has(id) and id not in ship.owned: return HULLS[id].price
	if action=="kit" and EXTENSIONS.has(id) and id not in ship.kits: return EXTENSIONS[id].price
	return 0


static func change(current: Dictionary, action: String, id: String, credits: int) -> Dictionary:
	var ship := read(current)
	var cost := price(ship,action,id)
	if cost>credits: return {}
	match action:
		"model":
			if id not in HULLS or ship.model==id: return {}
			if id not in ship.owned: (ship.owned as Array).append(id)
			ship.model = id
		"kit":
			if id not in EXTENSIONS or id in ship.kits: return {}
			(ship.kits as Array).append(id)
		"paint":
			if id not in PAINTS or ship.paint==id: return {}
			ship.paint = id
		"decor":
			if id not in CABINS or ship.decor==id: return {}
			ship.decor = id
		"souvenir":
			if id not in ship.visited or ship.souvenir==id: return {}
			ship.souvenir = id
		"exhibit":
			if id not in Ports.PORTS or ship.exhibit==id: return {}
			ship.exhibit=id
		"berth":
			var pair := id.split("/")
			if pair.size()!=2 or not pair[0].is_valid_int() or not GameDatabase.has_chassis(pair[1]): return {}
			var index := int(pair[0])
			if index<0 or index>=berths(ship) or ship.lineup[index]==pair[1]: return {}
			var other := (ship.lineup as Array).find(pair[1])
			if other>=0: ship.lineup[other]=ship.lineup[index]
			ship.lineup[index]=pair[1]
		"talk":
			var pair := id.split("/")
			if pair.size()!=2 or pair[0] not in ["ines","lenn","siva","orin","zay","anya","noor"] or pair[1] not in ship.visited: return {}
			var logbook: Array = Dictionary(ship.crew_log).get(pair[0],[])
			if pair[1] in logbook: return {}
			logbook.append(pair[1])
			ship.crew_log[pair[0]]=logbook
		_: return {}
	return {"ship":ship,"credits":credits-cost}
