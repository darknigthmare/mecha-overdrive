extends RefCounted

## Each concession serves the same shared inventory. Meridian retains the
## launch tariff and the original core-first rotation at its salvage counter.
const PORTS := {
	"foundry": {"name":"Meridian", "vendor":"Salka", "breaker":"Joss", "slot":"core", "rebate":0, "color":Color("ffb747"), "site":"Hauts-fourneaux"},
	"dunes": {"name":"Vermillon", "vendor":"Yara", "breaker":"Mesh", "slot":"mobility", "rebate":12, "color":Color("ff9658"), "site":"Champ solaire"},
	"glacier": {"name":"Khepri", "vendor":"Aki", "breaker":"Borel", "slot":"utility", "rebate":15, "color":Color("8adeff"), "site":"Carrière de glace"},
	"orbital": {"name":"Morrigan", "vendor":"Lune", "breaker":"Pax", "slot":"core", "rebate":10, "color":Color("b8a2ff"), "site":"Anneau de transfert"},
	"canopy": {"name":"Elysia", "vendor":"Jade", "breaker":"Sol", "slot":"mobility", "rebate":10, "color":Color("97ed6f"), "site":"Serre suspendue"},
	"tempest": {"name":"Stratos", "vendor":"Tess", "breaker":"Volt", "slot":"core", "rebate":12, "color":Color("ff8ee7"), "site":"Relais des cimes"},
	"abyss": {"name":"Néréide", "vendor":"Naël", "breaker":"Onda", "slot":"utility", "rebate":12, "color":Color("44ffe4"), "site":"Écluse profonde"},
	"caldera": {"name":"Caldeira IX", "vendor":"Arko", "breaker":"Brax", "slot":"mobility", "rebate":15, "color":Color("ff7452"), "site":"Coulée basaltique"},
}

static func get_port(id: String) -> Dictionary:
	var port: Dictionary = Dictionary(PORTS[id]).duplicate()
	port.index = PORTS.keys().find(id)
	port.id = id
	return port

static func specialty(port: Dictionary) -> String:
	var slot := String(GameDatabase.get_module_slot(port.slot).name)
	return "%s   −%d %%" % [slot, port.rebate] if port.rebate else "Noyaux en priorité"

static func visit(data: Variant, id: String) -> Dictionary:
	if not data is Dictionary or Dictionary(data).get("track") != id: return {}
	var places := {}
	var ranks: Variant = Dictionary(data).get("positions")
	if ranks is Dictionary:
		for pilot: String in ["iris", "rook", "vex", "player"]:
			var n: Variant = Dictionary(ranks).get(pilot)
			if (n is int or n is float) and n >= 1 and n <= 24:
				places[pilot] = int(n)
	return {"track":id, "positions":places}
