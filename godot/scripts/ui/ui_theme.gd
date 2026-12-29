extends RefCounted
class_name MechaUITheme

## Native controls on the secondary consoles share the type and alloys
## of the stand. Keep custom CanvasItem text outside the theme's font scope.
const TYPE := preload("res://assets/stand/BarlowCondensed-Bold.ttf")
const SPEED := preload("res://assets/stand/BarlowCondensed-BoldItalic.ttf")
const Lens := preload("res://scripts/ui/visor_hud.gd")
const BACKGROUND := Color("080b0f")
const SURFACE := Color("11171c")
const SURFACE_RAISED := Color("222a30")
const TEXT := Color("f5f6ef")
const MUTED := Color("b9c9ce")
const CYAN := Color("9ee8ef")
const YELLOW := Color("ffac46")
const ORANGE := Color("ff9856")
const RED := Color("ff7869")
const GREEN := Color("96e6c1")


static func create_theme(settings: Dictionary = {}) -> Theme:
	var high_contrast: bool = bool(_setting(settings, "high_contrast", "highContrast", false))
	var large_text: bool = bool(_setting(settings, "large_text", "largeText", false))
	var scale := 1.18 if large_text else 1.0
	var palette := _palette(high_contrast)
	var theme := Theme.new()

	theme.set_default_font_size(roundi(19.0 * scale))
	for kind: StringName in [&"Label", &"Button", &"LineEdit", &"ItemList", &"PopupMenu", &"OptionButton", &"CheckButton"]:
		theme.set_font(&"font", kind, TYPE)
	theme.set_font(&"font", &"DisplayLabel", SPEED)
	theme.set_font(&"font", &"TitleLabel", SPEED)
	theme.set_font(&"font", &"MetricLabel", SPEED)
	theme.set_color(&"font_color", &"Label", palette.text)
	theme.set_color(&"font_shadow_color", &"Label", Color(0.0, 0.0, 0.0, 0.72))
	theme.set_constant(&"shadow_offset_x", &"Label", 1)
	theme.set_constant(&"shadow_offset_y", &"Label", 2)

	_add_label_variations(theme, palette, scale)
	_add_panel_variations(theme, palette)
	_add_button_variations(theme, palette, scale)
	_add_form_controls(theme, palette, scale)
	return theme


static func motion_duration(settings: Dictionary, normal_duration: float = 0.22) -> float:
	return 0.0 if bool(_setting(settings, "reduced_motion", "reducedMotion", false)) else normal_duration


static func connect_focus_chain(controls: Array[Control], horizontal: bool = false) -> void:
	var usable: Array[Control] = []
	for control in controls:
		if is_instance_valid(control) and control.visible and not control.is_queued_for_deletion():
			control.focus_mode = Control.FOCUS_ALL
			usable.append(control)
	if usable.is_empty():
		return

	for index in usable.size():
		var current := usable[index]
		var previous := usable[(index - 1 + usable.size()) % usable.size()]
		var following := usable[(index + 1) % usable.size()]
		current.focus_previous = current.get_path_to(previous)
		current.focus_next = current.get_path_to(following)
		if horizontal:
			current.focus_neighbor_left = current.get_path_to(previous)
			current.focus_neighbor_right = current.get_path_to(following)
		else:
			current.focus_neighbor_top = current.get_path_to(previous)
			current.focus_neighbor_bottom = current.get_path_to(following)


static func _palette(high_contrast: bool) -> Dictionary:
	if high_contrast:
		return {
			"background": Color.BLACK,
			"surface": Color("#05070b"),
			"raised": Color("#101820"),
			"text": Color.WHITE,
			"muted": Color("#d7e2e8"),
			"line": Color(1.0, 1.0, 1.0, 0.58),
			"focus": YELLOW,
		}
	return {
		"background": BACKGROUND,
		"surface": SURFACE,
		"raised": SURFACE_RAISED,
		"text": TEXT,
		"muted": MUTED,
		"line": Color(MUTED, 0.32),
		"focus": YELLOW,
	}


