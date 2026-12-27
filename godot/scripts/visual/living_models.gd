extends "res://scripts/visual/garage_fabrication.gd"

## Vertex alpha selects the illuminated trim (0), thin wing (0.25),
## tinted livery (0.5), waving sleeve (0.75) or rigid shell (1).
const DARK := Color("1d2639")
const ALLOY := Color("c2d0db")
const PAINT := Color(1.0, 1.0, 1.0, 0.5)
const LAMP := Color(0.39, 0.95, 1.0, 0.0)


func spectator() -> ArrayMesh:
	# Facing -Z. Feet stay fixed on the grandstand while the sleeves pivot.
	for side: float in [-1, 1]:
		box(Vector3(side * 0.115, 0.36, 0.0), Vector3(0.175, 0.72, 0.22), DARK)
		box(Vector3(side * 0.286, 1.29, -0.07), Vector3(0.13, 0.53, 0.14), Color(1,1,1,0.75), Vector3(-0.3, 0, -side * 0.24))
		box(Vector3(side * 0.35, 1.59, -0.17), Vector3(0.108, 0.16, 0.115), LAMP)
	piston(Vector3(0, 0.9, 0), 0.2, 0.56, PAINT, Vector3.ZERO, 1.26)
	piston(Vector3(0, 1.36, -0.02), 0.188, 0.32, ALLOY, Vector3.ZERO, 0.89)
	box(Vector3(0, 1.39, -0.164), Vector3(0.32, 0.15, 0.11), DARK)
	box(Vector3(0, 1.405, -0.228), Vector3(0.22, 0.038, 0.018), LAMP)
	return _tool.commit()


func shuttle() -> ArrayMesh:
	# Narrow forward cabin, swept booms and two ion drives. A lit belly
	# keeps the patrol readable as it banks over a dark circuit.
	var long_axis := Vector3(-PI / 2.0, 0, 0)
	piston(Vector3.ZERO, 1.05, 5.4, ALLOY, long_axis, 0.42)
	piston(Vector3(0, 0, -2.94), 0.46, 0.64, DARK, long_axis, 0.14)
	box(Vector3(0, 0.65, -0.78), Vector3(1.13, 0.45, 2.72), DARK, Vector3(-0.18, 0, 0))
	box(Vector3(0, -0.81, 0.34), Vector3(0.24, 0.12, 3.06), PAINT, Vector3(-0.11, 0, 0))
	for side: float in [-1, 1]:
		for i in 4:
			box(Vector3(side * 0.37, -0.72 - 0.044 * i, 0.33 + i * 0.39), Vector3(0.33, 0.12, 0.16), DARK, Vector3(-0.11, 0, side * 0.34))
		box(Vector3(side * 1.84, 0, 0.64), Vector3(3.43, 0.26, 1.51), PAINT, Vector3(0, -side * 0.52, side * 0.1))
		box(Vector3(side * 1.84, -0.02, 0.32), Vector3(3.43, 0.31, 0.14), ALLOY, Vector3(0, -side * 0.52, side * 0.1))
		box(Vector3(side * 2.83, 0.67, 1.95), Vector3(0.16, 1.4, 1.19), ALLOY, Vector3(0.38, 0, -side * 0.39))
		piston(Vector3(side * 3.12, 0.09, 1.18), 0.45, 3.42, DARK, long_axis, 0.77)
		piston(Vector3(side * 3.12, 0.09, 1.36), 0.47, 1.55, ALLOY, long_axis, 0.93)
		piston(Vector3(side * 3.12, 0.09, 2.91), 0.38, 0.28, LAMP, long_axis)
		box(Vector3(side * 3.1, 0.09, -0.54), Vector3(0.47, 0.1, 0.12), Color(1.0, 0.57, 0.14, 0.0))
	return _tool.commit()


func glider(abyss: bool, fork: bool) -> ArrayMesh:
	var width := 0.84 if abyss else 0.48
	var angle := Vector3(PI / 2.0, 0, 0)
	dome(Vector3.ZERO, Vector3(width, 0.33, 1.42), PAINT)
	dome(Vector3(0, -0.19, -0.13), Vector3(width * 0.84, 0.21, 1.19), ALLOY)
	dome(Vector3(0, 0.04, -1.21), Vector3(width * 0.74, 0.25, 0.62), DARK)
	piston(Vector3(0, 0, 2.38), 0.24, 3.0, PAINT, angle, 0.08)
	if not abyss:
		piston(Vector3(0, -0.04, -1.85), 0.145, 0.64, PAINT, -angle, 0.04)
	for side: float in [-1, 1]:
		dome(Vector3(side * width * 0.52, 0.025, -1.55), Vector3(0.088, 0.077, 0.14), LAMP)
		if abyss:
			piston(Vector3(side * 0.54, 0.1, -1.65), 0.14, 1.18, PAINT, Vector3(-PI / 2, side * 0.22, 0), 0.15)
		# Swept wingtips and trailing lobes, with a thin light organ following
		# the leading edge. Subdivisions let the shader bend the entire span.
		var previous := PackedVector3Array()
		var shades := [DARK, LAMP, PAINT, Color(0.9, 0.86, 0.98, 0.25), Color(0.72, 0.85, 0.98, 0.25), DARK]
		for i in 13:
			var t := float(i) / 12.0
			var x := side * (0.18 + t * (3.45 if abyss else 4.7))
			var y := 0.18 * sin(PI * t * 1.44)
			var z := -1.12 + (1.51 * t if abyss else 2.69 * t * t * t)
			var chord := (2.65 if abyss else 2.07) * (1.01 - pow(t, 1.78))
			var strip := PackedVector3Array()
			for j: float in [0, 0.067, 0.105, 0.26, 0.68, 0.91, 1]:
				var scallop := (0.09 if i % 2 == 0 else -0.05) * j * j
				strip.append(Vector3(x, y + sin(j * PI) * 0.19, z + chord * (j + scallop)))
			if i > 0:
				for k in shades.size():
					var paint: Color = shades[k]
					_triangle(previous[k], strip[k], strip[k + 1], paint)
					_triangle(strip[k + 1], previous[k + 1], previous[k], paint)
			previous = strip
		if fork:
			_triangle(Vector3(0,0,1.1), Vector3(side * 0.82,0.12,3.8), Vector3(0,0,2.52), PAINT)
		else:
			_triangle(Vector3(0,0,2.34), Vector3(side * 0.45,0.1,3.6), Vector3(0,0,3.83), DARK)
	return _tool.commit()


func shard(leaf: bool) -> ArrayMesh:
	var top := Vector3(0, 1.0, 0)
	var base := Vector3(0, -0.62, 0)
	var a := Vector3(-0.44, 0.13, 0)
	var b := Vector3(0.33, 0, 0.15)
	var edge := Vector3(0, 0.18, 0.04 if leaf else -0.4)
	_triangle(top, a, b, Color.WHITE)
	_triangle(base, b, a, Color("f0bfa5"))
	_triangle(a, top, edge, Color("ffddd0"))
	_triangle(a, edge, base, Color.WHITE)
	_triangle(b, edge, top, Color.WHITE)
	_triangle(b, base, edge, Color("d3bfdb"))
	return _tool.commit()


func _triangle(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var normal := (c - a).cross(b - a).normalized()
	for pos: Vector3 in [a, b, c]:
		_tool.set_normal(normal)
		_tool.set_color(color)
		_tool.set_uv(Vector2.ZERO)
		_tool.add_vertex(pos)
		_tool.add_index(_count)
		_count += 1
