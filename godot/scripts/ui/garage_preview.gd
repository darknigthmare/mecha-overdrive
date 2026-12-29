class_name GaragePreview
extends Control

## Self-contained, Web-friendly 3D garage preview. The component owns exactly
## one SubViewport and rebuilds the same procedural model used during races.

signal configured(chassis_id: String)

const MechaFactoryType := preload("res://scripts/mecha/mecha_factory.gd")
const ThemeFactory := preload("res://scripts/ui/ui_theme.gd")
const PitCrewType := preload("res://scripts/visual/garage_pit_crew.gd")

const DEFAULT_PAINT := Color("5EE7FF")
const DEFAULT_YAW := PI - 0.19
const ROTATION_STEP := PI / 8.0
const PLATFORM_TOP := 0.27
const MIN_ZOOM := 0.68
const MAX_ZOOM := 1.52
const DEFAULT_ZOOM := 0.96
const DESKTOP_PIXEL_BUDGET := 2073600.0
const TOUCH_PIXEL_BUDGET := 700000.0

@export_range(0.0, 1.0, 0.01) var auto_rotation_speed := 0.14
@export var reduced_motion := false

@onready var _viewport_container: SubViewportContainer = %ViewportContainer
@onready var _preview_viewport: SubViewport = %PreviewViewport
@onready var _world_environment: WorldEnvironment = %WorldEnvironment
@onready var _preview_world: Node3D = $Stack/ViewportContainer/PreviewViewport/PreviewWorld
@onready var _turntable: Node3D = %Turntable
@onready var _mecha_anchor: Node3D = %MechaAnchor
@onready var _camera: Camera3D = %PreviewCamera
@onready var _rotate_left_button: Button = %RotateLeftButton
@onready var _rotate_right_button: Button = %RotateRightButton
@onready var _zoom_out_button: Button = %ZoomOutButton
@onready var _zoom_in_button: Button = %ZoomInButton
@onready var _reset_button: Button = %ResetButton

var _chassis: Dictionary = {}
var _paint := DEFAULT_PAINT
var _loadout: Dictionary = {}
var _visual: RacerVisual
const Wardrobe := preload("res://scripts/visual/paddock_wardrobe.gd")
const Workshop := preload("res://scripts/data/workshop_style.gd")
var _lineup := false
var _inspect_side := false
var _pre_inspection := Vector2.ZERO
var _pilot: Node3D
var _pilot_key := ""
var _jet_demo := 0.0
var _pit_crew: PitCrewType
var _stage_inset := Vector2.ZERO
var _camera_target := Vector3(0.0, 2.1, 0.0)
var _base_camera_distance := 8.5
var _mounted_bounds := AABB()
var _zoom_factor := DEFAULT_ZOOM
var _dragging := false
var _manual_rotation_pause := 0.0
var _touch_points: Dictionary[int, Vector2] = {}
var _pinch_distance := 0.0
var _last_tap_msec := -1000
var _bench_active := false
var _original_frame := Vector2.ZERO
var _bench_rack: Node3D
var _rack_centre := Vector3.ZERO
var _rack_radius := 0.0
var _focus_remaining := 0.0


func _ready() -> void:
	var settings := _settings()
	theme = ThemeFactory.create_theme(settings)
	reduced_motion = bool(settings.get("reduced_motion", settings.get("reducedMotion", reduced_motion)))
	_configure_environment()
	_build_pit_crew()
	_bind_controls()
	resized.connect(_sync_viewport_size)
	_viewport_container.mouse_default_cursor_shape = Control.CURSOR_DRAG
	_reset_view(false)
	if not _chassis.is_empty():
		_rebuild_visual(true)
	call_deferred(&"_sync_viewport_size")


func show_team(active: bool) -> void:
	if not is_node_ready():
		return
	_lineup = active
	_pit_crew.lineup(active)
	_set_seat_occupied(not active)
	if active:
		_dress_team()
	if is_instance_valid(_pilot):
		_pilot.visible = active
	_apply_camera()


