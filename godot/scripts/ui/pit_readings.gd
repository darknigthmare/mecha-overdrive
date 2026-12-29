extends Control

## An in-place gauge. The garage uses final, capped performance, whereas a
## retailer can compare only the raw effects of two individual parts.
const UI := preload("res://scripts/ui/ui_theme.gd")
const NAMES := {
	"speed":"Vitesse", "armor":"Blindage", "acceleration":"Accélération",
	"stability":"Stabilité", "handling":"Maniabilité", "reactor":"Réacteur",
}
var _values := PackedInt32Array()
var _delta := false
var _large := false
var _contrast := false


func configure(stats: Dictionary, reference: Dictionary, settings: Dictionary) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_delta = not reference.is_empty()
	_large = bool(settings.get("large_text",false))
	_contrast = bool(settings.get("high_contrast",false))
	custom_minimum_size.y = (146 if _large else 126) if _delta else (222 if _large else 194)
	var summary := PackedStringArray()
	_values.clear()
	for key: String in NAMES:
		var value := int(stats[key]) - int(reference[key]) if _delta else clampi(int(stats[key]),0,100)
		_values.append(value)
		summary.append("%s %d" % [NAMES[key],value])
	accessibility_name = ", ".join(summary)
	queue_redraw()


func _draw() -> void:
	if _values.is_empty() or size.x < 390: return
	var y := 0.0
	var left := 0.0
	if not _delta:
		var shade := Color.BLACK if _contrast else Color(UI.BACKGROUND,0.88)
		UI.Lens.plate(self,Rect2(Vector2.ZERO,size),shade,Color(UI.BACKGROUND,0.97),22.0)
		draw_line(Vector2.ZERO,Vector2(70,0),UI.YELLOW,5)
		draw_line(Vector2(70,0),Vector2(size.x,0),Color(UI.TEXT,0.44),2)
		draw_string(UI.TYPE,Vector2(19,38),"PERFORMANCES    /    SUR 100",HORIZONTAL_ALIGNMENT_LEFT,size.x-38,29 if _large else 25,UI.CYAN)
		y = 50
		left = 19
	var half := (size.x - left * 2 + 24) * 0.5
	var row := (size.y - y - (12 if not _delta else 0)) / 3.0
	var cap := 10
	for value in _values:
		if _delta: cap = maxi(cap,absi(value))
	var caption := NAMES.values()
	for i in _values.size():
		var x := left + (i % 2) * half
		var point := Vector2(x, y + floori(i * 0.5) * row + row * 0.69)
		var value := _values[i]
		var color := UI.CYAN if value>0 else (UI.RED if value<0 else UI.MUTED)
		var px := 28 if _large else 24
		var span := half - 24
		var label := "%+d"%value if _delta and value != 0 else str(value)
		draw_string(UI.TYPE,point,caption[i],HORIZONTAL_ALIGNMENT_LEFT,148,px,UI.TEXT)
		draw_string(UI.SPEED,point,label,HORIZONTAL_ALIGNMENT_RIGHT,span,px+2,color if _delta else UI.TEXT)
		var width := span - 54 - (147 if _large else 128)
		if width < 36: continue
		var start := point + Vector2(span-width-54,-row*0.21)
		var end := start + Vector2(width,0)
		draw_line(start,end,Color("485359"),6)
		if _delta:
			var middle := start.lerp(end,0.5)
			if value: draw_line(middle,middle+Vector2(width*0.5*value/cap,0),color,7)
			draw_line(middle+Vector2(0,-8),middle+Vector2(0,8),UI.TEXT,2)
		elif value:
			draw_line(start,start.lerp(end,value*0.01),UI.CYAN,6)
