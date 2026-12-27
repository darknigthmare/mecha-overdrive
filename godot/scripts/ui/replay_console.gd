extends Control

## Only this console ticks while the finished race is being reviewed.
## No seeking operation ever advances the simulation or writes a result.
signal seek(time: float, angle: int, delta: float)
signal closed
const UI := preload("res://scripts/ui/ui_theme.gd")
const Film := preload("res://scripts/race/finish_tape.gd")
const Studio := preload("res://scripts/ui/photo_studio.gd")
const ANGLES := ["POURSUITE", "CONTRECHAMP", "DRONE", "TRAVELLING"]
const SPEEDS := [1.0, 0.5, 0.25]
var cursor := 0.0
var angle := 0
var speed := 0
var playing := true
var _start := 0.0
var _end := 0.0
var _header := Label.new()
var _telemetry := Label.new()
var _scrub := HSlider.new()
var _buttons := GridContainer.new()
var _play := Button.new()
var _view := Button.new()
var _rate := Button.new()
var _exit := Button.new()
var _ended := false
var _marks: Array[Dictionary] = []
var _prev := Button.new()
var _next := Button.new()
var _moment := Label.new()
var _start_over := Button.new()
var _photo := Button.new()
var _studio: Studio
var _camera: Camera3D
var _finish := 0.0
var _stop_at := INF


func open(tape: Film, camera: Camera3D, settings: Dictionary, archived: bool) -> void:
	name = "ReplayConsole"
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = UI.create_theme(settings)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_marks = tape.moments
	_camera = camera
	_finish = tape.times[0]
	_start = tape.clock[0] if archived else _finish
	_end = tape.clock[-1]
	cursor = _start
	if not archived and not settings.get("reduced_motion", false):
		angle = 1
		speed = 1
	for label: Label in [_header, _telemetry, _moment]:
		var strip := StyleBoxFlat.new()
		strip.bg_color = Color("#07101ee8")
		strip.content_margin_left = 20
		strip.content_margin_right = 20
		strip.content_margin_top = 9
		strip.content_margin_bottom = 9
		strip.border_color = UI.CYAN
		strip.border_width_left = 5
		label.add_theme_stylebox_override("normal", strip)
		label.add_theme_color_override("font_color", UI.CYAN if label == _header else UI.YELLOW)
		add_child(label)
	_moment.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scrub.min_value = tape.clock[0]
	_scrub.max_value = _end
	_scrub.step = 0.001
	_scrub.scrollable = false
	_scrub.value_changed.connect(_jump)
	_scrub.accessibility_name = "Position de la rediffusion"
	for state: String in ["slider", "grabber_area", "grabber_area_highlight"]:
		var line := StyleBoxFlat.new()
		line.bg_color = UI.CYAN if state != "slider" else Color("#142432ed")
		line.content_margin_bottom = 7
		line.content_margin_top = 7
		_scrub.add_theme_stylebox_override(state, line)
	add_child(_scrub)
	_scrub.draw.connect(_draw_marks)
	_buttons.add_theme_constant_override("h_separation", 12)
	_buttons.add_theme_constant_override("v_separation", 12)
	add_child(_buttons)
	_view.name = "Angle"
	_play.name = "Play"
	_rate.name = "Rate"
	_exit.name = "Back"
	_exit.text = "ACCUEIL" if archived else "RÉSULTATS"
	_exit.theme_type_variation = "PrimaryButton"
	_play.pressed.connect(_pause)
	_view.pressed.connect(_cycle)
	_rate.pressed.connect(_speed)
	_exit.pressed.connect(_close)
	_tool(_prev, "PreviousMoment", "‹", _navigate.bind(-1), "Moment précédent")
	_tool(_next, "NextMoment", "›", _navigate.bind(1), "Moment suivant")
	_tool(_photo, "Photo", "PHOTO", _open_studio, "Photo et caméra libre")
	_tool(_start_over, "FullRace", "", _switch_start, "Course intégrale ou arrivée")
	for button: Button in [_play, _view, _rate, _exit]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 32 if settings.get("large_text", false) else 28)
		_buttons.add_child(button)
	_layout()
	resized.connect(_layout)
	_draw_frame(0.0)
	_play.grab_focus()


func _tool(button: Button, id: String, title: String, action: Callable, hint: String) -> void:
	button.name = id
	button.text = title
	button.accessibility_name = hint
	button.tooltip_text = hint
	button.pressed.connect(action)
	button.add_theme_font_size_override("font_size", 44 if title.length() == 1 else 28)
	add_child(button)


func _layout() -> void:
	var portrait := size.x < size.y
	_buttons.columns = 2 if portrait else 4
	var width := minf(1740, size.x - 100)
	_buttons.size = Vector2(width, 222 if portrait else 106)
	_buttons.position = Vector2((size.x - width) * 0.5, size.y - _buttons.size.y - 36)
	_scrub.position = _buttons.position - Vector2(0, 84)
	_scrub.size = Vector2(width, 82)
	_header.add_theme_font_size_override("font_size", 30 if portrait else 34)
	_telemetry.add_theme_font_size_override("font_size", 30 if portrait else 34)
	_header.position = Vector2(50, 36)
	_telemetry.position = Vector2(size.x - 550, 36)
	_telemetry.size.x = 500
	_telemetry.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var top := 122.0 if portrait else 28.0
	var left := size.x * 0.5 - 316
	_prev.position = Vector2(left, top)
	_prev.size = Vector2(100, 92)
	_next.position = Vector2(left + 532, top)
	_next.size = Vector2(100, 92)
	_moment.position = Vector2(left + 110, top + 5)
	_moment.size = Vector2(412, 82)
	_moment.add_theme_font_size_override("font_size", 29)
	_photo.size = Vector2(236, 90)
	_photo.position = Vector2(size.x - 286, 240 if portrait else 124)
	_start_over.size = Vector2(272, 90)
	_start_over.position = Vector2(50, _photo.position.y)


