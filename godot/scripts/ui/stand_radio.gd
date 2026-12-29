extends RefCounted
## Speech position is corrected at word boundaries on supported platforms.
## The text and silent articulation work without a voice or a connection.
const DURATION := 4.65
var line := ""
var _utterance := -1
var _anchor := 0
var _time := 0.0
var _last_word := 0.0
var _finished := false

func start(call_sign: String, settings: Dictionary) -> void:
	line = "Hangar huit, ici %s. Je vous reçois. À vous." % call_sign
	_time = 0.0
	_last_word = 0.0
	_anchor = 0
	_finished = false
	if not settings.get("tv_voice",false) or settings.get("muted",false): return
	var volume := clampi(roundi(100.0*float(settings.get("master_volume",0.72))*float(settings.get("effects_volume",0.8))),0,100)
	if volume == 0 or DisplayServer.get_name()=="headless" or not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH): return
	var voices := DisplayServer.tts_get_voices_for_language("fr")
	if voices.is_empty() or DisplayServer.tts_is_speaking(): return
	_utterance = 100+int(Time.get_ticks_msec()%1000000)
	DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_BOUNDARY,_word)
	DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_ENDED,_end)
	DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_CANCELED,_end)
	DisplayServer.tts_speak(line,voices[0],volume,1.0,1.0,_utterance)

func _word(offset: int, id: int) -> void:
	if id != _utterance: return
	_anchor = clampi(offset,0,line.length())
	_last_word = _time

func _end(id: int) -> void:
	if id == _utterance: _finished = true

func stop() -> void:
	if _utterance<0: return
	_utterance = -1
	for event: DisplayServer.TTSUtteranceEvent in [DisplayServer.TTS_UTTERANCE_BOUNDARY,DisplayServer.TTS_UTTERANCE_ENDED,DisplayServer.TTS_UTTERANCE_CANCELED]:
		DisplayServer.tts_set_utterance_callback(event,Callable())
	if not _finished: DisplayServer.tts_stop()

func elapsed(t: float) -> bool:
	return t>=DURATION and (_utterance<0 or _finished or t>8.5)

func _vowel(i: int) -> Vector2:
	if i<0 or i>=line.length(): return Vector2.ZERO
	var letter := line[i].to_lower()
	if letter in " ,.!mbp": return Vector2.ZERO
	if letter in "ouû": return Vector2(0.52,0.94)
	if letter in "aàâ": return Vector2(1.0,0.01)
	if letter in "ieéèêy": return Vector2(0.54,0.08)
	return Vector2(0.18,0.16)

func shape(t: float) -> Vector2:
	_time = t
	if _finished: return Vector2.ZERO
	var position := _anchor + (t-_last_word)*line.length()/(DURATION-0.18)
	var i := floori(position)
	return _vowel(i).lerp(_vowel(i+1),smoothstep(0.03,0.97,position-i))
