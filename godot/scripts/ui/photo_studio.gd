extends Control

## Frozen race, freely movable spectator camera. Every transform stays local
## to this shot and the transport restores its tracked shot on return.
signal closed
signal captured(path: String)
const UI := preload("res://scripts/ui/ui_theme.gd")
var _camera: Camera3D
var _initial: Transform3D
var _lens := 50.0
var _move := {}
var _readout := Label.new()
var _hint := Label.new()
var _shutter: Button
var _album: Button
var _busy := false
var _yaw := 0.0
var _pitch := 0.0


func open(camera: Camera3D) -> void:
	name = "PhotoStudio"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_camera = camera
	_initial = camera.global_transform
	_lens = camera.fov
	for label: Label in [_readout, _hint]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#07101ee8")
		style.content_margin_left = 22
		style.content_margin_right = 22
		style.border_width_left = 4
		style.border_color = UI.CYAN
		label.add_theme_stylebox_override("normal", style)
		label.add_theme_font_size_override("font_size", 28)
		label.add_theme_color_override("font_color", UI.CYAN if label == _readout else UI.YELLOW)
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
	_hint.text = "Glisser pour viser    •    ZQSD / WASD pour voler    •    R pour recadrer"
	for direction: String in ["Avant", "Arrière", "Gauche", "Droite", "Haut", "Bas", "Zoom +", "Zoom −"]:
		_move[direction] = _button(direction.replace(" ", ""), direction.to_upper())
	_button("Back", "‹    RETOUR").pressed.connect(_leave)
	_button("Reset", "RECADRER").pressed.connect(_reset)
	_shutter = _button("Capture", "PHOTO PNG")
	_shutter.remove_theme_stylebox_override("normal")
	_shutter.theme_type_variation = "PrimaryButton"
	_shutter.pressed.connect(_capture)
	_album = _button("Album", "OUVRIR LE DOSSIER")
	_album.visible = false
	_album.pressed.connect(func() -> void: OS.shell_open(ProjectSettings.globalize_path("user://NexusTV/")))
	_layout()
	resized.connect(_layout)
	_reset()
	_shutter.grab_focus()


func _button(id: String, title: String) -> Button:
	var button := Button.new()
	button.name = id
	button.text = title
	button.add_theme_font_size_override("font_size", 27)
	button.add_theme_stylebox_override("normal", _style())
	add_child(button)
	return button


func _style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#08192be9")
	style.border_color = Color("#497793")
	style.set_border_width_all(2)
	return style


func _layout() -> void:
	var portrait := size.x < size.y
	var w := minf(170.0, (size.x - 136) / 5)
	var y := size.y - 132
	for i in 8:
		var button: Button = _move.values()[i]
		button.size = Vector2(w, 96)
		var x := 36.0 if i < 4 else size.x - 2 * w - 48
		button.position = Vector2(x + (w + 12) * (i % 2), y - 110 * int((i % 4) < 2))
	_shutter.size = Vector2(280, 100)
	_shutter.position = Vector2((size.x - 280) / 2, y - (235 if portrait else 54))
	_album.size = Vector2(362, 85)
	_album.position = Vector2((size.x - 362) / 2, 226)
	($Back as Button).position = Vector2(36, 36)
	($Back as Button).size = Vector2(230, 94)
	($Reset as Button).position = Vector2(size.x - 266, 36)
	($Reset as Button).size = Vector2(230, 94)
	var width := minf(520, size.x - 558)
	_readout.position = Vector2((size.x - width) / 2, 42)
	_readout.size = Vector2(width, 82)
	var text_width := minf(1240, size.x - 80)
	_hint.position = Vector2((size.x - text_width) / 2, 146)
	_hint.size = Vector2(text_width, 68)
	_hint.clip_text = true


func _reset() -> void:
	_camera.global_transform = _initial
	_camera.fov = _lens
	_yaw = 0.0
	_pitch = 0.0
	_lens_text()


func _lens_text() -> void:
	_readout.text = "CAMÉRA LIBRE    /    %02d°" % roundi(_camera.fov)


func _leave() -> void:
	if not _busy:
		_reset()
		closed.emit()


func _gui_input(event: InputEvent) -> void:
	if _busy:
		return
	# Mouse emulation also delivers single-finger drags on Web and mobile.
	var motion := event as InputEventMouseMotion
	var click := event as InputEventMouseButton
	if motion and motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_look(motion.relative * -0.003)
	elif click and click.pressed:
		if click.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_zoom(-3.0 if click.button_index == MOUSE_BUTTON_WHEEL_UP else 3.0)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.keycode == KEY_P:
		get_viewport().set_input_as_handled()
		_capture()
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("race_pause"):
		get_viewport().set_input_as_handled()
		_leave()
	elif not _busy and key and key.pressed and not key.echo:
		match key.keycode:
			KEY_R: _reset()
			_: return
		get_viewport().set_input_as_handled()


func _look(delta: Vector2) -> void:
	_yaw += delta.x
	_pitch = clampf(_pitch + delta.y, -1.5, 1.5)
	_camera.global_basis = Basis(Vector3.UP, _yaw) * _initial.basis * Basis(Vector3.RIGHT, _pitch)


func _zoom(amount: float) -> void:
	_camera.fov = clampf(_camera.fov + amount, 20.0, 95.0)
	_lens_text()


func _held(direction: String, key: Key, other: Key = KEY_NONE) -> float:
	return float((_move[direction] as Button).button_pressed or Input.is_key_pressed(key) or (other != KEY_NONE and Input.is_key_pressed(other)))


func _process(delta: float) -> void:
	if _busy or not _camera:
		return
	var horizontal := _held("Droite", KEY_D) - _held("Gauche", KEY_A, KEY_Q)
	var vertical := _held("Haut", KEY_E) - _held("Bas", KEY_C)
	var depth := _held("Arrière", KEY_S) - _held("Avant", KEY_Z, KEY_W)
	var travel := _camera.global_basis * Vector3(horizontal, 0, depth) + Vector3.UP * vertical
	var offset := _camera.global_position - _initial.origin
	_camera.global_position = _initial.origin + (offset + travel * delta * 9).limit_length(70)
	var zoom := _held("Zoom −", KEY_MINUS) - _held("Zoom +", KEY_EQUAL)
	if zoom != 0:
		_zoom(zoom * delta * 35)
	var look := Input.get_vector("ui_right", "ui_left", "ui_down", "ui_up")
	if look != Vector2.ZERO:
		_look(look * delta * 1.4)


func _capture() -> void:
	if _busy or DisplayServer.get_name() == "headless":
		return
	_busy = true
	hide()
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var filename := "Nexus-%s-%03d.png" % [Time.get_datetime_string_from_system().replace(":", "-"), Time.get_ticks_msec() % 1000]
	var path := ""
	if image and not image.is_empty():
		if OS.has_feature("web"):
			JavaScriptBridge.download_buffer(image.save_png_to_buffer(), filename, "image/png")
			path = filename
			_hint.text = "Téléchargement demandé    •    " + filename
		else:
			var folder := "user://NexusTV/"
			if DirAccess.make_dir_recursive_absolute(folder) == OK and image.save_png(folder + filename) == OK:
				path = ProjectSettings.globalize_path(folder + filename)
				_hint.text = "Photo enregistrée    •    " + filename
				_album.visible = not OS.has_feature("mobile")
	if path.is_empty():
		_hint.text = "Échec de la capture. Vérifiez le stockage disponible."
	_busy = false
	show()
	_shutter.grab_focus()
	captured.emit(path)
