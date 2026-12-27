extends RefCounted
## Charts are shared between the map, the simulation, and scenery. Coordinates
## are metres (east, south). The index lists select gates, never a rail to ride.

const LIMIT := 960.0
const RELAY_RANGE := 48.0
# Permanent launch rings. Each also replaces one or more sprint capacitors.
# Only solo exploration records distances. Goals are in whole metres.
const SPRING := 17.0
const CANOPY_PAINT := "#97DA3A"
const HALO_PAINT := "#C1B5FF"
const NECTAR_PAINT := "#FFC751"
const COBALT_PAINT := "#3350CE"
const SKY_PAINT := "#FF4774"
const SKYWAYS := {
	"kharis": [
		["kh_crown",6,18,302,"Aile du four"],
		["kh_forge",1,-18,245,"Escalier de sel"],
		["kh_solar",4,18,222,"Ligne du zénith"],
		["kh_vein",3,-18,302,"Passage des verriers"],
	],
	"nacre": [
		["na_isles",5,18,285,"Lame de fond"],
		["na_reef",11,-18,302,"Courant d’altitude"],
		["na_rise",9,-18,302,"Les Embruns"],
		["na_surge",7,-18,302,"Échine du récif"],
	],
	"vesper": [
		["ve_convoy",4,-18,302,"Le Dégel"],
		["ve_fault",9,-18,302,"Voûte polaire"],
		["ve_halo",13,-18,302,"Aurore boréale"],
		["ve_night",2,-18,296,"Dérive blanche"],
	],
	"silex": [
		["si_ember",8,-18,302,"Le Convoyeur"],
		["si_glass",2,18,302,"Chenal des braises"],
		["si_port",3,-18,302,"Rampe du dock"],
		["si_vault",9,-18,296,"Forge aérienne"],
	],
	"oree": [
		["or_hive",11,-18,302,"L’Échelle d’ambre"],
		["or_rescue",14,18,292,"Pont des ruches"],
		["or_rise",13,-18,302,"Frondaison"],
		["or_seed",5,-18,302,"Couronne du levant"],
	],
	"ione": [
		["io_chord",7,18,302,"La Grande Anode"],
		["io_flash",6,18,302,"Arc d’orage"],
		["io_rift",9,18,302,"Le Diapason"],
		["io_zero",13,-18,302,"Ruban des salines"],
	],
}

const GLIDE_PAINT := "#DD65FF"
const FLIGHTS := {
	"kharis": [
		[Vector2(-645,588),"Porte du couchant",54],
		[Vector2(-236,-657),"Arc des dunes",61],
		[Vector2(-480,85),"Vallée rouge",65],
		[Vector2(169,-595),"Cratère de Sol",57],
		[Vector2(299,499),"Onde de chaleur",71],
		[Vector2(824,13),"Cadran brisé",63],
	],
	"nacre": [
		[Vector2(-466,-474),"Vol de l’écume",55],
		[Vector2(648,529),"Chute libre",62],
		[Vector2(-219,-185),"Récif central",68],
		[Vector2(261,232),"Grande vague",70],
		[Vector2(687,-322),"Jardins du zénith",73],
		[Vector2(-571,443),"Saut du lagon",60],
	],
	"vesper": [
		[Vector2(-240,-326),"Lueur boréale",55],
		[Vector2(253,-788),"Train de nuit",63],
		[Vector2(-101,641),"Source blanche",72],
		[Vector2(666,-56),"Fracture",65],
		[Vector2(-167,28),"Lune de gel",74],
		[Vector2(-523,855),"Dôme bleu",60],
	],
	"silex": [
		[Vector2(288,677),"Ascenseur 03",58],
		[Vector2(293,-494),"Vitrier",66],
		[Vector2(-529,-455),"Roche fendue",69],
		[Vector2(519,280),"Sortie de cale",72],
		[Vector2(-203,-206),"Charbon ardent",73],
		[Vector2(-558,156),"Gueule du four",66],
	],
	"oree": [
		[Vector2(-169,-66),"Le Pistil",59],
		[Vector2(-678,-806),"La Luciole",62],
		[Vector2(571,552),"Soleil levant",69],
		[Vector2(538,-659),"Piste des aigles",67],
		[Vector2(-781,639),"Cocon du soir",70],
		[Vector2(-217,586),"Coquille d’or",72],
	],
	"ione": [
		[Vector2(-557,61),"Anode libre",61],
		[Vector2(452,-664),"La Septième Note",65],
		[Vector2(358,229),"La Voile bleue",68],
		[Vector2(-605,-675),"Banc d’essai",71],
		[Vector2(-204,682),"Chœur des sels",69],
		[Vector2(-91,-140),"Cœur de la faille",73],
	],
}

static func marks(zone: String, records: Dictionary) -> int:
	var total := 0
	for i in Array(FLIGHTS[zone]).size():
		if records.get(str(i),0) >= FLIGHTS[zone][i][2]:
			total += 1
	return total


static func flight_key(zone: String, point: Vector2) -> int:
	for i in Array(FLIGHTS[zone]).size():
		if point.distance_squared_to(FLIGHTS[zone][i][0])<0.7:
			return i
	return -1


