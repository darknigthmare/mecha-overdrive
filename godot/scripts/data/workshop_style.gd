extends RefCounted

## Cosmetic indices are stable save / replay IDs. Append new choices at the end.
const ACCENTS := [
	Color("F3F4DE"), Color("23DBFF"), Color("FF5243"), Color("EFEF27"),
	Color("29F59A"), Color("BC72FF"), Color("FFAA21"), Color("142335"),
]
const CHOICES := {
	"hull": ["Série", "Épervier", "Bastion", "Spectre"],
	"core": ["Série", "Bobines", "Cyclotron", "Radiateur"],
	"mobility": ["Série", "Ailettes", "Turbines", "Patins"],
	"utility": ["Série", "Balises", "Antennes", "Blindage"],
	"livery": ["Unie", "Flèches", "Damier", "Griffes", "Orbite", "Hexagones", "Fulgurance", "Zénith"],
	"vfx": ["Plasma", "Solaire", "Ionique", "Émeraude", "Néon", "Foudre"],
	"sfx": ["Vectoriel", "Boxer", "Turbine", "Résonateur", "Pulsar", "Arc"],
	"pilot": ["Terre · Sol", "Terre · Lou", "Veyri · Taal", "Korr · Rhun", "Orris · Ina", "Sélène · Yû",
		"Neris · Oko", "Dorsan · Vaï", "Savax · Ssil", "Orvek · Khelt", "Mycèle · Nao", "Lithra · Tor",
		"Aélis · Eïra", "Ophyre · Ulm", "Sériel · Voa", "Kélide · Oss", "Nébril · Miiri", "Vélume · Lyss"],
	"suit": ["Sprint", "Orbital", "Raid", "Amiral"],
	"crew": ["Nexus · Mixte", "Terre", "Veyri", "Korr", "Orris", "Sélène"],
	"workwear": ["Piste", "Pressurisée", "Soudure", "Diagnostic"],
	"decal": ["Aucun", "Nova", "Foudre", "Ailes", "Cible", "Flamme", "Comète", "Couronne"],
	"sponsor": ["Aucun", "Poste orbitale", "Forges IX", "Aurore Transits"],
	"number": [], # Stored as 1..100 for 00..99. Zero hides both digits.
	"finish": ["Série", "Aluminium", "Titane", "Chrome", "Satin", "Iridium"],
	"accent": ["Ivoire", "Cyan", "Corail", "Citron", "Menthe", "Violet", "Or", "Graphite"],
	"placement": ["Centre", "Avant", "Arrière"],
	"size": ["Standard", "Compact", "Large"],
}

static func choice_count(key: String) -> int:
	return 101 if key == "number" else (CHOICES[key] as Array).size()


static func sanitize(value: Variant) -> Dictionary:
	var source: Dictionary = value if value is Dictionary else {}
	var result := {}
	for key: String in CHOICES:
		var index: Variant = source.get(key, 0)
		var valid: bool = (index is int or index is float) and index >= 0 and index < choice_count(key) and int(index) == index
		result[key] = int(index) if valid else 0
	return result


static func for_chassis(profile: Dictionary, chassis_id: String) -> Dictionary:
	var styles: Variant = profile.get("styles", {})
	return sanitize((styles as Dictionary).get(chassis_id) if styles is Dictionary else null)


const SEATS := {"nyx":14,"tao":7,"sable":8,"brakk":11}

static func rival(racer_id: String) -> Dictionary:
	# Separate seed from track, driving AI, and loot. Stable across all heats.
	var stream := RandomNumberGenerator.new()
	stream.seed = racer_id.hash()
	var style := {}
	for key: String in CHOICES:
		# Keep the original PRNG sequence for saved liveries and crew.
		style[key] = stream.randi_range(0,5 if key=="pilot" else choice_count(key)-1)
	if SEATS.has(racer_id):
		style.pilot = SEATS[racer_id]
	elif racer_id not in ["rook","iris","vex","player","k17","echo"]:
		style.pilot = posmod(("seat/"+racer_id).hash(),choice_count("pilot"))
	return style


# A loan or a historic paint scheme changes the machine, not its operator.
static func with_driver(livery: Dictionary, driver: Dictionary) -> Dictionary:
	var style := livery.duplicate()
	style.pilot = driver.pilot
	style.suit = driver.suit
	return style
