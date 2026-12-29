extends "res://scripts/world/dock_pilot.gd"
## Shared by the box staff and the dock operator. The hand socket is the same
## one as the welder's. Tools are fitted only to stationary service crews.

var _pad: MeshInstance3D
var _meter: MeshInstance3D
var _scanner: MeshInstance3D
var _target := Vector3.ZERO

func equip(craft: RacerVisual, inspection: bool) -> void:
	var tool := Batch.new()
	var screen := Batch.new()
	tool.box(Vector3.ZERO, Vector3(.43,.028,.30), DARK)
	tool.box(Vector3(0,-.022,0), Vector3(.32,.02,.13), STEEL)
	var accent := Color("ffba43") if inspection else Color("4ff5f0")
	for s: int in [-1,1]:
		tool.box(Vector3(.209*s,0,0), Vector3(.031,.035,.32), accent)
		screen.box(Vector3(0,.036,.087*s), Vector3(.36,.012,.014), accent)
	_pad = tool.mount(arms[1], "Terminal", Batch.coating())
	_pad.position = Grip.socket(1.0)-Vector3(0.209,0,0)
	set_grip(1,0.87)
	screen.mount(_pad, "Témoins", Batch.coating(true))
	var strip := Batch.new()
	strip.box(Vector3(.18,0,0), Vector3(.36,.012,.084), accent)
	_meter = strip.mount(_pad, "Lecture", Batch.coating(true))
	_meter.position = Vector3(-.18,.038,0)
	if inspection and not reduced:
		# Aim at the closest side panel rather than firing across the box.
		var nearest := INF
		for node in craft.find_children("*","MeshInstance3D",true,false):
			var part := node as MeshInstance3D
			if not part.is_in_group("mecha_bodywork") or not part.visible: continue
			var box := part.get_aabb()
			var point := part.to_global(box.get_center().lerp(box.get_support(
					part.to_local(head.global_position)-box.get_center()), .42))
			var distance := head.global_position.distance_squared_to(point)
			if distance < nearest:
				nearest = distance
				_target = point
		if nearest < INF:
			var line := Batch.new()
			line.box(Vector3(0,0,-.5),Vector3(.013,.013,1),accent)
			_scanner = line.mount(_pad,"Télémètre",Batch.coating(true))
			_scanner.position = Vector3(0,0,-.16)
			_scanner.hide()


func monitor(t: float, progress: float, sight: Vector3) -> void:
	var clock := 0.0 if reduced else t
	pose(Vector2.ZERO,0,clock,true)
	var lift := .5 - .5*cos(clock*2.7)
	arms[1].rotation.x = .99 + .16*lift
	arms[1].rotation.z = -0.069
	set_grip(1,0.87)
	set_grip(0,0.58,-0.51*lift)
	arms[0].rotation.x = .63 + .43*lift
	arms[0].rotation.z = 0.14*lift
	_pad.rotation.x = -arms[1].rotation.x - .43
	_meter.scale.x = clampf(progress,.01,1.0)
	touch_panel(_meter.to_global(Vector3(0.23,0.009,0)),smoothstep(0.11,0.73,lift))
	var focus := to_local(sight)
	head.rotation.y = clampf(atan2(-focus.x,-focus.z),-.62,.62)*lift
	head.rotation.x = lerpf(-.45,clampf(atan2(focus.y-1.77, -focus.z),-.5,.45),lift)


func inspect(t: float) -> void:
	var phase_time := .5 if reduced else fposmod(t,3.8)/3.8
	monitor(t,phase_time,_target)
	if _scanner:
		_scanner.visible = phase_time > .22 and phase_time < .77
		if _scanner.visible:
			var point := _target + Vector3.UP * (.3*sin(TAU*phase_time))
			_scanner.look_at(point)
			_scanner.scale.z = _scanner.global_position.distance_to(point)
