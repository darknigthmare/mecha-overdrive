extends Node
## One off-axis reflection for the flat sea. Only opaque, opted-in silhouettes
## can be seen by the capture camera, never the material reading the result.
const LAYER := 1 << 17
const TERRAIN := preload("res://scripts/visual/frontier_surface.gdshader")
const Course := preload("res://scripts/world/frontier_course.gd")
var capture: SubViewport
var mirror: Camera3D
var captures := 0
var _chart: Course
var _material: ShaderMaterial
var _last := -100.0
var _direction := Vector3.ZERO
var _eye := Vector3.ZERO
var active := false
var _ready_to_capture := false
var _slow := 0
var _retry := -1.0
var _last_frame := -1.0
var _studio := false
var _studio_clock := 0.0

func photo(active_photo: bool) -> void:
	_studio = active_photo
	set_process(active_photo)
	disable()
	_last_frame = -1.0
	_retry = -1.0

func _process(delta: float) -> void:
	if not _studio: return
	_studio_clock += delta
	var cam := get_viewport().get_camera_3d()
	if active and cam and reflected(cam.global_transform).is_equal_approx(mirror.global_transform) and is_equal_approx(mirror.fov,cam.fov): return
	present(cam,int(get_viewport().get_meta(&"weather_quality",1)),_studio_clock)

func install(course: Course, road: ShaderMaterial) -> void:
	set_process(false)
	_chart = course
	_material = road

static func reflected(pose: Transform3D) -> Transform3D:
	# Reflect the forward and right axes, then restore a right-handed camera.
	var x := pose.basis.x.reflect(Vector3.UP)*-1.0
	var z := pose.basis.z.reflect(Vector3.UP)*-1.0
	return Transform3D(Basis(x,z.cross(x).normalized(),z),Vector3(pose.origin.x,-pose.origin.y,pose.origin.z))

func _mark(group: Node, limit: float) -> void:
	for child in group.find_children("*","MeshInstance3D",true,false):
		var part := child as MeshInstance3D
		if not part.mesh or part.is_in_group("mecha_exhaust") or part.is_in_group("aerial") or part.name.begins_with("Halo"): continue
		var shader := part.material_override as ShaderMaterial
		if shader and shader.shader==TERRAIN: continue
		if (part.get_aabb().size*part.global_basis.get_scale().abs()).length() >= limit: part.layers |= LAYER

func _prepare() -> void:
	var landscape := get_parent()
	_mark(landscape,6.0)
	for child in landscape.find_children("*","MultiMeshInstance3D",true,false):
		var patch := child as MultiMeshInstance3D
		if patch.multimesh and patch.multimesh.mesh and patch.multimesh.mesh.get_aabb().size.length()>1.4 and patch.visibility_range_end==0:
			patch.layers |= LAYER
	for actor in get_tree().get_nodes_in_group("mecha_animated_racer"):
		if (actor as Node3D).get_world_3d()==get_viewport().world_3d: _mark(actor,0.89)
	capture = SubViewport.new()
	capture.name = "Mer"
	capture.render_target_update_mode = SubViewport.UPDATE_DISABLED
	capture.size = Vector2i(320,180)
	capture.disable_3d = false
	capture.gui_disable_input = true
	capture.positional_shadow_atlas_size = 0
	capture.world_3d = get_viewport().world_3d
	add_child(capture)
	mirror = Camera3D.new()
	mirror.cull_mask = LAYER
	mirror.near = 0.3
	mirror.far = 285
	capture.add_child(mirror)
	mirror.current = true
	_material.set_shader_parameter("coast",capture.get_texture())
	_ready_to_capture = true

func in_view(cam: Camera3D) -> bool:
	var eye := cam.global_position
	if eye.y<0.44 or eye.y>74 or -cam.global_basis.z.y>0.54: return false
	var forward := -Vector2(cam.global_basis.z.x,cam.global_basis.z.z).normalized()
	var at := Vector2(eye.x,eye.z)
	for d: float in [0,18,42,82,135]:
		for offset: float in [0.0,0.49,-0.49]:
			if _chart.bed(at+forward.rotated(offset)*d)<0.02: return true
	return false

func disable() -> void:
	if active:
		_material.set_shader_parameter("water_camera",false)
		capture.render_target_update_mode = SubViewport.UPDATE_DISABLED
		active = false

func present(cam: Camera3D, tier: int, now: float) -> void:
	var dt := now-_last_frame
	_last_frame = now
	if dt<0: _retry = -1.0
	if not cam or tier<2 or DisplayServer.get_name()=="headless" or now<_retry:
		disable()
		return
	if active:
		_slow = _slow+1 if dt>0.043 and dt<0.5 else maxi(_slow-1,0)
		if _slow>=7:
			_retry = now+6
			_slow = 0
			disable()
			return
	var jump := _direction.dot(cam.global_basis.z)<0.97 or _eye.distance_squared_to(cam.global_position)>16
	if active and not _studio and not jump and now>=_last and now-_last<0.085: return
	if not in_view(cam):
		disable()
		return
	if not _ready_to_capture: _prepare()
	var size := get_viewport().get_visible_rect().size
	var ratio := clampf(size.x/maxf(1.0,size.y),0.45,3.0)
	var pixels := Vector2i(roundi(minf(320,180*ratio)),roundi(minf(180,320/ratio)))
	if pixels!=capture.size: capture.size = pixels
	mirror.fov = cam.fov
	mirror.keep_aspect = cam.keep_aspect
	mirror.global_transform = reflected(cam.global_transform)
	var lens := 0.5/tan(deg_to_rad(cam.fov)*0.5)
	var scale := Vector2(lens/ratio,lens) if cam.keep_aspect==Camera3D.KEEP_HEIGHT else Vector2(lens,lens*ratio)
	_material.set_shader_parameter("coast_eye",mirror.global_position)
	_material.set_shader_parameter("coast_axis",mirror.global_basis.inverse())
	_material.set_shader_parameter("coast_lens",scale)
	_material.set_shader_parameter("water_camera",true)
	capture.render_target_update_mode = SubViewport.UPDATE_ONCE
	_last = now
	_eye = cam.global_position
	_direction = cam.global_basis.z
	active = true
	captures += 1
