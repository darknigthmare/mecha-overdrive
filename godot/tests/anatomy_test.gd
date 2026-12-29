extends SceneTree
## Exercise the same suit in close-up, in the pit, and in the distant crowd.
const Pilot := preload("res://scripts/world/dock_pilot.gd")
const Wardrobe := Pilot.Wardrobe
const Kit := Pilot.Kit
var failures := 0

func _initialize() -> void:
	call_deferred("_exercise")

func _check(ok: bool, issue: String) -> void:
	if not ok:
		failures += 1
		push_error(issue)

func _span(points: PackedVector3Array, low: float, high: float) -> float:
	var left := INF
	var right := -INF
	for p in points:
		if p.y>=low and p.y<=high:
			left = minf(left,p.x)
			right = maxf(right,p.x)
	return right-left

func _tailoring() -> void:
	var total := 0
	for slot: StringName in [&"Torso",&"Pack",&"Sleeve",&"Gauntlet",&"Thigh",&"Calf",&"Boot",&"Case",&"Citizen"]:
		var mesh := Kit.geometry(slot)
		var data := mesh.surface_get_arrays(0)
		var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var finish: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
		var tris := mesh.get_faces().size()/3
		_check(mesh.get_surface_count()==1 and points.size()==finish.size(),"%s shared finish map"%slot)
		for p in finish:
			_check(roundi(p.x*8) in range(9) and roundi(p.y*8) in range(6),"%s UV channel"%slot)
		match slot:
			&"Citizen":
				_check(tris<=500 and mesh.get_aabb().size.x<0.7,"Silhouette and triangle budget in the stands")
				continue
			&"Case": continue
			&"Torso":
				_check(_span(points,1.10,1.18)<0.35 and _span(points,1.40,1.50)>0.42,"Rib cage wider than waist")
				_check(mesh.get_aabb().end.y>=1.67,"Neck overlaps turning head")
			&"Pack":
				_check(mesh.get_aabb().end.z<0.25,"Low profile spine protection")
			&"Gauntlet":
				_check(_span(points,-0.27,-0.24)<0.1 and mesh.get_aabb().size.x<0.155,"Fitted glove")
			&"Boot":
				_check(mesh.get_aabb().size.z<0.33 and mesh.get_aabb().size.x<0.17,"Shoe dimensions")
			&"Calf":
				_check(_span(points,-0.44,-0.34)<0.116 and _span(points,-0.23,-0.13)>0.14,"Achilles taper")
		total += tris if slot in [&"Torso",&"Pack"] else 2*tris
	_check(total<11500,"Close body triangle budget")
	print("SUIT | ",total," triangles before head, ",Kit.geometry("Citizen").get_faces().size()/3," in stands")

func _stride() -> void:
	var pilot := Pilot.new()
	root.add_child(pilot)
	pilot.fit(0,0,Color.CYAN,false)
	_check(pilot.arms[1].position.x-pilot.arms[0].position.x<0.5,"Shoulder spacing")
	var neck := pilot.head.position
	pilot.pose(Vector2.ZERO,0,0.65)
	_check(not neck.is_equal_approx(pilot.head.position),"Breathing shifts the collar and head")
	var t := 0.65
	var peak := 0.0
	for pace: float in [1.6,4.8,7.3]:
		var apex := 0.0
		for i in 120:
			t += 1.0/60
			pilot.pose(Vector2.UP,pace/60,t)
			var stance := 1 if cos(pilot.phase)>0 else 0
			var foot := pilot.boots[stance]
			var other := pilot.boots[1-stance]
			_check(is_equal_approx(foot.global_position.y,0.125) and foot.global_basis.y.is_equal_approx(Vector3.UP),"Planted foot")
			_check(other.global_position.y>=0.124,"Swing foot clears ground")
			apex = maxf(apex,other.global_position.y)
			_check(pilot._jacket.to_global(Vector3(0,1.676,0)).distance_to(pilot.head.global_position)<0.115,"Head follows collar")
		_check(apex>peak,"Higher knee lift at faster paces")
		peak = apex
	pilot.free()

func _exercise() -> void:
	_tailoring()
	_stride()
	for outfit in 4:
		var actor := Wardrobe.pilot({"suit":outfit,"pilot":outfit},Color.CYAN)
		var shell := actor.get_node("PressureSuit") as MeshInstance3D
		_check(shell.mesh.get_surface_count()==1 and shell.mesh.get_aabb().size.x<0.7,"Podium outfit %d"%outfit)
		actor.free()
		var pilot := Pilot.new()
		root.add_child(pilot)
		pilot.fit(outfit,outfit,Color.CYAN,true,true)
		var rest := pilot._jacket.transform
		pilot.pose(Vector2.ZERO,0,5.1)
		_check(rest==pilot._jacket.transform,"Reduced motion")
		for elbow in pilot.elbows:
			var hand := elbow.to_global(Vector3(0,-0.318,0))
			var grip := Vector3(signf(hand.x)*0.245,1.188,-0.506)
			_check(hand.distance_to(grip)<0.03,"Gloves meet case handles")
		pilot.free()
	print("ANATOMY | suit, proportions, three paces, anchored tools, four outfits | ",failures," errors")
	quit(1 if failures else 0)
