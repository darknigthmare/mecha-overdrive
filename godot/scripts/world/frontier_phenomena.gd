extends Node3D
## Two nested sheets of wind-borne material and ballistic fragments.
## All positions are derived from the replay clock, including after a seek.
const Course := preload("res://scripts/world/frontier_course.gd")
const Wind := preload("res://scripts/data/wind_wells.gd")
const Front := preload("res://scripts/visual/weather_front.gd")
const DUST := preload("res://scripts/visual/wind_column.gdshader")
const FLAKES := preload("res://scripts/visual/wind_fragments.gdshader")
const COUNTS := [48,126,244]
const HUES := [
	["8b3e22","ffd17a"],["2499af","c6fff0"],["7369ff","53ffcf"],
	["591a29","ff8a26"],["f47648","ffcf52"],["9348ff","bceaff"],
]
var curtain: ShaderMaterial
var fragments: ShaderMaterial
var _drifts: Array[MultiMeshInstance3D] = []
var _level := -1


func setup(chart: Course, ground: ShaderMaterial, free_mode: bool) -> void:
	name = "Atmosphere"
	var climate := chart.climate_index
	var wind: Vector2 = Front.PROFILES[chart.world.climate][5]
	curtain = ShaderMaterial.new()
	curtain.shader = DUST
	curtain.set_shader_parameter("field",Front.FIELD)
	fragments = ShaderMaterial.new()
	fragments.shader = FLAKES
	for coat: ShaderMaterial in [curtain,fragments]:
		coat.set_shader_parameter("region",climate)
		coat.set_shader_parameter("wind",wind.normalized())
		coat.set_shader_parameter("low",Color(HUES[climate][0]))
		coat.set_shader_parameter("high",Color(HUES[climate][1]))
	var hull := _sheet(climate==5)
	var flecks := _bits()
	var feet := PackedVector2Array()
	for i in 4:
		var p := Wind.point(chart.zone,i)
		feet.append(p)
		var origin := chart.location(p)
		var factor := [0.88,1.12,0.96,1.0][i] as float
		var plume := MeshInstance3D.new()
		plume.name = "Column%d"%i
		plume.mesh = hull
		plume.material_override = curtain
		plume.position = origin
		plume.scale = Vector3.ONE*factor
		plume.custom_aabb = AABB(Vector3(-140,-7,-140),Vector3(280,242,280))
		plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(plume)
		var cluster := MultiMeshInstance3D.new()
		cluster.name = "Fragments%d"%i
		cluster.multimesh = flecks
		cluster.position = origin
		cluster.scale = Vector3.ONE*factor
		cluster.material_override = fragments
		cluster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cluster)
		_drifts.append(cluster)
	ground.set_shader_parameter("wells",feet)
	ground.set_shader_parameter("light_well",Color(HUES[climate][1]))
	ground.set_shader_parameter("sampling",free_mode)
	present(0.0,0.0)


func present(seconds: float, strength: float) -> void:
	# Scene assembly can happen off-tree, before a viewport is assigned.
	var view := get_viewport()
	var level := clampi(int(view.get_meta(&"weather_quality",1)),0,2) if view else 1
	if level!=_level:
		_level=level
		for cluster in _drifts:
			cluster.visibility_range_end = [245.0,420.0,675.0][level]
		_drifts[0].multimesh.visible_instance_count=COUNTS[level]
		curtain.set_shader_parameter("detail",level)
	for coat: ShaderMaterial in [curtain,fragments]:
		coat.set_shader_parameter("clock",seconds)
		coat.set_shader_parameter("front",strength)


func _sheet(electric: bool) -> ArrayMesh:
	# Two nested sheets in the air or a core with five forked discharges.
	var steps := 112 if electric else 42
	var sides := 1 if electric else 40
	var layers := 6 if electric else 2
	var pos := PackedVector3Array()
	var coords := PackedVector2Array()
	var indices := PackedInt32Array()
	for skin in layers:
		for j in steps+1:
			for i in sides+1:
				var k := pos.size()
				pos.append(Vector3(0,skin,0))
				coords.append(Vector2(float(i)/sides,float(j)/steps))
				if i<sides and j<steps:
					var v := k+sides+1
					indices.append_array(PackedInt32Array([k,v,k+1,v,v+1,k+1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pos
	arrays[Mesh.ARRAY_TEX_UV] = coords
	arrays[Mesh.ARRAY_INDEX] = indices
	var plume := ArrayMesh.new()
	plume.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return plume


func _bits() -> MultiMesh:
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.use_custom_data = true
	var shape := QuadMesh.new()
	field.mesh = shape
	field.instance_count = COUNTS[-1]
	field.custom_aabb = AABB(Vector3(-115,-8,-115),Vector3(230,235,230))
	var rng := RandomNumberGenerator.new()
	rng.seed = 738219
	for i in field.instance_count:
		field.set_instance_transform(i,Transform3D.IDENTITY)
		field.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	return field
