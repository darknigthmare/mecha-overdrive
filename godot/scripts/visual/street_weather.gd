extends Node3D
## World-locked particles. The same time, focus and poses draw the same frame
## even after a cut. Both emitters share the four fixed-size vehicle buffers.
const FIELD := preload("res://scripts/visual/street_weather.gdshader")
const CLIMATES := [
	[Vector3(0.64,1.85,0.32),Vector2(0.039,0.119),Color("ffb454")],
	[Vector3(6.7,-0.38,1.6),Vector2(0.033,0.29),Color("ffd99a")],
	[Vector3(-1.35,-1.85,0.24),Vector2(0.079,0.099),Color("def6ff")],
	[Vector3(0.09,0.22,-0.27),Vector2(0.04,0.09),Color("d4c4ff")],
	[Vector3(-0.88,-0.52,0.34),Vector2(0.075,0.09),Color("e1ffa4")],
	[Vector3(8.7,-12.0,-1.9),Vector2(0.026,0.71),Color("bdd9ff")],
	[Vector3(-1.8,-15.0,0.84),Vector2(0.032,0.64),Color("a7edff")],
	[Vector3(2.4,-1.68,-0.39),Vector2(0.072,0.149),Color("ff8b57")]
]
var field := MultiMeshInstance3D.new()
var wake := MultiMeshInstance3D.new()
var road: ShaderMaterial
var _quiet := false
var _region := 0
var _points := PackedVector4Array()
var _directions := PackedVector4Array()
var _paints := PackedVector4Array()
var _driving := false

func install(port: Dictionary, pavement: ShaderMaterial, houses: Array[Node3D], quiet: bool) -> void:
	road = pavement
	_quiet = quiet
	_region = port.index
	_points.resize(4)
	_directions.resize(4)
	_paints.resize(4)
	road.set_shader_parameter("district",_region)
	var roofs := PackedVector2Array()
	var signs := PackedVector3Array()
	for node in houses:
		roofs.append(Vector2(node.position.x,node.position.z-2.36))
		var trim: Color = node.get_meta(&"sign_color",port.color)
		signs.append(Vector3(trim.r,trim.g,trim.b))
	road.set_shader_parameter("shops",roofs)
	road.set_shader_parameter("signs",signs)
	for node: MultiMeshInstance3D in [field,wake]:
		add_child(node)
		node.name = "Sillage" if node==wake else "Atmosphère"
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visible = false
		if _quiet: continue
		var material := ShaderMaterial.new()
		material.shader = FIELD
		material.set_shader_parameter("wake",node==wake)
		material.set_shader_parameter("region",_region)
		material.set_shader_parameter("drift",CLIMATES[_region][0])
		material.set_shader_parameter("size_m",CLIMATES[_region][1])
		material.set_shader_parameter("pigment",CLIMATES[_region][2])
		material.set_shader_parameter("shop",roofs)
		node.material_override = material
		var buffer := MultiMesh.new()
		buffer.transform_format = MultiMesh.TRANSFORM_3D
		buffer.mesh = QuadMesh.new()
		buffer.instance_count = 208 if node==wake else 1536
		for i in buffer.instance_count: buffer.set_instance_transform(i,Transform3D.IDENTITY)
		buffer.custom_aabb = AABB(Vector3(-80,-10,-55),Vector3(160,34,120))
		node.multimesh = buffer

func present(t: float, at: Vector3, racers: Array[RacerVisual], tier: int, night: bool) -> void:
	var driving := not racers.is_empty()
	var enabled := tier>0 and not _quiet
	var clock := t if enabled else 0.0
	road.set_shader_parameter("phase_time",clock)
	if driving or _driving:
		for i in 4:
			_points[i] = Vector4(0,0,0,-1)
			if i>=racers.size() or not racers[i].visible: continue
			var actor := racers[i]
			var p := actor.position
			var z := actor.basis.z.normalized()
			var c: Color = actor.get_meta(&"works_paint",Color.WHITE)
			var boost := 1.0 if actor.boosting else 0.0
			_points[i] = Vector4(p.x,p.y,p.z,maxf(0,actor.speed_ratio))
			_directions[i] = Vector4(z.x,z.y,z.z,boost)
			_paints[i] = Vector4(c.r,c.g,c.b,boost)
		road.set_shader_parameter("chassis",_points)
		road.set_shader_parameter("livery",_paints)
		road.set_shader_parameter("convoy",driving)
	_driving = driving
	field.visible = enabled
	wake.visible = driving and enabled
	if not enabled: return
	var storm := _region in [5,6]
	field.multimesh.visible_instance_count = (1536 if storm else 736) if tier==2 else (640 if storm else 304)
	wake.multimesh.visible_instance_count = 208 if tier==2 else 88
	for node: MultiMeshInstance3D in [field,wake]:
		if not node.visible: continue
		var mat := node.material_override as ShaderMaterial
		mat.set_shader_parameter("phase_time",clock)
		mat.set_shader_parameter("luminance",1.24 if night else 1.02)
		if node==field:
			mat.set_shader_parameter("gallery",driving)
			mat.set_shader_parameter("anchor",at)
		else:
			mat.set_shader_parameter("chassis",_points)
			mat.set_shader_parameter("rear",_directions)
