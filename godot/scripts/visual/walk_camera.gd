extends RefCounted

## Shared shoulder view for the concourse and the paddock. Pointer movement
## starts a turn only outside the tap slop. A release cannot also set a path.
var active := false
var yaw := 0.0
var elevation := 0.15
var _point := Vector2.ZERO
var _start := Vector2.ZERO
var _down := false
var _orbit := false

func cycle(high: bool) -> bool:
	var next_high := not high and not active
	active = high
	_down = false
	_orbit = false
	yaw = 0.0
	elevation = 0.15
	return next_high

func handle(event: InputEvent) -> bool:
	if not active: return false
	var button := event as InputEventMouseButton
	var drag := event as InputEventMouseMotion
	if button and button.button_index==MOUSE_BUTTON_LEFT:
		if button.pressed:
			_down = true
			_orbit = false
			_start = button.position
			_point = _start
			return true
		var used := not _down or _orbit or _start.distance_to(button.position)>=12.0
		_down = false
		return used
	if drag and _down:
		if not _orbit and _start.distance_to(drag.position)<12.0: return true
		_orbit = true
		var shift := drag.position-_point
		yaw = wrapf(yaw-shift.x*0.0038,-PI,PI)
		elevation = clampf(elevation+shift.y*0.002,-0.05,0.56)
		_point = drag.position
		return true
	return false

func motion(axis: Vector2,dt: float) -> Vector2:
	if not active: return axis
	var turn := float(Input.is_key_pressed(KEY_J))-float(Input.is_key_pressed(KEY_L))
	yaw = wrapf(yaw+turn*dt*2.0,-PI,PI)
	return axis.rotated(-yaw)

# Clip the horizontal boom just before the nearest footprint. Work in metres,
# including at the four edges of the walkable district.
static func reach(at: Vector2, direction: Vector2, bounds: Rect2, walls: Array[Rect2], length: float) -> float:
	var limit := length
	for axis in 2:
		var step := direction[axis]
		if absf(step)<0.00001: continue
		var stop := bounds.end[axis] if step>0.0 else bounds.position[axis]
		limit = minf(limit,(stop-at[axis])/step)
	for wall in walls:
		var box := wall.grow(0.13)
		var enter := 0.0
		var leave := limit
		for axis in 2:
			var step := direction[axis]
			if absf(step)<0.00001:
				if at[axis]<box.position[axis] or at[axis]>box.end[axis]:
					leave = -1.0
					break
				continue
			var a := (box.position[axis]-at[axis])/step
			var b := (box.end[axis]-at[axis])/step
			enter = maxf(enter,minf(a,b))
			leave = minf(leave,maxf(a,b))
		if enter<=leave: limit = enter
	return clampf(limit-0.09,0.11,length)

func frame(camera: Camera3D,pilot: Vector3,bounds: Rect2,walls: Array[Rect2]) -> void:
	var behind := Vector3(sin(yaw),0,cos(yaw))
	var shoulder := Vector3(behind.z,0,-behind.x)
	var boom := (behind*4.85+shoulder*0.83).normalized()
	var metres := reach(Vector2(pilot.x,pilot.z),Vector2(boom.x,boom.z),bounds,walls,5.1)
	var close := 1.0-smoothstep(0.4,2.4,metres)
	camera.position = pilot+boom*metres+Vector3.UP*(1.71+metres*sin(elevation)+close*0.69)
	camera.fov = 55.0+close*11.0
	camera.look_at(pilot-behind*2.8+Vector3.UP*(1.38-2.6*sin(elevation))+shoulder*0.48)