static func _add_label_variations(theme: Theme, palette: Dictionary, scale: float) -> void:
	_set_variation(theme, &"DisplayLabel", &"Label")
	theme.set_font_size(&"font_size", &"DisplayLabel", roundi(58.0 * scale))
	theme.set_color(&"font_color", &"DisplayLabel", palette.text)

	_set_variation(theme, &"TitleLabel", &"Label")
	theme.set_font_size(&"font_size", &"TitleLabel", roundi(34.0 * scale))
	theme.set_color(&"font_color", &"TitleLabel", palette.text)

	_set_variation(theme, &"SectionLabel", &"Label")
	theme.set_font_size(&"font_size", &"SectionLabel", roundi(22.0 * scale))
	theme.set_color(&"font_color", &"SectionLabel", palette.text)

	_set_variation(theme, &"EyebrowLabel", &"Label")
	theme.set_font_size(&"font_size", &"EyebrowLabel", roundi(16.0 * scale))
	theme.set_color(&"font_color", &"EyebrowLabel", CYAN)

	_set_variation(theme, &"MutedLabel", &"Label")
	theme.set_font_size(&"font_size", &"MutedLabel", roundi(17.0 * scale))
	theme.set_color(&"font_color", &"MutedLabel", palette.muted)

	_set_variation(theme, &"MetricLabel", &"Label")
	theme.set_font_size(&"font_size", &"MetricLabel", roundi(24.0 * scale))
	theme.set_color(&"font_color", &"MetricLabel", YELLOW)

	_set_variation(theme, &"WarningLabel", &"Label")
	theme.set_color(&"font_color", &"WarningLabel", RED)


static func _add_panel_variations(theme: Theme, palette: Dictionary) -> void:
	var strong: bool = palette.background == Color.BLACK
	theme.set_stylebox(&"panel", &"PanelContainer", _plate(palette.surface, palette.line, 22))
	for kind: StringName in [&"HeroPanel", &"CardPanel", &"GarageHudPanel", &"GarageStagePanel", &"DangerPanel"]:
		_set_variation(theme, kind, &"PanelContainer")
	theme.set_stylebox(&"panel", &"HeroPanel", _plate(Color(palette.surface, 0.98), YELLOW, 32))
	theme.set_stylebox(&"panel", &"CardPanel", _plate(Color(palette.raised, 0.94), palette.line, 18))
	theme.set_stylebox(&"panel", &"GarageHudPanel", _plate(Color(palette.raised, 0.99 if strong else 0.82), CYAN, 18))
	theme.set_stylebox(&"panel", &"GarageStagePanel", _plate(Color(palette.surface, 0.64 if strong else 0.22), palette.line, 18))
	theme.set_stylebox(&"panel", &"DangerPanel", _plate(Color(RED, 0.10), RED, 18))


static func _add_button_variations(theme: Theme, palette: Dictionary, scale: float) -> void:
	var strong: bool = palette.background == Color.BLACK
	var surface := Color(palette.surface, 1.0 if strong else 0.76)
	var rail := Color(palette.line, 0.76 if strong else 0.35)
	for kind: StringName in [&"Button", &"PrimaryButton", &"DangerButton", &"CardButton", &"OptionButton"]:
		if kind not in [&"Button", &"OptionButton"]:
			_set_variation(theme, kind, &"Button")
		var primary := kind == &"PrimaryButton"
		var danger := kind == &"DangerButton"
		var accent := RED if danger else CYAN
		var text: Color = BACKGROUND if primary else (Color("ffc7bd") if danger else palette.text)
		var normal := YELLOW if primary else (Color("381d1c") if danger else surface)
		var edge := YELLOW if primary else (RED if danger else rail)
		var hover := Color("ffcb80") if primary else (Color("542722") if danger else Color("313f45"))
		var pressed := ORANGE if primary else (Color("532620") if danger else Color("27363b"))
		theme.set_stylebox(&"normal", kind, _key(normal, edge))
		theme.set_stylebox(&"hover", kind, _key(hover, TEXT if primary else accent))
		var active := _key(pressed, TEXT if primary else YELLOW)
		active.border_width_bottom = 4
		theme.set_stylebox(&"pressed", kind, active)
		theme.set_stylebox(&"hover_pressed", kind, active)
		theme.set_stylebox(&"disabled", kind, _key(Color(palette.surface, 0.68), palette.line))
		theme.set_stylebox(&"focus", kind, _focus(TEXT if primary else palette.focus, true))
		theme.set_color(&"font_color", kind, text)
		theme.set_color(&"font_focus_color", kind, text)
		theme.set_color(&"font_hover_color", kind, BACKGROUND if primary else Color.WHITE)
		theme.set_color(&"font_pressed_color", kind, text)
		theme.set_color(&"font_hover_pressed_color", kind, text)
		theme.set_color(&"font_disabled_color", kind, Color(palette.muted, 0.86 if strong else 0.65))
		theme.set_constant(&"outline_size", kind, 0)
	theme.set_font_size(&"font_size", &"Button", roundi(20.0 * scale))


