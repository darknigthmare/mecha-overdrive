class_name FirstPersonOverlay
extends Control

## Presentation-only FPS layer. Physical cockpit geometry remains in 3D; this
## overlay adds restrained instruments for crewed machines and a complete,
## touch-transparent sensorium for racing bodies without an onboard pilot.

const SENSOR_COLOR := Color("72F7D4")
const COCKPIT_COLOR := Color("70DFFF")
const PANEL_COLOR := Color(0.008, 0.035, 0.052, 0.72)
const COMPACT_WIDTH := 900.0
const COMPACT_HEIGHT := 500.0

const MODULE_CHANNELS := ["left", "core", "mobility", "utility", "right", "hit_left", "hit_right"]
const MODULE_OPTIONS := ["core_id", "mobility_id", "utility_id"]
const SOCKETS := ["NOYAU", "MOBILITÉ", "UTILITAIRE"]
const SHORT_NAMES := {
	"core_balanced": "SYNCHRONE", "core_overdrive": "OVERDRIVE", "core_bastion": "BASTION",
	"core_tactical_relay": "RELAIS", "core_hive_capacitor": "RUCHE", "core_phase_lattice": "PHASE",
	"mobility_vector": "SERVOS", "mobility_sprint": "SPRINT", "mobility_adaptive": "APPUIS",
	"mobility_gyro_rail": "GYRO", "mobility_multileg": "MULTI", "mobility_phase_skates": "PATINS",
	"utility_coolant": "CRYO", "utility_aegis": "AEGIS", "utility_scanner": "SCANNER",
	"utility_command_uplink": "LIAISON", "utility_impact_ram": "ÉPERON", "utility_phase_sink": "DISSIPATEUR",
}
const COMPACT_SOCKET_NAMES := ["NOYAU", "MOB.", "UTIL."]
const SOCKET_COLORS := [Color("ffda50"), Color("60e3ff"), Color("86ffb5")]
const HIT_COLOR := Color("ff713a")

enum Fault { CLEAR, WORN, HOT }
# Compare like-for-like Vector2 components at the two inclusive/exclusive boundaries.
const DRIVE_LIMITS := Vector2(0.06, 0.80)
var _faults := Vector2i.ZERO
var _levels := PackedFloat32Array()
var _names := PackedStringArray()
var _compact := false
var _touch := false
var _navigation := false
var _controls: Control

var _spec: Dictionary = {}
var _chassis_id := "biped"
var _chassis_name := "RAPTOR R2"
var _camera_mode := "tps"
var _built := false

var _cockpit_layer: Control
var _rain: ColorRect
var _cockpit_label: Label
var _sensor_layer: Control
var _sensor_header: Label
var _sensor_left: Label
var _sensor_right: Label
var _sensor_footer: Label
var _sensor_left_panel: Control
var _sensor_right_panel: Control
var _reticle: Label
var _sight: Line2D


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	get_viewport().size_changed.connect(_layout)
	_apply_visibility()


func configure(chassis: Dictionary) -> void:
	_levels.clear()
	_chassis_id = String(chassis.get("id", "biped"))
	_chassis_name = String(chassis.get("name", _chassis_id)).to_upper()
	_spec = Dictionary(chassis.get("first_person", {})).duplicate(true) if chassis.get("first_person", {}) is Dictionary else {}
	if not _built:
		return
	var label := String(_spec.get("label", "COCKPIT TACTIQUE")).to_upper()
	_cockpit_label.text = "%s    /    %s" % [_chassis_name, label]
	_sensor_header.text = "%s    /    %s" % [_chassis_name, label]
	_sensor_footer.text = "%s // PILOTE DISTANT HOMOLOGUÉ" % label
	_apply_visibility()


func set_camera_mode(mode: String) -> void:
	_camera_mode = "fps" if mode.to_lower() == "fps" else "tps"
	_apply_visibility()


