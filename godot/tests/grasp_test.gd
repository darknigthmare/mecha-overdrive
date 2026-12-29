extends SceneTree
## Contact, opposed thumb, independent index and non-sliding foot in one rig.
const Pilot := preload("res://scripts/world/dock_pilot.gd")
const Grip := Pilot.Grip
var failures := 0


func _initialize() -> void:
	call_deferred("_exercise")


func _check(condition: bool, issue: String) -> void:
	if not condition:
		if failures<12: push_error(issue)
		failures += 1


func _glove() -> void:
	var rings := [0,0,0,0,0,0]
	var mesh := Pilot.Kit.geometry("Gauntlet")
	var data := mesh.surface_get_arrays(0)
	var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var levels: Array[Dictionary] = [{},{},{},{},{},{}]
	for i in points.size():
		var digit := roundi(uv[i].y*8.0)
		rings[digit] += 1
		levels[digit][roundi(points[i].y*1000.0)] = true
	for digit in range(1,6):
		_check(rings[digit]>=49 and levels[digit].size()>=7,"Digit %d needs crease rings"%digit)
	var pilot := Pilot.new()
	root.add_child(pilot)
	pilot.fit(1,1,Color.SLATE_GRAY,false)
	pilot.set_grip(0,0.91,-0.87)
	pilot.set_grip(1,0.0)
	var left: Vector4 = pilot.gloves[0].get_shader_parameter("finger_curl")
	var right: Vector4 = pilot.gloves[1].get_shader_parameter("finger_curl")
	_check(left.x<0.05 and left.y>0.89 and left.z>left.y and left.w>=left.z,"Separate trigger finger")
	_check(pilot.gloves[0].get_shader_parameter("opposition")>0.95 and right==Vector4.ZERO,"Opposing thumb, independent hand")
	pilot.set_distance(23.0)
	for glove in pilot.gloves:
		_check(is_equal_approx(glove.get_shader_parameter("detail"),pilot._detail),"Seamless glove fade")
	pilot.set_distance(3.0)
	var low := INF
	var high := 0.0
	for i in 150:
		var t := i/60.0
		pilot.pose(Vector2.ZERO,0,t)
		var rest := pilot.grip_position(1)
		pilot.inspect_hands(1.0,t)
		var palm := pilot.grip_position(1)
		var curl: Vector4 = pilot.gloves[1].get_shader_parameter("finger_curl")
		low = minf(low,curl.y)
		high = maxf(high,curl.y)
		_check(palm.y>rest.y+0.45 and palm.z< -0.31,"Glove inspection in front of face")
		for index in 2:
			var twist: float = pilot.gloves[index].get_shader_parameter("wrist_roll")
			var joint := pilot.elbows[index].to_global(Grip.GRIP.rotated(Vector3.UP,twist))
			_check(joint.is_equal_approx(pilot.to_global(pilot.grip_position(index))),"Socket follows forearm rotation")
	_check(high-low>0.86,"Continuous fist to open palm")
	pilot.pose(Vector2.ZERO,0,3.13)
	pilot.inspect_hands(1.0,3.13)
	_check(pilot.wrist_roll.x>1.0 and pilot.wrist_roll.y>1.0,"Pronation across the glove cuff")
	pilot.pose(Vector2.ZERO,0,5.63)
	_check(pilot.wrist_roll==Vector2.ZERO,"No residual wrist twist")
	for panel: Vector3 in [Vector3(-0.16,1.26,-0.49),Vector3(0.15,1.38,-0.56),Vector3(-0.18,1.18,-0.58)]:
		var screen := pilot.to_global(panel)
		pilot.touch_panel(screen,1.0)
		var fingertip := pilot.elbows[0].to_global(Vector3(0.006,-0.426,-0.035))
		_check(fingertip.distance_to(screen)<0.001,"Index on screen %.4f m"%fingertip.distance_to(screen))
	pilot.free()


func _carrying() -> void:
	var actor := Pilot.new()
	root.add_child(actor)
	actor.fit(0,2,Color.CHOCOLATE,false,true)
	var load_node := actor.get_node("Case") as MeshInstance3D
	for i in 180:
		actor.pose(Vector2.RIGHT,1.9/60.0,(i+1)/60.0)
		for hand in 2:
			var rail := Vector3(-0.215 if hand==0 else 0.215,1.185,-0.54)
			var error := load_node.to_global(rail).distance_to(actor.elbows[hand].to_global(Grip.GRIP))
			_check(error<0.006,"Palm slips on cargo rail by %.4f m"%error)
	actor.free()


func _stride() -> void:
	var actor := Pilot.new()
	root.add_child(actor)
	actor.fit(2,2,Color.SIENNA,false)
	var last := -1
	var before := Vector3.ZERO
	var max_slip := 0.0
	var max_toe_drop := 0.0
	var t := 0.0
	for speed: float in [1.8,4.2,7.3]:
		last = -1
		for i in 180:
			var step := speed/60.0
			t += 1.0/60.0
			actor.position.z -= step
			actor.pose(Vector2.UP,step,t)
			var support := 1 if cos(actor.phase)>0.0 else 0
			var foot := actor.boots[support].to_global(Vector3(0,-0.125,-0.15))
			if last==support: max_slip = maxf(max_slip,before.distance_to(foot))
			last = support
			before = foot
			var toe := actor.boots[1-support].to_global(Vector3(0,-0.125,-0.212))
			max_toe_drop = maxf(max_toe_drop,-toe.y)
	_check(max_slip<0.0001,"Planted outsole slips %.5f m"%max_slip)
	_check(max_toe_drop<0.001,"Toe clips floor by %.5f m"%max_toe_drop)
	print("STANCE | maximum support slip %.6f m, toe penetration %.6f m"%[max_slip,max_toe_drop])
	actor.free()


func _station() -> void:
	var stitch := Pilot.Batch.new()
	Pilot.Wardrobe.sleeve(stitch,-1.0,Color.GRAY,Color.CORAL,0.41,1.1,true)
	var owner := Node3D.new()
	root.add_child(owner)
	var limb := stitch.mount(owner,"Station",Pilot.Batch.coating())
	var mat := Grip.sleeve(limb,-1.0,0.41,1.1,0.9)
	var tags := {}
	for v: Vector2 in limb.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]:
		if v.x>10.5: tags[roundi(v.x)-10] = true
	_check(tags.size()==5 and limb.mesh.get_surface_count()==1,"Batched deck crew keep five digits")
	var frame: Vector4 = mat.get_shader_parameter("elbow_frame")
	_check(is_equal_approx(frame.z,1.51) and frame.w== -1.0,"Mirrored elbow frame")
	owner.free()
	var still := Pilot.new()
	root.add_child(still)
	still.fit(0,2,Color.GRAY,true)
	still.inspect_hands(1.0,1.0)
	var hand := still.grip_position(0)
	var curl: Vector4 = still.gloves[0].get_shader_parameter("finger_curl")
	still.pose(Vector2.ZERO,0,9.0)
	still.inspect_hands(1.0,9.0)
	_check(hand==still.grip_position(0) and curl==still.gloves[0].get_shader_parameter("finger_curl"),"Reduced motion inspection")
	still.free()


func _exercise() -> void:
	_glove()
	_carrying()
	_stride()
	_station()
	print("GRASP | five digits, trigger, cargo, sole, deck, inspection | ",failures," errors")
	quit(1 if failures else 0)
