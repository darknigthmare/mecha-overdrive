extends SceneTree

const Tender := preload("res://scripts/world/dock_ship.gd")
var _errors := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var hulls: Array[Vector3] = []
	for index in 4:
		var parent := Node3D.new()
		parent.position = Vector3(index * 18, 0, -8)
		root.add_child(parent)
		var title := ["Hangar 08", "Rook Calder", "Iris Quell", "Mara Vex"][index] as String
		var walls := Tender.build(parent, index, Color("47e7fa"), title)
		var ship := parent.get_node("Tender") as Tender
		for i in 121:
			var at := Tender.RAMP.lerp(Tender.CONSOLE, i / 120.0)
			for offset: float in [-0.75, 0, 0.75]:
				_check(_walkable(at + Vector2(offset, 0), walls), "boarding corridor")
		for blocked: Vector2 in [Vector2(0, -7.3), Vector2(1.86, 0.3), Vector2(-2.66, 0.6), Vector2(3.88, 5.2)]:
			_check(not _walkable(blocked, walls), "solid work area")
		var hull := ship.get_node("Hull") as MeshInstance3D
		var aabb := hull.get_aabb()
		_check(aabb.position.x >= -8 and aabb.end.x <= 8 and aabb.position.z >= -10 and aabb.end.z <= 10, "berth limits " + str(aabb))
		_check(not hulls.has(aabb.size), "different silhouettes")
		hulls.append(aabb.size)
		var meshes := ship.find_children("*", "MeshInstance3D", true, false)
		_check(meshes.size() <= 9, "worker and ship draw budget")
		var triangles := 0
		for node in meshes:
			var piece := node as MeshInstance3D
			_check(piece.mesh.get_surface_count() == 1, "one surface per batch")
			triangles += (piece.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		_check(triangles <= 18000, "ship geometry budget")
		# A missing crew member also costs fewer triangles. Guard both the
		# visible body and the compact face with the ordinary neck scale.
		var head := ship.get_node("Engineer/Helmet/Headset") as MeshInstance3D
		var suit := ship.get_node("Engineer/PressureSuit") as MeshInstance3D
		_check(head.mesh.get_faces().size()/3 in range(1500,2201),"compact worker portrait")
		_check(head.scale.is_equal_approx(Vector3(1.08,1.04,1.04)),"worker keeps adult proportions")
		_check(suit.mesh.get_faces().size()/3 in range(3000,4501),"workwear remains complete")
		_check((ship._arm as MeshInstance3D).mesh.get_faces().size()/3 in range(600,1001),"glove and moving sleeve")
		var before := ship._arm.rotation
		ship._process(0.39)
		_check(before != ship._arm.rotation and ship._hoist.position.z != 0.58, "service in progress")
		print(title, "   meshes ", meshes.size(), "   triangles ", triangles, "   size ", aabb.size)
		parent.free()
	var still := Node3D.new()
	root.add_child(still)
	Tender.build(still, 0, Color.WHITE, "Test", true)
	_check(not still.get_node("Tender").is_processing(), "reduced motion")
	still.free()
	if _errors == 0:
		print("DOCK SHIPS PASS | four walkable tenders, animated servicing, reduced motion")
	quit(0 if _errors == 0 else 1)


func _walkable(at: Vector2, walls: Array[Rect2]) -> bool:
	for wall in walls:
		if wall.grow(0.34).has_point(at):
			return false
	return true


func _check(ok: bool, label: String) -> void:
	if not ok:
		_errors += 1
		push_error(label)
