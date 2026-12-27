extends Control

## Only this console ticks while the finished race is being reviewed.
## No seeking operation ever advances the simulation or writes a result.
signal seek(time: float, angle: int, delta: float)
signal closed
const UI := preload("res://scripts/ui/ui_theme.gd")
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


func open(begin: float, end: float, settings: Dictionary) -> void:
	name = "ReplayConsole"
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = UI.create_theme(settings)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_start = begin
	_end = end
	cursor = begin
	if not settings.get("reduced_motion", false):
		angle = 1
		speed = 1
	for label: Label in [_header, _telemetry]:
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
	_scrub.min_value = begin
	_scrub.max_value = end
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
	_buttons.add_theme_constant_override("h_separation", 12)
	_buttons.add_theme_constant_override("v_separation", 12)
	add_child(_buttons)
	_view.name = "Angle"
	_play.name = "Play"
	_rate.name = "Rate"
	_exit.name = "Back"
	_exit.text = "RÉSULTATS"
	_exit.theme_type_variation = "PrimaryButton"
	_play.pressed.connect(_pause)
	_view.pressed.connect(_cycle)
	_rate.pressed.connect(_speed)
	_exit.pressed.connect(_close)
	for button: Button in [_play, _view, _rate, _exit]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 32 if settings.get("large_text", false) else 28)
		_buttons.add_child(button)
	_layout()
	resized.connect(_layout)
	_draw_frame(0.0)
	_play.grab_focus()


func _layout() -> void:
	var portrait := size.x < size.y
	_buttons.columns = 2 if portrait else 4
	var width := minf(1650, size.x - 100)
	_buttons.size = Vector2(width, 222 if portrait else 106)
	_buttons.position = Vector2((size.x - width) * 0.5, size.y - _buttons.size.y - 36)
	_scrub.position = _buttons.position - Vector2(0, 84)
	_scrub.size = Vector2(width, 82)
	_header.add_theme_font_size_override("font_size", 30 if portrait else 34)
	_telemetry.add_theme_font_size_override("font_size", 30 if portrait else 34)
	_header.position = Vector2(50, 36)
	_telemetry.position = Vector2(50, 105) if portrait else Vector2(size.x - 550, 36)
	_telemetry.size.x = 500
	_telemetry.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("race_pause"):
		_close()
	elif event.is_action_pressed("race_camera"):
		_cycle()
	elif event.is_action_pressed("race_boost"):
		_speed()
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


func _jump(seconds: float) -> void:
	cursor = clampf(seconds, _start, _end)
	playing = false
	_draw_frame(0.0)


func _process(delta: float) -> void:
	if playing:
		var step := minf(_end - cursor, delta * float(SPEEDS[speed]))
		cursor += step
		if cursor >= _end:
			playing = false
		_draw_frame(step)


func _draw_frame(delta: float) -> void:
	_scrub.set_value_no_signal(cursor)
	_play.text = "PAUSE" if playing else ("REVOIR" if cursor >= _end else "LECTURE")
	_view.text = "%02d   /   %s" % [angle + 1, ANGLES[angle]]
	_rate.text = ["VITESSE   ×1", "RALENTI   ×0,5", "RALENTI   ×0,25"][speed]
	_header.text = "NEXUS TV    /    REDIFFUSION"
	seek.emit(cursor, angle, delta)


func telemetry(mps: float) -> void:
	_telemetry.text = "%02d:%06.3f     /     %03d KM/H" % [floori(cursor / 60.0), fmod(cursor, 60.0), roundi(mps * 3.6)]
