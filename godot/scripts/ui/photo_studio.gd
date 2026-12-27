extends Control

## Frozen race, freely movable spectator camera. Every transform stays local
## to this shot and the transport restores its tracked shot on return.
signal closed
signal light_changed(sun: String, weather: String)
const Course := preload("res://scripts/world/frontier_course.gd")
const LIGHT := {"cycle":"CYCLE","day":"JOUR","sunset":"COUCHANT","night":"NUIT"}
const SKY := {"auto":"ACTUEL","clear":"CALME","front":"TEMPÊTE"}
const POSES := ["LIBRE","PORTRAIT","FLANC","ENVOL","PANORAMA"]
var _framing := 0
var _chart: Course
var _pilot: Transform3D
var _base: Transform3D
var _phase := "cycle"
var _weather := "auto"
var _frame: Button
var _sun: Button
var _sky: Button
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
var _clean := false
var _dragged := 0.0
var _album_ready := false
var _toggle: Button
var _pad := -1
var _yaw := 0.0
var _pitch := 0.0


func open(camera: Camera3D, territory: Course = null, pilot := Transform3D.IDENTITY, phase := "cycle") -> void:
	_chart = territory
	_pilot = pilot
	_phase = phase if phase in LIGHT else "cycle"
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
	_toggle = _button("Preview", "MASQUER")
	_toggle.pressed.connect(_preview)
	_toggle.tooltip_text = "H ou Y pour masquer. Toucher l’image pour revenir."
	_album = _button("Album", "OUVRIR LE DOSSIER")
	_album.visible = false
	_album.pressed.connect(func() -> void: OS.shell_open(ProjectSettings.globalize_path("user://NexusTV/")))
	if _chart:
		_frame = _button("Scene","")
		_sun = _button("Phase","")
		_sky = _button("Weather","")
		_frame.pressed.connect(_compose)
		_sun.pressed.connect(_light)
		_sky.pressed.connect(_front)
		_caption()
		_hint.text="Glisser pour viser    •    ZQSD / WASD pour voler    •    Les réglages s’appliquent à la photo."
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
	if portrait or size.x < 1380.0:
		_shutter.position = Vector2((size.x - 280) / 2, y - (235 if portrait else 16))
		_toggle.size = Vector2(220,82)
		_toggle.position = Vector2((size.x-220)/2,_shutter.position.y-98)
	else:
		_shutter.position = Vector2(size.x/2 - 270, y - 54)
		_toggle.size = Vector2(230,100)
		_toggle.position = _shutter.position+Vector2(300,0)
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
	if _chart:
		var slot := minf(408.0,(size.x-110.0)/3.0)
		var x := (size.x-slot*3.0-32.0)*0.5
		for button: Button in [_frame,_sun,_sky]:
			button.position=Vector2(x,233.0)
			button.size=Vector2(slot,85)
			button.add_theme_font_size_override("font_size",26 if slot>354 else 20)
			x+=slot+16
		_album.position.y=340


func _caption() -> void:
	_frame.text = "PLAN   /   "+POSES[_framing]
	_sun.text = "SOLEIL   /   "+LIGHT[_phase]
	_sky.text = "CIEL   /   "+SKY[_weather]


func _light() -> void:
	_phase = LIGHT.keys()[(LIGHT.keys().find(_phase)+1)%LIGHT.size()]
	light_changed.emit(_phase,_weather)
	_caption()


func _front() -> void:
	_weather = SKY.keys()[(SKY.keys().find(_weather)+1)%SKY.size()]
	light_changed.emit(_phase,_weather)
	_caption()


func _limit(pos: Vector3) -> Vector3:
	var xz := Vector2(pos.x,pos.z).clampf(-Course.EDGE,Course.EDGE)
	for rock in _chart.nearby(xz):
		var middle := Vector2(rock.x,rock.y)
		if middle.distance_to(xz)<rock.z+2.5:
			xz=middle+middle.direction_to(xz)*(rock.z+2.5)
	var height := _chart.height(xz)
	# Avoid both the terrain and the relief above the player. A
	# deliberate margin keeps the lens clear during a side approach.
	var ceiling := 120.0
	for roof in _chart.galleries:
		if roof.bounds.has_point(xz):
			var delta := xz-roof.center
			var slice := roof.section(roof.x_axis.dot(delta)/roof.half)
			if absf(roof.z_axis.dot(delta)-slice.x)<slice.y+16.0:
				ceiling=height+18.0
	return Vector3(xz.x,clampf(pos.y,height+0.85,ceiling),xz.y)


func _compose() -> void:
	_framing = (_framing+1)%POSES.size()
	if not _framing:
		_reset()
		return
	var offsets := [Vector3.ZERO,Vector3(7.5,2.1,-11),Vector3(-13,2.7,3.8),Vector3(5,15,12),Vector3(-24,28,47)]
	_camera.global_position = _limit(_pilot*Vector3(offsets[_framing]))
	_camera.look_at(_pilot.origin+Vector3.UP*1.72)
	_camera.fov = [72,42,38,53,64][_framing]
	_base = _camera.global_transform
	_yaw=0.0
	_pitch=0.0
	_lens_text()
	_caption()


