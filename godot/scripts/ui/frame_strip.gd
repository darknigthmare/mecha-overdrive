extends Control
## Stable vertical scale, oldest at left. The two rules mark 60 and 30 FPS.
var samples: PackedFloat32Array
var ink: Color

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("07141f"))
	for budget: float in [16.67,33.33]:
		var y := size.y*(1.0-budget/60.0)
		draw_line(Vector2(0,y),Vector2(size.x,y),Color("40627d"),1.5)
	var points := PackedVector2Array()
	for i in samples.size():
		var x := size.x*float(i)/maxi(samples.size()-1,1)
		var y := size.y*(1.0-clampf(samples[i]/60.0,0.02,0.98))
		points.append(Vector2(x,y))
	if points.size()>1: draw_polyline(points,ink,2.4,true)
	if not points.is_empty(): draw_circle(points[-1],3.7,ink)