const WORLDS := {
	"kharis": {
		"name": "Kharis", "region": "BASSIN DES HÉLIOSTATS", "accent": "#FFC16A",
		"sky": "#3787AF", "fog": "#F9B47D", "key": "#FFDBA8",
		"climate": "dunes", "seed": 1913, "horizon": 0.807,
		"ground": "SABLE", "surface": "Grès rapide  /  sable meuble",
		"intro": "Les miroirs se sont tus à la chute du collecteur. Les convoyeurs ont ouvert leurs propres pistes entre les piles de grès.",
		"beacon": "Aube solaire", "paint": "#FFAB4B",
		"nodes": [
			Vector2(-749,-643),Vector2(-385,-776),Vector2(-45,-661),Vector2(422,-758),Vector2(779,-535),
			Vector2(-798,-262),Vector2(-503,-386),Vector2(61,-314),Vector2(398,-292),Vector2(716,-143),
			Vector2(-691,66),Vector2(-349,-89),Vector2(-21,60),Vector2(363,32),Vector2(808,203),
			Vector2(-771,454),Vector2(-469,303),Vector2(76,391),Vector2(395,284),Vector2(625,525),
			Vector2(-633,771),Vector2(-295,699),Vector2(-42,790),Vector2(402,725),Vector2(791,786),
		],
		"sites": [
			[Vector2(-611,-542),"La Nef brûlée","Les cellules de ce transport ont alimenté la première course clandestine."],
			[Vector2(202,-827),"Miroir 04","Une poignée de verre ici permettait de cuire la roche à dix kilomètres."],
			[Vector2(817,-332),"L’Ancrage","Sous ce massif, la dernière attache du grand anneau tient encore."],
			[Vector2(-782,245),"Le Puits des voix","Les mécanos y captaient les radios des pilotes disparus."],
			[Vector2(216,220),"Four solaire","La Ligue a scellé le four. Les équipes viennent toujours y tremper les patins."],
			[Vector2(192,845),"Camp de Sel","Les convoyeurs ont tracé la première grille au pied des salines."],
		],
	},
	"nacre": {
		"name": "Nacre", "region": "DELTA DES GÉANTES", "accent": "#59FFDC",
		"sky": "#3A9DB8", "fog": "#A9E3D8", "key": "#FFF6CA",
		"climate": "canopy", "seed": 5191, "horizon": 0.733,
		"ground": "GUÉ", "surface": "Bancs de corail  /  chenaux de marée",
		"intro": "À marée basse, les jardins de corail deviennent un passage entre les turbines. Les pilotes du delta lisent le courant à la couleur de l’eau.",
		"beacon": "Écume vive", "paint": "#39E7BA",
		"nodes": [
			Vector2(-685,-802),Vector2(-335,-639),Vector2(85,-778),Vector2(274,-661),Vector2(746,-747),
			Vector2(-782,-393),Vector2(-461,-263),Vector2(-31,-446),Vector2(428,-358),Vector2(641,-214),
			Vector2(-796,-48),Vector2(-420,143),Vector2(-83,30),Vector2(290,-70),Vector2(815,87),
			Vector2(-666,371),Vector2(-243,363),Vector2(60,459),Vector2(462,368),Vector2(803,489),
			Vector2(-805,686),Vector2(-422,814),Vector2(-83,754),Vector2(356,669),Vector2(689,771),
		],
		"sites": [
			[Vector2(-490,-816),"Écloserie","Les premiers récifs de Nacre ont poussé sur la coque d’un cargo."],
			[Vector2(532,-594),"Les Trois Sœurs","Les pales chantaient si fort qu’il fallait couper les moteurs pour s’entendre."],
			[Vector2(-850,182),"Balcon des pluies","Ici, l’eau douce tombe des nuages suspendus par les digues orbitales."],
			[Vector2(97,-206),"Maison flottante","Une équipe de plongeurs s’y entraîne avec des réacteurs étanches."],
			[Vector2(825,680),"La Nurserie","Les racines filtrent le carburant laissé par les premiers vols."],
			[Vector2(-285,579),"Jetée de Nym","Sous les algues dorment encore les trois derniers départs de la saison zéro."],
		],
	},
	"vesper": {
		"name": "Vesper", "region": "MER DE MINUIT", "accent": "#93CEFF",
		"sky": "#132E60", "fog": "#7DABD4", "key": "#D6ECFF",
		"climate": "glacier", "seed": 8153, "horizon": 0.767,
		"ground": "GLACE", "surface": "Givre porteur  /  glace vive",
		"intro": "Le lac a englouti la ligne de fret. À chaque aurore, les anciennes balises se rallument et les équipes tentent la traversée.",
		"beacon": "Nuit boréale", "paint": "#9793FF",
		"nodes": [
			Vector2(-791,-702),Vector2(-448,-721),Vector2(-20,-810),Vector2(449,-598),Vector2(773,-761),
			Vector2(-711,-437),Vector2(-346,-489),Vector2(-54,-268),Vector2(350,-421),Vector2(721,-345),
			Vector2(-685,75),Vector2(-424,-33),Vector2(96,-65),Vector2(448,142),Vector2(799,81),
			Vector2(-789,321),Vector2(-311,266),Vector2(-45,371),Vector2(318,337),Vector2(696,421),
			Vector2(-708,756),Vector2(-317,814),Vector2(51,643),Vector2(463,789),Vector2(773,694),
		],
		"sites": [
			[Vector2(-851,-126),"Écluse boréale","Ce sas sépare les eaux lourdes des filons d’oxygène liquide."],
			[Vector2(-156,-581),"Train fantôme","Le dernier convoi émet encore son numéro de quai sous cent mètres de glace."],
			[Vector2(626,-838),"Tour de veille","De nuit, on peut lire les orages de la géante dans le reflet du lac."],
			[Vector2(861,289),"Fournaise","Les cheminées réchauffent les refuges des équipes de secours."],
			[Vector2(209,758),"Lame du sud","La banquise a soulevé cette crête pendant la qualification de Senn."],
			[Vector2(-620,579),"Observatoire","Ses antennes mesurent l’onde que laisse chaque pilote sur le lac."],
		],
	},
	"silex": {
		"name": "Silex", "region": "PORT DES CENDRES", "accent": "#FF936A",
		"sky": "#583355", "fog": "#BD7387", "key": "#FFD6AE",
		"climate": "caldera", "seed": 87671, "horizon": 0.75,
		"ground": "CENDRES", "surface": "Basalte vif  /  cendres instables",
		"intro": "Le port tourne au ralenti entre deux éruptions. Les pilotes de remorqueurs parient leur paie sur les pistes de refroidissement.",
		"beacon": "Émail de braise", "paint": "#FA573D",
		"nodes": [
			Vector2(-773,-760),Vector2(-395,-665),Vector2(-52,-793),Vector2(399,-735),Vector2(771,-812),
			Vector2(-693,-431),Vector2(-499,-207),Vector2(58,-376),Vector2(321,-305),Vector2(765,-459),
			Vector2(-826,-7),Vector2(-319,83),Vector2(-56,-46),Vector2(387,40),Vector2(727,-26),
			Vector2(-658,330),Vector2(-429,500),Vector2(-38,292),Vector2(288,462),Vector2(813,274),
			Vector2(-813,742),Vector2(-412,776),Vector2(93,709),Vector2(458,777),Vector2(714,623),
		],
		"sites": [
			[Vector2(-790,-572),"Porte d’obsidienne","Ici, les pilotes du port ont coupé les scellés pour évacuer trois mille mineurs."],
			[Vector2(-176,-547),"Le Funiculaire","Le premier ascenseur a tenu trente jours. Son câble vit encore dans les châssis de remorqueurs."],
			[Vector2(781,-640),"La Jetée rouge","Les équipages éteignent leurs feux pour laisser les dragues lire les braises."],
			[Vector2(247,223),"Le Four à verre","Le commissaire a gravé les noms de l’équipe disparue dans chaque dalle du four."],
			[Vector2(874,503),"Évent 12","La tour de contrôle guette le jour où la pression suffira pour relancer le port."],
			[Vector2(-560,712),"Quai des retours","Les mécanos gardent un réacteur chaud pour le dernier convoi de nuit."],
		],
	},
	"oree": {
		"name": "Orée", "region": "LA FORÊT DES SEMENCES", "accent": "#FFC353",
		"sky": "#2B6D75", "fog": "#E3BE74", "key": "#FFE1A8",
		"climate": "canopy", "seed": 448052, "horizon": 0.808,
		"ground": "FEUILLES", "surface": "Racines sèches  /  feuilles glissantes",
		"intro": "Les nacelles chargées de semences glissent entre les cimes. À la tombée du jour, les habitants ferment les serres et ouvrent les paris sous les arbres.",
		"beacon": "Résine solaire", "paint": "#E19326",
		"nodes": [
			Vector2(-830,-674),Vector2(-477,-811),Vector2(-139,-657),Vector2(354,-779),Vector2(757,-684),
			Vector2(-657,-412),Vector2(-380,-300),Vector2(48,-487),Vector2(460,-235),Vector2(828,-340),
			Vector2(-809,94),Vector2(-506,-28),Vector2(138,7),Vector2(306,170),Vector2(727,134),
			Vector2(-785,462),Vector2(-224,303),Vector2(15,460),Vector2(413,474),Vector2(836,340),
			Vector2(-666,773),Vector2(-478,619),Vector2(-34,802),Vector2(314,757),Vector2(643,712),
		],
		"sites": [
			[Vector2(-764,-161),"La Graine-mère","Trois archivistes gardent la dernière graine de la forêt où sont nés les douze ouvreurs."],
			[Vector2(-252,-831),"Gare des cimes","Chaque nacelle emporte un jeune arbre et douze fioles d’eau fraîche."],
			[Vector2(692,-485),"Le Solarium","La lumière entre par le chapeau des champignons et ressort sous la serre en plein hiver."],
			[Vector2(613,475),"Perchoir du midi","Les rayons des six miroirs ont fait fondre la peinture des anciens bolides."],
			[Vector2(-315,560),"Le Berceau","Un vieux bi-réacteur dort dans les fougères. Ses deux prises d’air sont devenues des ruches."],
			[Vector2(8,176),"Salle des lanternes","Une lanterne par équipage et un espace vide au centre pour la graine suivante."],
		],
	},
	"ione": {
		"name": "Ione", "region": "LES SALINES DE L’ORAGE", "accent": "#BD9BFF",
		"sky": "#403773", "fog": "#A098DB", "key": "#D7D9FF",
		"climate": "tempest", "seed": 296403, "horizon": 0.723,
		"ground": "SAUMURE", "surface": "Sel vitrifié  /  saumure conductrice",
		"intro": "La foudre résonne dans les collecteurs d’un anneau brisé. Les écuries misent tout sur une fenêtre d’accalmie pour traverser les salines.",
		"beacon": "Améthyste d’Ione", "paint": "#8769DF",
		"nodes": [
			Vector2(-709,-842),Vector2(-418,-612),Vector2(-112,-753),Vector2(181,-684),Vector2(674,-821),
			Vector2(-810,-301),Vector2(-422,-387),Vector2(-13,-284),Vector2(385,-496),Vector2(811,-257),
			Vector2(-702,34),Vector2(-242,-79),Vector2(34,163),Vector2(312,-5),Vector2(665,107),
			Vector2(-752,346),Vector2(-364,468),Vector2(100,405),Vector2(489,343),Vector2(769,478),
			Vector2(-665,789),Vector2(-365,668),Vector2(-88,795),Vector2(317,707),Vector2(708,801),
		],
		"sites": [
			[Vector2(-632,578),"Le Diapason","Un éclat de l’anneau flotte au-dessus des deux bras du collecteur."],
			[Vector2(-666,-541),"Station d’écoute","Les techniciens tendent l’oreille au ras du sel depuis le pont de leur barge."],
			[Vector2(103,-80),"Le Bassin des voiles","Les voiles bleues remontent avec l’orage. Leurs reflets ont longtemps servi de phares."],
			[Vector2(556,-627),"La Chambre des bobines","Un seul tour du courant dans la bobine alimente une journée de qualifications."],
			[Vector2(861,272),"Crête du fanion","Le vainqueur de chaque finale doit grimper à pied planter son fanion dans le verre noir."],
			[Vector2(252,562),"L’Orgue des marées","Les tribunes sont désertes. Les tuyaux de l’orgue jouent dès qu’une grille se forme au loin."],
		],
	},
}

