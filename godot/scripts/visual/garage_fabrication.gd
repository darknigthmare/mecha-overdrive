extends RefCounted
## Static parts sharing a material are combined on the CPU once at assembly.
## Each batch has a single surface, including its trim and fasteners.

var _tool := SurfaceTool.new()
var _count := 0

func _init() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)

func box(pos: Vector3, size: Vector3, color: Color, angles := Vector3.ZERO) -> void:
	var shape := BoxMesh.new()
	shape.size = size
	part(shape, pos, color, angles)

func piston(pos: Vector3, radius: float, height: float, color: Color, angles := Vector3.ZERO, taper := 1.0) -> void:
	var shape := CylinderMesh.new()
	shape.height = height
	shape.top_radius = radius * taper
	shape.bottom_radius = radius
	shape.radial_segments = 12
	shape.rings = 0
	part(shape, pos, color, angles)

func dome(pos: Vector3, size: Vector3, color: Color) -> void:
	var shape := SphereMesh.new()
	shape.radius = size.x
	shape.height = size.y * 2.0
	shape.radial_segments = 16
	shape.rings = 6
	part(shape, pos, color, Vector3.ZERO, Vector3(1,1,size.z / size.x))

func part(mesh: PrimitiveMesh, pos: Vector3, color: Color, angles := Vector3.ZERO, scale := Vector3.ONE) -> void:
	var data := mesh.get_mesh_arrays()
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
