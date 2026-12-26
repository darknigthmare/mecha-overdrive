extends RefCounted

## Monochrome pictograms remain tintable in high contrast and while selected.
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
	button.add_theme_color_override(&"icon_normal_color", Color("76e5fa"))
	button.add_theme_color_override(&"icon_hover_color", Color("cdf7ff"))
	button.add_theme_color_override(&"icon_focus_color", Color.WHITE)

static func apply(theme: Theme, contrast: bool) -> void:
	var typeface := FontVariation.new()
	typeface.base_font = ThemeDB.fallback_font
	typeface.variation_embolden = 0.65
	typeface.variation_transform = Transform2D(Vector2(1, 0.13), Vector2.DOWN, Vector2.ZERO)
	theme.set_font(&"font", &"TitleLabel", typeface)
	theme.set_font(&"font", &"MetricLabel", typeface)
	var base := Color("020811") if contrast else Color("112439")
	for kind: StringName in [&"OptionButton", &"Button", &"PrimaryButton"]:
		var primary := kind == &"PrimaryButton"
		for state: StringName in [&"normal", &"hover", &"pressed", &"focus"]:
			var skin := StyleBoxFlat.new()
			skin.content_margin_left = 17
			skin.content_margin_right = 17
			skin.content_margin_top = 9
			skin.content_margin_bottom = 9
			skin.set_corner_radius_all(3)
			var focused := state == &"focus"
			var highlighted := state != &"normal"
			skin.bg_color = Color("21465f") if highlighted else base
			skin.border_color = Color("65e9ff") if highlighted or contrast else Color("315068")
			skin.border_width_bottom = 3
			if primary:
				skin.bg_color = Color("ffe28a") if highlighted else Color("ffd064")
				skin.border_color = Color("fff3bb")
			if focused:
				skin.draw_center = false
				skin.set_border_width_all(3)
				skin.border_color = Color.WHITE if contrast else Color("63ecff")
			theme.set_stylebox(state, kind, skin)
	theme.set_color(&"font_color", &"MutedLabel", Color("d4e4f0") if contrast else Color("abc6d9"))
