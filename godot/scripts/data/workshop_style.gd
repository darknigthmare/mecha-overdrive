extends RefCounted

## Cosmetic indices are stable save / replay IDs. Append new choices at the end.
const CHOICES := {
	"hull": ["Série", "Épervier", "Bastion", "Spectre"],
	"core": ["Série", "Bobines", "Cyclotron", "Radiateur"],
	"mobility": ["Série", "Ailettes", "Turbines", "Patins"],
	"utility": ["Série", "Balises", "Antennes", "Blindage"],
	"livery": ["Unie", "Flèches", "Damier", "Griffes", "Orbite", "Hexagones", "Fulgurance", "Zénith"],
	"vfx": ["Plasma", "Solaire", "Ionique", "Émeraude", "Néon", "Foudre"],
	"sfx": ["Vectoriel", "Boxer", "Turbine", "Résonateur", "Pulsar", "Arc"],
	"pilot": ["Terre · Sol", "Terre · Lou", "Veyri · Taal", "Korr · Rhun", "Orris · Ina", "Sélène · Yû"],
	"suit": ["Sprint", "Orbital", "Raid", "Amiral"],
	"crew": ["Nexus · Mixte", "Terre", "Veyri", "Korr", "Orris", "Sélène"],
	"workwear": ["Piste", "Pressurisée", "Soudure", "Diagnostic"],
}

static func sanitize(value: Variant) -> Dictionary:
	var source: Dictionary = value if value is Dictionary else {}
	var result := {}
	for key: String in CHOICES:
		var index: Variant = source.get(key, 0)
		var valid: bool = (index is int or index is float) and index >= 0 and index < (CHOICES[key] as Array).size() and int(index) == index
		result[key] = int(index) if valid else 0
	return result


static func for_chassis(profile: Dictionary, chassis_id: String) -> Dictionary:
	var styles: Variant = profile.get("styles", {})
	return sanitize((styles as Dictionary).get(chassis_id) if styles is Dictionary else null)


static func rival(racer_id: String) -> Dictionary:
	# Separate seed from track, driving AI, and loot. Stable across all heats.
	var stream := RandomNumberGenerator.new()
	stream.seed = racer_id.hash()
	var style := {}
	for key: String in CHOICES:
		style[key] = stream.randi_range(0, (CHOICES[key] as Array).size() - 1)
	return style
