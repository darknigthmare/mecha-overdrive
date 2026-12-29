extends RefCounted
## Indexed by the persistent workshop ID. A distinct way of carrying the
## controls, with identical physics, score and cost for all licence holders.
const GROUP := ["BIPÈDES","AU SOL","EN SUSPENSION"]
const IDENTITY := [
	["PILOTE D’ESSAI","Manches articulés","Contrôle des poignets et des doigts"],
	["PILOTE D’ESSAI","Manches articulés","Contrôle des poignets et des doigts"],
	["PILOTE VEYRI","Manches articulés","Contrôle des poignets et des doigts"],
	["PILOTE KORR","Manches articulés","Contrôle des poignets et des doigts"],
	["PILOTE ORRIS","Manches articulés","Contrôle des poignets et des doigts"],
	["PILOTE SÉLÈNE","Manches articulés","Contrôle des poignets et des doigts"],
	["CARAPACE À HUIT APPUIS","TEST DES PINCES","Deux pinces dosent la pression sur les leviers."],
	["QUADRUPÈDE CUIRASSÉ","TEST DES APPUIS","Le berceau mesure le transfert de poids entre les pattes."],
	["CORPS SERPENTIN","TEST DES SPIRALES","Les anneaux du corps serrent des capteurs de pression."],
	["HEXAPODE AILÉ","TEST DES CROCHETS","Les crochets de chasse verrouillent deux étriers."],
	["COLONIE FONGIQUE","TEST DES RACINES","Les filaments sous la colonie lisent les vibrations du châssis."],
	["TRIPODE MINÉRAL","TEST DE RÉSONANCE","Les pointes de quartz transmettent leurs vibrations au siège."],
	["VOILURE VIVANTE","TEST DES AILES","Chaque aile plie une membrane de commande latérale."],
	["CÉPHALOPODE À COQUE","TEST DES BRAS","Les bras préhensiles répartissent l’effort sur les manettes."],
	["CLOCHE PULSATILE","TEST DE PULSATION","Une impulsion du dôme traverse les filaments conducteurs."],
	["SYMÉTRIE RADIALE","TEST DES RAYONS","Cinq bras poussent sur une couronne sensible à la pression."],
	["CONSCIENCE COLLECTIVE","TEST DE COHÉSION","Le banc se resserre autour d’un relais de pilotage commun."],
	["CRÊTE FOLIACÉE","TEST DE LA QUEUE","La queue s’enroule autour du manche tandis que les crêtes s’ouvrent."],
]
const SEQUENCE := [
	["Ouverture des pinces","Pression sur les leviers"],
	["Flexion des appuis","Transfert de masse"],
	["Déploiement du col","Contraction des anneaux"],
	["Écartement des crochets","Fermeture sur les étriers"],
	["Extension des radicelles","Transmission par le réseau"],
	["Ancrage du tripode","Résonance du quartz"],
	["Ouverture des ailes","Flexion des membranes"],
	["Extension des bras","Enroulement des bras"],
	["Contraction du dôme","Impulsion dans les filaments"],
	["Extension des cinq rayons","Pression sur la couronne"],
	["Dispersion des éclaireurs","Regroupement du banc"],
	["Déploiement des crêtes","Enroulement de la queue"]
]


# Each dossier describes a species through one licensed driver.
const FIELD_NOTES: Array[String] = [
	"Sur les hauts-fonds soumis aux marées, les Neris gardent quatre pattes en appui quand la vague passe. Oko peut maintenir une pince fermée sur le frein et lâcher l’autre à la première vibration du départ.",
	"Dans les cols de cendre, les Dorsans franchissent les éboulis à petits pas. Vaï s’installe en travers du berceau. Du côté où la piste se dérobe, on voit d’abord fléchir l’épaule, puis basculer le bouclier dorsal.",
	"Les Savax glissent dans d’étroites cheminées de roche. Ssil replie son col pour passer sous la verrière. Ses palpes effleurent les contacts tandis que les anneaux du tronc se resserrent.",
	"Les Orveks s’agrippent sous les branches à l’aide de deux crochets. Au stand, Khelt peut fermer les étriers sans déplacer ses six appuis. Ses antennes trahissent la moindre reprise de la radio.",
	"Une colonie de Mycèles échange des impulsions par les racines. Nao, c’est toute la colonie. Le mécanicien pose sa clé sur le châssis pour saluer le réseau avant de serrer le premier écrou.",
	"Sur les tables de basalte, les Lithras reconnaissent leurs proches à la vibration de leurs cristaux. Tor prend d’abord appui sur trois pointes. Les fentes ambrées se rallument quand le siège répond.",
	"Les Aélis suivent les courants ascendants des falaises. Eïra replie le bord de ses ailes sans cesser de battre de la queue. Les franges dorées permettent au mécanicien de vérifier la flexion.",
	"Les Ophyres font pivoter leur coquille pour s’orienter dans les tourbillons. Ulm pose deux bras sur les manettes. Les six autres se déploient pour équilibrer le poids de la spirale.",
	"Chez les Sériels, le rythme de la cloche porte la conversation. Quand Voa accuse réception du départ, le noyau corail se dilate avant que les longs rubans aient fini de répondre.",
	"Les Kélides ont cinq directions de prise. Chez Oss, une onde passe d’un rayon à l’autre avant que les bras se rabattent sur le cercle de commande. L’œil reste au centre du mouvement.",
	"Les Nébrils pensent en banc. Miiri inscrit une seule signature au registre de la Ligue. Dans le hangar, deux groupes tournent en sens inverse. En cabine, chacun occupe un côté du relais.",
	"Entre les algues géantes, les Vélumes dorment ancrés par la queue. Lyss reprend cette prise sur le manche. L’ouverture des crêtes et le mouvement des rubans indiquent que les contacts sont établis.",
]
