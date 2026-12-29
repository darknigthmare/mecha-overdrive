extends RefCounted

## Shared lofts, centred and one unit across. The length axis is Z, nose at -Z.
## Every station holds (longitudinal position, beam, height, vertical offset).
## Only the node scale and finish vary between liveries or mounting dimensions.
const STATIONS := {
	"fairing": [
		Vector4(-0.50, 0.30, 0.20, -0.16), Vector4(-0.42, 0.58, 0.41, -0.10),
		Vector4(-0.21, 0.87, 0.82, -0.02), Vector4(0.06, 1, 1, 0),
		Vector4(0.34, 0.92, 0.88, 0.04), Vector4(0.47, 0.78, 0.73, 0.08),
		Vector4(0.50, 0.66, 0.61, 0.08)
	],
	"deck": [
		Vector4(-0.50, 0.52, 0.37, -0.06), Vector4(-0.43, 0.68, 0.68, -0.07),
		Vector4(-0.25, 0.82, 0.88, -0.04), Vector4(0.10, 0.96, 1, 0),
		Vector4(0.33, 1, 0.92, 0.03), Vector4(0.47, 0.91, 0.85, 0.06),
		Vector4(0.50, 0.84, 0.65, 0.06)
	],
	"plate": [
		Vector4(-0.50, 0.82, 0.59, 0), Vector4(-0.41, 1, 1, 0),
		Vector4(0.43, 1, 1, 0), Vector4(0.50, 0.91, 0.78, 0)
	],
	"canopy": [
		Vector4(-0.50, 0.48, 0.13, -0.30), Vector4(-0.41, 0.67, 0.43, -0.20),
		Vector4(-0.27, 0.87, 0.81, -0.05), Vector4(-0.10, 0.99, 0.98, 0),
		Vector4(0.06, 1, 1, 0), Vector4(0.26, 0.89, 0.81, -0.06),
		Vector4(0.43, 0.69, 0.47, -0.18), Vector4(0.5, 0.41, 0.19, -0.24)
	],
	"turbine": [
		Vector4(-0.50, 0.86, 0.86, 0), Vector4(-0.47, 0.99, 0.99, 0),
		Vector4(-0.40, 0.99, 0.99, 0), Vector4(-0.38, 0.90, 0.90, 0),
		Vector4(-0.25, 1, 1, 0), Vector4(-0.08, 0.94, 0.94, 0),
		Vector4(0.15, 0.77, 0.77, 0), Vector4(0.24, 0.8, 0.8, 0),
		Vector4(0.25, 0.93, 0.93, 0), Vector4(0.3, 0.93, 0.93, 0),
		Vector4(0.31, 0.82, 0.82, 0), Vector4(0.44, 0.72, 0.72, 0),
		Vector4(0.49, 0.78, 0.78, 0), Vector4(0.5, 0.72, 0.72, 0)
	],
	"ram": [
		Vector4(-0.5, 0.73, 0.73, 0), Vector4(-0.46, 1, 1, 0),
		Vector4(-0.34, 1, 1, 0), Vector4(-0.32, 0.83, 0.83, 0),
		Vector4(0.04, 0.83, 0.83, 0), Vector4(0.06, 0.94, 0.94, 0),
		Vector4(0.16, 0.94, 0.94, 0), Vector4(0.18, 0.49, 0.49, 0),
		Vector4(0.39, 0.49, 0.49, 0), Vector4(0.41, 0.78, 0.78, 0),
		Vector4(0.48, 0.78, 0.78, 0), Vector4(0.5, 0.61, 0.61, 0)
	],
}

static var _cache: Dictionary = {}


