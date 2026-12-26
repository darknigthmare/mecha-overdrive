extends RefCounted

## Each entry is also a checkpoint in Free Relay's rescue route. Never reorder
## IDs in a released save. Driving telemetry stays transient until the finish.
const FROST := "#80FFC8"
const IDS := ["thaw", "relay", "beacon"]
const JOBS := {
	"thaw": {
		"title": "Le silence de Khepri", "track": "glacier", "craft": "biped", "credits": 600,
		"story": "Un convoi a disparu au-delà de la Porte. Sa dernière balise a grillé mon relais gauche. Tu sais voler avec une seule aile ?",
		"goal": "Après la surchauffe, lâchez gaz et boost au moins 0,8 s pour refroidir le moteur ou traversez un atelier vert. Finissez les deux tours.",
		"radio": "À mon signal, lève le pied ou vise la clé verte.",
		"ending": "Le signal revient. J’entends sept moteurs entre les épaves. On va les ramener.",
		"hint": "Attends l’alerte, puis relâche les deux commandes jusqu’au feu vert.",
	},
	"relay": {
		"title": "Les voix de l’épave", "track": "orbital", "craft": "tracked", "credits": 900,
		"story": "Les sept pilotes tournent à l’aveugle. Les antennes de deux ateliers captent leur écho, mais il me faut les deux angles.",
		"goal": "Traversez les deux bandes vertes, à gauche et à droite, dans l’ordre de votre choix. Deux tours pour capter les deux signaux.",
		"radio": "Une clé de chaque côté. Le second tour nous laisse une autre chance.",
		"ending": "Je les ai localisés, dans l’œil de la tempête. La Porte se referme.",
		"hint": "Passe sur les deux clés vertes. Les ateliers émettent même si le Pod est intact.",
	},
	"beacon": {
		"title": "Sept feux dans l’orage", "track": "tempest", "craft": "centurion", "credits": 1200,
		"story": "Il faut envoyer notre trajectoire avant le prochain front. Je note tes temps au premier passage. Au second, gagne deux secteurs.",
		"goal": "Au 2e tour, améliorez au moins deux des trois secteurs du 1er tour de 0,05 s chacun. Réservez le boost pour le retour.",
		"radio": "Je relève les temps. Garde ta réserve pour le second tour.",
		"ending": "Sept feux dans mon rétroviseur. Tous rentrés. Garde notre teinte Givre.",
		"hint": "Garde le boost au premier tour. Au deuxième, active-le en ligne droite.",
	},
}

var id: String
var done := false
var route := ""
var left := false
var right := false
var overheat := false
var released := 0.0
var sectors: Array[float] = []
var sector_start := 0.0
var improved := 0
var callout := ""
var call_time := 0.0


func _init(job_id: String) -> void:
	id = job_id


static func unlocked(job_id: String, profile: Dictionary) -> bool:
	return job_id in IDS and IDS.find(job_id) <= int(profile.get("k17_completed", 0))


static func next_id(job_id: String) -> String:
	var index := IDS.find(job_id)
	return IDS[index + 1] if index >= 0 and index + 1 < IDS.size() else ""


func _radio(line: String) -> void:
	callout = line
	call_time = 2.4


func scan(lane: float) -> void:
	# A slow machine can recover passively before reaching the plate.
	# The player still followed the instruction to cross a real workshop.
	if id == "thaw" and overheat and not done:
		route = "Atelier"
		done = true
		_radio("Atelier en ligne. Accélère !")
		return
	if id != "relay" or done or (left if lane < 0.0 else right):
		return
	if lane < 0.0:
		left = true
	else:
		right = true
	done = left and right
	_radio("Je les localise. Rentre !" if done else "Premier écho reçu.")


func advance(unit: RacerState, dt: float, elapsed: float, previous_distance: float, controls: Dictionary) -> void:
	call_time = maxf(0.0, call_time - dt)
	var progress := unit.distance / unit.track_length
	if id == "thaw" and not done:
		if not overheat and progress >= 0.10:
			overheat = true
			unit.drive.strike(0.82, -1.0)
			unit.drive.thermal.x = 1.0
			unit.drive._refresh()
			_radio("Moteur gauche en feu !")
		if not overheat:
			return
		if float(controls.throttle) < 0.1 and not bool(controls.boost):
			released += dt
			if released >= 0.80 and unit.drive.thermal.x <= 0.45:
				route = "Roue libre"
		else:
			released = 0.0
		if not route.is_empty():
			done = true
			_radio("Moteur stabilisé. Accélère !")
	elif id == "beacon" and sectors.size() < 6:
		var boundary := unit.track_length * (sectors.size() + 1) / 3.0
		if unit.distance + 0.00001 < boundary:
			return
		# Interpolate at the gate rather than rounding each sector to a frame.
		var fraction := clampf((boundary - previous_distance) / maxf(unit.distance - previous_distance, 0.00001), 0.0, 1.0)
		var crossing := elapsed - dt + dt * fraction
		var duration := crossing - sector_start
		sector_start = crossing
		sectors.append(duration)
		if sectors.size() < 3:
			_radio("S%d enregistré  ·  %.2f s" % [sectors.size(), duration])
		elif sectors.size() == 3:
			_radio("À toi. Ouvre les gaz !")
		else:
			var gain := sectors[sectors.size() - 4] - duration
			if gain >= 0.05 - 0.000001:
				improved += 1
			done = improved >= 2
			_radio("S%d   %+.2f s" % [sectors.size() - 3, -gain])


func guide(unit: RacerState, workshops: Array) -> String:
	if done:
		return "Signal reçu  ·  Terminez"
	match id:
		"thaw":
			if not overheat:
				return "Attendez l’alerte"
			if released > 0.0:
				return "Moteur G  ·  %d %%" % ceili(unit.drive.thermal.x * 100.0)
			return "Levez le pied ou réparez"
		"relay":
			var best := INF
			var side := ""
			for pad: Dictionary in workshops:
				if (left if pad.lane < 0.0 else right):
					continue
				var distance := fposmod(float(pad.progress) - unit.distance, unit.track_length)
				if distance < best and distance + unit.distance <= unit.track_length * 2.0:
					best = distance
					side = "GAUCHE" if pad.lane < 0.0 else "DROITE"
			if is_finite(best):
				return "Clé %s  ·  %d m" % [side, roundi(best)]
			return "Relais manqué"
		"beacon":
			if sectors.size() < 3:
				return "Repérage  ·  S%d / 3" % (sectors.size() + 1)
			if sectors.size() < 6:
				return "S%d  ·  Cible %.2f s" % [sectors.size() - 2, sectors[sectors.size() - 3] - 0.05]
	return "Retour à la base"


func score() -> String:
	match id:
		"relay": return "%d / 2" % (int(left) + int(right))
		"beacon": return "3 / 3" if improved == 3 else "%d / 2" % improved
	return "OK" if done else "EN VEILLE" if not overheat else "ALERTE"


func report() -> Dictionary:
	return {"success": done, "score": score(), "route": route, "left": left, "right": right, "sectors": sectors.duplicate()}