func _set_seat_occupied(occupied: bool) -> void:
	if is_instance_valid(_visual):
		var driver := _visual.get_node_or_null("CockpitCanopy/Headset") as MeshInstance3D
		if driver:
			driver.visible = occupied


func _dress_team() -> void:
	var style := Workshop.sanitize(_loadout.get("style"))
	_pit_crew.dress(style.crew, style.workwear)
	if not _lineup:
		return
	var key := "%d:%d:%s" % [style.pilot, style.suit, _paint.to_html()]
	if _pilot_key != key:
		_pilot_key = key
		if is_instance_valid(_pilot):
			_pilot.free()
		_pilot = Wardrobe.pilot(style, _paint)
		Wardrobe.animate(_pilot, not reduced_motion)
		_preview_world.add_child(_pilot)
		_pilot.position = Vector3(0, 0, 5.59)


func inspect_livery(active: bool) -> void:
	if _inspect_side == active:
		return
	_inspect_side = active
	if active:
		_pre_inspection = Vector2(_turntable.rotation.y, _zoom_factor)
		# Rotate the rig, keeping the camera on the open side of the hangar.
		_turntable.rotation.y = atan2(0.64, 1.0) - atan2(1.0, -0.15)
		_zoom_factor = 0.79
	else:
		_turntable.rotation.y = _pre_inspection.x
		_zoom_factor = _pre_inspection.y
	_manual_rotation_pause = 2.5
	_apply_camera()


func show_exhaust() -> void:
	if _visual and not _bench_active:
		if not reduced_motion:
			_turntable.rotation.y = 0.36
		_manual_rotation_pause = 3.2
		_jet_demo = 2.4
		_visual.set_motion(0.78, 0.0, true, 0.0)


func _process(delta: float) -> void:
	# The turntable renders in an independent world. Keep both buffers on
	# the selected tier while leaving the UI container at its native size.
	var host := get_viewport()
	var tier := int(host.get_meta(&"weather_quality",1))
	if tier!=int(_preview_viewport.get_meta(&"weather_quality",-1)):
		_preview_viewport.scaling_3d_scale = host.scaling_3d_scale
		_preview_viewport.set_meta(&"weather_quality",tier)
	if _jet_demo > 0.0 and not _bench_active and _visual:
		_jet_demo -= delta
		if _jet_demo <= 0.0:
			_visual.set_motion(0.12, 0.0, false, 0.0)
	if _dragging and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_dragging = false
	if _bench_active:
		return
	if not is_visible_in_tree() or reduced_motion or _dragging or not _touch_points.is_empty() or not is_instance_valid(_visual):
		return
	_manual_rotation_pause = maxf(0.0, _manual_rotation_pause - delta)
	if not _inspect_side and _manual_rotation_pause <= 0.0:
		_turntable.rotate_y(auto_rotation_speed * delta)


## Rebuilds the preview with the same chassis, paint and loadout contract used
## by RaceController. It is safe to call before the scene enters the tree.
func configure(chassis: Dictionary, paint_value: Variant, loadout: Dictionary = {}) -> void:
	var previous_id := String(_chassis.get("id", ""))
	var next_id := String(chassis.get("id", ""))
	_chassis = chassis.duplicate(true)
	var fallback_text := String(_chassis.get("paint", DEFAULT_PAINT.to_html(false)))
	var fallback := Color(fallback_text) if Color.html_is_valid(fallback_text) else DEFAULT_PAINT
	_paint = _coerce_color(paint_value, fallback)
	var modules_value: Variant = loadout.get("modules", loadout)
	_loadout = {}
	if modules_value is Dictionary:
		var modules: Dictionary = modules_value
		_loadout = modules.duplicate(true)
	if is_node_ready():
		_rebuild_visual(previous_id != next_id or not is_instance_valid(_visual))


## Positive values rotate the turntable clockwise in radians.
func rotate(amount: float) -> void:
	if not is_node_ready():
		return
	_turntable.rotation.y = wrapf(_turntable.rotation.y + amount, -PI, PI)
	_manual_rotation_pause = 2.5
	if _bench_active:
		_apply_camera()