## A recessed burner, an annular ignition band and a central hot cone.
## All rings occupy the same surface, including the dark nozzle throat.
static func afterburner(hero: bool) -> ArrayMesh:
	var key := "jet" if hero else "jet_rival"
	if _cache.has(key):
		return _cache[key]
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 32 if hero else 16
	var rings := [
		Vector2(0, 0.19), Vector2(0.13, 0.12), Vector2(0.23, 0.04),
		Vector2(0.29, 0.024), Vector2(0.33, 0.022), Vector2(0.40, 0.048),
		Vector2(0.44, 0.059), Vector2(0.47, 0.052), Vector2(0.50, -0.024)
	]
	var shades := ["ffffff", "cbffff", "4ccfff", "145091", "0e263e", "182632", "7befff", "376c8f", "111a29"]
	for ring in range(rings.size()):
		for i in range(sides):
			var arc := Vector2.from_angle(TAU * i / sides)
			var radius: float = rings[ring].x
			s.set_color(Color(shades[ring]).darkened(0.43 if ring in [4, 5, 6] and i % 4 == 0 else 0.0))
			s.set_normal(Vector3.BACK)
			s.set_uv(arc * radius + Vector2.ONE * 0.5)
			s.add_vertex(Vector3(arc.x * radius, arc.y * radius, rings[ring].y))
			if ring > 0:
				var a := (ring - 1) * sides + i
				var b := (ring - 1) * sides + (i + 1) % sides
				for index: int in [a, b + sides, a + sides]:
					s.add_index(index)
				if ring > 1:
					for index: int in [a, b, b + sides]:
						s.add_index(index)
	var mesh := s.commit()
	mesh.resource_name = key
	_cache[key] = mesh
	return mesh


## One opaque surface across both sides of the stern. White values drive
## the lens centre and black values mask the gaps in the segmented lights.
static func tail_array(count: int) -> ArrayMesh:
	var key := "tail_%d" % count
	if _cache.has(key):
		return _cache[key]
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1, 1]:
		for block in range(count):
			var start := 0.055 + block * 0.43 / count
			var end := start + 0.37 / count
			for row in range(3):
				var y := (row - 1) * 0.42
				for x: float in [start, end]:
					s.set_normal(Vector3.BACK)
					s.set_uv(Vector2(x * side + 0.5, y + 0.5))
					s.set_color(Color.WHITE if row == 1 else Color("8c4145"))
					s.add_vertex(Vector3(side * (x + y * 0.028), y + x * 0.54, 0.30 - x * 0.85))
			var first := (block + (count if side > 0 else 0)) * 6
			for offset: int in [0, 2]:
				for index: int in ([0, 2, 1, 1, 2, 3] if side > 0 else [0, 1, 2, 1, 3, 2]):
					s.add_index(first + offset + index)
	var mesh := s.commit()
	mesh.resource_name = key
	_cache[key] = mesh
	return mesh


## One draw per rotating blade assembly, independent of blade count.
static func compressor() -> ArrayMesh:
	if _cache.has("compressor"):
		return _cache["compressor"] as ArrayMesh
	var vane := build("plate", false)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for blade in range(10):
		var a := TAU * float(blade) / 10.0
		var attitude := Basis.from_euler(Vector3(0.51, -a + 0.22, 0))
		var offset := Vector3(0.27 * cos(a), -0.05, 0.27 * sin(a))
		var transform := Transform3D(attitude, offset).scaled_local(Vector3(0.36, 0.055, 0.115))
		surface.append_from(vane, 0, transform)
	var mesh := surface.commit()
	mesh.resource_name = "compressor"
	_cache["compressor"] = mesh
	return mesh


