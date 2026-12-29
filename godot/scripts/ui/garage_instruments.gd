extends RefCounted

## Monochrome pictograms remain tintable in high contrast and while selected.
const UI := preload("res://scripts/ui/ui_theme.gd")
const PATHS := {
	"fleet": "M3 9 16 3 29 9 16 15Z M3 15 16 21 29 15 M3 21 16 27 29 21",
	"drive": "M3 10H9 M1 16H7 M3 22H9 M28 16A9 9 0 1 1 10 16A9 9 0 1 1 28 16Z M22 16A3 3 0 1 1 16 16A3 3 0 1 1 22 16Z",
	"modules": "M5 5H13V13H5Z M19 5H27V13H19Z M5 19H13V27H5Z M19 23H27 M23 19V27",
	"paint": "M6 4H26V12H6Z M26 8H29V16L16 19V22 M14 22H18V29H14Z",
	"upgrades": "M5 24 16 15 27 24 M5 15 16 6 27 15",
	"specs": "M4 28H28 M7 22V14 M16 22V5 M25 22V10",
	"camera": "M3 9H10L12 5H20L22 9H29V26H3Z M22 17A6 6 0 1 1 10 17A6 6 0 1 1 22 17Z",
	"bench": "M2 17H8L12 5L19 27L23 14L25 17H30",
	"back": "M27 16H5 M15 6 5 16 15 26",
	"close": "M7 7 25 25 M7 25 25 7",
}

static func icon(key: String) -> Texture2D:
	var glyph := Image.new()
	var path := String(PATHS[key])
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32"><path d="%s" stroke="#fff" stroke-width="2.55" stroke-linecap="round" stroke-linejoin="round" fill="none"/></svg>' % path
	if glyph.load_svg_from_string(svg, 2.0) != OK:
		return null
	glyph.generate_mipmaps()
	return ImageTexture.create_from_image(glyph)

static func decorate(button: Button, key: String) -> void:
	button.icon = icon(key)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_constant_override(&"h_separation", 13)
	button.add_theme_constant_override(&"icon_max_width", 32)
	button.add_theme_color_override(&"icon_normal_color", UI.CYAN)
	button.add_theme_color_override(&"icon_hover_color", UI.TEXT)
	button.add_theme_color_override(&"icon_focus_color", Color.WHITE)

## The dock is a continuous strip. Selected tabs still use the shared
## PrimaryButton style so controller focus remains distinct from selection.
static func apply(theme: Theme, contrast: bool) -> void:
	theme.set_type_variation(&"DockTab", &"Button")
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var shape := theme.get_stylebox(state, "Button").duplicate() as StyleBoxFlat
		if state == "normal":
			shape.bg_color = Color.BLACK if contrast else Color.TRANSPARENT
			shape.border_width_bottom = 0
		if state == "focus":
			shape.bg_color = Color(UI.YELLOW,0.12)
			shape.draw_center = true
			shape.set_border_width_all(0)
			shape.border_width_bottom = 5
			shape.border_width_left = 3
		shape.set_content_margin_all(10)
		theme.set_stylebox(state, &"DockTab", shape)
	theme.set_color(&"font_focus_color",&"DockTab",UI.YELLOW)
	theme.set_color(&"font_color", &"MutedLabel", UI.TEXT if contrast else UI.MUTED)


static func gradient(panel: PanelContainer, top: bool, strong: bool) -> void:
	var margin := StyleBoxEmpty.new()
	margin.set_content_margin_all(18)
	panel.add_theme_stylebox_override(&"panel", margin)
	panel.draw.connect(_rail.bind(panel,top,strong))


static func _rail(panel: Control, top: bool, strong: bool) -> void:
	var edge := Color.BLACK if strong else Color(UI.BACKGROUND,0.98)
	var glass := Color.BLACK if strong else Color(UI.SURFACE,0.86)
	UI.Lens.shade(panel,Rect2(Vector2.ZERO,panel.size),edge if top else glass,glass if top else edge)
	var base := Vector2(18,panel.size.y-2 if top else 1)
	panel.draw_line(base,base + Vector2(panel.size.x-36,0),Color(UI.MUTED,0.5),2)
	panel.draw_line(base,base + Vector2(96,0),UI.YELLOW,4)