func rotate_left() -> void:
	rotate(-ROTATION_STEP)


func rotate_right() -> void:
	rotate(ROTATION_STEP)


## Positive values zoom in; negative values zoom out.
func zoom(amount: float) -> void:
	_zoom_factor = clampf(_zoom_factor - amount, MIN_ZOOM, MAX_ZOOM)
	_manual_rotation_pause = 2.5
	_apply_camera()


func zoom_in() -> void:
	zoom(0.10)


func zoom_out() -> void:
	zoom(-0.10)


func reset() -> void:
	if _bench_active:
		_reset_bench_camera()
		return
	_reset_view(true)


func reset_view() -> void:
	reset()


func set_reduced_motion(enabled: bool) -> void:
	reduced_motion = enabled
	if is_instance_valid(_pilot):
		Wardrobe.animate(_pilot, not enabled)
	if is_instance_valid(_visual):
		_visual.set_accessibility(reduced_motion)
	if is_instance_valid(_pit_crew) and _pit_crew.has_method(&"set_reduced_motion"):
		_pit_crew.call(&"set_reduced_motion", reduced_motion)


## Rebuilds the local theme when accessibility settings change while the
## garage remains open. The SubViewport controls do not inherit this reliably.
func refresh_theme(settings: Dictionary = {}) -> void:
	var effective_settings := settings if not settings.is_empty() else _settings()
	theme = ThemeFactory.create_theme(effective_settings)
	set_reduced_motion(bool(effective_settings.get("reduced_motion", effective_settings.get("reducedMotion", reduced_motion))))


func current_visual() -> RacerVisual:
	return _visual


func inspect_module(slot: String) -> void:
	if not _bench_active:
		_original_frame = Vector2(_turntable.rotation.y, _zoom_factor)
		_bench_active = true
		_pit_crew.hide()
	_bench_rack = null
	for child in _visual.get_children():
		if not slot.is_empty() and child.is_in_group("mecha_module_" + slot):
			_bench_rack = child as Node3D
			break
	if _bench_rack != null:
		# Measure the installed parts once, in rack space, before deployment.
		var bounds := _visual_bounds(_bench_rack)
		_rack_centre = bounds.get_center()
		_rack_radius = maxf(1.04, (bounds.size * _bench_rack.scale * _visual.scale).length() * 0.49)
	_visual.set_module_focus(slot)
	_focus_remaining = 0.7
	_reset_bench_camera()


func track_inspection(delta: float) -> void:
	# Follow the rack during deployment only. Chassis shake should not shake the lens.
	if _bench_rack != null and _focus_remaining > 0.0:
		_focus_remaining -= delta
		_apply_camera()


func _reset_bench_camera() -> void:
	var front := _bench_rack != null and _bench_rack.name == &"ModuleUtility_utility_impact_ram"
	_turntable.rotation.y = (PI if front else 0.0) + 0.28
	_zoom_factor = 1.0 if _bench_rack != null else 0.88
	_apply_camera()


func leave_bench() -> void:
	if not _bench_active:
		return
	_bench_active = false
	_bench_rack = null
	_visual.set_module_focus("")
	_turntable.rotation.y = _original_frame.x
	_zoom_factor = _original_frame.y
	_manual_rotation_pause = 2.5
	_pit_crew.show()
	_apply_camera()


func pit_crew() -> Node3D:
	return _pit_crew


func preview_texture() -> ViewportTexture:
	return _preview_viewport.get_texture() if is_node_ready() else null


func focus_controls() -> Array[Control]:
	return [
		_rotate_left_button, _rotate_right_button, _zoom_out_button, _zoom_in_button, _reset_button,
	]