# Original dispatches, indexed by the relay in each zone. Taken together
# they reveal why the old freight beacons still carry a race signal.
const TRANSMISSIONS := {
	"kharis": [
		["SENN    /    Ferrailleuse","J’ai sorti trois cellules intactes de la nef. Une pour le camp, une pour la pompe. Avec la troisième, on a parié qu’on pouvait rallier les portes du nord avant le coucher du soleil."],
		["SOL    /    Technicien","J’ai mis une lame de verre dans le faisceau. Elle a fondu avant de toucher le sol. Quand l’ombre du miroir pivote vers les stands, même les parieurs se mettent à couvert."],
		["LYS    /    Arrimeuse","L’anneau est tombé en pleine nuit. On a compté les maillons depuis la passerelle. Il en manquait un. Quiconque le remonte a de quoi se payer trois saisons de Ligue."],
		["K-17    /    Navigation","Douze identifiants de pilotes disparus. Une balise au fond du puits répète leur dernier virage. J’ai reconnu le bruit des pompes de Nacre sur la même fréquence."],
		["RHUN    /    Mécano","Deux secondes sous le collecteur, puis le bain de sel. Si la lame chante, je la fixe au patin. Si elle reste muette, tu la retrouves dans la coque d’un rival."],
		["MAÏ    /    Commissaire","Le camp refusait de payer la licence. Au premier départ, on a branché les feux sur la ligne de fret. Les pilotes de quatre mondes ont reçu le signal."],
	],
	"nacre": [
		["NYM    /    Biologiste","La première pousse s’est accrochée au numéro de course du cargo. Aujourd’hui, je mesure le récif à chaque marée. Il a gagné une longueur de Pod en deux ans."],
		["TAAL    /    Mécano","Coupe les turbines une à une. La troisième tourne encore. Le courant rentre par le nord et ressort sous la petite arche. C’est là que je tenterais le dépassement."],
		["LOU    /    Pilote","La pluie tombe par bandes. J’ai suivi la trouée entre deux rideaux jusqu’à la jetée. Le journal de bord me donnait une seconde d’avance. Je croyais avoir gagné."],
		["IRI    /    Plongeuse","À trente mètres, le réacteur a démarré tout seul. Quatre pressions courtes, une longue. Le même code que les feux de départ de Kharis."],
		["NYM    /    Biologiste","Une seule fuite colore les racines pour trois saisons. On a promis au Conseil de rentrer chaque engin au stand. Même le dernier. Surtout le dernier."],
		["LOU    /    Pilote","En soulevant les algues, j’ai trouvé une plaque d’arrivée. La gravure citait un train de Vesper. Un train avait franchi la ligne avant moi."],
	],
	"vesper": [
		["YEN    /    Éclusier","Quand les deux portes se sont ouvertes, un mur d’eau a figé le convoi sur ses rails. On a coupé l’alimentation. La lampe du dernier wagon est restée allumée."],
		["K-17    /    Navigation","Le compteur du train progresse d’un mètre à chaque franchissement de balise, sur les quatre mondes. Quelqu’un essaie de ramener les wagons à quai."],
		["SENN    /    Pilote","La géante fait une tache blanche sur le lac juste avant l’orage. J’aligne mon aile avec le phare. Les autres cherchent encore la ligne dans les éclairs."],
		["MIRA    /    Secouriste","Un pilote a laissé son transpondeur sur le poêle pour le sécher. À six heures, une voix du port de Silex lui demandait de confirmer la livraison."],
		["SENN    /    Pilote","Au passage du chrono, la glace s’est dressée sur ma droite. J’ai glissé jusqu’au filet avec une lame en moins. Ils ont gardé ma trace pour dessiner la ligne suivante."],
		["YEN    /    Éclusier","Chaque signal validé allume une antenne. Ce soir elles pointent toutes vers Silex. Je me demande si, de là-bas, ils voient la même chose."],
	],
	"silex": [
		["MARA    /    Archives","La Ligue a suspendu les ouvreurs qui avaient brisé la porte. Au départ suivant, trois mille mineurs ont porté leurs couleurs jusque dans la tribune officielle."],
		["TAC    /    Câblier","Notre premier câble a traversé l’orbite au fond d’une soute. J’ai reconnu le poinçon de Kharis sur la dernière attache. Le maillon manquant est ici."],
		["RHUN    /    Mécano","Pendant la relève, on laisse les feux éteints. Les pilotes prennent la brillance du minerai pour des balises. La première année, trois d’entre eux ont fini sur ma barge."],
		["MAÏ    /    Commissaire","Les douze noms sont dans le verre. Ils couraient sous pavillon civil. Leur dernière course a transporté l’oxygène des mines jusqu’au convoi de Vesper."],
		["TAC    /    Câblier","La pression monte à chaque passage. Le réseau de balises recharge encore la vanne du port. Quelqu’un a transformé une course clandestine en protocole de secours."],
		["K-17    /    Navigation","Le quai a enfin répondu. Les pilotes se relaient depuis des années pour finir le trajet des douze. Tant que les feux s’allument, personne n’est laissé sur la grille."],
	],
	"oree": [
		["INÂ    /    Arboriste","Un pilote de Silex m’a laissé sa médaille. Elle sentait la sève. Dans le joint du fermoir, j’ai trouvé cette graine. Elle était encore tiède."],
		["TAC    /    Câblier","Tire deux fois sur la poignée si tu veux descendre. Trois fois, la gare bloque la ligne et tu dois payer une tournée à tout l’équipage."],
		["INÂ    /    Arboriste","On nous a dit que ça prendrait deux siècles. Ce matin, le premier germe a fendu la coque. Je veux que le pilote qui l’a trouvée voie ça."],
		["MARA    /    Archives","Sur les photos de la première course, les machines sont blanches à l’arrivée. J’ai retrouvé le numéro d’Inâ gravé sous un aileron. Elle a fini troisième."],
		["INÂ    /    Arboriste","Dernier virage, je coupe trop tôt. Un arbre me cueille. Les ouvriers ont tout laissé en place quand ils ont vu les premières abeilles sortir du moteur."],
		["K-17    /    Navigation","Le réseau des douze se rallume à chaque floraison. Un signal part pour les salines d’Ione. Quelqu’un y attend encore le départ de la finale."],
	],
	"ione": [
		["NÎL    /    Accordeur","La nuit de la rupture, on a entendu douze notes. J’en ai enregistré onze. La dernière est trop basse pour mes micros. Essaie sous la surface."],
		["RHUN    /    Mécano","Si tu coupes les turbines au point mort, la coque chante. Nîl m’a prêté un capteur. Sa douzième note fait exactement le poids d’un démarreur."],
		["MAÏ    /    Commissaire","J’ai arrêté le trafic la nuit de l’éclosion. Douze pilotes ont fait demi-tour et ont éclairé les petits avec leurs feux de position. Ils ont fini à l’aube."],
		["NÎL    /    Accordeur","La note est là. Elle descend dans la bobine puis remonte jusqu’au mât. Si tu rejoins la crête avant moi, garde un œil sur le fanion."],
		["MARA    /    Archives","Douze noms figurent sur l’envers du premier fanion. En dessous il y a une marque de sève. Même ici, la forêt a laissé sa trace."],
		["K-17    /    Navigation","J’ai accordé le relais d’Orée sur la note du démarreur. Écoute. C’est le public du premier départ. Les douze ont gardé une place pour nous."],
	],
}