static func drive_faults(snapshot: Dictionary) -> Vector2i:
	var wear: Vector2 = snapshot.get("drive_wear", Vector2.ZERO)
	var heat: Vector2 = snapshot.get("drive_heat", Vector2.ZERO)
	var faults := Vector2i.ZERO
	for i in 2:
		if heat[i] > DRIVE_LIMITS.y:
			faults[i] = Fault.HOT
		elif wear[i] >= DRIVE_LIMITS.x:
			faults[i] = Fault.WORN
	return faults


func update_telemetry(snapshot: Dictionary) -> void:
	if not _built or _camera_mode != "fps":
		return
	if _navigation != snapshot.has("trip_label"):
		_navigation = not _navigation
		_refresh_labels()
	var precipitation := float(snapshot.get("visor_rain", 0.0))
	_rain.visible = _cockpit_layer.visible and precipitation > 0.01
	if _rain.visible:
		var glass := _rain.material as ShaderMaterial
		glass.set_shader_parameter("amount", precipitation)
		glass.set_shader_parameter("seconds", float(snapshot.get("elapsed", 0.0)))
		glass.set_shader_parameter("speed", clampf(float(snapshot.get("speed", 0.0)) / 250.0, 0.0, 1.0))
	var channels: Variant = snapshot.get("modules")
	_faults = drive_faults(snapshot if snapshot.has("drive_wear") or snapshot.has("drive_heat") or not channels is Dictionary else channels)
	_read_modules(channels)
	if not _sensor_layer.visible:
		return
	var speed := maxf(float(snapshot.get("speed", snapshot.get("speed_kmh", 0.0))), 0.0)
	_sight.visible = speed >= 1.0
	_reticle.text = "" if _sight.visible else "SYNC"
	if not _sensor_left_panel.visible:
		return
	var heat := _percent(snapshot.get("heat", snapshot.get("heat_ratio", 0.0)))
	var integrity := _integrity(snapshot)
	var steer := clampf(float(snapshot.get("steer", 0.0)), -1.0, 1.0)
	var link_quality := clampi(roundi(integrity * 0.72 + (100.0 - heat) * 0.28), 0, 100)
	_sensor_left.text = "LIAISON    %d %%\nCHALEUR   %d %%" % [link_quality, roundi(heat)]
	_sensor_right.text = "AXE   %+.2f\nCOQUE    %d %%" % [steer, roundi(integrity)]


func interface_mode() -> String:
	if _camera_mode != "fps":
		return "tps"
	return String(_spec.get("mode", "cockpit"))


func sensor_overlay_visible() -> bool:
	return is_instance_valid(_sensor_layer) and _sensor_layer.visible and visible


