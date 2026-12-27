extends RefCounted
## Wind wells belong to the territory, independently of the selected race.
## Records are peak ground speed in km/h on one full passage across the core.
const FIRST := 30
const RADIUS := 23.0
const MINIMUM := 90
const TINT := Color("ff9965")
const COPPER := "#E57545"
const BOREAL := "#59F4CF"
const TYPES := {
	"kharis": "Diables de sable",
	"nacre": "Geysers de nacre",
	"vesper": "Voiles polaires",
	"silex": "Évents magmatiques",
	"oree": "Essaims de pétales",
	"ione": "Colonnes de foudre",
}
const WELLS := {
	"kharis": [
		[Vector2(-220,-460),"La Brèche"],
		[Vector2(440,-600),"Le Cadran"],
		[Vector2(440,540),"Les Pèlerins"],
		[Vector2(-280,540),"L’œil du vent"],
	],
	"nacre": [
		[Vector2(-200,-380),"Les Grandes Bulles"],
		[Vector2(220,-280),"Le Lagon vert"],
		[Vector2(420,480),"Le Souffleur"],
		[Vector2(-420,410),"La Fontaine"],
	],
	"vesper": [
		[Vector2(-500,-100),"La Draperie"],
		[Vector2(120,-400),"Le Grand Bleu"],
		[Vector2(440,300),"La Harpe"],
		[Vector2(-400,480),"Les Ailes du froid"],
	],
	"silex": [
		[Vector2(-320,-360),"La Forge"],
		[Vector2(600,-480),"Le Brasier"],
		[Vector2(140,260),"Le Fourneau"],
		[Vector2(-540,340),"Les Scories"],
	],
	"oree": [
		[Vector2(-420,-400),"La Rosée"],
		[Vector2(440,-660),"Le Verger"],
		[Vector2(480,280),"La Corolle"],
		[Vector2(-240,460),"Le Jardin du soir"],
	],
	"ione": [
		[Vector2(-120,-420),"Les Paratonnerres"],
		[Vector2(300,-380),"L’Étincelle"],
		[Vector2(500,200),"Les Cristaux"],
		[Vector2(-500,500),"Le Filament"],
	],
}


static func point(zone: String, slot: int) -> Vector2:
	return WELLS[zone][slot][0]


static func cleaned(raw: Variant) -> Dictionary:
	var result := {}
	if not raw is Dictionary: return result
	for zone: String in WELLS:
		var record: Variant = (raw as Dictionary).get(zone)
		if not record is Dictionary: continue
		var valid := {}
		for i in 4:
			var speed: Variant = (record as Dictionary).get(str(i))
			if typeof(speed) in [TYPE_INT, TYPE_FLOAT] and speed>=MINIMUM and speed<=550 and int(speed)==speed:
				valid[str(i)] = int(speed)
		if not valid.is_empty(): result[zone] = valid
	return result


static func tally(records: Dictionary) -> Vector2i:
	var total := Vector2i.ZERO
	for zone: String in WELLS:
		var scores: Dictionary = records.get(zone,{})
		for i in 4:
			var speed := int(scores.get(str(i),0))
			total.x += int(speed>=MINIMUM)
			total.y += int(speed>=gold(zone,i))
	return total


static func gold(zone:String, slot:int) -> int:
	return GOALS[zone][slot]


const GOALS := {
	"kharis": [210,210,210,210],
	"nacre": [195,195,195,210],
	"vesper": [205,210,210,205],
	"silex": [210,210,205,195],
	"oree": [205,190,210,210],
	"ione": [210,200,200,200],
}