## Alternate shells retain the same hinge, trim and cockpit hardpoints.
## Refit the loft before constructing faces so normals follow the new skin.
static func _form(station: Vector4, cut: int) -> Vector4:
	var z := station.x
	var nose := 1.0 - smoothstep(-0.49, 0.02, z)
	var tail := smoothstep(-0.06, 0.5, z)
	match cut:
		1: # Narrow, lowered prow and a raised delta tail.
			return Vector4(z - 0.18 * nose, station.y * (1.0 - 0.62 * nose + 0.42 * tail),
				station.z * (0.96 - 0.24 * nose), station.w - 0.13 * nose + 0.22 * tail)
		2: # Projecting shock shoulders, flat glacis and short return lip.
			var flange := 1.0 - smoothstep(0.35, 0.50, absf(z))
			return Vector4(z * 0.99, lerpf(station.y, 1.0, 0.75) + 0.23 * flange,
				lerpf(station.z, 1.0, 0.60) + 0.12 * flange, station.w * 0.42)
		3: # Arched spine with a pinched waist and tapered, swept rear tip.
			var arch := 1.0 - smoothstep(0.03, 0.44, absf(z + 0.13))
			return Vector4(z + 0.12 * tail, station.y * (1.09 - 0.25 * arch - 0.54 * tail),
				station.z * (0.97 + 0.28 * arch - 0.42 * tail), station.w + 0.07 * arch - 0.13 * tail)
	return station


static func build(profile: String, hero: bool, cut := 0) -> ArrayMesh:
	var key := profile + ("_hero" if hero else "_rival")
	if cut != 0:
		key += "_%d" % cut
	if _cache.has(key):
		return _cache[key] as ArrayMesh
	var round_profile := profile in ["turbine", "ram", "canopy"] and cut != 2
	var points := (32 if hero else 16) if round_profile else (20 if hero else 8)
	var stations: Array = STATIONS[profile]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array[PackedVector3Array] = []
	for source: Vector4 in stations:
		var station := _form(source, cut)
		var row := PackedVector3Array()
		for i in range(points):
			var arc := TAU * float(i) / float(points)
			var xy := Vector2.from_angle(arc) * 0.5
			if not round_profile:
				# Sweep a quarter fillet at each corner. Between corners, leave
				# the broad flats on which the cockpit livery catches the light.
				var per_corner := points / 4
				var quadrant := i / per_corner
				var corner := Vector2.from_angle((float(quadrant) + 0.5) * PI / 2.0).sign()
				var progress := float(i % per_corner) / float(per_corner - 1)
				var radius := 0.11 if cut == 2 else 0.22
				xy = corner * (0.5 - radius) + Vector2.from_angle((quadrant + progress) * PI / 2.0) * radius
			if cut == 3:
				xy.y += maxf(xy.y, 0.0) * (0.40 - 1.8 * absf(xy.x))
				xy.x *= 1.0 - 0.5 * xy.y
			var point := Vector3(xy.x * station.y, xy.y * station.z + station.w, station.x)
			if profile == "ram":
				point = Vector3(point.x, point.z, -point.y)
			row.append(point)
		rows.append(row)
	for s in range(rows.size() - 1):
		var row := rows[s]
		var next_row := rows[s + 1]
		for i in range(points):
			var j := (i + 1) % points
			# Godot uses clockwise faces. Split the UVs at the seam.
			var normal := (row[j] - row[i]).cross(next_row[i] - row[i]).normalized()
			surface.set_normal(normal)
			for offset: Vector2i in [Vector2i(0,0), Vector2i(0,1), Vector2i(1,1), Vector2i(0,0), Vector2i(1,1), Vector2i(1,0)]:
				var station: Vector4 = stations[s + offset.y]
				surface.set_uv(Vector2(float(i + offset.x) / points, station.x + 0.5))
				surface.add_vertex(rows[s + offset.y][(i + offset.x) % points])
	for cap: int in [0, rows.size() - 1]:
		var normal := Vector3.UP if profile == "ram" else Vector3.BACK
		surface.set_normal(-normal if cap == 0 else normal)
		for i in range(1, points - 1):
			for index: int in ([0, i, i + 1] if cap == 0 else [0, i + 1, i]):
				var vertex := rows[cap][index]
				surface.set_uv(Vector2(vertex.x, vertex.z if profile == "ram" else vertex.y) + Vector2(0.5, 0.5))
				surface.add_vertex(vertex)
	# Keep both sides of UV seams distinct until the tangent frame exists.
	surface.generate_tangents()
	surface.index()
	var mesh := surface.commit()
	mesh.resource_name = key
	_cache[key] = mesh
	return mesh