func _reset() -> void:
	_camera.global_transform = _initial
	_base = _initial
	_framing = 0
	if _chart:
		_caption()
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


func _preview() -> void:
	if _busy:
		return
	_clean = not _clean
	for child: Control in get_children():
		child.visible = not _clean and (child!=_album or _album_ready)
	if _clean:
		drag_release()
	else:
		_shutter.grab_focus()


func drag_release() -> void:
	_dragged = 0.0
	for button: Button in _move.values():
		button.set_pressed_no_signal(false)


func _gui_input(event: InputEvent) -> void:
	if _busy:
		return
	# Mouse emulation also delivers single-finger drags on Web and mobile.
	var motion := event as InputEventMouseMotion
	var click := event as InputEventMouseButton
	if motion and motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_dragged+=motion.relative.length()
		_look(motion.relative * -0.003)
	elif _clean and click and click.button_index==MOUSE_BUTTON_LEFT:
		if click.pressed:
			_dragged=0.0
		elif _dragged<9.0:
			_preview()
	elif click and click.pressed:
		if click.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_zoom(-3.0 if click.button_index == MOUSE_BUTTON_WHEEL_UP else 3.0)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	if event is InputEventJoypadMotion or pad:
		_pad = event.device
	if (key and key.pressed and not key.echo and key.keycode == KEY_H) or (pad and pad.pressed and pad.button_index==JOY_BUTTON_Y):
		get_viewport().set_input_as_handled()
		_preview()
	elif (key and key.pressed and not key.echo and key.keycode == KEY_P) or (_clean and pad and pad.pressed and pad.button_index==JOY_BUTTON_A):
		get_viewport().set_input_as_handled()
		_capture()
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("race_pause") or (pad and pad.pressed and pad.button_index==JOY_BUTTON_B):
		get_viewport().set_input_as_handled()
		if _clean:
			_preview()
		else:
			_leave()
	elif not _busy and key and key.pressed and not key.echo:
		match key.keycode:
			KEY_R: _reset()
			_: return
		get_viewport().set_input_as_handled()


func _look(delta: Vector2) -> void:
	_yaw += delta.x
	_pitch = clampf(_pitch + delta.y, -1.5, 1.5)
	_camera.global_basis = Basis(Vector3.UP, _yaw) * _base.basis * Basis(Vector3.RIGHT, _pitch)


func _zoom(amount: float) -> void:
	_camera.fov = clampf(_camera.fov + amount, 20.0, 95.0)
	_lens_text()


func _held(direction: String, key: Key, other: Key = KEY_NONE) -> float:
	return float((_move[direction] as Button).button_pressed or Input.is_key_pressed(key) or (other != KEY_NONE and Input.is_key_pressed(other)))


func _stick(x: JoyAxis,y: JoyAxis) -> Vector2:
	var raw := Vector2(Input.get_joy_axis(_pad,x),Input.get_joy_axis(_pad,y))
	return raw.normalized()*clampf((raw.length()-0.20)/0.80,0.0,1.0)


func _process(delta: float) -> void:
	if _busy or not _camera:
		return
	var horizontal := _held("Droite", KEY_D) - _held("Gauche", KEY_A, KEY_Q)
	var vertical := _held("Haut", KEY_E) - _held("Bas", KEY_C)
	var depth := _held("Arrière", KEY_S) - _held("Avant", KEY_Z, KEY_W)
	var look := Vector2(float(Input.is_key_pressed(KEY_LEFT))-float(Input.is_key_pressed(KEY_RIGHT)),float(Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_UP)))
	if _pad>=0 and Input.get_connected_joypads().has(_pad):
		var travel_stick := _stick(JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y)
		horizontal+=travel_stick.x
		depth+=travel_stick.y
		var aim := _stick(JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y)
		look-=aim
		vertical+=Input.get_joy_axis(_pad,JOY_AXIS_TRIGGER_RIGHT)-Input.get_joy_axis(_pad,JOY_AXIS_TRIGGER_LEFT)
	var travel := _camera.global_basis * Vector3(horizontal, 0, depth) + Vector3.UP * vertical
	var offset := _camera.global_position - _initial.origin
	if not travel.is_zero_approx():
		var position_wanted := _initial.origin + (offset + travel * delta * (17 if _chart else 9)).limit_length(95 if _chart else 70)
		_camera.global_position = _limit(position_wanted) if _chart else position_wanted
	var zoom := _held("Zoom −", KEY_MINUS) - _held("Zoom +", KEY_EQUAL)
	if zoom != 0:
		_zoom(zoom * delta * 35)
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
				_album_ready = not OS.has_feature("mobile")
				_album.visible = _album_ready and not _clean
	if path.is_empty():
		_hint.text = "Échec de la capture. Vérifiez le stockage disponible."
	_busy = false
	show()
	if _clean:
		_preview()
	_shutter.grab_focus()
	captured.emit(path)
