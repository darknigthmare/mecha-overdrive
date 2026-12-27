extends RefCounted

## One reusable panel per flank. The flight is visual, in the same frame as
## the road. It never pushes a racer, steals an object or blocks the cockpit.
const THRESHOLD := 0.60
const LIFE := 1.65
const STEP := 1.0 / 90.0
const FALL := 14.0
var socket: MeshInstance3D
var trim: MeshInstance3D
var trim_paint: Material
var _trim_fragment: MeshInstance3D
var fragment: MeshInstance3D
var detached := false
var velocity := Vector3.ZERO
var spin := Vector3.ZERO
var bounces := 0
var age := 0.0
var _remaining := 0.0
var _frame := Transform3D.IDENTITY
var _pose := Transform3D.IDENTITY
var _road_at := 0.0
var _extents := Vector3.ZERO
var _center := Vector3.ZERO
var _grade := 0.0
var _curve: Curve3D
var _width := 0.0
var _mounted := Transform3D.IDENTITY
var _seating := false


func release(root: Node3D, source: MeshInstance3D, paint: Material, flank: float,
		road: Node3D, distance: float, speed: float, hidden: bool, label := "Breakaway") -> void:
	socket = source
	detached = true
	_mounted = source.transform
	_show_mounted(false)
	if hidden:
		# Preserve a missing cover on a later switch to chase camera,
		# without spawning any debris or sparks inside the cockpit.
		return
	if fragment == null:
		fragment = MeshInstance3D.new()
		fragment.visible = false
		fragment.name = label + ("Left" if flank < 0 else "Right")
		fragment.mesh = source.mesh
		fragment.material_override = paint
		fragment.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fragment.top_level = true
		root.add_child(fragment)
		if trim != null:
			_trim_fragment = MeshInstance3D.new()
			_trim_fragment.mesh = trim.mesh
			_trim_fragment.material_override = trim_paint
			_trim_fragment.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fragment.add_child(_trim_fragment)
	# A free part retains most of the chassis momentum. It must not move
	# with the chassis when the pilot swerves, or with the bench turntable.
	_frame = road.global_transform if road != null else Transform3D.IDENTITY
	_curve = road.get_meta("curve") if road != null else null
	_width = float(road.get_meta("width")) * 0.5 if road != null else 0.0
	_grade = 0.27 if root.get_parent().name == &"MechaAnchor" else 0.0
	_pose = _frame.affine_inverse() * source.global_transform
	_road_at = distance
	var bounds := source.get_aabb()
	if trim != null:
		_trim_fragment.transform = source.global_transform.affine_inverse() * trim.global_transform
		bounds = bounds.merge(_trim_fragment.transform * trim.get_aabb())
	_extents = bounds.size * 0.5
	_center = bounds.get_center()
	var mount := (_frame.basis.inverse() * root.global_basis).orthonormalized()
	var lateral := 1.95 if _grade > 0 else 3.65
	velocity = mount * Vector3(flank * lateral, 3.65, 1.35 - speed * 0.97)
	# Long pod covers roll around their spine. A fast end-over-end flip
	# would catch the tail on the ground while still over the nacelle.
	var pitch := 1.1 if (_pose.basis.z.length() * _extents.z) > 1.4 else 3.9
	spin = mount * Vector3(pitch, flank * 3.2, flank * 6.7)
	bounces = 0
	age = 0.0
	_remaining = 0.0
	fragment.global_transform = _frame * _pose
	fragment.visible = true


func _show_mounted(shown: bool) -> void:
	socket.visible = shown
	if trim != null:
		trim.visible = shown


func stow(hidden: bool) -> void:
	if fragment != null:
		fragment.visible = false
	if socket != null:
		_show_mounted(not hidden)
		# Only pod covers have a fixed transform. Articulated parts are
		# returned by the normal body and hinge passes before every update.
		if _seating:
			socket.transform = _mounted
	detached = false
	_seating = false
	_curve = null


func sync_camera(hidden: bool) -> void:
	if socket != null and detached:
		_show_mounted(false)
	if hidden and fragment != null:
		fragment.visible = false


func advance(dt: float, condition: float, weld: float, hidden: bool, reduced: bool) -> void:
	if not detached:
		return
	if reduced or (weld < 0.0 and condition <= 0.002):
		stow(hidden)
		return
	if weld >= 0.0:
		if fragment != null:
			fragment.visible = false
		_show_mounted(not hidden)
		var amount := smoothstep(0.0, 0.7, weld)
		# Slide a replacement cover into the moving socket, aligned with
		# its guide. Non-hinged nacelle covers have no other pose writer.
		_seating = not socket.is_in_group("mecha_bodywork")
		if _seating:
			socket.transform = _mounted
		var offset := Vector3.UP * ((1.0 - amount) * 0.34)
		socket.position += offset
		if trim != null:
			trim.position += offset
		if amount >= 1.0:
			stow(hidden)
		return
	if _seating:
		socket.transform = _mounted
		_seating = false
	_show_mounted(false)
	if fragment == null or not fragment.visible:
		return
	_remaining += dt
	while _remaining >= STEP:
		_remaining -= STEP
		age += STEP
		_integrate()
	if age >= LIFE:
		fragment.visible = false
		return
	var pose := _pose
	pose.basis = pose.basis.scaled_local(Vector3.ONE * (1.0 - smoothstep(LIFE - 0.25, LIFE, age)))
	fragment.global_transform = _frame * pose


func _integrate() -> void:
	velocity.y -= FALL * STEP
	velocity *= 1.0 - STEP * 0.18
	_pose.origin += velocity * STEP
	if spin.length_squared() > 0.001:
		_pose.basis = _pose.basis.rotated(spin.normalized(), spin.length() * STEP)
	var normal := Vector3.UP
	var ground := Vector3.UP * _grade
	if _curve != null:
		# Project onto the moving banked road plane at the fragment's own
		# station, using forward displacement rather than the driver's lane.
		var length := _curve.get_baked_length()
		var basis := _curve.sample_baked_with_rotation(fposmod(_road_at, length), true, true)
		_road_at -= (_pose.origin - basis.origin).dot(basis.basis.z)
		var frame := _curve.sample_baked_with_rotation(fposmod(_road_at, length), true, true)
		ground = frame.origin
		normal = frame.basis.y
		var lateral := (_pose * _center - ground).dot(frame.basis.x)
		var half_width := (_pose.basis.transposed() * frame.basis.x).abs().dot(_extents)
		var overlap := absf(lateral) + half_width - _width
		if overlap > 0.0:
			var wall := frame.basis.x * signf(lateral)
			_pose.origin -= wall * overlap
			velocity -= wall * (1.45 * maxf(0.0, velocity.dot(wall)))
	# Project the current oriented bounds onto the normal before testing
	# contact. A spinning fin has a very different rest height on its edge.
	var radius := (_pose.basis.transposed() * normal).abs().dot(_extents)
	var depth := radius - (_pose * _center - ground).dot(normal)
	if depth <= 0.0:
		return
	_pose.origin += normal * depth
	var incoming := velocity.dot(normal)
	if incoming < -1.0:
		bounces += 1
		velocity = velocity.slide(normal) * 0.66 - normal * (incoming * 0.36)
		spin *= 0.54
	elif incoming < 0.0:
		velocity = velocity.slide(normal) * 0.84
		spin *= 0.72
