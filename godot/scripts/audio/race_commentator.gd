extends RefCounted

## Captions work offline even when no French voice is installed. Speech is
## explicitly enabled by the player and respects the game and FX volumes.
var _volume := 0
var _owns_voice := false
var _until := 0.0
var _next := 0.0
var _message := ""
var _rank := 0
var _lap := 0
var _draft := false
var _weather := false
var _start := false


func configure(settings: Dictionary) -> void:
	if settings.get("tv_voice", false) and not settings.get("muted", false):
		_volume = roundi(100.0 * float(settings.get("master_volume", 0.72)) * float(settings.get("effects_volume", 0.8)))


func update(state: Dictionary) -> String:
	var time := float(state.elapsed)
	var rank := int(state.position)
	var lap := int(state.lap)
	var draft := bool(state.get("drafting", false))
	var weather := not String(state.get("weather", "")).is_empty()
	var call := ""
	if lap > _lap and _lap != 0 and lap == int(state.total_laps):
		call = "Dernier tour !"
	elif time >= _next and String(state.get("warning", "")).is_empty():
		if not _start and time >= 0.65:
			_start = true
			call = "C’est parti !" if time < 3.0 else ""
		elif _rank > rank and rank > 0:
			call = "Le leader change !" if rank == 1 else "Une place de gagnée !"
		elif _rank == 1 and rank > 1:
			call = "La tête vient de changer !"
		elif draft and not _draft:
			call = "Dans l’aspiration !"
		elif weather and not _weather:
			call = "Le front approche !"
		elif lap > _lap and _lap != 0:
			call = "Début du tour %d !" % lap
	_lap = lap
	_rank = rank
	_draft = draft
	_weather = weather
	if not call.is_empty():
		_message = call
		_until = time + 2.2
		_next = time + 5.0
		_say(call)
	return _message if time < _until else ""


func finish(result: Dictionary) -> void:
	if result.get("save_failed", false):
		_say("Classement provisoire.")
	elif result.get("dnf", false):
		_say("Course terminée.")
	elif result.get("new_record", false):
		_say("Nouveau record !")
	elif int(result.get("position", 0)) == 1 and result.get("mode") != "time_trial":
		_say("Victoire !")
	else:
		_say("Drapeau à damier !")


func _say(words: String) -> void:
	if _volume < 1 or DisplayServer.get_name() == "headless" or not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return
	var voices := DisplayServer.tts_get_voices_for_language("fr")
	if voices.is_empty():
		return
	DisplayServer.tts_speak(words, voices[0], _volume, 1.0, 1.05, 0, true)
	_owns_voice = true


func stop() -> void:
	if _owns_voice:
		DisplayServer.tts_stop()
		_owns_voice = false