const ROUTES := {
	"kh_solar": ["kharis","Sillage solaire","Traverse le bassin et file plein est sous le collecteur.",1,[20,15,10,5,0,1,2,8,9,14,19]],
	"kh_vein": ["kharis","Veine d’ocre","Remonte le champ de miroirs par la faille centrale.",2,[24,23,17,16,11,7,3,4,9,13,12,10]],
	"kh_forge": ["kharis","Les Forges du vent","Coupe deux fois le lit du fleuve. Garde assez de poussée pour la montée.",3,[1,6,11,16,21,22,18,13,8,7,12,17,23,24]],
	"kh_crown": ["kharis","Couronne brisée","Rase les corniches, plonge au centre et ressors par les salines.",4,[14,9,4,3,7,11,5,10,16,17,18,19,23,22,21,15,6,2]],
	"na_rise": ["nacre","Marée d’or","Suis les récifs jusqu’aux grandes pales du nord.",1,[21,16,11,6,1,2,3,8,13,18,24]],
	"na_isles": ["nacre","Jardins suspendus","Premier gué sous la marée. Vise la digue or à gauche si le chenal monte.",2,[4,9,14,19,23,22,16,10,5,6,12,13,8]],
	"na_surge": ["nacre","Contre-courant","À la deuxième balise, choisis le gué à marée basse ou la digue or à gauche.",3,[20,15,16,17,13,9,8,7,11,10,0,1,6,12,18,19]],
	"na_reef": ["nacre","La Grande Écluse","La traversée des trois chenaux se termine par un sprint vers les chutes.",4,[0,5,10,11,12,8,3,4,14,18,17,21,20,16,7,2,9,19,24]],
	"ve_night": ["vesper","Ligne de nuit","Vise les lumières de fret sur la glace du lac.",1,[22,17,12,7,6,5,0,1,2,3,9,14]],
	"ve_fault": ["vesper","Faille bleue","Aborde la dorsale en biais pour conserver ta vitesse.",2,[19,18,12,11,10,15,20,21,17,13,8,3,4]],
	"ve_halo": ["vesper","Feux polaires","Alterne glace vive et bancs de neige sous les aurores.",3,[5,6,7,8,9,13,17,16,11,1,2,12,18,23,24]],
	"ve_convoy": ["vesper","Dernier convoi","Une grande diagonale, deux épingles et l’ancienne gare pour seule issue.",4,[4,8,12,16,15,10,11,6,2,3,9,14,13,18,22,21,20,17,19]],
	"si_port": ["silex","Les Remorqueurs","Longe les portiques, puis bifurque entre les deux quais du nord.",1,[23,22,17,13,14,9,4,3,7,6,5]],
	"si_glass": ["silex","Verre noir","Suis la courbe des fours et coupe par les coulées refroidies.",2,[10,6,1,2,8,13,18,24,23,17,11,15,20]],
	"si_vault": ["silex","Le Puits orbital","Passe sous la ligne d’ascension avant de plonger dans la rade.",3,[0,5,10,15,16,12,7,2,3,9,14,19,18,22,21,11]],
	"si_ember": ["silex","Dernière éruption","Descends jusqu’aux fourneaux puis reviens par le versant des cendres.",4,[4,9,8,3,2,7,11,15,21,22,12,13,19,24,23,18,17,16,6,0]],
	# Rush lists one shortest order for the map distance. The four middle
	# points can be visited in any of the 24 orders. No shared finish line
	# is eligible before the last signal is registered.
	"kh_rush": ["kharis","Ruée des miroirs","Choisissez l’ordre des quatre signaux. Le dernier ouvre l’arrivée à l’ouest.",3,[6,12,17,11,0,5]],
	"na_rush": ["nacre","Ruée du delta","Reliez les îles dans l’ordre de votre choix. Le dernier signal ouvre le quai sud.",3,[12,8,9,13,15,17]],
	"ve_rush": ["vesper","Ruée polaire","Quatre signaux dans l’ordre de votre choix. Les reflets du lac masquent les écarts.",3,[18,21,17,13,3,8]],
	"si_rush": ["silex","Ruée du port","Prenez les signaux dans l’ordre de votre choix puis regagnez la marge du port.",3,[18,14,13,17,11,16]],
	"or_seed": ["oree","Pollen d’or","Suis les nacelles vers le levant, puis coupe à travers les clairières.",1,[0,1,7,8,14,24,23,17,16,11,10]],
	"or_hive": ["oree","La Course des ruches","Frôle les racines à l’ouest avant de plonger sous les ruches.",2,[20,15,10,5,6,12,17,18,19,14,8,3,2,1]],
	"or_rise": ["oree","L’Ascension verte","Quitte les hautes futaies et repars à contre-pente entre les troncs.",3,[4,3,7,12,13,14,9,8,6,5,10,11,16,22,23,24,19]],
	"or_rescue": ["oree","Le Dernier Convoi","Ouvre les quatre cantons avant le départ de la dernière nacelle.",4,[15,21,22,17,13,14,19,24,18,12,7,2,6,5,1,3,4,9,8,16,20]],
	"or_rush": ["oree","Ruée des semences","Butine les quatre signaux dans l’ordre de ton choix, puis rejoins la serre.",3,[19,1,5,6,12,13]],
	"io_flash": ["ione","L’Éclair blanc","Traverse les salines en diagonale avant le retour de la décharge.",1,[20,15,11,7,8,4,9,14,18,23,22]],
	"io_rift": ["ione","Faille d’obsidienne","Faufile-toi entre les lames d’obsidienne et plonge vers l’ouest.",2,[24,18,13,8,7,2,1,0,5,11,12,17,16,15]],
	"io_chord": ["ione","Accord de foudre","Descends par le chapelet de bassins. Garde du boost pour le retour.",3,[9,4,3,13,12,16,20,22,23,19,14,7,6,10,5,0]],
	"io_zero": ["ione","Silence de l’anneau","Rase le miroir central, vise les crêtes nord et reviens par la haute saline.",4,[6,5,10,11,7,13,8,3,2,1,15,16,12,14,19,24,23,17,22,21,20]],
	"io_rush": ["ione","Ruée électrique","Relie librement les quatre collecteurs puis coupe le faisceau final.",3,[4,17,22,21,12,8]],
	"kh_delta": ["kharis","Les Deux Soleils","À la sortie de chaque fourche, surveille les ombres de la falaise.",3,[2,1,Vector2(-763,-650),5,10,Vector2(-463,164),21,23,Vector2(826,230),9,4]],
	"na_delta": ["nacre","La Passe des jumeaux","Traverse les miroirs du lagon ou va chercher le courant sur la rive.",3,[19,18,Vector2(230,18),8,2,Vector2(-31,-362),6,11,Vector2(-484,516),22,23]],
	"ve_delta": ["vesper","Relève de nuit","Sous les rails, on ne voit les autres pilotes qu’au dernier moment.",3,[9,18,Vector2(-242,430),20,15,Vector2(-878,-10),5,6,Vector2(-44,-772),3,4]],
	"si_delta": ["silex","Les Bouches de feu","Contourne les évents à pleine charge ou serre les rochers pour garder la tête.",3,[8,2,Vector2(-425,-138),10,15,Vector2(-333,782),22,23,Vector2(412,387),14,4]],
	"or_delta": ["oree","Le Chant des essaims","Suis les racines ou longe la clairière pour revenir sous la canopée.",3,[24,18,Vector2(708,133),8,2,Vector2(-182,-231),10,15,Vector2(-528,298),17,23]],
	"io_delta": ["ione","La Ligne de partage","Reste dans le sel ou recharge sous les antennes à l’approche du dernier virage.",3,[2,7,Vector2(-509,-332),10,15,Vector2(-54,341),23,14,Vector2(612,-234),3,4]],
}


