extends Button
## Cockpit selectors. Real Buttons keep native focus, repeat, accessibility
## and touch handling. The graphics follow focus even without a pointer.
const TYPE := preload("res://assets/stand/BarlowCondensed-Bold.ttf")
const SPEED := preload("res://assets/stand/BarlowCondensed-BoldItalic.ttf")
const WARM := Color("ffac46")
const WHITE := Color("f5f6ef")
const COOL := Color("9ee8ef")
const INK := Color("111617")
var compact := false
var large := false
var contrast := false
var quiet := false
var index := 0
var caption := ""
var _strength := 0.0
var _moving: Tween
var _glyph := ""

func equip(id: String, title: String, pict: String, order: int, settings: Dictionary, small := false, info := "") -> void:
	name = id
	# Keep native captions for access tools, automation, and the resumable
	# championship. This control paints each caption at the custom baseline.
	text = title
	add_theme_font_override("font",TYPE)
	add_theme_font_size_override("font_size",24)
	for key: String in ["font_color","font_hover_color","font_hover_pressed_color","font_focus_color","font_pressed_color","font_disabled_color","font_shadow_color","font_outline_color"]:
		add_theme_color_override(key,Color.TRANSPARENT)
	_glyph = pict
	index = order
	compact = small
	caption = info
	large = settings.get("large_text",false)
	contrast = settings.get("high_contrast",false)
	quiet = settings.get("reduced_motion",false)
	accessibility_name = title
	accessibility_description = info
	clip_text = true
	flat = true
	for state: String in ["normal","focus","pressed","hover","disabled","hover_pressed"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_entered.connect(_light.bind(true))
	focus_exited.connect(_light.bind(false))
	mouse_entered.connect(_select)
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)

func _select() -> void:
	if not disabled and not has_focus() and is_visible_in_tree(): grab_focus()

func _light(active: bool) -> void:
	if _moving: _moving.kill()
	var wanted := 1.0 if active else 0.0
	if quiet or not is_inside_tree() or not is_visible_in_tree():
		_mix(wanted)
	else:
		_moving = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_moving.tween_method(_mix,_strength,wanted,0.12)

func _mix(t: float) -> void:
	_strength = t
	queue_redraw()

func _path(points: PackedVector2Array,c: Color,width := 1.9) -> void:
	draw_polyline(points,c,width,true)

