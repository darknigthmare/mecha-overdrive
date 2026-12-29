extends SceneTree
## Collect visible mesh poses, including the transforms of any support joints.
const Pilot := preload("res://scripts/visual/xeno_pelagic.gd")
var _errors := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		_errors += 1
		push_error(message)


func _pose(parts: Array[Node]) -> Array[Transform3D]:
	var transforms: Array[Transform3D] = []
	for part: MeshInstance3D in parts:
		transforms.append(part.global_transform)
	return transforms


func _inspect(id: int, simple: bool) -> void:
	var model := Pilot.new()
	root.add_child(model)
	model.setup(id,id%4,Color("65b9d1"),simple)
	var label := "Pelagic %d simple=%s " % [id,simple]
	var parts := model.find_children("*","MeshInstance3D",true,false)
	var pivots := model.find_children("*","Node3D",true,false).size()-parts.size()
	_check(parts.size()==1 and pivots==0 if simple else pivots<=22,label+"articulation count")
	var indices := 0
	var vertices: Array[PackedVector3Array] = []
	for part: MeshInstance3D in parts:
		var mesh := part.mesh as ArrayMesh
		_check(mesh.get_surface_count()==1,label+"surface batching")
		indices += mesh.surface_get_array_index_len(0)
		vertices.append(mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	_check(indices>0 and indices<=3*(1950 if simple else 55000),label+"triangle budget")
	_check(model.bounds().has_volume() and model.bounds().has_point(model.focus),label+"camera framing")
	if simple:
		var frozen := _pose(parts)
		model.animate(2.0,1.0,1.0,1.0)
		_check(frozen==_pose(parts),label+"baked rig")
	else:
		model.animate(2.0,0.0,0.0,0.0)
		var rest := _pose(parts)
		for state: Vector3 in [Vector3.RIGHT,Vector3.UP,Vector3.BACK]:
			model.animate(2.0,state.x,state.y,state.z)
			_check(rest!=_pose(parts),label+"no response to "+str(state))
		for k in 16:
			# Four seconds on the controls, with intermittent radio pulses.
			model.animate(0.25*k,float(k%2),1.0,float(k%3==0))
			var pose := _pose(parts)
			for j in parts.size():
				_check(pose[j].is_finite(),label+"non-finite transform")
				for point: Vector3 in pose[j]*vertices[j]:
					if not point.is_finite() or point.y<=0.0:
						_check(false,label+"invalid or submerged geometry")
						break
	model.free()


func _run() -> void:
	for id in range(12,18):
		_inspect(id,false)
		_inspect(id,true)
	if _errors==0:
		print("PELAGIC PASS | 6 animated pilots, 6 baked silhouettes")
	quit(0 if _errors==0 else 1)
