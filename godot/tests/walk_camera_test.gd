extends SceneTree
const View := preload("res://scripts/visual/walk_camera.gd")
const Dock := preload("res://scripts/ui/dock_walk.gd")
const Town := preload("res://scripts/ui/dock_town.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_exercise")

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _key(code: Key, down := true) -> InputEventKey:
	var key := InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = down
	return key

func _click(p: Vector2, down: bool) -> InputEventMouseButton:
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = down
	button.position = p
	return button

func _move(p: Vector2) -> InputEventMouseMotion:
	var drag := InputEventMouseMotion.new()
	drag.position = p
	return drag

func _input_cases() -> void:
	var view := View.new()
	var p := Vector2(700,400)
	_check(not view.handle(_click(p,true)),"Ordinary view passes presses through")
	var high := view.cycle(false)
	_check(high and not view.active,"High view")
	high = view.cycle(high)
	_check(not high and view.active,"Shoulder view")
	_check(view.handle(_click(p,true)),"Defer tap until release")
	_check(view.handle(_move(p+Vector2(11,0))) and view.yaw==0,"Tap slop")
	_check(not view.handle(_click(p+Vector2(11,0),false)),"Short tap selects a destination")
	view.handle(_click(p,true))
	_check(view.handle(_click(p+Vector2(12,0),false)),"Coalesced drag does not set a route")
	view.handle(_click(p,true))
	view.handle(_move(p+Vector2(12,0)))
	_check(view.yaw<0,"Turn at twelve pixels")
	view.handle(_move(p))
	_check(view.handle(_click(p,false)),"Returning to the origin does not select a path")
	view.handle(_click(p,true))
	view.handle(_move(p+Vector2(5000,3000)))
	_check(absf(view.yaw)<=PI and is_equal_approx(view.elevation,0.56),"Wrapped turn, upper pitch stop")
	view.handle(_move(p-Vector2(5000,3000)))
	_check(is_equal_approx(view.elevation,-0.05),"Lower pitch stop")
	view.handle(_click(p,false))
	view.yaw = PI*0.5
	_check(view.motion(Vector2.UP,0.0).is_equal_approx(Vector2.LEFT),"Forward follows the camera heading")
	_check(view.motion(Vector2.RIGHT,0.0).is_equal_approx(Vector2.UP),"Strafe follows the camera heading")
	view.yaw = 0.0
	for code: Key in [KEY_J,KEY_L]:
		Input.parse_input_event(_key(code))
		Input.flush_buffered_events()
		view.motion(Vector2.ZERO,0.125)
		_check(is_equal_approx(view.yaw,0.25 if code==KEY_J else 0.0),"J and L turn in opposite directions")
		Input.parse_input_event(_key(code,false))
		Input.flush_buffered_events()
	_check(not view.cycle(high) and not view.active and view.yaw==0 and view.elevation==0.15,"Return to normal view")

func _walls() -> void:
	var bounds := Rect2(-8,-8,16,16)
	var walls: Array[Rect2] = []
	for d: Vector2 in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
		walls.assign([Rect2(d*4.5-Vector2.ONE*0.5,Vector2.ONE),Rect2(d*2.5-Vector2.ONE*0.5,Vector2.ONE)])
		_check(is_equal_approx(View.reach(Vector2.ZERO,d,bounds,walls,5.1),1.78),"Nearest wall along "+str(d))
		_check(is_equal_approx(View.reach(Vector2.ZERO,-d,bounds,walls,5.1),5.01),"Wall behind pilot")
		_check(is_equal_approx(View.reach(d*7.5,d,bounds,walls,5.1),0.41),"District edge")
		_check(is_equal_approx(View.reach(d*2.5,d,bounds,walls,5.1),0.11),"Start inside obstacle")
		_check(is_equal_approx(View.reach(d.orthogonal()*2,d,bounds,walls,5.1),5.01),"Parallel ray misses wall")

func _exercise() -> void:
	preload("res://scripts/input/pilot_bindings.gd").install({})
	var save := root.get_node("SaveSystem") as SaveSystemService
	save.profile = save._default_profile()
	save.profile.settings.reduced_motion = true
	_input_cases()
	_walls()
	var dock := Dock.new()
	root.add_child(dock)
	dock.set_process(false)
	var normal := dock.camera.transform
	dock._input(_key(KEY_V))
	_check(dock._high and dock.camera.position.y>16,"Dock overhead")
	dock._input(_key(KEY_V))
	_check(dock._shoulder.active and not dock._high and dock.camera.position.y<4,"Dock close")
	var dest := dock.camera.unproject_position(Vector3(dock.at.x,0,dock.at.y-2.0))
	dock._gui_input(_click(dest,true))
	dock._gui_input(_move(dest+Vector2(80,0)))
	dock._gui_input(_click(dest+Vector2(80,0),false))
	_check(dock._path.is_empty() and dock._shoulder.yaw<0,"Dock drag is not a walk")
	dock._gui_input(_click(dest,true))
	dock._gui_input(_click(dest,false))
	_check(dock._path.size()>1,"Dock tap plots a walk")
	dock.at = Vector2(-11,-17.8)
	dock._shoulder.yaw = PI
	dock._refresh()
	_check(dock.camera.transform.is_finite() and dock.camera.position.z> -18.81 and dock.camera.fov>55,"Close camera inside cabin")
	dock.at = Dock.START
	dock._input(_key(KEY_V))
	_check(not dock._high and not dock._shoulder.active and dock.camera.transform.is_equal_approx(normal) and dock.camera.fov==55,"Dock returns to original framing")
	dock.free()
	var town := Town.new()
	root.add_child(town)
	town.set_process(false)
	normal = town.camera.transform
	var origin := town.at
	town._input(_key(KEY_V))
	_check(town._high and town.camera.position.y>24,"Town overhead")
	town._input(_key(KEY_V))
	_check(town._shoulder.active and not town._high and town.camera.position.y<4,"Town close")
	dest = town.camera.unproject_position(Vector3(town.at.x,0,town.at.y-2.0))
	town._gui_input(_click(dest,true))
	town._gui_input(_move(dest-Vector2(75,0)))
	town._gui_input(_click(dest-Vector2(75,0),false))
	_check(town._path.is_empty() and town._shoulder.yaw>0,"Town drag is not a walk")
	town._gui_input(_click(dest,true))
	town._gui_input(_click(dest,false))
	_check(town._path.size()>1,"Town tap plots a walk")
	var stall := town.square.obstacles[0]
	town.at = Vector2(stall.get_center().x,stall.end.y+0.9)
	town._shoulder.yaw = PI
	town._refresh()
	_check(town.camera.transform.is_finite() and town.camera.position.z>stall.end.y and town.camera.fov>55,"Shop wall cuts the boom")
	town.at = origin
	town._input(_key(KEY_V))
	_check(not town._high and not town._shoulder.active and town.camera.transform.is_equal_approx(normal) and town.camera.fov==53,"Town returns to original framing")
	town.free()
	print("WALK CAMERA | drag, tap, keyboard, mirrored walls, cabin and town | %d errors"%failures)
	quit(1 if failures else 0)
