extends Control

## Immediate-mode dial, scaled as a unit so the ticks stay aligned with the needle.
const Palette = preload("res://scripts/ui/ui_theme.gd")
const DIM := Color("#a8c1d5")
const INK := Color("#050b16")
const CYAN := Palette.CYAN
const GOLD := Palette.YELLOW
const TURN_START := 2.71
const TURN_END := 6.72

var speed := 0
var ratio := 0.0
var armor := 100.0
var heat := 0.0
var energy := 0.0
var boosting := false
var drafting := false
var shielded := false
var bold := FontVariation.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	bold.base_font = get_theme_default_font()
	bold.variation_embolden = 0.8
	bold.variation_transform = Transform2D(Vector2.RIGHT, Vector2(-0.19, 1.0), Vector2.ZERO)


func update_motion(snapshot: Dictionary) -> void:
	speed = clampi(roundi(float(snapshot.get("speed", snapshot.get("speed_kmh", 0.0)))), 0, 999)
	ratio = clampf(float(snapshot.get("speed_ratio", speed / 300.0)), 0.0, 1.23)
	energy = clampf(float(snapshot.get("boost_energy", 0.0)), 0.0, 1.0)
	boosting = bool(snapshot.get("boosting", false))
	drafting = bool(snapshot.get("drafting", false))
	shielded = bool(snapshot.get("shielded", false))
	queue_redraw()


func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var scale_factor := minf(size.x / 1440.0, size.y / 810.0)
	var center := size - Vector2(158, 151) * scale_factor
	draw_set_transform(center, 0.0, Vector2.ONE * scale_factor)
	var thrust := GOLD if boosting else Color("69ffb5") if drafting else CYAN
	var needle := lerpf(TURN_START, TURN_END, ratio / 1.23)
	draw_circle(Vector2.ZERO, 126.0, Color(INK, 0.72), true, -1.0, true)
	draw_arc(Vector2.ZERO, 126, TURN_START, TURN_END, 84, Color(INK, 0.86), 17.0, true)
	draw_arc(Vector2.ZERO, 124, TURN_START, TURN_END, 84, Color(DIM, 0.32), 5.0, true)
	if ratio > 0.0:
		draw_arc(Vector2.ZERO, 124, TURN_START, needle, 84, Color(thrust, 0.2), 14.0, true)
		draw_arc(Vector2.ZERO, 124, TURN_START, needle, 84, thrust, 6.0, true)
	for i in 41:
		var angle := lerpf(TURN_START, TURN_END, i / 40.0)
		var axis := Vector2.from_angle(angle)
		var shade := GOLD if i >= 33 else Color.WHITE
		var major := i % 5 == 0
		draw_line(axis * (101.0 if major else 110.0), axis * 117.0, Color(shade, 1.0 if angle <= needle else 0.52), 3.0 if major else 1.6, true)
	var pointer := Vector2.from_angle(needle)
	draw_line(pointer * 95, pointer * 137, Color.WHITE, 5.0, true)
	draw_circle(pointer * 124, 6, Color.WHITE, true, -1, true)
	_text("KM/H", -53, 17, thrust)
	_text("%03d" % speed, 22, 75, Color.WHITE)
	var mode := "SURCHARGE" if boosting else "ASPIRATION" if drafting else "BOOST"
	_text(mode + "   %d%%" % roundi(energy * 100.0), 54, 16, thrust)
	_meter(Vector2(-85, 67), 170, energy, thrust)
	var left := Vector2(172 * scale_factor, size.y - 20 * scale_factor)
	draw_set_transform(left, 0.0, Vector2.ONE * scale_factor)
	_system(-42, "CHALEUR", heat, Palette.RED if heat >= 92 else GOLD)
	_system(0, "BOUCLIER" if shielded else "BLINDAGE", armor, Palette.RED if armor <= 25 else CYAN)


func _text(value: String, y: float, pixels: int, tint: Color) -> void:
	draw_string(bold, Vector2(-118, y), value, HORIZONTAL_ALIGNMENT_CENTER, 236, pixels, tint)


func _system(y: float, title: String, level: float, tint: Color) -> void:
	draw_rect(Rect2(-170, y - 16, 334, 34), Color(INK, 0.78))
	draw_string(bold, Vector2(-159, y + 7), title, HORIZONTAL_ALIGNMENT_LEFT, 106, 15, Color.WHITE)
	_meter(Vector2(-50, y - 5), 148, 0.01 * level, tint)
	draw_string(bold, Vector2(98, y + 7), "%d%%" % roundi(level), HORIZONTAL_ALIGNMENT_RIGHT, 55, 16, tint)


func _meter(origin: Vector2, width: float, amount: float, tint: Color) -> void:
	var pitch := width / 14.0
	for i in 14:
		var p := origin + Vector2.RIGHT * pitch * i
		var edge := Vector2(pitch - 2, 0)
		var rake := Vector2(-3, 11)
		var color := tint if i < roundi(amount * 14) else Color(DIM, 0.28)
		draw_colored_polygon(PackedVector2Array([p, p + edge, p + edge + rake, p + rake]), color)