# Reserved induction rings on common sections of the six Deltas.
# They are the same six physical rings as in exploration on that world.
const DELTA_JUMPS := {
	"kh_delta":Vector2i(1,1),"na_delta":Vector2i(1,1),"ve_delta":Vector2i(1,3),
	"si_delta":Vector2i(7,0),"or_delta":Vector2i(1,2),"io_delta":Vector2i(10,1),
}


# Both lanes lead to the same checkpoint number. The direct line is
# canonical for race distance. The gold gate refills the capacitor.
const FORKS := {
	"kh_delta": {2:Vector2(-402,-348),5:Vector2(-707,440),8:Vector2(348,58)},
	"na_delta": {2:Vector2(741,-20),5:Vector2(-354,-703),8:Vector2(-62,210)},
	"ve_delta": {2:Vector2(-278,810),5:Vector2(-569,-39),8:Vector2(-42,-245)},
	"si_delta": {2:Vector2(-744,-452),5:Vector2(-30,341),8:Vector2(795,526)},
	"or_delta": {2:Vector2(150,80),5:Vector2(-574,-580),8:Vector2(-384,659)},
	"io_delta": {2:Vector2(-314,150),5:Vector2(-213,811),8:Vector2(291,-30)},
}


# A run is homologated for one chassis and one itinerary. The save slot
# stores the ID. The calendar and the class always come from this catalogue.
const RAIDS := {
	"pioneers": {"name":"La Première Traversée","paint":"#F9CA9C","prize":"Ambre pâle","routes":["kh_solar","na_rise","ve_night","si_port"],
		"intro":"Les éclaireurs de la Ligue vous confient le premier courrier entre les quatre ports.","class":"stock"},
	"smugglers": {"name":"La Poste clandestine","paint":"#CBFF42","prize":"Citron acide","routes":["na_isles","si_glass","kh_vein","ve_fault"],
		"intro":"Passez les douanes du delta et livrez les plans volés aux équipes du lac.","class":"tuned"},
	"breakers": {"name":"Les Brise-lames","paint":"#2067FF","prize":"Bleu abyssal","routes":["ve_halo","kh_forge","si_vault","na_surge"],
		"intro":"Ramenez les douze boîtes noires au delta en traversant les tempêtes de l’équateur.","class":"tuned"},
	"blackout": {"name":"Les Veilleurs","paint":"#B72448","prize":"Grenat éclipse","routes":["si_rush","ve_rush","na_rush","kh_rush"],
		"intro":"Les balises centrales se sont éteintes. Rallumez les quatre signaux par monde dans l’ordre de votre choix.","class":"tuned"},
	"meridian": {"name":"Le Méridien rouge","paint":"#BB86EA","prize":"Iris stellaire","routes":["kh_crown","na_reef","ve_convoy","si_ember"],
		"intro":"La flotte approche. Quatre longues étapes pour rendre aux convoyeurs leur corridor de fret.","class":"unlimited"},
	"pollination": {"name":"Le Vent des serres","paint":"#D9DB61","prize":"Lichen citron","routes":["or_seed","na_isles","io_flash","kh_solar"],
		"intro":"Ouvrez une route vers les semis du delta avant l’arrivée du pollen d’hiver.","class":"stock"},
	"shards": {"name":"Verre et sève","paint":"#7AE7C1","prize":"Menthe polaire","routes":["si_glass","io_rift","ve_halo","or_hive"],
		"intro":"Faites tailler les vitres des nouvelles serres dans la glace et l’obsidienne.","class":"tuned"},
	"resonance": {"name":"La Douzième Note","paint":"#E675AA","prize":"Rose opale","routes":["or_rise","kh_forge","na_surge","io_chord"],
		"intro":"Retrouvez la fréquence de l’anneau en passant par les forges et les lames du delta.","class":"tuned"},
	"wildfire": {"name":"Quatre ciels","paint":"#947FFA","prize":"Lilas boréal","routes":["io_rush","ve_rush","or_rush","si_rush"],
		"intro":"Rallumez seize relais sous quatre ciels. L’ordre de passage peut décider du titre.","class":"unlimited"},
	"roots": {"name":"Le Retour des douze","paint":"#F3D479","prize":"Or des cimes","routes":["ve_convoy","or_rescue","si_ember","io_zero"],
		"intro":"Escortez la graine au cœur de l’orage. La vieille tribune vous y attend.","class":"unlimited"},
	"twins": {"name":"De part et d’autre","paint":"#64E5B2","prize":"Menthe vive","routes":["kh_delta","na_isles","or_delta","ve_delta"],
		"intro":"Le convoi des jumelles s’est séparé. Prenez la voie de votre choix et retrouvez-les aux quais de Vesper.","class":"stock"},
	"divide": {"name":"Ligne de fracture","paint":"#D3915D","prize":"Cuivre solaire","routes":["na_delta","si_delta","ve_rush","io_delta"],
		"intro":"Les antennes d’Ione décrochent. Faites passer la dernière balise de rive en rive avant la coupure.","class":"unlimited"},
}


