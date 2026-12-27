extends SubViewport

## GL Compatibility links a program only on its first draw. Prime one real
## material at a time in a tiny private world while race selection is open.
## Retain the materials so that Godot can reuse their programs on the grid.
const Presentation := preload("res://scripts/visual/circuit_presentation.gd")
const PROGRAMS := [
	preload("res://scripts/mecha/impact_skin.gdshader"),
	preload("res://scripts/mecha/works_part.gdshader"),
	preload("res://scripts/mecha/hydraulic_pack.gdshader"),
	preload("res://scripts/visual/circuit_hazard.gdshader"),
	preload("res://scripts/visual/scenery_finish.gdshader"),
]
static var _primed: Array[Material] = []
const STEPS := 11
var _tile: MeshInstance3D
var _cooldown := 0.14


static func request(menu: Node) -> void:
	if _primed.size() >= STEPS or menu.has_node("GridWarmup"):
		return
	var unit := new()
	unit.name = "GridWarmup"
	menu.add_child(unit)


func _ready() -> void:
	own_world_3d = true
	size = Vector2i(16, 16)
	render_target_update_mode = UPDATE_DISABLED
	var camera := Camera3D.new()
	camera.position.z = 2.0
	camera.environment = Environment.new()
	camera.environment.fog_enabled = true
	camera.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	add_child(camera)
	add_child(DirectionalLight3D.new())
	add_child(DirectionalLight3D.new())
	_tile = MeshInstance3D.new()
	_tile.mesh = BoxMesh.new()
	add_child(_tile)


func _next(index: int) -> Material:
	match index:
		0: return MaterialLibrary.enamel(Color.WHITE)
		1: return MaterialLibrary.environment(Color.WHITE)
		2: return MaterialLibrary.light_array(Color.WHITE)
		3: return Presentation.road_for({"id": "foundry"}, 40.0, 1200.0, Color.WHITE, Color.WHITE)
		4: return Presentation.pad(Color.WHITE, false)
		5: return preload("res://scripts/visual/garage_fabrication.gd").coating()
		_:
			var mat := ShaderMaterial.new()
			mat.shader = PROGRAMS[index - 6]
			return mat


func _process(delta: float) -> void:
	_cooldown -= minf(delta, 0.05)
	if _cooldown > 0.0:
		return
	if _primed.size() >= STEPS:
		queue_free()
		return
	var mat := _next(_primed.size())
	_primed.append(mat)
	_tile.material_override = mat
	render_target_update_mode = UPDATE_ONCE
	_cooldown = 0.12
