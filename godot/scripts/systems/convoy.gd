extends RefCounted

## Independent of the sporting season. Only route IDs and prize ceilings persist.
## The active hardware is always reconstructed from validated, completed legs.
const PARTS := {
	"fins": {"name": "Ouïes de coulée", "detail": "Refroidissement +40 % hors boost"},
	"ram": {"name": "Bélier thermique", "detail": "Poussée +15 % • chaleur du boost +20 %"},
	"coil": {"name": "Bobine de mousse", "detail": "Coût du boost réduit de 25 %"},
	"guard": {"name": "Flanc flottant", "detail": "Dégâts de collision réduits de 35 %"},
	"bleed": {"name": "Purge rapide", "detail": "Réparation en 0,45 s au lieu de 0,90 s"},
	"wake": {"name": "Collecteur de sillage", "detail": "Recharge en aspiration +60 %"},
}
const LEGS := {
	"forge": {
		"title": "Dernière coulée", "track": "foundry", "pilot": "rook",
		"line": "Le métal est encore rouge. Fais passer nos outils avant que le pont ne se lève.",
		"objective": "finish", "goal": "Terminer la course", "laps": 2, "part": "fins", "bounty": 400,
	},
	"red": {
		"title": "Courrier de braise", "track": "dunes", "pilot": "brakk",
		"line": "Les patins rougissent sur le sel. Il reste cinq places dans la navette.",
		"objective": "sprint", "goal": "Finir dans les 5 premiers", "laps": 1, "part": "ram", "bounty": 550,
	},
	"spores": {
		"title": "Sous les frondes", "track": "canopy", "pilot": "tao",
		"line": "Les spores voyagent dans des ampoules de verre. Garde tes distances.",
		"objective": "clean", "goal": "Finir avec 2 chocs rivaux maximum", "laps": 2, "part": "coil", "bounty": 650,
	},
	"signal": {
		"title": "Six feux sur la glace", "track": "glacier", "pilot": "k17",
		"line": "La balise suivante dort sous la glace. Réveille chaque relais avant la coupure.",
		"objective": "relay", "goal": "Franchir les 6 portes à temps", "laps": 2, "part": "guard", "bounty": 700,
	},
	"rain": {
		"title": "La ligne de fuite", "track": "tempest", "pilot": "iris",
		"line": "Ma ligne passe sous les pylônes. Bats-moi et je te laisse mon collecteur.",
		"objective": "duel", "goal": "Finir devant Iris Quell", "laps": 2, "part": "wake", "bounty": 800,
	},
	"seal": {
		"title": "Joint sous pression", "track": "abyss", "pilot": "nyx",
		"line": "J’ai besoin d’un relevé en charge. Tiens le contact ou ramène un podium intact.",
		"objective": "contact", "goal": "Finir avec au moins 1 choc rival ou un podium", "laps": 2, "part": "bleed", "bounty": 750,
	},
	"echo": {
		"title": "La place du silence", "track": "orbital", "pilot": "echo",
		"line": "On entend leurs radios entre les épaves. Ouvre la voie aux trois remorqueurs.",
		"objective": "podium", "goal": "Monter sur le podium", "laps": 2, "part": "wake", "bounty": 950,
	},
	"charter": {
		"title": "La dixième caisse", "track": "caldera", "pilot": "vex",
		"line": "Ton atelier veut ses propres outils. Prouve que tes pièces tiennent trois tours.",
		"objective": "final", "goal": "Finir dans le top 4 devant Mara Vex", "laps": 3, "part": "", "bounty": 1400,
	},
}

static func _choices(state: Dictionary) -> Array:
	match state.step:
		0: return ["forge", "red"]
		1: return ["spores", "signal"]
		2:
			if state.clears > 0 and state.path[1] == "spores":
				return ["echo", "seal"]
			return ["rain", "seal"]
		_: return ["charter"]


static func offers(state: Dictionary) -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	for id: String in _choices(state):
		if state.locked != "" and state.locked != id:
			continue
		var event: Dictionary = Dictionary(LEGS[id]).duplicate()
		event["id"] = id
		options.append(event)
	return options


static func payout(event: Dictionary, risk: bool, position: int) -> int:
	if not risk:
		return int(event.bounty)
	return int(event.bounty * 1.5) if position >= 1 and position <= 3 else 0