# Each dispatch has a depot, a list of mandatory transfer sites in
# order and a final delivery site. Only the optional seal has a deadline,
# or a handling constraint. Site IDs refer to the shared six relay pads.
# Regional freight. A cyclic relief survey shared by all three vessels.
# Pace is metres/second, link is the seconds to follow one vessel, spacing
# the distance along the curve. The clock starts on the first valid contact.
const ESCORT_PAINT := "#FF804E"
const PILOT_PAINT := "#55DBED"
const ESCORT_FEE := 650
const PILOT_FEE := 500
const FREIGHT := {
	"kharis": {
		"name":"Les héliographes", "cargo":"Panneaux solaires", "start":"kh_solar",
		"brief":"Les serres du sud ont perdu le soleil. Réglez les trois déflecteurs en passant dans le sillage de leurs porteurs.",
		"end":"À midi, une colonne de lumière traverse à nouveau le toit de la serre.",
		"pace":23, "link":4, "spacing":126, "goal":25,
		"line":[
			Vector2(-679,665),Vector2(-759,482),Vector2(-691,66),Vector2(-349,-89),
			Vector2(61,-314),Vector2(167,-518),Vector2(422,-758),Vector2(779,-535),
			Vector2(748,-333),Vector2(716,-143),Vector2(708,140),Vector2(625,525),
			Vector2(402,725),Vector2(-42,790),Vector2(-295,699),
		],
	},
	"nacre": {
		"name":"La grande soif", "cargo":"Eau filtrée", "start":"na_rise",
		"brief":"La marée salée a contaminé les citernes. Ouvrez les vannes des navires avant le prochain passage au récif.",
		"end":"Les pompes de la nurserie évacuent le dernier nuage de sel.",
		"pace":25, "link":5, "spacing":158, "goal":30,
		"line":[
			Vector2(-379,706),Vector2(-269,428),Vector2(126,295),Vector2(290,-70),
			Vector2(641,-214),Vector2(799,-324),Vector2(662,-578),Vector2(470,-656),
			Vector2(85,-778),Vector2(-335,-639),Vector2(-461,-263),Vector2(-420,143),
			Vector2(-666,371),Vector2(-550,788),
		],
	},
	"vesper": {
		"name":"Mémoires de glace", "cargo":"Glace profonde", "start":"ve_night",
		"brief":"La radio du lac s’est tue. Rétablissez le froid sur les trois carottes où dorment les voix des premiers convois.",
		"end":"Une voix d’enfant grésille dans la glace. Elle demande si la course a commencé.",
		"pace":26, "link":6, "spacing":171, "goal":34,
		"line":[
			Vector2(12,534),Vector2(-35,399),Vector2(635,97),Vector2(776,-118),
			Vector2(721,-345),Vector2(449,-598),Vector2(-20,-810),Vector2(-448,-721),
			Vector2(-791,-702),Vector2(-768,-254),Vector2(-789,321),Vector2(-708,756),
			Vector2(-317,814),Vector2(-205,615),
		],
	},
	"silex": {
		"name":"La dernière coulée", "cargo":"Minerai en fusion", "start":"si_port",
		"brief":"Chaque benne nourrit une fonderie différente. Recalez les bobines de sustentation sans toucher les parois.",
		"end":"Les ouvriers rallument trois fours et gravent votre numéro sur la première pièce.",
		"pace":27, "link":5, "spacing":197, "goal":32,
		"line":[
			Vector2(344,756),Vector2(122,714),Vector2(-38,292),Vector2(-319,83),
			Vector2(-685,-233),Vector2(-693,-431),Vector2(-395,-665),Vector2(-52,-793),
			Vector2(157,-777),Vector2(377,-464),Vector2(399,-122),Vector2(554,14),
			Vector2(813,274),Vector2(783,464),
		],
	},
	"oree": {
		"name":"Arche de pollen", "cargo":"Semences d’hiver", "start":"or_seed",
		"brief":"Un essaim a bouché les filtres des trois serres mobiles. Utilisez le souffle de votre réacteur pour les libérer.",
		"end":"Dans la serre de tête, une fleur qui n’avait pas éclos depuis cent ans ouvre ses pétales.",
		"pace":25, "link":6, "spacing":188, "goal":34,
		"line":[
			Vector2(-722,-716),Vector2(-505,-800),Vector2(-139,-657),Vector2(354,-779),
			Vector2(644,-689),Vector2(828,-340),Vector2(776,-123),Vector2(727,134),
			Vector2(413,474),Vector2(15,460),Vector2(-224,303),Vector2(-379,134),
			Vector2(-705,-66),
		],
	},
	"ione": {
		"name":"La voix de l’anneau", "cargo":"Bobines de Tesla", "start":"io_flash",
		"brief":"Trois inducteurs dérivent sous l’orage. Accordez leurs fréquences sans rompre la liaison avec la tête du convoi.",
		"end":"Une phrase passe sur les six fréquences de fret. « La porte est encore ouverte. »",
		"pace":28, "link":7, "spacing":215, "goal":39,
		"line":[
			Vector2(-687,675),Vector2(-745,382),Vector2(-702,34),Vector2(-242,-79),
			Vector2(-13,-284),Vector2(49,-471),Vector2(385,-496),Vector2(543,-292),
			Vector2(693,-177),Vector2(665,107),Vector2(769,478),Vector2(317,707),
			Vector2(-88,795),Vector2(-365,668),
		],
	},
}


