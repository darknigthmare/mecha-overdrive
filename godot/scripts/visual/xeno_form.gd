extends Node3D
## The same driver can be inspected, walk around a port or occupy a seat.
## Only the smallest, rigid meshes are pooled. Every live rig has its own joints.
const Sculpt := preload("res://scripts/visual/xeno_sculpt.gd")
const Shore := preload("res://scripts/visual/xeno_terrestrial.gd")
const Drift := preload("res://scripts/visual/xeno_pelagic.gd")
static var _pool := {}
var rig: Sculpt
var species := -1
var focus := Vector3.ZERO
var close_size := 1.0
var _box := AABB()
var _uniforms: ShaderMaterial
var _compact := false
var _phase := 0.0

func build(id:int, cut:int, dye:Color, simple:=false) -> void:
	species = id
	_compact = simple
	_phase = 0.83*id
	name = "Morphologie"
	var key := "%s/%s/%s"%[id,cut,dye.to_html(false)]
	if simple and _pool.has(key):
		var proxy := MeshInstance3D.new()
		proxy.name = "Silhouette"
		proxy.mesh = _pool[key]
		_box = proxy.mesh.get_aabb()
		focus = _box.get_center()
		_uniforms = ShaderMaterial.new()
		_uniforms.shader = Sculpt.FINISH
		_uniforms.set_shader_parameter("simple",true)
		_uniforms.set_shader_parameter("variant_id",float(id))
		proxy.material_override = _uniforms
		add_child(proxy)
		return
	rig = Shore.new() if id<12 else Drift.new()
	rig.setup(id,cut,dye,simple)
	_uniforms = rig.coating
	_box = rig.bounds()
	focus = rig.focus
	close_size = rig.close_size
	if simple:
		var proxy := rig.get_child(0) as MeshInstance3D
		rig.remove_child(proxy)
		add_child(proxy)
		if _pool.size()>=48: _pool.erase(_pool.keys()[0])
		_pool[key] = proxy.mesh
		rig.free()
		rig = null
	else:
		add_child(rig)
		rig.animate(0.0,0.0,0.0,0.0)

func bounds() -> AABB:
	return _box

func pose(t:float, pace:float, work:float, radio:float) -> void:
	if _compact:
		var piece := get_child(0) as MeshInstance3D
		var sway := sin(_phase+t*(1.9+pace*6.2))
		piece.rotation.z = sway*(0.012+0.036*pace)
		piece.rotation.x = -0.07*work - pace*0.055
		piece.position.y = sway*0.048 if species>=12 else absf(sway)*pace*0.044
	else:
		rig.animate(t,pace,work,radio)
	_uniforms.set_shader_parameter("voice",radio)
	_uniforms.set_shader_parameter("effort",work)