func _glyph_at(p: Vector2, c: Color, k: float) -> void:
	draw_set_transform(p,0,Vector2.ONE*k)
	match _glyph:
		"race":
			_path([Vector2(4,21),Vector2(6,3),Vector2(22,3),Vector2(21,15),Vector2(5,15)],c)
			for i in 3:
				for j in 4:
					if (i+j)%2==0: draw_rect(Rect2(6+j*3.8-i*0.4,3.0+4*i,4,4),c)
		"timer":
			draw_arc(Vector2(12,14),8.5,0,TAU,32,c,1.9,true)
			draw_line(Vector2(9,2),Vector2(15,2),c,2,true)
			draw_line(Vector2(12,14),Vector2(16,10),c,2,true)
		"eliminate":
			draw_arc(Vector2(12,12),9.2,0,TAU,32,c,1.9,true)
			for i in 4:
				var v:=Vector2.RIGHT.rotated(i*PI*0.5)
				draw_line(Vector2(12,12)+v*6,Vector2(12,12)+v*12,c,2,true)
			draw_circle(Vector2(12,12),2.3,c)
		"world":
			draw_arc(Vector2(12,12),8.7,0,TAU,32,c,1.8,true)
			_path([Vector2(4,11),Vector2(0,18),Vector2(3,19),Vector2(10,17),Vector2(21,10),Vector2(24,5),Vector2(19,5)],c)
			draw_circle(Vector2(10,9),1.5,c)
		"bay":
			_path([Vector2(2,21),Vector2(2,8),Vector2(12,3),Vector2(22,8),Vector2(22,21)],c)
			_path([Vector2(6,21),Vector2(6,11),Vector2(18,11),Vector2(18,21)],c)
			draw_line(Vector2(6,15),Vector2(18,15),c,1.8,true)
		"shop":
			_path([Vector2(15,3),Vector2(11,7),Vector2(11,11),Vector2(3,18),Vector2(6,21),Vector2(14,13),Vector2(18,13),Vector2(22,9),Vector2(22,6),Vector2(18,10),Vector2(15,9),Vector2(14,6),Vector2(18,2),Vector2(15,3)],c,1.8)
		"cup":
			_path([Vector2(6,3),Vector2(18,3),Vector2(17,11),Vector2(12,16),Vector2(7,11),Vector2(6,3)],c)
			_path([Vector2(6,6),Vector2(2,6),Vector2(4,11),Vector2(8,12)],c)
			_path([Vector2(18,6),Vector2(22,6),Vector2(20,11),Vector2(16,12)],c)
			draw_line(Vector2(12,15),Vector2(12,21),c,2,true)
			draw_line(Vector2(6,21),Vector2(18,21),c,2,true)
		"settings":
			for i in 3:
				var x := 4+i*8
				draw_line(Vector2(x,3),Vector2(x,21),c,2,true)
				draw_rect(Rect2(x-3,6+7*(i%2),6,4),c)
		"book":
			for i in 2:
				var x := i*10+2
				_path([Vector2(12,21),Vector2(x,18),Vector2(x,4),Vector2(x+10,6 if i==0 else 4),Vector2(x+10,18),Vector2(12,21)],c,1.6)
		"local":
			_path([Vector2(3,15),Vector2(3,21),Vector2(21,21),Vector2(21,15)],c)
			_path([Vector2(7,10),Vector2(12,15),Vector2(17,10)],c)
			draw_line(Vector2(12,2),Vector2(12,15),c,2,true)
		"inspect":
			for i in 4:
				var axis := Vector2.RIGHT.rotated(i*PI*0.5)
				var normal := axis.orthogonal()
				var tip := Vector2(12,12)+(axis+normal)*9
				_path([tip-axis*6,tip,tip-normal*6],c)
			draw_arc(Vector2(12,12),4,0,TAU,24,c,2,true)
		"quit":
			draw_arc(Vector2(12,12),9,-0.98,PI+0.98,28,c,2,true)
			draw_line(Vector2(12,1),Vector2(12,12),c,2,true)
		_:
			draw_colored_polygon([Vector2(5,2),Vector2(21,12),Vector2(5,22)],c)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	var a := 0.0 if disabled else _strength
	var lit := Color.WHITE if button_pressed else WARM
	var fg := Color(WHITE,0.45 if disabled else 1.0)
	var w := size.x
	var h := size.y
	var mid := h*0.5
	if compact:
		if a>0.0:
			draw_rect(Rect2(0,h-4,w,4),Color(lit,a))
			draw_rect(Rect2(0,0,w,h-4),Color(lit,0.105*a))
		var ink := fg.lerp(lit,a)
		var px := 34 if large else 30
		var title := text
		while px>19 and TYPE.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w-74: px-=1
		_glyph_at(Vector2(12,mid-15),ink,1.25)
		draw_string(TYPE,Vector2(57,mid+px*0.34),title,HORIZONTAL_ALIGNMENT_LEFT,w-62,px,ink)
		return
	var dark := 0.93 if contrast else 0.16
	draw_colored_polygon([Vector2(0,2),Vector2(w,2),Vector2(w-22,h-2),Vector2(0,h-2)],Color(INK,dark))
	if a>0.0:
		var end := w-40+40*a
		draw_colored_polygon([Vector2(0,2),Vector2(end,2),Vector2(end-22,h-2),Vector2(0,h-2)],Color(lit,a))
		for j in 3:
			var ix := end-6+j*10
			draw_line(Vector2(ix,4),Vector2(ix-21,h-4),Color(lit,(0.8-0.18*j)*a),4,true)
	draw_line(Vector2(-11,3),Vector2(-11,h-3),Color(lit,0.17+0.83*a),3+3*a)
	var ink := fg.lerp(INK,a)
	var left := 16+10*a
	_glyph_at(Vector2(left,mid-20),Color("c0d0d5").lerp(INK,a),1.65)
	var face := SPEED if a>0.5 else TYPE
	var px := 51 if large else 46
	if caption!="": px-=4
	while px>25 and face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w-174: px-=1
	draw_string(face,Vector2(left+66,mid+px*0.34-(14 if caption!="" else 0)),text,HORIZONTAL_ALIGNMENT_LEFT,w-162,px,ink)
	if caption!="":
		draw_string(TYPE,Vector2(left+67,mid+30),caption,HORIZONTAL_ALIGNMENT_LEFT,w-166,24,ink)
	if a>0.02:
		_path([Vector2(w-68,mid-11),Vector2(w-57,mid),Vector2(w-68,mid+11)],Color(INK,a),4)
	elif index>0:
		draw_string(TYPE,Vector2(w-88,mid+9),"%02d"%index,HORIZONTAL_ALIGNMENT_RIGHT,47,24,Color(WHITE,0.83 if contrast else 0.58))