static func escort_tally(times: Dictionary) -> Vector2i:
	var tally := Vector2i.ZERO
	for zone: String in FREIGHT:
		var score := int(times.get(zone,0))
		if score>0:
			tally.x += 1
			if score<=FREIGHT[zone].goal*1000:
				tally.y += 1
	return tally


const MAIL_PAINT := "#29C6A0"
const SEAL_PAINT := "#EAAC67"
const MAIL_FEE := 400
const SEAL_FEE := 350
const MAIL := {
	"kharis": [
		{"id":"dawn","name":"Avant le lever","client":"Mara","cargo":"Verre solaire","sites":[0,1,2],"seconds":58,
			"brief":"Les équipes du grand anneau attendent leurs visières. Fais tremper le verre au miroir avant de rejoindre l’ancrage.",
			"end":"Mara   /   On a remonté la visière de mon frère. Le sel avait conservé ses initiales."},
		{"id":"choir","name":"Les voix sous le sel","client":"Yen","cargo":"Bande fossile","sites":[3,4,5],"seconds":0,
			"brief":"Douze voix sur un cylindre fendu. Passe au four pour fixer le ruban, puis confie-le aux convoyeurs.",
			"end":"Yen   /   Douze respirations, une seule fréquence. Ils couraient avec un canal de secours ouvert."},
		{"id":"archive","name":"Pavillon de nuit","client":"K-17","cargo":"Clés du four","sites":[5,2,1,3],"seconds":-1,
			"brief":"La Ligue écoute les réacteurs. Rapporte les clés au puits par les deux antennes de l’est, sans laisser de signature de boost.",
			"end":"K-17   /   Le puits diffuse à nouveau les vraies heures de départ. Elles coïncident avec les relèves des mines."},
	],
	"nacre": [
		{"id":"gill","name":"Une mer en bouteille","client":"Nym","cargo":"Œufs de corail","sites":[0,3,4],"seconds":0,
			"brief":"Les plongeurs savent acclimater ces œufs avant la ponte. Rejoins leur maison, puis gagne la nurserie.",
			"end":"Nym   /   Tu vois les petites lueurs sous la jetée ? C’est la première génération née ici."},
		{"id":"rains","name":"La citerne vide","client":"Senn","cargo":"Eau douce","sites":[2,5,4],"seconds":65,
			"brief":"La pompe de la nurserie a lâché. Prends l’eau du balcon et arrête-toi à la jetée pour la filtrer.",
			"end":"Senn   /   L’eau a chassé le sel des filtres. Un sceau de la poste de Vesper était coincé dedans."},
		{"id":"lull","name":"L’heure sans bruit","client":"Maï","cargo":"Hydrophones","sites":[1,3,2,5],"seconds":-1,
			"brief":"Quand les grandes pales s’arrêtent, les hydrophones entendent le fond du lagon. Ramène leur mémoire à la jetée.",
			"end":"Maï   /   Sous les algues, une cloche sonnait encore le départ des Douze."},
	],
	"vesper": [
		{"id":"freight","name":"Dernière correspondance","client":"Rhun","cargo":"Batteries de voie","sites":[0,1,2],"seconds":58,
			"brief":"Le convoi passe dans moins d’une minute. Amorce la voie sous le train et alimente la tour avant sa relève.",
			"end":"Rhun   /   La tour compte treize wagons. Le dernier était réservé aux familles."},
		{"id":"filament","name":"Le fil de givre","client":"Yen","cargo":"Lentille cryogène","sites":[3,4,5],"seconds":0,
			"brief":"La lentille a la finesse d’une bulle. Refroidis-la à la lame du sud et livre-la à l’observatoire.",
			"end":"Yen   /   La lentille distingue les sillages de Kharis. Même constellation. Même appel."},
		{"id":"echoes","name":"Sillage muet","client":"K-17","cargo":"Enregistreur","sites":[5,0,1,3],"seconds":-1,
			"brief":"Suis l’ancienne ronde des signaleurs. Les pics de propulsion couvrent le faible écho du dernier wagon.",
			"end":"K-17   /   La voix dans le train demande douze réserves d’air pour le port des Cendres."},
	],
	"silex": [
		{"id":"cable","name":"La relève suspendue","client":"Tac","cargo":"Maillon de sûreté","sites":[0,1,2],"seconds":55,
			"brief":"Les nacelles sont immobilisées. Fais certifier le maillon au funiculaire avant de gagner la jetée.",
			"end":"Tac   /   Câble repris. Les premières nacelles descendent chercher les équipes de nuit."},
		{"id":"names","name":"Ne brise pas leurs noms","client":"Mara","cargo":"Plaque de verre","sites":[3,4,5],"seconds":0,
			"brief":"La plaque porte les douze noms. Une dernière cuisson à l’évent, puis le quai des retours l’attend.",
			"end":"Mara   /   Les douze noms sont sous les lampes du quai. Les familles peuvent enfin les lire."},
		{"id":"oxygen","name":"Le treizième départ","client":"K-17","cargo":"Oxygène","sites":[5,0,3,2],"seconds":-1,
			"brief":"Un nouveau convoi manque d’air. Le boost surchauffe le circuit des réservoirs. Passe par la porte et le four pour lui ouvrir la voie.",
			"end":"K-17   /   Les équipes respirent. Sur la liste des pilotes de relève, je viens d’ajouter ton nom."},
	],
	"oree": [
		{"id":"spore","name":"Avant la germination","client":"Inâ","cargo":"Graine sous cloche","sites":[0,1,2],"seconds":61,
			"brief":"Le réveil du germe a pris de l’avance. Valide la cloche à la gare et file au solarium.",
			"end":"Inâ   /   Ta machine vibre encore et il a déjà deux feuilles."},
		{"id":"prism","name":"Un jour de plus","client":"Mara","cargo":"Miroir taillé","sites":[2,3,5],"seconds":0,
			"brief":"Passe au perchoir pour orienter le miroir sans ébrécher le verre. Les semis ont besoin d’un jour de plus.",
			"end":"Mara   /   Il est minuit. On lit le programme de la finale à la lumière du soleil."},
		{"id":"bees","name":"La Reine et les douze","client":"Inâ","cargo":"Essaim royal","sites":[4,0,3,5],"seconds":-1,
			"brief":"Le souffle du boost effraie la reine. Conduis-la à la graine, puis au perchoir avant l’ouverture des lanternes.",
			"end":"Inâ   /   J’ai coupé les moteurs de la salle. Tu entends ce qu’elles chantent ?"},
	],
	"ione": [
		{"id":"tone","name":"La Note manquante","client":"Nîl","cargo":"Capsule accordée","sites":[5,2,0],"seconds":54,
			"brief":"Une note a disparu de l’enregistrement. Capture le reflet des voiles bleues et fonce au diapason.",
			"end":"Nîl   /   Onze, douze. Le dernier tuyau vient de se réveiller."},
		{"id":"banner","name":"L’Envers du fanion","client":"Mara","cargo":"Plaque photographique","sites":[1,4,3],"seconds":0,
			"brief":"Protège la plaque jusqu’à la crête et développe l’image dans la chambre des bobines.",
			"end":"Mara   /   Les douze signatures sont lisibles. Je garde le reflet du pilote en bas à droite."},
		{"id":"coil","name":"Un départ sans moteurs","client":"Rhun","cargo":"Rotor inductif","sites":[3,2,0,5],"seconds":-1,
			"brief":"Le boost brouille l’accord du rotor. Passe au bassin et au diapason avant de rallier l’orgue.",
			"end":"Rhun   /   J’ai remis le rotor dans l’orgue. On entend le départ jusque sur la barge."},
	],
}


