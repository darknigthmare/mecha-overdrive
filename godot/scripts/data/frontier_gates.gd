extends RefCounted
## A free-drive crossing is always reciprocal. XZ positions are in metres,
## with the third component giving the safe heading into the new territory.

const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const FIRST := 25
const STORY := FIRST+3
const RANGE := 36.0
const TINT := Color("78f8ff")
const GLASS := "#BEFFF1"
const STELLAR := "#2F6FFF"
const CIRCUIT := ["kharis","nacre","vesper","silex","oree","ione"]
const DELTA := [1,-1,3]
const PORTS := {
	"ione":[Vector3(492,470,-1.33406),Vector3(-586,228,-0.65606),Vector3(294,-630,2.00742)],
	"kharis":[Vector3(74,646,-1.11485),Vector3(-674,-344,0.47192),Vector3(778,-674,2.9027)],
	"nacre":[Vector3(-630,-410,0.67193),Vector3(536,-322,2.60062),Vector3(492,624,-2.04846)],
	"oree":[Vector3(-322,382,-0.58542),Vector3(-58,-850,1.50267),Vector3(580,96,-3.45256)],
	"silex":[Vector3(668,294,-1.96699),Vector3(-432,316,-1.10654),Vector3(-14,-652,1.16933)],
	"vesper":[Vector3(470,-366,2.85996),Vector3(580,844,-1.88788),Vector3(-652,-168,0.53718)]
}

# Each plate has two independent marks. They can be recovered in either order.
# The same path in reverse counts for the nine links but carries a different log.
const STORYLINE := {
	"kharis":[3,"Le temps manquant","MARA",
		"Mon frère avait scotché cette plaque sous son siège. Douze points d’or. Le matin du départ, il m’avait fait promettre de ne jamais la retourner avant l’arrivée.",
		"Au puits, j’ai entendu le rire de mon frère entre deux appels. La Ligue a effacé les voix pour ne garder que les chronos. Quand tu as franchi la porte, une treizième ligne est apparue dans le verre. Elle est vide."],
	"nacre":[5,"La cloche noyée","MAÏ",
		"Sous la jetée, une cloche sonnait au retour des remorqueurs. Les anciens disent qu’elle a sonné toute la nuit du gel. On a repêché le battant la semaine dernière.",
		"J’ai prêté mon hydrophone à Lou. Dans la cloche creuse, elle a retrouvé le signal des pompes. Douze fois le même ordre de ravitaillement. Puis une voix d’enfant qui demande si le train peut attendre encore un peu."],
	"vesper":[1,"La voiture treize","YEN",
		"La compagnie jure que le dernier train roulait à vide. J’ai scellé les douze wagons moi-même. La lampe derrière le dernier fourgon ne figurait sur aucun de mes plans.",
		"En dégelant le cylindre de cire du quai, j’ai retrouvé le comptage. Douze soutes d’oxygène pour une voiture de familles évacuées. Pour le départ, les enfants avaient dessiné des dossards dans la buée des vitres."],
	"silex":[3,"Le revers du verre","RHUN",
		"Les nouveaux commissaires pensent qu’on a gravé une stèle au four. Demande à Mara ce qu’elle voit dans sa plaque quand elle la tient au-dessus du bain de verre.",
		"La chaleur rend les empreintes lisibles. Chaque ouvrier dessinait son nom du doigt en refermant une bouteille d’air. Au revers, une petite main a pressé une feuille dans le verre. Inâ reconnaîtrait ses nervures."],
	"oree":[0,"La passagère","INÂ",
		"J’avais huit ans. Le jour où le train s’est figé, je serrais une graine dans ma paume pour la tenir au chaud. J’ai fini par m’endormir au bruit des pompes.",
		"Au réveil, la porte était ouverte. Le dernier pilote m’avait laissé sa veste et une adresse aux salines. J’ai planté la graine ici. Chaque année, les enfants de la voiture en envoient douze autres à la même adresse."],
	"ione":[5,"La relève","NÎL",
		"Au centre de l’orgue, douze tuyaux plongent dans le sel. Il suffit de poser l’oreille contre la rambarde pour entendre le départ d’un monde à l’autre.",
		"Les enfants devenus pilotes se relaient ici à la saison des orages. La ligne vide accueille la personne qui rapporte les noms à Kharis. Mara, je te laisse annoncer le prochain départ. Notre relève vient d’arriver."]
}
const ENDING := "Mara retourne le verre. Sur la treizième ligne, ta trace relie les six mondes. Une enfant tend la main pour prendre le relais."

static func destination(zone: String, slot: int) -> String:
	if not zone in PORTS or slot<0 or slot>=3:
		return ""
	return CIRCUIT[posmod(CIRCUIT.find(zone)+DELTA[slot],CIRCUIT.size())]


static func point(zone: String, slot: int) -> Vector2:
	var gate: Vector3=PORTS[zone][slot]
	return Vector2(gate.x,gate.y)


static func arrival(zone: String, slot: int, elapsed: float) -> Vector4:
	var other:=destination(zone,slot)
	var back:=int([1,0,2][slot])
	var angle:=float(PORTS[other][back].z)
	var exit:=point(other,back)+58.0*Vector2.from_angle(angle)
	return Vector4(exit.x,exit.y,wrapf(angle,-PI,PI),elapsed)


static func nearby(zone: String, p: Vector2) -> int:
	for slot in 3:
		if point(zone,slot).distance_squared_to(p)<=RANGE*RANGE:
			return slot
	return -1


static func cleaned(raw: Variant) -> Array:
	var result: Array=[]
	if raw is Array:
		for zone: String in CIRCUIT:
			for slot in 3:
				var token:=zone+"/"+destination(zone,slot)
				if token in raw:
					result.append(token)
	return result


static func crossed(zone: String, slot: int, stamps: Array) -> bool:
	var other:=destination(zone,slot)
	return zone+"/"+other in stamps or other+"/"+zone in stamps


static func links(stamps: Array) -> int:
	var total:=0
	for i in CIRCUIT.size():
		if crossed(CIRCUIT[i],0,stamps): total+=1
		if i<3 and crossed(CIRCUIT[i],2,stamps): total+=1
	return total


static func missing(zone: String, found: Array, stamps: Array) -> int:
	var relay:=int(STORYLINE[zone][0])
	if relay not in found:
		return relay
	return -1 if zone+"/"+destination(zone,0) in stamps else FIRST


static func next_chapter(profile: Dictionary) -> int:
	for i in CIRCUIT.size():
		if not read(CIRCUIT[i],profile):
			return i
	return 0


static func read(zone: String, profile: Dictionary) -> bool:
	return missing(zone,Dictionary(profile.get("relays",{})).get(zone,[]),profile.get("passages",[]))<0


static func count(profile: Dictionary) -> int:
	var total:=0
	for zone: String in CIRCUIT:
		if read(zone,profile): total+=1
	return total
