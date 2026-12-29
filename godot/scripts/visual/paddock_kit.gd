extends RefCounted
## Shared Blender meshes for the articulated rig, the podium and both stands.
const KIT := "res://assets/paddock/crew.glb"
const Batch := preload("res://scripts/visual/garage_fabrication.gd")
const FABRIC := preload("res://scripts/visual/paddock_suit.gdshader")
static var _parts: Dictionary[StringName, Mesh] = {}
static var _cuts: Dictionary[StringName, Array] = {}


static func geometry(id: StringName) -> Mesh:
	if _parts.is_empty():
		# Autoloads are parsed before GLB import in a fresh checkout. Resolve
		# the shared scene at first use, once the import has completed.
		var template := load(KIT) as PackedScene
		var imported := template.instantiate()
		for piece: MeshInstance3D in imported.find_children("*","MeshInstance3D",true,false):
			_parts[piece.name] = piece.mesh
		imported.free()
	return _parts[id]


static func piece(parent: Node3D, id: StringName, fabric: ShaderMaterial, side := 1.0) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.name = id
	item.mesh = geometry(id)
	item.material_override = fabric
	item.scale.x = side
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)
	return item


# Stationary characters retain a single surface including the outfit-specific
# accessories. Project the workshop textile on the cut panels, not the slot UVs.
static func sew(shell: Batch, id: StringName, palette: Array[Color], pos := Vector3.ZERO, side := 1.0, pitch := 0.0) -> void:
	# Never read the same vertex buffer back from WebGL on every costume change.
	if not _cuts.has(id): _cuts[id] = geometry(id).surface_get_arrays(0)
	var arrays := _cuts[id]
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var slots: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var glove := id.ends_with("Gauntlet") and pos.y<0.0
	var frame := Basis(Vector3.RIGHT, pitch).scaled(Vector3(side,1,1))
	for i in points.size():
		var p := frame * points[i] + pos
		var finish := roundi(slots[i].x*8)
		var digit := roundi(slots[i].y*8) if glove else 0
		# Alpha carries the finish ID. The shader never enables transparency.
		shell._tool.set_color(Color(palette[finish],(finish+1.0)/12.0))
		shell._tool.set_normal((frame * normals[i]).normalized())
		shell._tool.set_uv(Vector2(10.0+digit,0.0) if digit>0 else Vector2(p.x+p.z,p.y))
		shell._tool.add_vertex(p)
	for i in indices.size():
		var index := i if side>0 else i + 2 - 2*(i%3)
		shell._tool.add_index(shell._count + indices[index])
	shell._count += points.size()