static func gain(state: Dictionary, event: Dictionary, risk: bool, position: int) -> int:
	return maxi(0, payout(event, risk, position) - int(Dictionary(state.best).get(event.id, 0)))


static func restart(state: Dictionary) -> Dictionary:
	return {
		"version": 1, "path": [], "step": 0, "parts": [], "spares": 2,
		"locked": "", "risk": false, "craft": "", "clears": state.get("clears", 0),
		"best": Dictionary(state.get("best", {})).duplicate(),
	}


static func read(value: Variant) -> Dictionary:
	var state := restart({})
	if not value is Dictionary:
		return state
	var data: Dictionary = value
	if data.get("version") != 1:
		return state
	var count: Variant = data.get("clears")
	if (count is int or count is float) and count >= 0 and count <= 999999 and count == int(count):
		state.clears = int(count)
	if data.get("best") is Dictionary:
		for id: String in LEGS:
			var paid: Variant = Dictionary(data.best).get(id)
			if paid == LEGS[id].bounty or paid == payout(LEGS[id], true, 1):
				state.best[id] = int(paid)
	if not data.get("path") is Array or Array(data.path).size() > 3 or (data.get("spares") != 1 and data.get("spares") != 2):
		return state
	for id: Variant in data.path:
		if id not in _choices(state):
			return restart(state)
		Array(state.path).append(id)
		Array(state.parts).append(LEGS[id].part)
		state.step += 1
	state.spares = int(data.spares)
	if data.get("locked", "") != "":
		if data.locked not in _choices(state) or not data.get("craft") is String or not GameDatabase.has_chassis(data.craft) or not data.get("risk") is bool:
			return restart(state)
		state.locked = data.locked
		state.craft = data.craft
		state.risk = data.risk
	return state


static func lock(state: Dictionary, id: String, craft: String, risk: bool) -> Dictionary:
	if not GameDatabase.has_chassis(craft) or id not in _choices(state):
		return {}
	if state.locked != "" and (state.locked != id or state.risk != risk or state.craft != craft):
		return {}
	var next := state.duplicate(true)
	next.locked = id
	next.craft = craft
	next.risk = risk
	return next


static func _ahead(rows: Array, pilot: String, position: int) -> bool:
	var player := rows.find_custom(func(row: Dictionary) -> bool: return row.racer_id == "player")
	var rival := rows.find_custom(func(row: Dictionary) -> bool: return row.racer_id == pilot)
	return player == position - 1 and rival > player


static func _passed(event: Dictionary, result: Dictionary) -> bool:
	if not result.get("finished", false) or result.get("dnf", true) or result.get("eliminated", false):
		return false
	if result.laps_completed != event.laps or result.elapsed <= 0.0 or not is_finite(result.elapsed):
		return false
	match event.objective:
		"finish": return true
		"sprint": return result.position <= 5
		"clean": return result.convoy_hits >= 0 and result.convoy_hits <= 2
		"relay": return result.convoy_gates == event.laps * 3
		"contact": return result.convoy_hits >= 1 or result.position <= 3
		"podium": return result.position <= 3
		"duel": return _ahead(result.classification, event.pilot, result.position)
		"final": return result.position <= 4 and _ahead(result.classification, event.pilot, result.position)
	return false


static func score(state: Dictionary, result: Dictionary) -> Dictionary:
	var id := String(state.locked)
	if id == "" or id != result.get("convoy_id") or result.get("mode") != "quick":
		return {}
	var event: Dictionary = offers(state)[0]
	if event.track != result.get("track_id") or result.get("racer_count") != 8 or result.get("position", 0) not in range(1, 9):
		return {}
	var passed := _passed(event, result)
	var next := state.duplicate(true)
	var reward := 0
	var complete: bool = passed and event.objective == "final"
	if passed:
		reward = gain(state, event, state.risk, result.position)
		if reward > 0:
			next.best[id] = payout(event, state.risk, result.position)
		if complete:
			next.clears = mini(next.clears + 1, 999999)
			next = restart(next)
		else:
			next.locked = ""
			next.risk = false
			next.craft = ""
			Array(next.path).append(id)
			next = read(next)
	else:
		next.spares -= 1
		if next.spares == 0:
			next = restart(next)
	return {
		"passed": passed, "complete": complete, "lost": not passed and state.spares == 1,
		"step": state.step, "reward": reward, "risk": state.risk, "after": next,
	}