func _draw_marks() -> void:
	# Non-interactive cue points leave the entire rail draggable.
	for mark in _marks:
		var x := lerpf(8, _scrub.size.x - 8, float(mark.time) / _end)
		var point := Vector2(x, _scrub.size.y * 0.5)
		_scrub.draw_line(point - Vector2(0, 15), point + Vector2(0, 15), UI.BACKGROUND, 9.0)
		_scrub.draw_line(point - Vector2(0, 12), point + Vector2(0, 12), UI.YELLOW, 5.0)


func _navigate(direction: int) -> void:
	var current := _moment_index()
	var target := posmod(current + direction, _marks.size())
	var mark: Dictionary = _marks[target]
	# Pre-roll leaves time to see the action before the tagged instant.
	_start = 0.0
	cursor = maxf(0, float(mark.time) - 1.5)
	playing = true
	_draw_frame(0.0)


func _moment_index() -> int:
	for i in range(_marks.size() - 1, -1, -1):
		if float(_marks[i].time) <= cursor + 1.501:
			return i
	return 0


func _switch_start() -> void:
	_start = 0.0 if _start > 0 else _finish
	cursor = _start
	speed = 0 if _start == 0.0 else 1
	playing = true
	_draw_frame(0.0)


func _open_studio() -> void:
	playing = false
	_draw_frame(0.0)
	for control: Control in get_children():
		control.hide()
	_studio = Studio.new()
	add_child(_studio)
	_studio.closed.connect(_leave_studio)
	_studio.open(_camera)


func _leave_studio() -> void:
	remove_child(_studio)
	_studio.queue_free()
	_studio = null
	for control: Control in get_children():
		control.show()
	_draw_frame(0.0)
	_photo.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if _studio or _ended:
		return
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.keycode == KEY_P:
		_open_studio()
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("race_pause"):
		_close()
	elif event.is_action_pressed("race_camera"):
		_cycle()
	elif event.is_action_pressed("race_boost"):
		_speed()
	elif key and key.pressed and key.keycode in [KEY_PAGEUP, KEY_PAGEDOWN]:
		_navigate(-1 if key.keycode == KEY_PAGEUP else 1)
	else:
		return
	get_viewport().set_input_as_handled()


func _close() -> void:
	if not _ended:
		_ended = true
		hide()
		set_process(false)
		closed.emit()
		queue_free()


func _pause() -> void:
	playing = not playing
	if playing and cursor >= _end:
		cursor = _start
	_draw_frame(0.0)


func _cycle() -> void:
	angle = (angle + 1) % ANGLES.size()
	_draw_frame(0.0)


func _speed() -> void:
	speed = (speed + 1) % SPEEDS.size()
	_draw_frame(0.0)


func review_incident(seconds: float) -> void:
	_jump(maxf(0, seconds-5.0))
	_stop_at = minf(_end,seconds+1.6)
	speed = 1
	playing = true
	_draw_frame(0.0)


func _jump(seconds: float) -> void:
	_stop_at = INF
	cursor = clampf(seconds, 0.0, _end)
	if cursor < _start:
		_start = 0.0
	playing = false
	_draw_frame(0.0)


func _process(delta: float) -> void:
	if playing:
		var limit := minf(_end,_stop_at)
		var step := minf(limit - cursor, delta * float(SPEEDS[speed]))
		cursor += step
		if cursor >= limit:
			_stop_at = INF
			playing = false
		_draw_frame(step)


func _draw_frame(delta: float) -> void:
	_scrub.set_value_no_signal(cursor)
	_play.text = "PAUSE" if playing else ("REVOIR" if cursor >= _end else "LECTURE")
	_view.text = "%02d   /   %s" % [angle + 1, ANGLES[angle]]
	_rate.text = ["VITESSE   ×1", "RALENTI   ×0,5", "RALENTI   ×0,25"][speed]
	_start_over.text = "INTÉGRALE" if _start > 0.0 else "ARRIVÉE"
	_start_over.visible = _finish > 0.0
	_header.text = "NEXUS TV    /    " + ("FINAL" if _start > 0.0 else "INTÉGRALE")
	var mark: Dictionary = _marks[_moment_index()]
	_moment.text = "%02d:%02d   /   %s" % [floori(float(mark.time) / 60.0), int(mark.time) % 60, mark.title]
	seek.emit(cursor, angle, delta)


func telemetry(mps: float) -> void:
	_telemetry.text = "%02d:%06.3f     /     %03d KM/H" % [floori(cursor / 60.0), fmod(cursor, 60.0), roundi(mps * 3.6)]
