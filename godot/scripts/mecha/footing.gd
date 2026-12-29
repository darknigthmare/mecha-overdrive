extends RefCounted

## All samples use the vehicle's current route. No physics bodies or queries
## into overlapping roads, scenery, or the machines parked underneath.
const Frontier := preload("res://scripts/world/frontier_course.gd")
const Contact := preload("res://scripts/mecha/foot_contact.gdshader")
const PROBE := 0.32
const MAX_TILT := 0.43
const MAX_BEND := 0.32
static var _plane: PlaneMesh

var _road: Node3D
var _chart: Frontier
var _street: Callable
var _deck := -1
var _distance := 0.0
var _lane := 0.0
var _frame: Transform3D
var _inverse: Transform3D
var _size: float
var shadows: MultiMeshInstance3D
var _extents := PackedVector3Array()
var _anchors := PackedVector3Array()


func course(track: Node3D, chart: Frontier, distance: float, lane: float, deck: int) -> void:
	_road = track
	_chart = chart
	_street = Callable()
	_distance = distance
	_lane = lane
	_deck = deck


func street(point: Callable, distance: float, lateral: float) -> void:
	_road = null
	_chart = null
	_street = point
	_distance = distance
	_lane = lateral


func bind(pads: Array[Node3D]) -> void:
	_extents.resize(pads.size())
	_anchors.resize(pads.size())
	_anchors.fill(Vector3.INF)
	for i in pads.size():
		var pad := pads[i] as MeshInstance3D
		_extents[i] = pad.mesh.get_aabb().size * pad.scale.abs() * 0.5


func begin(frame: Transform3D, holder: Node, count: int, suspended: bool) -> bool:
	if suspended or not (_chart or _street.is_valid() or is_instance_valid(_road)):
		if shadows: shadows.hide()
		_anchors.fill(Vector3.INF)
		return false
	_frame = frame
	_inverse = frame.affine_inverse()
	_size = frame.basis.x.length()
	if not shadows:
		if not _plane:
			var coat := ShaderMaterial.new()
			coat.shader = Contact
			_plane = PlaneMesh.new()
			_plane.size = Vector2.ONE
			_plane.material = coat
		shadows = MultiMeshInstance3D.new()
		shadows.name = "Appuis"
		shadows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shadows.multimesh = MultiMesh.new()
		shadows.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		shadows.multimesh.use_colors = true
		shadows.multimesh.mesh = _plane
		holder.add_child(shadows)
	if shadows.multimesh.instance_count != count: shadows.multimesh.instance_count = count
	shadows.show()
	return true


# Return a surface point in the frame of the locomotion module. Carry the
# chosen lane through all three probes, even if a foot overhangs a divider.
func _sample(x: float, z: float) -> Vector3:
	if _chart:
		var p := _frame * Vector3(x,0,z)
		var xz := Vector2(p.x,p.z)
		var h := _chart.height(xz)
		if _deck>=0 and _deck<_chart.lanes.size():
			var lane := _chart.lanes[_deck]
			h += lane.rise(lane.along(xz)) + 0.095
		# Intersect along the rig's up axis, including its uniform scale.
		return Vector3(x,(h-p.y)*_frame.basis.y.y/(_size*_size),z)
	var d := _distance - z*_size
	if _street.is_valid():
		var sample: Vector3 = _street.call(d,_lane+x*_size)
		return _inverse * sample
	var pose := TrackFactory.sample_pose(_road,d,_lane)
	return _inverse * (pose.origin+pose.basis.x*x*_size)


# X/Z slopes in local space plus the height at the centre of the pad.
func plane_at(x: float, z: float) -> Vector3:
	var p := _sample(x,z)
	var right := _sample(x+PROBE,z)-p
	var ahead := _sample(x,z-PROBE)-p
	var up := right.cross(ahead).normalized()
	if up.y<0.6: return Vector3(0,p.y,0)
	var slope := -up/up.y
	var h := p.y + slope.x*(x-p.x) + slope.z*(z-p.z)
	return Vector3(clampf(slope.x,-MAX_TILT,MAX_TILT),h,clampf(slope.z,-MAX_TILT,MAX_TILT))


