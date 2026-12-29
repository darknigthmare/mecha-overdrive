extends RefCounted
class_name LoreDatabase

## Original setting bible exposed by the in-game Codex. These entries keep the
## stakes readable without borrowing names, factions or designs from existing IP.

const Traits := preload("res://scripts/data/pilot_traits.gd")
const Gear := preload("res://scripts/data/workshop_style.gd")
const ENTRIES: Array[Dictionary] = [
	{
		"id": "grand_tour",
		"title": "LE GRAND TOUR DES HUIT MONDES",
		"epoch": "SAISON 03 // NEXUS GRAND LEAGUE",
		"subtitle": "La même grille, trois galaxies, huit mondes",
		"description": "Les Portes du Nexus transportent paddocks et méchas d’un monde à l’autre en quelques heures. Dix Coupes de catégorie révèlent les spécialistes. Le Grand Open réunit toutes les architectures sur la tournée complète.",
		"protocol": "CHAMPIONNAT INTERGALACTIQUE",
		"protocol_description": "Chaque position homologuée à l’arrivée rapporte des points. La Couronne récompense la constance sur l’ensemble des manches du Grand Open.",
		"telemetry": "MONDES    8\nGALAXIES  3\nFINALE    CIRCUIT ZERO",
	},
	{
		"id": "circuit_zero",
		"title": "CIRCUIT ZERO",
		"epoch": "CALDEIRA IX // TRACÉ ORIGINEL",
		"subtitle": "La piste qui a donné son nom à la légende",
		"description": "Le premier tracé libre encercle un réacteur tellurique instable. Reconstruit avant chaque saison, il ne s’ouvre que pendant une brève accalmie de plasma et conclut le Grand Open.",
		"protocol": "FINALE DE LA COURONNE",
		"protocol_description": "Adhérence, refroidissement, stabilité et vitesse y sont tous mis à l’épreuve. Aucune architecture n’y possède un avantage permanent.",
		"telemetry": "MANCHE       08 / 08\nDANGER       5 / 5\nFENÊTRE SÛRE 09 MIN",
	},
	{
		"id": "third_crown_clause",
		"title": "LA CLAUSE DE LA TROISIÈME COURONNE",
		"epoch": "CONTRAT MERIDIAN // CONTESTÉ",
		"subtitle": "Le titre qui pourrait fermer la grille",
		"description": "Meridian Apex finance une part décisive de la Ligue. Si Mara Vex obtient un troisième titre consécutif, une option lui accorde le marché exclusif des châssis pour dix cycles.",
		"protocol": "ENJEU DE SAISON",
		"protocol_description": "Remporter le Grand Open protège la Charte libre et donne au Hangar 08 un siège au Conseil des constructeurs.",
		"telemetry": "TITRES VEX   2\nSEUIL        3\nGRILLE LIBRE MENACÉE",
	},
	{
		"id": "five_divisions",
		"title": "LES CINQ DIVISIONS",
		"epoch": "CHARTE LIBRE // HOMOLOGATION",
		"subtitle": "Cinq affinités techniques, dix cadres de course",
		"description": "Commandement, Stabilisés, Essaim, Sol et Expérimental classent les compatibilités d’atelier. Chaque cadre conserve sa propre catégorie de course, quelle que soit sa locomotion.",
		"protocol": "HOMOLOGATION DU CADRE",
		"protocol_description": "Chaque architecture accepte cinquante configurations locomotrices. La classe de performance contrôle la puissance réellement autorisée.",
		"telemetry": "DIVISIONS       5\nARCHITECTURES   10\nCONFIGURATIONS  500",
	},
	{
		"id": "hangar_08",
		"title": "HANGAR 08",
		"epoch": "LICENCE OUVERTE // DERNIÈRE ACTIVE",
		"subtitle": "Une licence, un pilote, cinq cents réponses",
		"description": "Installé dans une ancienne navette-paddock, le Hangar 08 refuse les châssis propriétaires. Sept cadres embarquent leur pilote. Mantis H6, Orb S7 et Skimmer LS9 sont des corps de course sans habitacle joints par sensorium.",
		"protocol": "OBJECTIF PILOTE",
		"protocol_description": "La Charte reconnaît comme pilote tout contrôleur organique ou synthétique, embarqué ou lié à distance. Tous peuvent remporter une Coupe et la Couronne.",
		"telemetry": "BUDGET       LIMITÉ\nPLACE        10 / 10\nDEVISE       AUCUNE FORME UNIQUE",
	},
	{
		"id": "mara_vex",
		"title": "MARA VEX // DOUBLE CHAMPIONNE",
		"epoch": "MERIDIAN APEX // VOITURE 01",
		"subtitle": "La rivale que trois galaxies regardent",
		"description": "Vex pilote avec une précision brutale et transforme chaque contact en avantage. Elle veut gagner assez nettement pour démontrer qu’une technologie unique vaut mieux qu’une grille libre.",
		"protocol": "RIVALE PRINCIPALE",
		"protocol_description": "Elle défend tôt, attaque tard et conserve ses systèmes offensifs pour les derniers secteurs.",
		"telemetry": "COURONNES     2\nTEMPÉRAMENT   AGRESSIF\nOBJECTIF      TROISIÈME TITRE",
	},
	{
		"id": "grid_ten",
		"title": "LA GRILLE DES DIX",
		"epoch": "ROSTER OFFICIEL // SAISON 03",
		"subtitle": "Neuf rivaux et votre place",
		"description": "Vex et Brakk défendent Meridian Apex. Iris et Tao courent pour Argon Vector. K-17 et Rook représentent Free Relay. Nyx et Sable-9 sortent d’Umbra Lab. Echo Vale reste indépendant. Le dixième siège appartient au Hangar 08.",
		"protocol": "PROFILS DE COURSE",
		"protocol_description": "Chaque pilote possède une origine, une équipe, une ligne préférée et un comportement tactique identifiable.",
		"telemetry": "PILOTES      10\nÉCURIES      6\nINDÉPENDANTS 2",
	},
	{
		"id": "season_three",
		"title": "SAISON 03 // LA COURONNE LIBRE",
		"epoch": "TRANSMISSION EN DIRECT",
		"subtitle": "La saison où la grille choisira son avenir",
		"description": "La tournée commence à la Fonderie Néon, traverse Vermillon, Khepri, Morrigan, Elysia, Stratos et Néréide, puis rejoint Circuit Zero sur la Caldeira IX.",
		"protocol": "PRENEZ LA GRILLE",
		"protocol_description": "Choisissez un cadre, bâtissez votre configuration et faites de votre style une signature reconnue dans trois galaxies.",
		"telemetry": "MANCHE       01 / 08\nRIVALE       MARA VEX\nCOURONNE     EN JEU",
	},
]