func _build() -> void:
	if _built:
		return
	_built = true

	_cockpit_layer = Control.new()
	_rain = ColorRect.new()
	_rain.name = "VisorDrops"
	_rain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://scripts/visual/visor_rain.gdshader")
	_rain.material = glass
	_rain.hide()
	add_child(_rain)
	_cockpit_layer.name = "CockpitInstrumentationOverlay"
	_cockpit_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cockpit_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cockpit_layer)
	_cockpit_label = _label(COCKPIT_COLOR, 13, HORIZONTAL_ALIGNMENT_CENTER)
	_cockpit_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_cockpit_label.offset_left = -260.0
	_cockpit_label.offset_right = 260.0
	_cockpit_label.offset_top = 116.0
	_cockpit_label.offset_bottom = 146.0
	_cockpit_layer.add_child(_cockpit_label)

	_sensor_layer = Control.new()
	_sensor_layer.name = "SensoriumOverlay"
	_sensor_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sensor_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sensor_layer.add_to_group("mecha_sensorium_hud")
	add_child(_sensor_layer)

	_sensor_header = _label(SENSOR_COLOR, 15, HORIZONTAL_ALIGNMENT_CENTER)
	_sensor_header.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_sensor_header.offset_left = -270.0
	_sensor_header.offset_right = 270.0
	_sensor_header.offset_top = 116.0
	_sensor_header.offset_bottom = 150.0
	_sensor_layer.add_child(_sensor_header)

	_sensor_left_panel = _diagnostic_panel(Control.PRESET_CENTER_LEFT, Vector2(24.0, -52.0), Vector2(270.0, 52.0))
	_sensor_layer.add_child(_sensor_left_panel)
	_sensor_left = _label(SENSOR_COLOR, 19, HORIZONTAL_ALIGNMENT_LEFT)
	_sensor_left.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sensor_left_panel.add_child(_sensor_left)
	_sensor_left.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)

	_sensor_right_panel = _diagnostic_panel(Control.PRESET_CENTER_RIGHT, Vector2(-270.0, -52.0), Vector2(-24.0, 52.0))
	_sensor_layer.add_child(_sensor_right_panel)
	_sensor_right = _label(SENSOR_COLOR, 19, HORIZONTAL_ALIGNMENT_RIGHT)
	_sensor_right.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sensor_right_panel.add_child(_sensor_right)
	_sensor_right.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)

	var horizon := ColorRect.new()
	horizon.color = Color(SENSOR_COLOR, 0.62)
	horizon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizon.set_anchors_preset(Control.PRESET_CENTER)
	horizon.offset_left = -132.0
	horizon.offset_right = 132.0
	horizon.offset_top = -1.0
	horizon.offset_bottom = 1.0
	_sensor_layer.add_child(horizon)
	_reticle = _label(SENSOR_COLOR, 20, HORIZONTAL_ALIGNMENT_CENTER)
	_reticle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_reticle.set_anchors_preset(Control.PRESET_CENTER)
	_reticle.offset_left = -70.0
	_reticle.offset_right = 70.0
	_reticle.offset_top = -58.0
	_reticle.offset_bottom = 70.0
	_sensor_layer.add_child(_reticle)
	# Geometry keeps the aim point identical even on systems without a
	# diamond glyph. Leave the centre open to read the next gate.
	_sight = Line2D.new()
	_sight.name="SensorSight"
	_sight.default_color = SENSOR_COLOR
	_sight.width = 2.4
	_sight.points = PackedVector2Array([Vector2(70,46),Vector2(82,58),Vector2(70,70),Vector2(58,58),Vector2(70,46)])
	_sight.antialiased = true
	_reticle.add_child(_sight)

	_sensor_footer = _label(SENSOR_COLOR, 12, HORIZONTAL_ALIGNMENT_CENTER)
	_sensor_footer.set_anchors_preset(Control.PRESET_CENTER)
	_sensor_footer.offset_left = -270.0
	_sensor_footer.offset_right = 270.0
	_sensor_footer.offset_top = 92.0
	_sensor_footer.offset_bottom = 120.0
	_sensor_layer.add_child(_sensor_footer)
	_add_corner_brackets()
	_layout()