func _bind_controls() -> void:
	_rotate_left_button.pressed.connect(rotate_left)
	_rotate_right_button.pressed.connect(rotate_right)
	_zoom_out_button.pressed.connect(zoom_out)
	_zoom_in_button.pressed.connect(zoom_in)
	_reset_button.pressed.connect(reset)
	_viewport_container.gui_input.connect(_on_viewport_input)
	ThemeFactory.connect_focus_chain(focus_controls(), true)


func _rebuild_visual(reset_frame: bool = true) -> void:
	_clear_visual()
	_jet_demo = 0.0
	_dress_team()
	if _chassis.is_empty():
		return

	var visual: RacerVisual = MechaFactoryType.build(_chassis, _paint, true, _loadout)
	_visual = visual
	_mecha_anchor.add_child(_visual)
	_visual.position = Vector3.ZERO
	_visual.rotation = Vector3.ZERO
	_visual.set_accessibility(reduced_motion)
	_visual.set_motion(0.12, 0.0, false, 0.0)
	_visual.set_camera_mode("tps")
	_set_seat_occupied(not _lineup)
	# Size the platform from the parked machine, never from a deployed rack or jet.
	_mounted_bounds = _visual_bounds()
	_fit_visual()
	if reset_frame:
		_reset_view(false)
	else:
		_apply_camera()
	configured.emit(String(_chassis.get("id", "")))


func _clear_visual() -> void:
	if not is_instance_valid(_visual):
		_visual = null
		return
	if _visual.get_parent() != null:
		_visual.get_parent().remove_child(_visual)
	_visual.queue_free()
	_visual = null


func _fit_visual() -> void:
	var bounds := _mounted_bounds
	if bounds.size.length_squared() <= 0.0001:
		bounds = AABB(Vector3(-2.0, 0.0, -2.0), Vector3(4.0, 4.0, 4.0))

	var center := bounds.get_center()
	_mecha_anchor.position = Vector3(-center.x, PLATFORM_TOP - bounds.position.y, -center.z)
	var height := maxf(bounds.size.y, 1.8)
	var vehicle_radius := maxf(bounds.size.x, bounds.size.z) * 0.5
	if is_instance_valid(_pit_crew) and _pit_crew.has_method(&"arrange_around"):
		_pit_crew.call(&"arrange_around", vehicle_radius)
	var horizontal_radius := maxf(4.55, Vector2(bounds.size.x, bounds.size.z).length() * 0.5)
	var viewport_size := _preview_viewport.size
	var aspect := maxf(0.35, float(viewport_size.x) / maxf(1.0, float(viewport_size.y)))
	var vertical_fov := deg_to_rad(_camera.fov)
	var horizontal_fov := 2.0 * atan(tan(vertical_fov * 0.5) * aspect)
	var vertical_distance := (height * 0.5 + horizontal_radius * 0.17) / maxf(0.1, tan(vertical_fov * 0.5)) / (0.74 - _stage_inset.y)
	var horizontal_distance := maxf(horizontal_radius, minf(vehicle_radius + 1.5, 5.2)) / maxf(0.1, tan(horizontal_fov * 0.5)) / (0.94 - _stage_inset.x)
	# Reserve space below the nearest nacelle as wide frames rotate above the dock.
	var orbital_distance := maxf(9.8, 7.6 + vehicle_radius * 1.27)
	_base_camera_distance = maxf(orbital_distance, maxf(vertical_distance * 1.19, horizontal_distance * 1.09))
	_camera_target = Vector3(0.0, PLATFORM_TOP + height * 0.39, 0.0)
	_apply_camera()


func _visual_bounds(rack: Node3D = null) -> AABB:
	var bounds := AABB()
	var has_bounds := false
	var source: Node3D = _visual if rack == null else rack
	var frame := _mecha_anchor if rack == null else rack
	var inverse := frame.global_transform.affine_inverse()
	for candidate: Node in source.find_children("*", "MeshInstance3D", true, false):
		var part := candidate as MeshInstance3D
		if part == null or part.mesh == null or not part.is_visible_in_tree():
			continue
		var relative_transform := inverse * part.global_transform
		var part_bounds: AABB = relative_transform * part.get_aabb()
		bounds = bounds.merge(part_bounds) if has_bounds else part_bounds
		has_bounds = true
	return bounds


