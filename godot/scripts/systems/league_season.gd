extends RefCounted

## Season 03 is optional and lives inside the v6 profile. Only signed Grands Prix
## count. The signed sponsor and crew stay together throughout this season.
const MASTERY_BONUS := 300
const TEAMS := {
	"relay": {"lead": "k17", "rival": "vex", "cause": "Gardons les balises de Khepri accessibles aux convois civils.", "launch": "Vex veut fermer les relais. Donne-leur une raison de nous écouter."},
	"vector": {"lead": "iris", "rival": "nyx", "cause": "Obtenons un droit de passage pour les moteurs propres d’Elysia.", "launch": "Nyx surveille ta consommation. Garde une réserve pour la dernière porte."},
	"umbra": {"lead": "nyx", "rival": "brakk", "cause": "Publions nos plans de moteurs de phase avant que Meridian ne les rachète.", "launch": "Brakk aime les contacts. Montre-lui comment on se faufile à Néréide."},
}
const SPONSORS := {
	"courier": {"name": "Poste orbitale", "art": "orbital", "goal": "Terminer 3 manches", "stat": "finishes", "target": 3, "credits": 600},
	"forge": {"name": "Forges IX", "art": "caldera", "goal": "Décrocher 2 podiums", "stat": "podiums", "target": 2, "credits": 900},
	"aurora": {"name": "Aurore Transits", "art": "glacier", "goal": "Gagner une manche", "stat": "wins", "target": 1, "credits": 1200},
}
const GOALS := {
	"duels": {"goal": "Battre son rival", "target": 1, "credits": 450},
	"cups": {"goal": "Gagner une coupe de catégorie", "target": 1, "credits": 1200},
	"open": {"goal": "Remporter le Grand Open", "target": 1, "credits": 2400},
}
const COUNTERS := ["finishes", "duels", "podiums", "wins", "cups", "open"]

static func read(value: Variant) -> Dictionary:
	var clean := {"version": 1, "team": "", "sponsor": "", "masteries": []}
	for key: String in COUNTERS:
		clean[key] = 0
	if not value is Dictionary:
		return clean
	var raw: Dictionary = value
	if raw.get("version") != 1 or not TEAMS.has(raw.get("team")) or not SPONSORS.has(raw.get("sponsor")):
		return clean
	clean.team = raw.team
	clean.sponsor = raw.sponsor
	if raw.get("masteries") is Array:
		var masteries: Array = clean.masteries
		for category: Dictionary in GameDatabase.RACE_CATEGORIES:
			if category.chassis_id in raw.masteries:
				masteries.append(category.chassis_id)
	for key: String in COUNTERS:
		var count: Variant = raw.get(key)
		if (count is float or count is int) and count >= 0 and count <= 999999 and count == int(count):
			clean[key] = int(count) if key == "finishes" else mini(int(count), clean.finishes)
	return clean

static func goals(state: Dictionary) -> Dictionary:
	var all := GOALS.duplicate(true)
	var sponsor: Dictionary = SPONSORS[state.sponsor]
	all[sponsor.stat] = sponsor
	return all

static func rival(state: Dictionary, grid: Array = []) -> String:
	var preferred := String(TEAMS[state.team].rival)
	if grid.is_empty():
		return preferred
	# Existing championships keep their saved drivers, even at mid-season signup.
	for id: String in [preferred, "vex", "brakk", "nyx", "iris", "sable", "tao", "echo", "rook", "k17"]:
		for slot: Dictionary in grid:
			if slot.id == id:
				return id
	return ""

static func seed_rival(state: Dictionary, grid: Array, open: bool) -> void:
	if state.get("team", "") == "":
		return
	var preferred := rival(state)
	# Replace non-essential pilots only. Keep chassis, class and loadout intact.
	var required := [preferred]
	if open and preferred != "vex":
		required.append("vex")
	for id: String in required:
		if grid.any(func(entry: Dictionary) -> bool: return entry.id == id):
			continue
		for i in range(grid.size() - 1, 0, -1):
			var entry: Dictionary = grid[i]
			if entry.id in required:
				continue
			var driver := GameDatabase.get_pilot(id)
			entry.merge({"id": id, "pilot_id": id, "racer_id": id, "name": driver.callsign, "paint": Color(driver.paint).to_html(false).to_upper()}, true)
			break

static func briefing(state: Dictionary, cup: Dictionary) -> Dictionary:
	if state.get("team", "") == "":
		return {}
	var id := rival(state, cup.entrants)
	if id.is_empty():
		return {}
	return {"team": state.team, "sponsor": state.sponsor, "rival": id, "round": int(cup.round_index) + 1, "total": Array(cup.tracks).size()}

## Threshold crossings are the receipt. The save system derives these again
## from the pre-race state, never from a client-supplied credit amount.
static func score(state: Dictionary, cup: Dictionary, result: Dictionary) -> Dictionary:
	var report := briefing(state, cup)
	if report.is_empty():
		return {}
	var updated := state.duplicate(true)
	var claims: Array[String] = []
	var bonus := 0
	var rival_position := 0
	for entry: Dictionary in result.classification:
		if entry.racer_id == report.rival:
			rival_position = int(entry.position)
			break
	var finished := bool(result.finished) and not bool(result.dnf) and float(result.elapsed) > 0.0
	var won_duel := finished and int(result.position) < rival_position
	if finished:
		updated.finishes += 1
		updated.duels += int(won_duel)
		updated.podiums += int(result.position <= 3)
		updated.wins += int(result.position == 1)
		if result.championship_won:
			var title := "open" if cup.championship_id == "nexus_open" else "cups"
			updated[title] += 1
			var masteries: Array = updated.masteries
			if title == "cups" and not cup.category_chassis_id in masteries:
				var category := GameDatabase.get_race_category_for_chassis(cup.category_chassis_id)
				masteries.append(cup.category_chassis_id)
				claims.append("Maîtrise " + String(category.name))
				bonus += MASTERY_BONUS
		var targets := goals(state)
		for key: String in targets:
			var goal: Dictionary = targets[key]
			if state[key] < goal.target and updated[key] >= goal.target:
				claims.append(String(goal.get("name", goal.goal)))
				bonus += int(goal.credits)
	report.merge({"after": updated, "claims": claims, "bonus": bonus, "won_duel": won_duel, "rival_position": rival_position})
	return report
