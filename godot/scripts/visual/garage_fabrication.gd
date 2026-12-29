extends RefCounted
## Static parts sharing a material are combined on the CPU once at assembly.
## Each batch has a single surface, including its trim and fasteners.

var _tool := SurfaceTool.new()
var _count := 0
static var _unit_box: Array = []
static var _unit_dome: Array = []
static var _drums: Dictionary = {}

func _init() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)

func box(pos: Vector3, size: Vector3, color: Color, angles := Vector3.ZERO) -> void:
	if _unit_box.is_empty():
		_unit_box = BoxMesh.new().get_mesh_arrays()
	_append(_unit_box, pos, color, angles, size)

func piston(pos: Vector3, radius: float, height: float, color: Color, angles := Vector3.ZERO, taper := 1.0) -> void:
	var shape := CylinderMesh.new()
	shape.height = height
	shape.top_radius = radius * taper
	shape.bottom_radius = radius
	shape.radial_segments = 12
	shape.rings = 0
	part(shape, pos, color, angles)

func dome(pos: Vector3, size: Vector3, color: Color) -> void:
	if _unit_dome.is_empty():
		var shape := SphereMesh.new()
		shape.radius = 1.0
		shape.height = 2.0
		shape.radial_segments = 16
		shape.rings = 6
		_unit_dome = shape.get_mesh_arrays()
	_append(_unit_dome, pos, color, Vector3.ZERO, size)

func part(mesh: PrimitiveMesh, pos: Vector3, color: Color, angles := Vector3.ZERO, scale := Vector3.ONE) -> void:
	# All dimensions are applied to the cached unit geometry on the CPU.
	# Rebuilding the same solids caused hundreds of WebGL readbacks per race.
	if mesh is CylinderMesh:
		var tube := mesh as CylinderMesh
		if tube.bottom_radius > 0.0 and tube.rings == 0 and tube.cap_top and tube.cap_bottom:
			var radius := tube.bottom_radius
			var key := Vector2(tube.radial_segments, snappedf(tube.top_radius / radius, 0.0001))
			if not _drums.has(key):
				var unit := CylinderMesh.new()
				unit.rings = 0
				unit.radial_segments = tube.radial_segments
				unit.bottom_radius = 1.0
				unit.top_radius = key.y
				unit.height = 1.0
				_drums[key] = unit.get_mesh_arrays()
			_append(_drums[key], pos, color, angles, scale * Vector3(radius, tube.height, radius))
			return
	_append(mesh.get_mesh_arrays(), pos, color, angles, scale)


func _append(data: Array, pos: Vector3, color: Color, angles: Vector3, scale: Vector3) -> void:
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var frame := Basis.from_euler(angles) * Basis.from_scale(scale)
	var normal_frame := frame.inverse().transposed()
	for i in points.size():
		_tool.set_color(color)
		_tool.set_normal((normal_frame * normals[i]).normalized())
		_tool.set_uv(uv[i])
		_tool.add_vertex(frame * points[i] + pos)
	for index in indices:
		_tool.add_index(_count + index)
	_count += points.size()

func mount(parent: Node3D, label: String, material: StandardMaterial3D) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.name = label
	piece.mesh = _tool.commit()
	piece.material_override = material
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	return piece

static func coating(luminous := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.metallic = 0.47
	mat.roughness = 0.44
	if luminous:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat

# Clockwise vertices as seen from outside. A pair of shared cross sections
# keeps the curved deck watertight and the longitudinal UVs in metres.
func ribbon(a: Vector3, b: Vector3, c: Vector3, d: Vector3, paint: Color, uv: Rect2, up_a: Vector3, up_b: Vector3) -> void:
	for i in 4:
		_tool.set_color(paint)
		_tool.set_normal(up_a if i==0 or i==3 else up_b)
		_tool.set_uv(uv.position+Vector2(uv.size.x if i in [1,2] else 0.0,uv.size.y if i>=2 else 0.0))
		_tool.add_vertex([a,b,c,d][i])
	for index: int in [0,1,2,0,2,3]:
		_tool.add_index(_count+index)
	_count+=4