## Keep the vehicle centred in the unobstructed area, with the full stage
## still rendered behind the sheet. No change to the user's orbit or zoom.
func set_stage_inset(inset: Vector2) -> void:
	if _stage_inset.is_equal_approx(inset):
		return
	_stage_inset = inset
	if is_instance_valid(_visual):
		_fit_visual()


func _apply_camera() -> void:
	if not is_node_ready():
		return
	var view_direction := Vector3(0.64, 0.33, 1.0).normalized()
	if _inspect_side:
		view_direction = Vector3(0.64, 0.225, 1.0).normalized()
	var target := _camera_target
	var distance := _base_camera_distance
	var aspect := float(_preview_viewport.size.x) / maxf(1.0, float(_preview_viewport.size.y))
	var tangent := tan(deg_to_rad(_camera.fov) * 0.5)
	if _bench_rack != null:
		var room := minf(0.64 - _stage_inset.y, (0.90 - _stage_inset.x) * aspect)
		distance = maxf(3.9, _rack_radius / (tangent * maxf(0.18, room)))
		target = _bench_rack.to_global(_rack_centre)
		view_direction = Vector3(0.62, 0.58, 1.0).normalized()
	if _lineup:
		target = Vector3(0, 1.07, 5.34)
		view_direction = Vector3(0, 0.102, 1.0).normalized()
		var height_fit := 1.36 / maxf(0.26, 0.78 - _stage_inset.y)
		var width_fit := 2.04 / maxf(0.32, (0.98 - _stage_inset.x) * aspect)
		distance = maxf(height_fit, width_fit) / (tangent * _zoom_factor)
	_camera.position = target + view_direction * (distance * _zoom_factor)
	_camera.look_at(target, Vector3.UP)
	var half_height := tangent * distance * _zoom_factor
	_camera.h_offset = half_height * aspect * _stage_inset.x
	_camera.v_offset = -half_height * _stage_inset.y


func _reset_view(mark_as_manual: bool) -> void:
	if not is_node_ready():
		return
	_turntable.rotation = Vector3(0.0, DEFAULT_YAW, 0.0)
	_zoom_factor = DEFAULT_ZOOM
	_manual_rotation_pause = 2.5 if mark_as_manual else 0.0
	_apply_camera()


func _on_viewport_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mouse_button.pressed
			if mouse_button.pressed:
				_viewport_container.grab_focus()
				if mouse_button.double_click:
					reset()
			_viewport_container.accept_event()
		elif mouse_button.pressed and mouse_button.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_in()
			_viewport_container.accept_event()
		elif mouse_button.pressed and mouse_button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_out()
			_viewport_container.accept_event()
	elif event is InputEventMouseMotion and _dragging:
		var mouse_motion := event as InputEventMouseMotion
		rotate(-mouse_motion.relative.x * 0.012)
		_viewport_container.accept_event()
	elif event is InputEventKey:
		var key_event := event as InputEventKey
		if not key_event.pressed or key_event.echo:
			return
		match key_event.keycode:
			KEY_LEFT:
				rotate_left()
			KEY_RIGHT:
				rotate_right()
			KEY_MINUS, KEY_KP_SUBTRACT:
				zoom_out()
			KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
				zoom_in()
			KEY_R:
				reset()
			_:
				return
		_viewport_container.accept_event()
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			var now := Time.get_ticks_msec()
			if _touch_points.is_empty() and now - _last_tap_msec <= 340:
				reset()
			_last_tap_msec = now
			_touch_points[touch.index] = touch.position
		else:
			_touch_points.erase(touch.index)
		_pinch_distance = _current_pinch_distance()
		_viewport_container.accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		_touch_points[drag.index] = drag.position
		if _touch_points.size() == 1:
			rotate(-drag.relative.x * 0.012)
		else:
			var next_distance := _current_pinch_distance()
			if _pinch_distance > 0.0 and next_distance > 0.0:
				zoom((next_distance - _pinch_distance) / 460.0)
			_pinch_distance = next_distance
		_viewport_container.accept_event()