static func seal(job: Dictionary) -> String:
	if job.seconds>0:
		return "Livrer en %d s ou moins" % job.seconds
	return "Éviter tout choc contre le relief" if job.seconds==0 else "Livrer sans utiliser le boost"


static func itinerary(zone: String, job: Dictionary) -> PackedVector2Array:
	var points := PackedVector2Array()
	for site: int in job.sites:
		points.append(WORLDS[zone].sites[site][0])
	return points


static func mail_distance(zone: String, job: Dictionary) -> float:
	var p := itinerary(zone,job)
	var metres := 0.0
	for i in range(1,p.size()):
		metres += p[i-1].distance_to(p[i])
	return metres


static func mail_item(zone: String, id: String) -> Dictionary:
	for job: Dictionary in MAIL.get(zone,[]):
		if job.id==id:
			return job
	return {}


static func mail_progress(zone: String, earned: Dictionary) -> Vector2i:
	var tally := Vector2i.ZERO
	for job: Dictionary in MAIL.get(zone,[]):
		var score := int(earned.get(job.id,0))
		tally.x += int(score>0)
		tally.y += int(score==2)
	return tally


static func raid_id(key: String, chassis: String) -> String:
	return "raid/"+key+"/"+chassis


static func raid_key(id: String) -> String:
	var data := id.split("/")
	return data[1] if data.size()==3 and data[0]=="raid" and data[1] in RAIDS and data[2]!="" else ""


static func timing_suffix(id: String) -> String:
	return "+rally2" if id in ROUTES and ROUTES[id][0]=="nacre" else "+rally1"


static func delta(id: String) -> bool:
	return FORKS.has(id)


static func detour(id: String, gate: int) -> float:
	var p := points_for(id)
	var b: Vector2 = FORKS[id][gate]
	var a := p[gate]
	return b.distance_to(p[gate-1])+b.distance_to(p[gate+1])-a.distance_to(p[gate-1])-a.distance_to(p[gate+1])


static func rush(id: String) -> bool:
	return id in ROUTES and id.ends_with("_rush")


static func waypoint_allowed(value: Variant) -> bool:
	if not value is int: return false
	var index: int=value
	return (index>=0 and index<6) or (index>=12 and index<22) or (index>=26 and index<29) or (index>=30 and index<34)


## Optional navigator presets for a quick race. Delta B and O are the blue
## and gold gates. A rush takes each letter once, then the chequered gate.
static func bearing_valid(id: String, raw: Variant) -> bool:
	if not raw is String: return false
	var value: String=raw
	if delta(id):
		return value.length()==3 and value.replace("B","").replace("O","").is_empty()
	return rush(id) and value.length()==4 and "A" in value and "B" in value and "C" in value and "D" in value


static func bearing_path(id: String, value: String) -> PackedVector2Array:
	var pts:=points_for(id)
	if not bearing_valid(id,value): return pts
	if rush(id):
		var original:=pts.duplicate()
		for i in 4:
			pts[i+1]=original[value.unicode_at(i)-64]
	else:
		for i in 3:
			if value[i]=="O": pts[i*3+2]=FORKS[id][i*3+2]
	return pts


static func bearing_metres(id: String, value: String) -> float:
	var pts:=bearing_path(id,value)
	var total:=0.0
	for i in range(1,pts.size()):
		total+=pts[i-1].distance_to(pts[i])
	return total


static func routes_for(zone: String) -> Array[String]:
	var ids: Array[String] = []
	for id: String in ROUTES:
		if ROUTES[id][0] == zone:
			ids.append(id)
	return ids


static func points_for(id: String) -> PackedVector2Array:
	var route: Array = ROUTES[id]
	var nodes: Array = WORLDS[route[0]].nodes
	var points := PackedVector2Array()
	for gate: Variant in route[4]:
		points.append(gate if gate is Vector2 else nodes[gate])
	return points


static func length_for(id: String) -> float:
	var points := points_for(id)
	var length := 0.0
	for i in range(1, points.size()):
		length += points[i - 1].distance_to(points[i])
	return length


static func spec(id: String, climate: Dictionary) -> Dictionary:
	var route: Array = ROUTES[id]
	var zone: Dictionary = WORLDS[route[0]]
	var track := climate.duplicate(true)
	var length := length_for(id)
	track.erase("mechanic")
	track.erase("legacy_width")
	track.merge({
		"id": id, "name": route[1], "region": String(zone.name).to_upper() + "  /  " + zone.region,
		"frontier": route[0], "climate": zone.climate, "layout_profile": "frontier",
		"default_laps": 1, "difficulty": route[3], "description": route[2], "seed": zone.seed,
		"width": 100.0, "hazards": [], "fog_density": 0.0015,
		"tags": [zone.ground, "%d BALISES" % (Array(route[4]).size() - 1), "%.1f KM" % (length / 1000.0)],
	}, true)
	var colors: Dictionary = track.palette
	colors.merge({"sky": zone.sky,"fog": zone.fog,"key": zone.key,"accent": zone.accent},true)
	return track
