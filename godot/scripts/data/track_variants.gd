extends RefCounted

## Each alternative joins the original start and finish. The nine control
## radii are percentages of that world's nominal radius, every 30 degrees.
const TITLES := ["Principal", "Court", "Endurance", "Technique"]
# Signed gate distance chooses left (-) or right (+). All positions are in metres.
const CUT_SPAN := 60.0
const ROUTES := {
	"foundry": [
		{"name":"Cour des presses", "radii":[92,73,61,68,70,62,70,82,94],
		 "metres":614, "gate":282, "split":126, "danger":[62,522]},
		{"name":"Ceinture des fours", "radii":[102,135,166,141,127,161,156,125,105],
		 "metres":945, "gate":-789, "split":262, "danger":[130,366,462,542]},
		{"name":"Lacets des creusets", "radii":[106,73,132,88,105,73,131,75,107],
		 "metres":748, "gate":108, "split":252, "danger":[54,190,390,638,694]},
	],
	"dunes": [
		{"name":"Col des dunes", "radii":[83,76,62,68,82,71,63,73,86],
		 "metres":852, "gate":702, "split":336, "danger":[166,466]},
		{"name":"Mer de sel", "radii":[98,124,153,176,155,134,147,122,98],
		 "metres":1289, "gate":264, "split":506, "danger":[130,386,706,1098]},
		{"name":"Labyrinthe de grès", "radii":[84,113,72,137,89,130,67,113,87],
		 "metres":1049, "gate":-309, "split":438, "danger":[78,154,230,586,894]},
	],
	"glacier": [
		{"name":"Front de glace", "radii":[87,72,69,55,75,78,65,66,100],
		 "metres":693, "gate":303, "split":154, "danger":[394,590]},
		{"name":"Traversée boréale", "radii":[120,137,131,152,174,153,138,152,108],
		 "metres":1057, "gate":-99, "split":480, "danger":[194,290,610,902]},
		{"name":"Dents de givre", "radii":[99,67,123,71,128,95,74,128,98],
		 "metres":836, "gate":720, "split":356, "danger":[90,134,178,266,470]},
	],
	"orbital": [
		{"name":"Sas du mémorial", "radii":[100,81,73,67,57,69,74,80,95],
		 "metres":813, "gate":78, "split":300, "danger":[434,694]},
		{"name":"Orbite extérieure", "radii":[106,152,159,136,157,144,167,136,111],
		 "metres":1245, "gate":264, "split":572, "danger":[130,418,722,1062]},
		{"name":"Champ d’épaves", "radii":[101,127,79,115,66,128,87,135,75],
		 "metres":998, "gate":-462, "split":246, "danger":[122,354,582,850,922]},
	],
	"canopy": [
		{"name":"Passe des lianes", "radii":[90,59,68,78,63,61,65,86,98],
		 "metres":750, "gate":627, "split":260, "danger":[130,394]},
		{"name":"Canal supérieur", "radii":[97,128,168,149,170,152,130,147,110],
		 "metres":1157, "gate":237, "split":366, "danger":[118,478,590,986]},
		{"name":"Racines hautes", "radii":[112,74,116,75,133,81,119,72,115],
		 "metres":906, "gate":402, "split":244, "danger":[122,338,518,770,838]},
	],
	"tempest": [
		{"name":"Toits du centre", "radii":[86,77,68,77,65,61,73,69,99],
		 "metres":808, "gate":135, "split":314, "danger":[442,690]},
		{"name":"Périphérique nord", "radii":[103,141,129,160,169,174,143,122,112],
		 "metres":1243, "gate":-1059, "split":260, "danger":[130,414,566,718]},
		{"name":"Échangeur d’orage", "radii":[83,116,73,124,81,136,73,120,87],
		 "metres":995, "gate":513, "split":350, "danger":[86,174,262,434,846]},
	],
	"abyss": [
		{"name":"Chambre de plongée", "radii":[91,82,60,74,80,71,62,77,110],
		 "metres":785, "gate":354, "split":110, "danger":[230,670]},
		{"name":"Dorsale noire", "radii":[119,112,148,174,149,135,163,151,108],
		 "metres":1172, "gate":-1074, "split":436, "danger":[110,218,326,630]},
		{"name":"Siphons jumeaux", "radii":[89,119,80,135,77,115,91,130,88],
		 "metres":943, "gate":-156, "split":324, "danger":[78,238,494,802,874]},
	],
	"caldera": [
		{"name":"Puits central", "radii":[96,82,71,59,62,76,65,74,95],
		 "metres":867, "gate":168, "split":434, "danger":[302,546]},
		{"name":"Couronne de cendre", "radii":[109,144,149,125,165,155,165,139,92],
		 "metres":1321, "gate":-1197, "split":276, "danger":[138,458,638,818]},
		{"name":"Failles de plasma", "radii":[112,79,134,89,120,68,119,79,112],
		 "metres":1059, "gate":-606, "split":370, "danger":[94,186,486,706,930]},
	],
}


static func spec(track_id: String, variant: int = 0) -> Dictionary:
	var track := GameDatabase.get_track(track_id)
	if track.is_empty(): return {}
	track.variant = variant if variant >= 0 and variant < TITLES.size() else 0
	if track.variant == 0: return track
	var row: Dictionary = ROUTES[track_id][variant-1]
	var original_metres := int(String(track.tags[2]).trim_suffix(" M"))
	track.name = row.name
	track.par_time = float(track.par_time) * float(row.metres) / original_metres
	track.tags[2] = "%d M" % row.metres
	track.description = "%s · %s · %d m. %s" % [track.region, TITLES[variant], row.metres, [
		"", "Traverse intérieure et deux zones de danger. Prépare la sortie du pont.",
		"Long détour extérieur et quatre dangers. Garde une réserve pour la dernière relance.",
		"Cinq dangers dans les chicanes. Place le mécha avant de déclencher le boost.",
	][variant]]
	track.difficulty = clampi(int(track.difficulty) + int([0,-1,0,1][variant]), 1, 5)
	track.tags[0] = String(TITLES[variant]).to_upper()
	return track


static func detour(track: Dictionary, point: Vector3, index: int) -> Vector3:
	var variant := int(track.get("variant",0))
	if variant == 0 or index <= 5 or index >= 43: return point
	var radii: Array = ROUTES[track.id][variant-1].radii
	var u := clampf((index-8)*0.25,0.0,8.0)
	var k := floori(u)
	var t := u-k
	var r := 1.0-t
	# Uniform cubic B-spline keeps the rails continuous at each control.
	var radius := float(radii[maxi(0,k-1)]) * r*r*r + float(radii[k]) * (3*t*t*t-6*t*t+4)
	radius += float(radii[mini(8,k+1)]) * (3*r*r*r-6*r*r+4) + float(radii[mini(8,k+2)]) * t*t*t
	var alpha := smoothstep(5.0,13.0,minf(index,48-index))
	var target := Vector3(point.x,0,point.z).normalized() * (float(track.radius)*radius/600.0)
	target.y = point.y * float([1,0.5,1.08,0.83][variant]) + sin(u*PI/4) * float([0,2,9,4][variant])
	return point.lerp(target,alpha)