static func count() -> int:
	return ENTRIES.size()+Traits.FIELD_NOTES.size()


static func get_all() -> Array[Dictionary]:
	var entries := ENTRIES.duplicate(true)
	var names := division_names()
	for entry: Dictionary in entries:
		if String(entry.get("id", "")) == "five_divisions":
			entry["description"] = "%s classent les affinités de modules et les compatibilités d’atelier. Chaque cadre conserve sa catégorie. Seuls une grille Open ou le Grand Open permettent de les mélanger." % _french_list(names)
			entry["telemetry"] = "DIVISIONS       %d\nARCHITECTURES   10\nCONFIGURATIONS  500" % names.size()
	for i in Traits.FIELD_NOTES.size():
		var licence := i+6
		var pair := String(Gear.CHOICES.pilot[licence]).split(" · ")
		var group := String(Traits.GROUP[1 if licence<12 else 2])
		var spec: Array = Traits.IDENTITY[licence]
		var phases: Array = Traits.SEQUENCE[i]
		entries.append({
			"id":"licence_%d"%licence, "licence":licence,
			"title":pair[0].to_upper(),
			"epoch":"ESPÈCES   /   "+group,
			"subtitle":"%s    /    %s"%[pair[1].to_upper(),spec[0]],
			"description":Traits.FIELD_NOTES[i],
			"protocol":spec[1], "protocol_description":spec[2],
			"telemetry":"01    %s\n02    %s\nESSAI LIBRE    /    PILOTES    /    %s"%[phases[0],phases[1],group],
		})
	return entries


static func division_names() -> Array[String]:
	var names: Array[String] = []
	for division: Dictionary in GameDatabase.DIVISIONS:
		names.append(String(division.get("name", "")))
	return names


static func _french_list(values: Array[String]) -> String:
	if values.is_empty():
		return ""
	if values.size() == 1:
		return values[0]
	return ", ".join(PackedStringArray(values.slice(0, values.size() - 1))) + " et " + values[-1]