func _configure_environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("050911")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# A neutral inspection light preserves paint hue. Reuse the two practical
	# fixtures for a cooler fill and the amber service door behind the rig.
	environment.ambient_light_color = Color("dcdfde")
	environment.ambient_light_energy = 0.64
	var key := _preview_world.get_node("KeyLight") as DirectionalLight3D
	var fill := _preview_world.get_node("FillLight") as OmniLight3D
	var rim := _preview_world.get_node("RimLight") as OmniLight3D
	key.light_color = Color("ffeddb")
	key.light_energy = 0.97
	key.rotation_degrees = Vector3(-54,34,0)
	fill.light_color = Color("d7e7ed")
	fill.light_energy = 1.68
	rim.light_color = Color("ffc487")
	rim.light_energy = 4.1
	# Metallic paint needs a reflection source even under GL Compatibility.
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("464d52")
	sky_material.sky_horizon_color = Color("a39e93")
	sky_material.ground_bottom_color = Color("242627")
	sky_material.ground_horizon_color = Color("4b5155")
	sky_material.sun_angle_max = 0.0
	environment.sky = Sky.new()
	environment.sky.sky_material = sky_material
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_white = 3.8
	environment.tonemap_exposure = 0.93
	_world_environment.environment = environment
	preload("res://scripts/visual/scene_light.gd").new().install(_preview_world,environment,"preview","foundry",reduced_motion)


func _build_pit_crew() -> void:
	if is_instance_valid(_pit_crew):
		return
	_pit_crew = PitCrewType.new()
	_pit_crew.name = "NexusPitCrew"
	_preview_world.add_child(_pit_crew)
	if _pit_crew.has_method(&"set_reduced_motion"):
		_pit_crew.call(&"set_reduced_motion", reduced_motion)


func _sync_viewport_size() -> void:
	if not is_node_ready() or _preview_viewport == null:
		return
	var logical := Vector2(maxf(1.0, size.x), maxf(1.0, size.y))
	var pixel_budget := TOUCH_PIXEL_BUDGET if DisplayServer.is_touchscreen_available() else DESKTOP_PIXEL_BUDGET
	var requested_pixels := logical.x * logical.y
	if logical.y > logical.x:
		pixel_budget = minf(pixel_budget, 1440000.0)
	_preview_viewport.msaa_3d = Viewport.MSAA_DISABLED if DisplayServer.is_touchscreen_available() else Viewport.MSAA_2X
	# SubViewportContainer owns the child size while stretch is enabled. Its
	# integer shrink factor is the supported way to cap pixels without leaving
	# uncovered bands around the full-screen preview.
	var required_shrink := maxi(1, ceili(sqrt(requested_pixels / maxf(1.0, pixel_budget))))
	_viewport_container.stretch_shrink = required_shrink
	call_deferred(&"_refit_after_viewport_resize")


func _refit_after_viewport_resize() -> void:
	if is_instance_valid(_visual):
		_fit_visual()


func _current_pinch_distance() -> float:
	if _touch_points.size() < 2:
		return 0.0
	var positions: Array[Vector2] = []
	for value: Vector2 in _touch_points.values():
		positions.append(value)
	return positions[0].distance_to(positions[1])


func _coerce_color(value: Variant, fallback: Color) -> Color:
	if value is Color:
		var color_value: Color = value
		return color_value
	var text := String(value)
	return Color(text) if Color.html_is_valid(text) else fallback


func _settings() -> Dictionary:
	var save := get_node_or_null("/root/SaveSystem")
	if save == null:
		return {}
	var profile_value: Variant = save.get("profile")
	if profile_value is Dictionary:
		var profile: Dictionary = profile_value
		var settings_value: Variant = profile.get("settings", {})
		if settings_value is Dictionary:
			return settings_value
	return {}