static func _add_form_controls(theme: Theme, palette: Dictionary, scale: float) -> void:
	for kind: StringName in [&"CheckButton", &"OptionButton", &"LineEdit", &"PopupMenu", &"ItemList"]:
		theme.set_font_size(&"font_size", kind, roundi(19.0 * scale))
		theme.set_color(&"font_color", kind, palette.text)
		theme.set_color(&"font_hover_color", kind, Color.WHITE)
		theme.set_color(&"font_focus_color", kind, Color.WHITE)
	theme.set_stylebox(&"normal", &"LineEdit", _plate(palette.surface, CYAN, 9))
	theme.set_stylebox(&"focus", &"LineEdit", _focus(palette.focus))
	theme.set_color(&"caret_color", &"LineEdit", YELLOW)
	theme.set_stylebox(&"panel", &"PopupMenu", _plate(palette.surface, CYAN, 9))
	theme.set_stylebox(&"hover", &"PopupMenu", _plate(Color("35464c"), YELLOW, 2))
	theme.set_stylebox(&"background", &"ProgressBar", _plate(Color(MUTED,0.19), Color.TRANSPARENT, 0))
	theme.set_stylebox(&"fill", &"ProgressBar", _plate(CYAN, Color.TRANSPARENT, 0))
	theme.set_color(&"font_color", &"ProgressBar", palette.text)
	theme.set_font_size(&"font_size", &"ProgressBar", roundi(16.0 * scale))
	theme.set_stylebox(&"panel", &"ItemList", _plate(Color(palette.surface, 0.76), palette.line, 8))
	for state: StringName in [&"selected", &"selected_focus", &"hovered_selected", &"hovered_selected_focus"]:
		var marked := _plate(Color(YELLOW, 0.15), YELLOW, 0)
		marked.border_width_left = 4
		theme.set_stylebox(state, &"ItemList", marked)
	theme.set_stylebox(&"focus", &"ItemList", _focus(palette.focus))
	theme.set_color(&"font_selected_color", &"ItemList", TEXT)


static func _plate(color: Color, border: Color, padding: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.border_width_top = 1 if border.a > 0 else 0
	box.set_content_margin_all(padding)
	return box


static func _key(color: Color, border: Color) -> StyleBoxFlat:
	var box := _plate(color, border, 9)
	box.border_width_top = 0
	box.border_width_bottom = 2
	box.content_margin_left = 16
	box.content_margin_right = 16
	box.skew = Vector2(-0.075,0)
	return box


static func _focus(color: Color, angled := false) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = color
	box.set_border_width_all(3)
	box.border_width_left = 6
	if angled: box.skew = Vector2(-0.075,0)
	return box


## A drawing callback preserves PanelContainer's intrinsic size. The clipped
## lower corner is visual only, so the complete native hit areas stay usable.
static func instrument(panel: PanelContainer, accent: Color, strong: bool, padding := 20.0) -> void:
	var margin := StyleBoxEmpty.new()
	margin.set_content_margin_all(padding)
	panel.add_theme_stylebox_override(&"panel", margin)
	panel.draw.connect(_instrument_draw.bind(panel,accent,strong))


static func _instrument_draw(panel: PanelContainer, accent: Color, strong: bool) -> void:
	var end := panel.size
	if end.x < 32 or end.y < 32: return
	var edge := Color.BLACK if strong else Color(BACKGROUND,0.98)
	Lens.plate(panel,Rect2(Vector2.ZERO,end),Color.BLACK if strong else Color("1b2328f9"),edge,22.0)
	panel.draw_line(Vector2.ZERO,Vector2(end.x,0),Color(MUTED,0.55),2.0)
	panel.draw_line(Vector2.ZERO,Vector2(minf(end.x,112.0),0),accent,5.0)
	panel.draw_polyline([Vector2(0,end.y),end-Vector2(22,0),end-Vector2(0,22)],Color(MUTED,0.45),2.0,true)


static func _set_variation(theme: Theme, variation: StringName, base_type: StringName) -> void:
	theme.set_type_variation(variation, base_type)


static func _setting(settings: Dictionary, snake_case: String, camel_case: String, fallback: Variant) -> Variant:
	if settings.has(snake_case):
		return settings[snake_case]
	if settings.has(camel_case):
		return settings[camel_case]
	return fallback