func _diagnostic_panel(preset: LayoutPreset, top_left: Vector2, bottom_right: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_preset(preset)
	panel.offset_left = top_left.x
	panel.offset_top = top_left.y
	panel.offset_right = bottom_right.x
	panel.offset_bottom = bottom_right.y
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.border_color = Color(SENSOR_COLOR, 0.46)
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	panel.add_theme_stylebox_override(&"panel", style)
	return panel


func _add_corner_brackets() -> void:
	for horizontal_right: bool in [false, true]:
		for vertical_bottom: bool in [false, true]:
			var horizontal := ColorRect.new()
			horizontal.color = Color(SENSOR_COLOR, 0.72)
			horizontal.mouse_filter = Control.MOUSE_FILTER_IGNORE
			horizontal.set_anchors_preset(_corner_preset(horizontal_right, vertical_bottom))
			horizontal.offset_left = -54.0 if horizontal_right else 24.0
			horizontal.offset_right = -24.0 if horizontal_right else 54.0
			horizontal.offset_top = -26.0 if vertical_bottom else 24.0
			horizontal.offset_bottom = -24.0 if vertical_bottom else 26.0
			_sensor_layer.add_child(horizontal)
			var vertical := ColorRect.new()
			vertical.color = Color(SENSOR_COLOR, 0.72)
			vertical.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vertical.set_anchors_preset(_corner_preset(horizontal_right, vertical_bottom))
			vertical.offset_left = -26.0 if horizontal_right else 24.0
			vertical.offset_right = -24.0 if horizontal_right else 26.0
			vertical.offset_top = -54.0 if vertical_bottom else 24.0
			vertical.offset_bottom = -24.0 if vertical_bottom else 54.0
			_sensor_layer.add_child(vertical)


func _corner_preset(right: bool, bottom: bool) -> LayoutPreset:
	if right:
		return Control.PRESET_BOTTOM_RIGHT if bottom else Control.PRESET_TOP_RIGHT
	return Control.PRESET_BOTTOM_LEFT if bottom else Control.PRESET_TOP_LEFT


func _label(color: Color, font_size: int, alignment: HorizontalAlignment) -> Label:
	var result := Label.new()
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.horizontal_alignment = alignment
	result.add_theme_color_override(&"font_color", color)
	result.add_theme_color_override(&"font_shadow_color", Color(0.0, 0.08, 0.10, 0.92))
	result.add_theme_constant_override(&"shadow_offset_x", 1)
	result.add_theme_constant_override(&"shadow_offset_y", 2)
	result.add_theme_font_size_override(&"font_size", font_size)
	return result


func _layout() -> void:
	if not _built or _sensor_left_panel == null:
		return
	var size := get_viewport_rect().size
	# Web stretch can keep the logical project resolution while the browser
	# canvas is physically smaller. Use the tightest surface so mobile sensor
	# diagnostics never shrink into unreadable edge panels.
	var window_size := Vector2(DisplayServer.window_get_size())
	if window_size.x > 0.0 and window_size.y > 0.0:
		size.x = minf(size.x, window_size.x)
		size.y = minf(size.y, window_size.y)
	_compact = size.x < COMPACT_WIDTH or size.y < COMPACT_HEIGHT
	_sensor_left_panel.visible = not _compact
	_sensor_right_panel.visible = not _compact
	_sensor_header.offset_top = 152.0
	_sensor_header.offset_bottom = _sensor_header.offset_top + 30.0
	_sensor_header.add_theme_font_size_override(&"font_size", 18 if _compact else 19)
	_cockpit_label.offset_top = 152.0
	_cockpit_label.offset_bottom = _cockpit_label.offset_top + 28.0
	_cockpit_label.add_theme_font_size_override(&"font_size", 16 if _compact else 19)
	_sensor_footer.visible = not _compact
	_refresh_labels()
	queue_redraw()


func _apply_visibility() -> void:
	if not _built:
		return
	var fps := _camera_mode == "fps"
	if not fps and not _levels.is_empty():
		_faults = Vector2i.ZERO
		_levels.clear()
		_refresh_labels()
		queue_redraw()
	var sensorium := String(_spec.get("mode", "cockpit")) == "sensorium"
	visible = fps
	if not fps or sensorium:
		_rain.hide()
	_cockpit_layer.visible = fps and not sensorium
	_sensor_layer.visible = fps and sensorium


func _percent(value: Variant) -> float:
	var number := float(value)
	return clampf(number * 100.0 if number <= 1.0 else number, 0.0, 100.0)


func _integrity(snapshot: Dictionary) -> float:
	if snapshot.has("armor_ratio"):
		return _percent(snapshot.get("armor_ratio", 1.0))
	var armor := float(snapshot.get("armor", 100.0))
	var maximum := maxf(float(snapshot.get("max_armor", 100.0)), 0.001)
	return clampf(armor / maximum * 100.0, 0.0, 100.0)


func _refresh_labels() -> void:
	var active := not _levels.is_empty()
	# The instrument strip takes the identification line on touch devices.
	_cockpit_label.visible = not _navigation and (not active or not (_touch or _compact))
	_sensor_header.visible = _cockpit_label.visible
	_sensor_left_panel.visible = not _compact and not active
	_sensor_right_panel.visible = _sensor_left_panel.visible
	_sensor_footer.visible = _sensor_left_panel.visible


func _read_modules(value: Variant) -> void:
	if _controls == null:
		_controls = get_node_or_null("../MobileTouchControls") as Control
	var was_touch := _touch
	_touch = _controls != null and _controls.visible
	var was_empty := _levels.is_empty()
	if value is Dictionary and not (value as Dictionary).is_empty():
		var modules: Dictionary = value
		_levels.resize(MODULE_CHANNELS.size())
		for i in MODULE_CHANNELS.size():
			var reading: float = float(modules.get(MODULE_CHANNELS[i], 0.0))
			_levels[i] = clampf(reading, 0.0, 1.0) if is_finite(reading) else 0.0
		_names.resize(MODULE_OPTIONS.size())
		for i in MODULE_OPTIONS.size():
			_names[i] = String(SHORT_NAMES.get(modules.get(MODULE_OPTIONS[i], ""), SOCKETS[i]))
	else:
		_levels.clear()
	if was_empty != _levels.is_empty() or was_touch != _touch:
		_refresh_labels()
	# Values are smoothed once by the mechanical rig. No flashing or
	# independent interpolation here, so pause also freezes the instruments.
	if not _levels.is_empty() or not was_empty:
		queue_redraw()


func _instrument_rect() -> Rect2:
	var upper := _touch or _compact
	var width := minf(1080.0 if _compact else 832.0, size.x * (0.56 if size.x > size.y else 0.89))
	var height := minf(width * 0.106, size.y * 0.085)
	var y := size.y - height - size.y * 0.024
	if _navigation and upper:
		width = minf(width,size.x*0.39)
		height = minf(width*0.138,size.y*0.070)
		y = size.y - height - size.y * (0.128 if _touch else 0.022)
	elif upper:
		y = clampf(size.y * 0.124, 66.0, 142.0)
		if size.x <= size.y:
			y = minf(114.0, size.y * 0.126)
	return Rect2(0.5 * (size.x - width), y, width, height)


func _draw() -> void:
	if _levels.is_empty() or _camera_mode != "fps":
		return
	var box := _instrument_rect()
	var h := box.size.y
	var w := box.size.x
	var hue := SENSOR_COLOR if _sensor_layer.visible else COCKPIT_COLOR
	var font := get_theme_default_font()
	draw_set_transform(box.position)
	var bevel := h * 0.35
	var shell := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w - bevel, h), Vector2(bevel, h)])
	draw_colored_polygon(shell, Color("051321f2"))
	draw_line(Vector2.ZERO, Vector2(w, 0), Color(hue, 0.90), 2)
	var inset := h * 0.46
	var cell := (w - 2.0 * inset) / 5.0
	var text_size := maxi(10, roundi(minf(h * 0.35, cell * (0.18 if _compact else 0.128))))
	for i in 5:
		var x := inset + cell * i
		var lateral := i == 0 or i == 4
		var tint: Color = hue if lateral else SOCKET_COLORS[i - 1]
		var label: String
		if lateral:
			var side := "G" if i == 0 else "D"
			var hit := _levels[5 if i == 0 else 6] > 0.04
			var fault := _faults[0 if i == 0 else 1]
			if hit or fault:
				tint = HIT_COLOR if hit or fault == Fault.WORN else Color("ffd455")
			label = "CHOC " + side if hit else "%s  %d %%" % [side, roundi(_levels[i] * 100.0)]
			if fault:
				draw_rect(Rect2(x, 0, cell, 0.90 * h), Color(tint, 0.12))
				draw_line(Vector2(x, 0), Vector2(x + cell, 0), tint, 4)
		else:
			label = _names[i - 1] if not _compact else COMPACT_SOCKET_NAMES[i - 1]
		draw_string(font, Vector2(x, h * 0.48), label, HORIZONTAL_ALIGNMENT_CENTER, cell, text_size, tint)
		var bar := Rect2(x + cell * 0.08, h * 0.64, cell * 0.84, h * 0.125)
		draw_rect(bar, Color(tint, 0.19))
		if i == 0:
			bar.position.x += bar.size.x * (1.0 - _levels[i])
		bar.size.x *= _levels[i]
		draw_rect(bar, tint)
		if i > 0:
			draw_line(Vector2(x, h * 0.20), Vector2(x, h * 0.80), Color(hue, 0.20), 1.0)