func _print(i: int, p: Vector3, basis: Basis, size: Vector3, tint: Color) -> void:
	var pose := Transform3D(basis.scaled_local(size),p+basis.y*0.018)
	shadows.multimesh.set_instance_transform(i,pose)
	shadows.multimesh.set_instance_color(i,tint)


static func opacity(clearance: float) -> float:
	return 0.72*(1.0-smoothstep(0.0,0.43,clearance))


func skid(i: int, rest: Vector3, speed: float, load: float) -> float:
	var plane := plane_at(rest.x,rest.z)
	var align := Basis(Quaternion(Vector3.UP,Vector3(-plane.x,1,-plane.z).normalized()))
	var travel := clampf(plane.y + 0.065*speed - load,-0.15,0.18)
	var pressure := 1.0-smoothstep(0.34,0.85,rest.y+travel-plane.y)
	_print(i,Vector3(rest.x,plane.y,rest.z),align,Vector3(1.05+pressure*0.44,1,3.6+speed),
			Color(0.13,0.66,0.94,pressure*(0.24+0.20*speed)))
	return travel


# Take off from the neutral contact height, independently of any terrain
# beneath a jump. Full retraction is the rig's original airborne pose.
func retract(i: int, pad_y: float, tuck: float) -> float:
	return (_extents[i].y+0.012-pad_y)*(1.0-tuck)


func plant(i: int, rest: PackedVector3Array, offsets: PackedVector3Array, pad: Transform3D, pitch: float) -> Basis:
	var j := i*4
	var foot := j+3
	var pos := pad.origin + offsets[foot]
	var rise := offsets[foot].y
	var reach := _extents[i]
	# Pin a planted sole during small displacements. Large displacements
	# (racing speed, replay seeks) release immediately instead of trailing.
	if rise<0.001:
		if _anchors[i].is_finite():
			var lock := _inverse * _anchors[i] - pos
			lock.y = 0.0
			if lock.length_squared()<0.20*0.20:
				pos += lock
				offsets[foot] += lock
			else:
				_anchors[i] = Vector3.INF
		if not _anchors[i].is_finite(): _anchors[i] = _frame * pos
	else:
		_anchors[i] = Vector3.INF
	var plane := plane_at(pos.x,pos.z)
	var normal := Vector3(-plane.x,1,-plane.z).normalized()
	var align := Basis(Quaternion(Vector3.UP,normal))
	var angle := pitch*smoothstep(0.0,0.13,rise)
	# Keep the front edge clear when the toe rotates on the return stroke.
	var clearance := reach.y + rise + absf(sin(angle))*reach.z + 0.012
	var lift := clampf(plane.y + clearance/normal.y - pos.y,-0.82,0.50)
	offsets[foot].y += lift
	var end := foot
	if rest[j+2] != Vector3.ZERO:
		end = j+2
		offsets[end] = offsets[foot]-Vector3.UP*(rise*0.18)
	_bend(j,end,rest,offsets)
	var spread := 1.0+rise*1.55
	var extent := Vector3((reach.x*2.9+0.26)*spread,1,(reach.z*2.9+0.26)*spread)
	var alpha := opacity(pos.y+lift-plane.y-reach.y)
	_print(i,Vector3(pos.x,plane.y,pos.z),align,extent,Color(0.014,0.021,0.036,alpha))
	return align * Basis(Vector3.RIGHT,angle)


# Triangle solution at the knee, preserving the original flexion plane.
# Hydraulic rams accommodate residual extension outside the reachable arc.
func _bend(j: int, end: int, rest: PackedVector3Array, offsets: PackedVector3Array) -> void:
	var hip := rest[j]+offsets[j]
	var shin := rest[end]+offsets[end]-hip
	var span := maxf(0.001,shin.length())
	var axis := shin/span
	var upper := rest[j+1]-rest[j]
	var lower := rest[end]-rest[j+1]
	var pole := upper.slide((upper+lower).normalized()).slide(axis)
	if pole.length_squared()<0.00001: pole = Vector3.FORWARD.slide(axis)
	var along := (span*span + upper.length_squared()-lower.length_squared())/(2.0*span)
	var bend := sqrt(maxf(0.0,upper.length_squared()-along*along))
	var target := hip + axis*along + pole.normalized()*bend
	var knee := rest[j+1]+offsets[j+1]
	offsets[j+1] += (target-knee).limit_length(MAX_BEND)
