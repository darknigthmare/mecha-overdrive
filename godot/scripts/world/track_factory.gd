class_name TrackFactory
extends RefCounted

## Builds deterministic 3D circuits and free-roaming territories from data-only specifications.
## The generated node stores the Curve3D, gameplay markers and track dimensions
## as metadata so the race simulation remains independent from the visuals.

const Variants := preload("res://scripts/data/track_variants.gd")
const TrackSafetyType := preload("res://scripts/world/track_safety.gd")
const FoundryJunction := preload("res://scripts/world/foundry_junction.gd")
const RaceCollisionSystemType := preload("res://scripts/race/race_collision_system.gd")
const TrackHazardSystemType := preload("res://scripts/world/track_hazard_system.gd")

const Frontier := preload("res://scripts/world/frontier_course.gd")
const Territory := preload("res://scripts/world/frontier_scenery.gd")
const Presentation := preload("res://scripts/visual/circuit_presentation.gd")

const Fabrication := preload("res://scripts/visual/scenery_fabrication.gd")
const DEFAULT_WIDTH := 35.0
const SAMPLE_STEP := 4.0
const POINT_COUNT := 48
const GOLDEN_DISTRIBUTION := 0.61803398875
const SCENERY_GROUND_Y := -18.0
const SCENERY_SIDE_PATTERN := [-1.0, -1.0, 1.0, -1.0, 1.0, 1.0, -1.0, 1.0, 1.0, -1.0, -1.0, 1.0]


static func build(spec: Dictionary) -> Node3D:
	var root := begin_track(spec)
	for step in STAGES.size():
		build_stage(root, step)
	return root


const STAGES := ["Horizon", "Revêtement et rails", "Zones de danger", "Décors", "Tribunes et signalisation", "Balises de piste"]


static func begin_track(spec: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Track_%s" % String(spec.get("id", "unknown"))

	if spec.has("frontier"):
		var chart := Frontier.new(spec.id,bool(spec.get("tides",true)))
		if spec.has("special"):
			chart.use_card(spec.special)
		var scenery := Territory.new()
		scenery.setup(chart,spec)
		root.add_child(scenery)
		root.set_meta("frontier",chart)
		root.set_meta("spec",spec.duplicate(true))
		root.set_meta("curve",chart.chart_curve())
		root.set_meta("length",chart.length)
		root.set_meta("width",spec.width)
		return root
	var curve := _build_curve(spec)
	var length := curve.get_baked_length()
	var width := maxf(float(spec.get("width", DEFAULT_WIDTH)), TrackSafetyType.minimum_road_width())
	var effective_spec := spec.duplicate(true)
	effective_spec["width"] = width
	root.set_meta("spec", effective_spec)
	root.set_meta("curve", curve)
	root.set_meta("length", length)
	root.set_meta("width", width)
	root.set_meta("safety_report", TrackSafetyType.track_report(effective_spec))

	return root


static func build_stage(root: Node3D, step: int) -> void:
	var spec: Dictionary = root.get_meta("spec")
	if step != 0 and spec.has("frontier"):
		(root.get_node("Territory") as Territory).build_stage(root,step)
		return
	var curve: Curve3D = root.get_meta("curve")
	var length := track_length(root)
	var width := float(root.get_meta("width"))
	match step:
		0: _build_environment(root, spec)
		1:
			_build_road(root, curve, length, width, spec)
			if spec.get("junction", false):
				FoundryJunction.new().install(root)
		2: _build_hazard_zones(root, curve, length, width, spec)
		3: _build_scenery(root, curve, length, width, spec)
		4: _build_start_finish_complex(root, curve, length, width, spec)
		5: _build_gameplay_markers(root, length, spec)


static func sample_pose(track: Node3D, distance: float, lane: float = 0.0, reverse: bool = false) -> Transform3D:
	var curve: Curve3D = track.get_meta("curve")
	var length: float = maxf(1.0, float(track.get_meta("length")))
	var offset := fposmod(-distance if reverse else distance, length)
	var pose := curve.sample_baked_with_rotation(offset, true, true)
	var width: float = float(track.get_meta("width"))
	pose.origin += pose.basis.x.normalized() * clampf(lane, -1.12, 1.12) * width * TrackSafetyType.LANE_SCALE
	if lane < 0:
		var fork := track.get_node_or_null("FoundryJunction") as FoundryJunction
		if fork and offset > fork.split_at and offset < fork.merge_at:
			pose = fork.on_bridge(pose, offset)
	if track.has_meta("ride") and lane!=0.0:
		pose = (track.get_meta("ride") as Callable).call(pose,offset,lane)
	if reverse:
		pose.basis = pose.basis.rotated(pose.basis.y.normalized(), PI)
	return pose


static func track_length(track: Node3D) -> float:
	return float(track.get_meta("length", 1.0))


static func gameplay_markers(track: Node3D) -> Array:
	return track.get_meta("gameplay_markers", [])


static func _build_curve(spec: Dictionary) -> Curve3D:
	var curve := Curve3D.new()
	curve.bake_interval = 1.5
	var points := PackedVector3Array()
	var radius := float(spec.get("radius", 128.0))
	var verticality := float(spec.get("verticality", 8.0))
	var seed := int(spec.get("seed", 1))
	var harmonic_a := 2 + posmod(seed, 3)
	var harmonic_b := 3 + posmod(int(seed / 3.0), 4)

	for index in range(POINT_COUNT):
		var angle := TAU * float(index) / float(POINT_COUNT)
		var point := TrackVisualProfiles.curve_point(spec, angle, radius, verticality, seed, harmonic_a, harmonic_b)
		points.append(Variants.detour(spec,point,index))

	# Duplicate the first point at the end. Bezier handles preserve a smooth seam.
	for index in range(POINT_COUNT + 1):
		var source_index := posmod(index, POINT_COUNT)
		var previous := points[posmod(source_index - 1, POINT_COUNT)]
		var next := points[posmod(source_index + 1, POINT_COUNT)]
		var tangent := (next - previous) * 0.18
		curve.add_point(points[source_index], -tangent, tangent)
	return curve


static func _build_environment(root: Node3D, spec: Dictionary) -> void:
	var palette: Dictionary = spec.get("palette", {})
	var sky_color := _color(palette.get("sky", "#07111f"), Color("07111f"))
	var fog_color := _color(palette.get("fog", "#162a3d"), Color("162a3d"))

	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	var environment := Environment.new()
	var territory := root.get_node_or_null("Territory") as Territory
	environment.sky = territory.sky() if territory else Presentation.sky_for(spec, sky_color, fog_color)
	environment.background_mode = Environment.BG_SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("aabed9").lerp(sky_color, 0.18)
	environment.ambient_light_energy = 0.86
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = fog_color.darkened(0.16)
	# Keep the far silhouettes legible from the grid even on the densest worlds.
	environment.fog_density = clampf(float(spec.get("fog_density", 0.014)) * 0.078, 0.0007, 0.002)
	environment.fog_sky_affect = 0.025
	# Match WeatherFront before the first staged draw. Changing the sun
	# scattering flag after staging relinks the entire landscape on WebGL.
	environment.fog_sun_scatter = preload("res://scripts/visual/weather_front.gd").scatter(spec.get("climate",spec.get("id","")))
	world.environment = environment
	root.add_child(world)
	preload("res://scripts/visual/scene_light.gd").new().install(root,environment,"race",String(spec.get("id","")),bool(spec.get("reduced_motion",false)))

	var key_light := DirectionalLight3D.new()
	key_light.name = "KeyLight"
	key_light.light_color = _color(palette.get("key", "#b9e8ff"), Color("b9e8ff"))
	key_light.light_color = key_light.light_color.lerp(Color.WHITE, 0.46)
	key_light.light_energy = 1.27
	key_light.directional_shadow_max_distance = 88.0
	key_light.directional_shadow_blend_splits = true
	if OS.has_feature("web") or OS.has_feature("mobile"):
		key_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		key_light.directional_shadow_blend_splits = false
	key_light.shadow_enabled = bool(spec.get("dynamic_shadows", not OS.has_feature("web")))
	key_light.rotation_degrees = Vector3(-48.0, -34.0, 0.0)
	root.add_child(key_light)
	var rim := DirectionalLight3D.new()
	rim.name = "SkyRim"
	rim.rotation_degrees = Vector3(-19.0, 144.0, 0.0)
	rim.light_color = Color("82baff")
	rim.light_energy = 0.48
	root.add_child(rim)
	if territory:
		return

	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	var plane := PlaneMesh.new()
	plane.size = Vector2(1800.0, 1800.0)
	ground.mesh = plane
	# The orbital trough drops below -40 m. A fixed ground plane intersected
	# the camera there and also cut through the downhill at Circuit Zero.
	var route := root.get_meta("curve") as Curve3D
	ground.position.y = SCENERY_GROUND_Y
	for anchor in route.get_baked_points():
		ground.position.y = minf(ground.position.y, anchor.y - 12.0)
	ground.visible = String(spec.get("prop_set", "")) not in ["orbital", "urban"]
	ground.material_override = MaterialLibrary.environment(_color(palette.get("ground", "#05080d"), Color("05080d")), 0.05, 0.92, 8.0)
	root.add_child(ground)
	var biome := String(spec.get("prop_set", ""))
	if biome in ["desert", "ice", "volcanic", "jungle", "abyss"]:
		_build_horizon(root, spec, fog_color, biome)


# Two single-draw rings behind the scenery. Their inside edge is derived from
# the longest radius of the actual course, including its non-circular lobes.
static func _build_horizon(root: Node3D, spec: Dictionary, tint: Color, biome: String) -> void:
	var curve := root.get_meta("curve") as Curve3D
	var radius := 0.0
	for point in curve.get_baked_points():
		radius = maxf(radius, Vector2(point.x, point.z).length())
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.get("seed", 1)) + 827
	var sandstone := biome == "desert"
	var glacial := biome == "ice"
	var base_color := Color("#da7242") if sandstone else Color("#bcdeec") if glacial else tint
	for layer in 2:
		var segments := 168
		var rings: Array[PackedVector3Array] = []
		var steps := [0.0, 0.27, 0.34, 0.59, 0.66, 0.9, 1.0]
		for level in steps.size():
			rings.append(PackedVector3Array())
		for i in segments:
			var angle := TAU * i / segments
			var ridge := 0.5 + 0.28 * sin(angle * 7.0 + layer) + 0.19 * cos(angle * 13.0 + layer * 4.0)
			var summit := 14.0 + layer * 7.0 + 20.0 * ridge + rng.randf_range(-2.0, 3.0)
			if sandstone:
				summit = snappedf(summit, 4.0) + rng.randf_range(-0.75, 0.75)
			elif glacial:
				summit += rng.randf_range(0.0, 12.0)
			var distance := radius + 74.0 + 103.0 * layer + rng.randf_range(0.0, 21.0)
			for level in steps.size():
				var h := float(steps[level])
				var shelf := floorf(h * 3.0) * 11.0 if sandstone else 0.0
				var offset := distance + h * 33.0 + shelf + rng.randf_range(-3.0, 3.0)
				rings[level].append(Vector3(cos(angle) * offset, SCENERY_GROUND_Y - 1.0 + h * summit, sin(angle) * offset))
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for level in steps.size() - 1:
			var color := base_color.darkened(0.13 * layer + (0.24 if level % 2 == 0 else 0.04)).srgb_to_linear()
			for i in segments:
				var j := (i + 1) % segments
				var a := rings[level][i]
				var b := rings[level][j]
				var c := rings[level + 1][j]
				var d := rings[level + 1][i]
				var shade := color.darkened(rng.randf_range(0.0, 0.09))
				var uva := Vector2(a.x + 0.54 * a.z, a.y * 1.5 + 0.25 * a.z) * 0.055
				var uvb := Vector2(b.x + 0.54 * b.z, b.y * 1.5 + 0.25 * b.z) * 0.055
				var uvc := Vector2(c.x + 0.54 * c.z, c.y * 1.5 + 0.25 * c.z) * 0.055
				var uvd := Vector2(d.x + 0.54 * d.z, d.y * 1.5 + 0.25 * d.z) * 0.055
				_add_triangle(surface, a, b, c, shade, uva, uvb, uvc)
				_add_triangle(surface, a, c, d, shade, uva, uvc, uvd)
		surface.generate_normals()
		var ridge_mesh := MeshInstance3D.new()
		ridge_mesh.name = "Horizon%d" % layer
		ridge_mesh.mesh = surface.commit()
		ridge_mesh.material_override = Fabrication.coating_for(spec)
		ridge_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(ridge_mesh)


static func _build_road(root: Node3D, curve: Curve3D, length: float, width: float, spec: Dictionary) -> void:
	var palette: Dictionary = spec.get("palette", {})
	var road_color := _color(palette.get("road", "#202733"), Color("202733"))
	var shoulder_color := _color(palette.get("shoulder", "#4c6575"), Color("4c6575"))
	var glow_color := _color(palette.get("glow", "#38ddff"), Color("38ddff"))
	var tuning := TrackVisualProfiles.texture_tuning(spec)

	var faces := PackedVector3Array()
	var road_mesh := _strip_mesh(curve, length, width, road_color, 0.0, faces)
	var road := MeshInstance3D.new()
	road.name = "Road"
	road.mesh = road_mesh
	road.material_override = Presentation.road_for(spec, width, length, road_color, glow_color)
	root.add_child(road)
	_build_road_surface_collision(root, faces)

	# Slightly wider shoulder is rendered first and lowered to avoid z-fighting.
	var shoulder := MeshInstance3D.new()
	shoulder.name = "MagneticShoulder"
	shoulder.mesh = _strip_mesh(curve, length, width + 3.6, shoulder_color, -0.12)
	var shoulder_material := MaterialLibrary.road_for(spec, Color.WHITE, true)
	shoulder_material.metallic = 0.34
	shoulder_material.roughness = 0.56
	shoulder_material.uv1_scale.y = float(tuning.get("road_repeat", 0.055)) * 0.72
	shoulder_material.vertex_color_use_as_albedo = not OS.has_feature("web")
	if OS.has_feature("web"):
		shoulder_material.albedo_color = shoulder_color
	shoulder.material_override = shoulder_material
	root.add_child(shoulder)
	root.move_child(shoulder, road.get_index())

	for side: float in [-1.0, 1.0]:
		var rail := MeshInstance3D.new()
		rail.name = "GlowRail_%s" % ("L" if side < 0.0 else "R")
		rail.mesh = _ribbon_mesh(curve, length, width * 0.5 * side, 0.22, 0.1)
		rail.material_override = _emissive_material(glow_color, 2.8)
		root.add_child(rail)
	# Both dashed guides share one draw call and follow the banked racing surface.
	var lines := SurfaceTool.new()
	lines.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stripe_count := maxi(1, roundi(length / 15.0))
	for side: float in [-1.0, 1.0]:
		for i in stripe_count:
			var distance := length * i / stripe_count
			var a := curve.sample_baked_with_rotation(distance, true, true)
			var b := curve.sample_baked_with_rotation(distance + 5.0, true, true)
			var lane := side * width / 6.0
			var p := a.origin + a.basis.x.normalized() * lane + Vector3.UP * 0.08
			var q := b.origin + b.basis.x.normalized() * lane + Vector3.UP * 0.08
			var w := a.basis.x.normalized() * 0.14
			_add_triangle(lines, p-w, q+w, p+w, Color.WHITE, Vector2.ZERO, Vector2.ONE, Vector2.RIGHT)
			_add_triangle(lines, p-w, q-w, q+w, Color.WHITE, Vector2.ZERO, Vector2.DOWN, Vector2.ONE)
	lines.generate_normals()
	var guides := MeshInstance3D.new()
	guides.name = "LaneGuides"
	guides.mesh = lines.commit()
	guides.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	guides.material_override = _emissive_material(Color("#c5d0ca"), 0.32)
	root.add_child(guides)
	_build_barrier_collision(root, curve, length, width)


static func _build_road_surface_collision(root: Node3D, faces: PackedVector3Array) -> void:
	var body := StaticBody3D.new()
	body.name = "RoadCollisionBody"
	body.collision_layer = RaceCollisionSystemType.TRACK_SURFACE_LAYER
	body.collision_mask = 0
	var collision := CollisionShape3D.new()
	collision.name = "RoadCollisionShape"
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	collision.shape = shape
	body.add_child(collision)
	body.set_meta("collision_kind", "static_road_trimesh")
	body.set_meta("triangle_count", int(faces.size() / 3.0))
	root.add_child(body)


static func _build_barrier_collision(root: Node3D, curve: Curve3D, length: float, width: float) -> void:
	var faces := PackedVector3Array()
	var segment_count := maxi(32, int(ceil(length / SAMPLE_STEP)))
	var lateral_offset := width * 0.5 + 0.34
	var barrier_height := 2.45
	for index in range(segment_count):
		var d0 := length * float(index) / float(segment_count)
		var d1 := length * float(index + 1) / float(segment_count)
		var p0 := curve.sample_baked_with_rotation(d0, true, true)
		var p1 := curve.sample_baked_with_rotation(fposmod(d1, length), true, true)
		for side: float in [-1.0, 1.0]:
			var bottom0 := p0.origin + p0.basis.x.normalized() * lateral_offset * side
			var bottom1 := p1.origin + p1.basis.x.normalized() * lateral_offset * side
			var top0 := bottom0 + p0.basis.y.normalized() * barrier_height
			var top1 := bottom1 + p1.basis.y.normalized() * barrier_height
			faces.append_array(PackedVector3Array([
				bottom0, top0, top1,
				bottom0, top1, bottom1,
			]))
	var body := StaticBody3D.new()
	body.name = "TrackBarrierBody"
	body.collision_layer = RaceCollisionSystemType.TRACK_BARRIER_LAYER
	body.collision_mask = 0
	var collision := CollisionShape3D.new()
	collision.name = "TrackBarrierShape"
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	collision.shape = shape
	body.add_child(collision)
	body.set_meta("collision_kind", "static_barrier_trimesh")
	body.set_meta("segment_count", segment_count * 2)
	Presentation.add_walls(root, faces, segment_count)
	root.add_child(body)


static func _build_hazard_zones(root: Node3D, curve: Curve3D, length: float, width: float, spec: Dictionary) -> void:
	var zones := TrackHazardSystemType.zones(spec, length)
	root.set_meta("hazard_zones", zones)
	var holder := Node3D.new()
	holder.name = "HazardZones3D"
	holder.set_meta("zone_count", zones.size())
	holder.set_meta("collision_layer", RaceCollisionSystemType.HAZARD_LAYER)
	root.add_child(holder)
	var authored_segments := 0
	for zone: Dictionary in zones:
		var start_distance := float(zone.get("start_distance", 0.0))
		var zone_length := maxf(1.0, float(zone.get("length", 1.0)))
		var segment_count := maxi(2, int(ceil(zone_length / 14.0)))
		var lane_center := float(zone.get("lane_center", 0.0))
		var lane_half_width := float(zone.get("lane_half_width", 0.28))
		var zone_width := maxf(2.0, lane_half_width * 2.0 * width * TrackSafetyType.LANE_SCALE)
		for segment in range(segment_count):
			var segment_length := zone_length / float(segment_count)
			var center_distance := start_distance + (float(segment) + 0.5) * segment_length
			var pose := curve.sample_baked_with_rotation(fposmod(center_distance, length), true, true)
			pose.origin += pose.basis.x.normalized() * lane_center * width * TrackSafetyType.LANE_SCALE
			pose.origin += pose.basis.y.normalized() * 0.10
			var area := Area3D.new()
			area.name = "%s_%02d" % [String(zone.get("id", "hazard")), segment]
			area.transform = pose
			area.collision_layer = RaceCollisionSystemType.HAZARD_LAYER
			area.collision_mask = RaceCollisionSystemType.VEHICLE_LAYER
			area.monitoring = false
			area.monitorable = true
			area.set_meta("hazard_id", String(zone.get("hazard_id", "")))
			area.set_meta("lane_center", lane_center)
			area.set_meta("lane_half_width", lane_half_width)
			area.set_meta("sector", int(zone.get("sector", 0)))
			var collision := CollisionShape3D.new()
			collision.name = "HazardCollisionShape"
			var box := BoxShape3D.new()
			box.size = Vector3(zone_width, 0.32, segment_length + 1.5)
			collision.shape = box
			area.add_child(collision)
			var visual := MeshInstance3D.new()
			visual.name = "HazardSurface"
			var visual_box := BoxMesh.new()
			visual_box.size = Vector3(zone_width, 0.045, segment_length + 1.5)
			visual.mesh = visual_box
			visual.material_override = _hazard_zone_material(Color(zone.get("color", Color("ffd45b"))))
			visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			area.add_child(visual)
			holder.add_child(area)
			authored_segments += 1
	holder.set_meta("segment_count", authored_segments)


static func _hazard_zone_material(color: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/visual/circuit_hazard.gdshader")
	material.set_shader_parameter("tint", color)
	return material


static func _strip_mesh(curve: Curve3D, length: float, width: float, color: Color, y_offset: float, collision: PackedVector3Array = []) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := maxi(24, int(ceil(length / SAMPLE_STEP)))
	for index in range(count):
		var d0 := length * float(index) / float(count)
		var d1 := length * float(index + 1) / float(count)
		var p0 := curve.sample_baked_with_rotation(d0, true, true)
		var p1 := curve.sample_baked_with_rotation(d1, true, true)
		var left0 := p0.origin - p0.basis.x.normalized() * width * 0.5 + Vector3.UP * y_offset
		var right0 := p0.origin + p0.basis.x.normalized() * width * 0.5 + Vector3.UP * y_offset
		var left1 := p1.origin - p1.basis.x.normalized() * width * 0.5 + Vector3.UP * y_offset
		var right1 := p1.origin + p1.basis.x.normalized() * width * 0.5 + Vector3.UP * y_offset
		var stripe := color.lightened(0.055) if posmod(int(index / 4.0), 2) == 0 else color
		# Counter-clockwise from the driving side so road normals face the racers/camera.
		if is_zero_approx(y_offset):
			collision.append_array(PackedVector3Array([left0, right1, right0, left0, left1, right1]))
		_add_triangle(surface, left0, right1, right0, stripe, Vector2(0, d0), Vector2(1, d1), Vector2(1, d0))
		_add_triangle(surface, left0, left1, right1, stripe, Vector2(0, d0), Vector2(0, d1), Vector2(1, d1))
	surface.index()
	surface.generate_normals()
	return surface.commit()


static func _ribbon_mesh(curve: Curve3D, length: float, lane_offset: float, width: float, height: float) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := maxi(24, int(ceil(length / 6.0)))
	for index in range(count):
		var d0 := length * float(index) / float(count)
		var d1 := length * float(index + 1) / float(count)
		var p0 := curve.sample_baked_with_rotation(d0, true, true)
		var p1 := curve.sample_baked_with_rotation(d1, true, true)
		var c0 := p0.origin + p0.basis.x.normalized() * lane_offset + Vector3.UP * height
		var c1 := p1.origin + p1.basis.x.normalized() * lane_offset + Vector3.UP * height
		var a0 := c0 - p0.basis.x.normalized() * width
		var b0 := c0 + p0.basis.x.normalized() * width
		var a1 := c1 - p1.basis.x.normalized() * width
		var b1 := c1 + p1.basis.x.normalized() * width
		_add_triangle(surface, a0, b1, b0, Color.WHITE, Vector2.ZERO, Vector2.ONE, Vector2.RIGHT)
		_add_triangle(surface, a0, a1, b1, Color.WHITE, Vector2.ZERO, Vector2.DOWN, Vector2.ONE)
	surface.generate_normals()
	return surface.commit()


static func _add_triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color, uv_a: Vector2, uv_b: Vector2, uv_c: Vector2) -> void:
	var vertices: Array[Vector3] = [a, b, c]
	var uvs: Array[Vector2] = [uv_a, uv_b, uv_c]
	for index in range(vertices.size()):
		surface.set_color(color)
		surface.set_uv(uvs[index])
		surface.add_vertex(vertices[index])


static func _build_scenery(root: Node3D, curve: Curve3D, length: float, width: float, spec: Dictionary) -> void:
	var holder := Node3D.new()
	holder.name = "Scenery"
	root.add_child(holder)
	var palette: Dictionary = spec.get("palette", {})
	var accent := _color(palette.get("accent", "#ff8a3d"), Color("ff8a3d"))
	var glow := _color(palette.get("glow", "#38ddff"), Color("38ddff"))
	var seed := int(spec.get("seed", 1))
	var profile := TrackVisualProfiles.scenery_profile(spec)
	var report := {
		"profile": String(profile.get("id", "industrial")),
		"signature": String(profile.get("signature", "forge_crane")),
		"trackside_props": int(profile.get("trackside_props", 30)),
		"hero_props": int(profile.get("hero_props", 6)),
		"infrastructure": int(profile.get("infrastructure", 9)),
		"background_silhouettes": int(profile.get("background_silhouettes", 48)),
		"background_groups": int(profile.get("background_groups", 3)),
		"dynamic_lights": int(profile.get("dynamic_lights", 5)),
		"minimum_clearance": float(profile.get("clearance", 8.5)),
		"animated_props": 0,
		"node_budget": int(profile.get("node_budget", 210)),
		"foreground_lod": float(profile.get("foreground_lod", 230.0)),
		"midfield_lod": float(profile.get("midfield_lod", 390.0)),
		"background_lod": float(profile.get("background_lod", 920.0)),
	}
	_build_midfield_props(holder, curve, length, width, spec, profile, seed, accent, glow)
	_build_corner_landmarks(holder, curve, length, width, spec, profile, seed, accent, glow)
	_build_track_infrastructure(holder, curve, length, width, spec, profile, seed, accent, glow)
	_build_background_silhouettes(holder, curve, length, width, spec, profile, seed)
	_build_scenery_lights(holder, curve, length, width, profile, seed, accent, glow, bool(spec.get("dynamic_shadows", not OS.has_feature("web"))))
	var trackside_count := int(report["trackside_props"])
	var hero_count := int(report["hero_props"])
	var infrastructure_count := int(report["infrastructure"])
	report["estimated_render_nodes"] = (
		trackside_count + int(ceil(float(trackside_count) / 5.0)) + hero_count * 4
		+ infrastructure_count * 4 + int(ceil(float(infrastructure_count) / 3.0)) * 3
		+ int(report["background_groups"]) + int(report["dynamic_lights"])
	)
	var actual_descendants := _count_descendants(holder)
	var detail_prop_count := (
		trackside_count + hero_count + infrastructure_count
		+ int(report["background_silhouettes"])
	)
	report["actual_descendants"] = actual_descendants
	report["detail_prop_count"] = detail_prop_count
	holder.set_meta("environment_detail_tier", "production_web")
	holder.set_meta("detail_prop_count", detail_prop_count)
	holder.set_meta("web_prop_budget", int(report["node_budget"]))
	holder.set_meta("actual_descendants", actual_descendants)
	holder.add_to_group(&"track_production_detail", true)
	root.set_meta("environment_detail_tier", "production_web")
	root.set_meta("detail_prop_count", detail_prop_count)
	root.set_meta("web_prop_budget", int(report["node_budget"]))
	root.set_meta("scenery_budget", profile.duplicate(true))
	root.set_meta("scenery_report", report)


static func _build_midfield_props(
	holder: Node3D, curve: Curve3D, length: float, width: float, spec: Dictionary,
	profile: Dictionary, seed: int, accent: Color, glow: Color
) -> void:
	var props := Node3D.new()
	props.name = "MidfieldProps"
	holder.add_child(props)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 104729 + 31
	var count := int(profile.get("trackside_props", 30))
	var clearance := float(profile.get("clearance", 8.5))
	var lod_end := float(profile.get("midfield_lod", 390.0))
	var coating := Fabrication.coating_for(spec)
	var variants: Array[Mesh] = []
	for kind in 3:
		variants.append(TrackVisualProfiles.prop_mesh_for_tier(spec, kind, "midfield"))
	for index in range(count):
		var normalized := fposmod(0.085 + (float(index) + 0.5) * GOLDEN_DISTRIBUTION + float(seed % 101) * 0.0037, 1.0)
		if normalized < 0.055 or normalized > 0.95:
			normalized = fposmod(normalized + 0.11, 1.0)
		var pose := curve.sample_baked_with_rotation(length * normalized, true, true)
		var anchor := Node3D.new()
		anchor.name = "PropAnchor_%02d" % index
		anchor.transform = pose
		props.add_child(anchor)
		var side := _scenery_side(index, seed)
		var lateral := side * (width * 0.5 + clearance + rng.randf_range(0.5, 18.0))
		var prop := MeshInstance3D.new()
		prop.name = "Prop_%02d" % index
		prop.mesh = variants[posmod(index * 5 + seed, variants.size())]
		prop.material_override = coating
		prop.position = Vector3(lateral, 0.0, rng.randf_range(-5.0, 5.0))
		prop.rotation.y = rng.randf_range(-PI, PI)
		var scale_value := rng.randf_range(0.72, 1.16)
		prop.scale = Vector3(scale_value, scale_value * float(profile.get("vertical_scale", 1.0)), scale_value)
		if profile.id == "orbital":
			prop.rotation.z = rng.randf_range(-1.0, 1.0)
			prop.position.y = rng.randf_range(2.0, 12.0)
		elif profile.id not in ["urban", "ice", "desert", "volcanic"]:
			_align_mesh_to_surface(prop)
		prop.visibility_range_end = lod_end
		anchor.add_child(prop)
		var cluster: Array[MeshInstance3D] = [prop]

		if index % 5 == 1:
			var marker := MeshInstance3D.new()
			marker.name = "IdentityLight_%02d" % index
			var marker_mesh := CylinderMesh.new()
			marker_mesh.top_radius = rng.randf_range(0.24, 0.42)
			marker_mesh.bottom_radius = marker_mesh.top_radius
			marker_mesh.height = rng.randf_range(0.12, 0.22)
			marker_mesh.radial_segments = 12
			marker.mesh = marker_mesh
			marker.material_override = _emissive_material(glow if index % 2 == 0 else accent, 2.5)
			marker.position = Vector3(lateral, rng.randf_range(1.2, 3.2), prop.position.z)
			marker.rotation.x = PI * 0.5
			marker.visibility_range_end = lod_end
			anchor.add_child(marker)
			cluster.append(marker)
		_enforce_trackside_clearance(cluster, width, clearance + 2.5, side)


static func _build_corner_landmarks(
	holder: Node3D, curve: Curve3D, length: float, width: float, spec: Dictionary,
	profile: Dictionary, seed: int, accent: Color, glow: Color
) -> void:
	var landmarks := Node3D.new()
	landmarks.name = "CornerLandmarks"
	holder.add_child(landmarks)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 130363 + 71
	var distances := _corner_feature_distances(curve, length, int(profile.get("hero_props", 6)), seed)
	var clearance := float(profile.get("clearance", 8.5)) + 2.0
	var lod_end := float(profile.get("foreground_lod", 230.0))
	var coating := Fabrication.coating_for(spec)
	var variants: Array[Mesh] = []
	for kind in 3:
		variants.append(TrackVisualProfiles.prop_mesh_for_tier(spec, kind, "foreground"))
	for index in range(distances.size()):
		var distance: float = distances[index]
		var pose := curve.sample_baked_with_rotation(distance, true, true)
		var anchor := Node3D.new()
		anchor.name = "Hero_%02d_%s" % [index, String(profile.get("signature", "landmark"))]
		anchor.transform = pose
		landmarks.add_child(anchor)
		var side := _scenery_side(index * 3 + 1, seed)
		var lateral := side * (width * 0.5 + clearance + rng.randf_range(1.5, 7.0))

		var plinth := MeshInstance3D.new()
		plinth.name = "Foundation"
		var plinth_mesh := BoxMesh.new()
		plinth_mesh.size = Vector3(rng.randf_range(4.8, 7.2), 0.5, rng.randf_range(4.0, 7.0))
		plinth_mesh.subdivide_width = 2
		plinth_mesh.subdivide_depth = 2
		plinth.mesh = plinth_mesh
		plinth.material_override = MaterialLibrary.infrastructure(Color.WHITE.lerp(accent, 0.16), 2.6)
		plinth.position = Vector3(lateral, 0.25, 0.0)
		plinth.visibility_range_end = lod_end
		anchor.add_child(plinth)

		var main := MeshInstance3D.new()
		main.name = "SignatureBody"
		main.mesh = variants[posmod(index + seed, variants.size())]
		main.material_override = coating
		main.position = Vector3(lateral, 0.5, 0.0)
		main.rotation.y = rng.randf_range(-0.5, 0.5)
		var hero_scale := float(profile.get("hero_scale", 1.2)) * rng.randf_range(0.92, 1.12)
		main.scale = Vector3(hero_scale, hero_scale * float(profile.get("vertical_scale", 1.0)), hero_scale)
		if profile.id == "orbital":
			main.position.y = 6.0
			main.rotation.z = rng.randf_range(-0.62, 0.62)
		elif profile.id not in ["urban", "ice", "desert", "volcanic"]:
			_align_mesh_to_surface(main, 0.5)
		main.visibility_range_end = lod_end
		anchor.add_child(main)

		var collar := MeshInstance3D.new()
		collar.name = "EnergyCollar"
		var collar_mesh := TorusMesh.new()
		collar_mesh.inner_radius = 1.68 * hero_scale
		collar_mesh.outer_radius = 1.82 * hero_scale
		collar_mesh.rings = 24
		collar_mesh.ring_segments = 5
		collar.mesh = collar_mesh
		collar.material_override = _emissive_material(glow if index % 2 == 0 else accent, 1.35)
		collar.position = Vector3(lateral, 0.65, 0.0)
		collar.visibility_range_end = lod_end
		anchor.add_child(collar)

		var fin := MeshInstance3D.new()
		fin.name = "RecognitionFin"
		fin.mesh = Fabrication.new().support(3.2, glow)
		fin.material_override = Fabrication.coating_for(spec, true)
		fin.position = Vector3(lateral - side * 2.0, 2.0, 0.0)
		fin.scale = Vector3(0.4, 1.0, 0.40)
		fin.visibility_range_end = lod_end
		anchor.add_child(fin)

		var landmark_parts: Array[MeshInstance3D] = [plinth, main, collar, fin]
		_enforce_trackside_clearance(landmark_parts, width, clearance + 4.0, side)

static func _build_track_infrastructure(
	holder: Node3D, curve: Curve3D, length: float, width: float, spec: Dictionary,
	profile: Dictionary, seed: int, accent: Color, glow: Color
) -> void:
	var infrastructure := Node3D.new()
	infrastructure.name = "TrackInfrastructure"
	holder.add_child(infrastructure)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 15485863 + 101
	var count := int(profile.get("infrastructure", 9))
	var clearance := float(profile.get("clearance", 8.5))
	var lod_end := float(profile.get("midfield_lod", 390.0))
	for index in range(count):
		var normalized := fposmod(0.12 + (float(index) + 0.5) * GOLDEN_DISTRIBUTION + float(seed % 37) * 0.0061, 1.0)
		if normalized < 0.07 or normalized > 0.94:
			normalized = fposmod(normalized + 0.16, 1.0)
		var pose := curve.sample_baked_with_rotation(length * normalized, true, true)
		var installation := Node3D.new()
		installation.name = "Infrastructure_%02d" % index
		installation.transform = pose
		infrastructure.add_child(installation)
		var side := _scenery_side(index * 2 + 2, seed)
		var outside := side * (width * 0.5 + clearance + 2.2)
		var height := rng.randf_range(5.4, 8.4)

		var base := MeshInstance3D.new()
		base.name = "ServiceFoundation"
		var base_mesh := BoxMesh.new()
		base_mesh.size = Vector3(3.8, 0.6, 3.2)
		base.mesh = base_mesh
		base.material_override = MaterialLibrary.infrastructure(Color.WHITE.lerp(accent, 0.12), 2.8)
		base.position = Vector3(outside, 0.3, 0.0)
		base.visibility_range_end = lod_end
		installation.add_child(base)

		var pylon := MeshInstance3D.new()
		pylon.name = "TelemetryPylon"
		var pylon_mesh := CylinderMesh.new()
		pylon_mesh.top_radius = 0.34
		pylon_mesh.bottom_radius = 0.62
		pylon_mesh.height = height
		pylon_mesh.radial_segments = 12
		pylon_mesh.rings = 3
		pylon.mesh = pylon_mesh
		pylon.material_override = MaterialLibrary.infrastructure(Color.WHITE.lerp(accent, 0.18), 3.2)
		pylon.position = Vector3(outside, height * 0.5 + 0.6, 0.0)
		pylon.visibility_range_end = lod_end
		installation.add_child(pylon)

		var arm := MeshInstance3D.new()
		arm.name = "CameraArm"
		var arm_mesh := BoxMesh.new()
		arm_mesh.size = Vector3(3.6, 0.26, 0.38)
		arm.mesh = arm_mesh
		arm.material_override = MaterialLibrary.infrastructure(Color.WHITE, 2.2)
		arm.position = Vector3(outside - side * 1.65, height - 0.15, 0.0)
		arm.rotation.z = deg_to_rad(-4.0 * side)
		arm.visibility_range_end = lod_end
		installation.add_child(arm)

		var sector_signal := MeshInstance3D.new()
		sector_signal.name = "SectorSignal"
		var signal_mesh := SphereMesh.new()
		signal_mesh.radius = 0.42
		signal_mesh.height = 0.84
		signal_mesh.radial_segments = 14
		signal_mesh.rings = 7
		sector_signal.mesh = signal_mesh
		sector_signal.material_override = _emissive_material(glow if index % 2 == 0 else accent, 2.8)
		sector_signal.position = Vector3(outside - side * 3.25, height - 0.15, 0.0)
		sector_signal.visibility_range_end = lod_end
		installation.add_child(sector_signal)

		var installation_parts: Array[MeshInstance3D] = [base, pylon, arm, sector_signal]
		_enforce_trackside_clearance(installation_parts, width, clearance, side)
		if index % 3 == 0:
			var fork := holder.get_parent().get_node_or_null("FoundryJunction") as FoundryJunction
			if fork and spec.id != "foundry" and length * normalized >= fork.entry_at - 20 and length * normalized <= fork.merge_at + 6:
				continue
			_build_clearance_gantry(installation, width, clearance, height + 3.8, index, accent, lod_end)


static func _build_clearance_gantry(
	parent: Node3D, width: float, clearance: float, height: float, index: int, accent: Color, lod_end: float
) -> void:
	var safe_x := width * 0.5 + clearance + 1.4
	var coating := Fabrication.coating_for({}, true)
	var column := Fabrication.new().support(height, accent)
	for side: float in [-1.0, 1.0]:
		var support := MeshInstance3D.new()
		support.name = "GantrySupport_%s_%02d" % ["L" if side < 0.0 else "R", index]
		support.mesh = column
		support.material_override = coating
		support.position = Vector3(safe_x * side, height * 0.5, 0.0)
		support.visibility_range_end = lod_end
		parent.add_child(support)
	var beam := MeshInstance3D.new()
	beam.name = "HighClearanceBeam_%02d" % index
	beam.mesh = Fabrication.new().bridge(safe_x * 2.0, accent)
	beam.material_override = coating
	beam.position = Vector3(0.0, height, 0.0)
	beam.visibility_range_end = lod_end
	parent.add_child(beam)


static func _build_background_silhouettes(
	holder: Node3D, curve: Curve3D, length: float, width: float, spec: Dictionary,
	profile: Dictionary, seed: int
) -> void:
	var skyline := Node3D.new()
	skyline.name = "DistantSilhouettes"
	holder.add_child(skyline)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 32452843 + 211
	var total_count := int(profile.get("background_silhouettes", 48))
	var group_count := int(profile.get("background_groups", 3))
	var far_min := float(profile.get("far_min", 54.0))
	var far_max := float(profile.get("far_max", 120.0))
	var lod_end := float(profile.get("background_lod", 920.0))
	var profile_id := String(profile.get("id", "industrial"))
	var coating := Fabrication.coating_for(spec)
	for group_index in range(group_count):
		var instance_count := int(total_count / group_count) + (1 if group_index < total_count % group_count else 0)
		var primitive := TrackVisualProfiles.prop_mesh_for_tier(spec, seed + group_index * 7, "background")
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = primitive
		multimesh.instance_count = instance_count
		var mesh_aabb := primitive.get_aabb()
		for local_index in range(instance_count):
			var global_index := group_index + local_index * group_count
			var normalized := fposmod((float(global_index) + 0.35) * GOLDEN_DISTRIBUTION + float(seed % 83) * 0.0049, 1.0)
			var pose := curve.sample_baked_with_rotation(length * normalized, true, true)
			var side := _scenery_side(global_index + 5, seed)
			var offset := side * (width * 0.5 + rng.randf_range(far_min, far_max))
			var origin := pose.origin + pose.basis.x.normalized() * offset
			var horizontal_scale := rng.randf_range(1.8, 4.2)
			var vertical_scale := horizontal_scale * rng.randf_range(1.1, 2.1) * float(profile.get("vertical_scale", 1.0))
			var scale := Vector3(horizontal_scale, vertical_scale, horizontal_scale * rng.randf_range(0.8, 1.3))
			var basis := Basis(Vector3.UP, rng.randf_range(-PI, PI))
			if profile_id == "orbital":
				origin.y = pose.origin.y + rng.randf_range(-22.0, 26.0)
				basis = basis.rotated(Vector3.FORWARD, rng.randf_range(-1.2, 1.2))
				scale = Vector3.ONE * rng.randf_range(0.7, 1.8)
			elif profile_id in ["desert", "volcanic", "ice"]:
				origin.y = SCENERY_GROUND_Y + rng.randf_range(3.0, 9.0)
				scale.y *= 0.84
			elif profile_id == "urban":
				origin.y = SCENERY_GROUND_Y
			else:
				origin.y = SCENERY_GROUND_Y - mesh_aabb.position.y * scale.y
			basis = basis.scaled_local(scale)
			multimesh.set_instance_transform(local_index, Transform3D(basis, origin))
		var skyline_group := MultiMeshInstance3D.new()
		skyline_group.name = "Skyline_%02d" % group_index
		skyline_group.multimesh = multimesh
		skyline_group.material_override = coating
		skyline_group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		skyline_group.visibility_range_end = lod_end
		skyline_group.extra_cull_margin = 96.0
		skyline.add_child(skyline_group)


static func _build_scenery_lights(
	holder: Node3D, curve: Curve3D, length: float, width: float, profile: Dictionary,
	seed: int, accent: Color, glow: Color, dynamic: bool
) -> void:
	var lights := Node3D.new()
	lights.name = "SceneryLights"
	holder.add_child(lights)
	var count := int(profile.get("dynamic_lights", 5))
	for index in range(count):
		var normalized := fposmod(0.07 + (float(index) + 0.5) / maxf(1.0, float(count)) + float(seed % 19) * 0.009, 1.0)
		var pose := curve.sample_baked_with_rotation(length * normalized, true, true)
		var side := _scenery_side(index * 4, seed)
		var beacon := OmniLight3D.new()
		beacon.name = "TrackBounce_%02d" % index
		beacon.visible = dynamic
		beacon.light_color = glow if index % 2 == 0 else accent
		beacon.light_energy = 1.65
		beacon.omni_range = 15.0
		beacon.shadow_enabled = false
		beacon.position = pose.origin + pose.basis.x.normalized() * side * (width * 0.5 + 3.2) + Vector3.UP * 3.4
		lights.add_child(beacon)


static func _corner_feature_distances(curve: Curve3D, length: float, desired_count: int, seed: int) -> Array[float]:
	var candidates: Array[Dictionary] = []
	var sample_count := maxi(32, desired_count * 6)
	for index in range(sample_count):
		var normalized := 0.065 + 0.87 * (float(index) + 0.5) / float(sample_count)
		var distance := length * normalized
		var before := curve.sample_baked_with_rotation(fposmod(distance - 16.0, length), true, true)
		var after := curve.sample_baked_with_rotation(fposmod(distance + 16.0, length), true, true)
		var turn_score := 1.0 - clampf(before.basis.z.normalized().dot(after.basis.z.normalized()), -1.0, 1.0)
		var elevation_score := absf(after.origin.y - before.origin.y) / 40.0
		var tie_breaker := float(posmod(seed + index * 17, 97)) * 0.00001
		candidates.append({"distance": distance, "score": turn_score + elevation_score * 0.24 + tie_breaker})
	var selected: Array[float] = []
	for _slot in range(desired_count):
		var best_index := -1
		var best_score := -INF
		var widest_gap := 0.0
		var fallback := -1
		for candidate_index in range(candidates.size()):
			var candidate_distance := float(candidates[candidate_index].distance)
			var gap := length
			for selected_distance: float in selected:
				var delta := absf(candidate_distance - selected_distance)
				gap = minf(gap, minf(delta, length - delta))
			if gap > widest_gap:
				widest_gap = gap
				fallback = candidate_index
			var score := float(candidates[candidate_index].score)
			if gap >= length * 0.075 and score > best_score:
				best_score = score
				best_index = candidate_index
		# Tight chicanes can cluster the highest-scoring turns. Use the
		# largest remaining interval rather than dropping a world landmark.
		if best_index < 0:
			best_index = fallback
		selected.append(float(candidates[best_index].distance))
	return selected


static func _align_mesh_to_surface(instance: MeshInstance3D, surface_y: float = 0.0) -> void:
	if instance.mesh == null:
		return
	var bounds := instance.mesh.get_aabb()
	instance.position.y = surface_y - bounds.position.y * instance.scale.y

static func _enforce_trackside_clearance(
	parts: Array[MeshInstance3D], width: float, clearance: float, side: float
) -> void:
	var minimum_x := INF
	var maximum_x := -INF
	for part: MeshInstance3D in parts:
		if part == null or part.mesh == null:
			continue
		var span := _mesh_x_span(part)
		minimum_x = minf(minimum_x, span.x)
		maximum_x = maxf(maximum_x, span.y)
	if minimum_x == INF:
		return
	var safe_edge := width * 0.5 + clearance
	var shift := 0.0
	if side < 0.0:
		shift = minf(0.0, -safe_edge - maximum_x)
	else:
		shift = maxf(0.0, safe_edge - minimum_x)
	if is_zero_approx(shift):
		return
	for part: MeshInstance3D in parts:
		if part != null:
			part.position.x += shift


static func _mesh_x_span(instance: MeshInstance3D) -> Vector2:
	var bounds := instance.mesh.get_aabb()
	var minimum_x := INF
	var maximum_x := -INF
	for x_step in range(2):
		for y_step in range(2):
			for z_step in range(2):
				var corner := bounds.position + Vector3(
					bounds.size.x * float(x_step),
					bounds.size.y * float(y_step),
					bounds.size.z * float(z_step)
				)
				var transformed := instance.transform * corner
				minimum_x = minf(minimum_x, transformed.x)

				maximum_x = maxf(maximum_x, transformed.x)
	return Vector2(minimum_x, maximum_x)

static func _count_descendants(node: Node) -> int:
	var total := node.get_child_count()
	for child: Node in node.get_children():
		total += _count_descendants(child)
	return total


static func _count_geometry_instances(node: Node) -> int:
	var total := 0
	for child: Node in node.get_children():
		if child is GeometryInstance3D:
			total += 1
		total += _count_geometry_instances(child)
	return total


static func _scenery_side(index: int, seed: int) -> float:
	return float(SCENERY_SIDE_PATTERN[posmod(index * 5 + seed, SCENERY_SIDE_PATTERN.size())])


static func _build_start_finish_complex(root: Node3D, curve: Curve3D, length: float, width: float, spec: Dictionary) -> void:
	var complex := Node3D.new()
	complex.name = "IntergalacticRaceComplex"
	complex.transform = curve.sample_baked_with_rotation(fposmod(length * 0.002, length), true, true)
	root.add_child(complex)
	complex.add_to_group(&"track_production_detail", true)

	var palette: Dictionary = spec.get("palette", {})
	var glow := _color(palette.get("glow", "#38ddff"), Color("38ddff"))
	var accent := _color(palette.get("accent", "#ff8a3d"), Color("ff8a3d"))
	var structure_material := MaterialLibrary.infrastructure(Color.WHITE, 2.2)
	var profile := TrackVisualProfiles.scenery_profile(spec)
	var safe_edge := width * 0.5 + float(profile.get("clearance", 8.5))
	var foreground_lod := float(profile.get("foreground_lod", 230.0))

	for side: float in [-1.0, 1.0]:
		var pillar := MeshInstance3D.new()
		pillar.name = "GantryPillar_%s" % ("L" if side < 0.0 else "R")
		pillar.mesh = Fabrication.new().support(8.4, glow)
		pillar.material_override = Fabrication.coating_for(spec, true)
		pillar.position = Vector3((safe_edge + 1.4) * side, 4.2, 0.0)
		pillar.visibility_range_end = foreground_lod
		complex.add_child(pillar)

		var grandstand := MeshInstance3D.new()
		grandstand.name = "Grandstand_%s" % ("L" if side < 0.0 else "R")
		var stand_mesh := BoxMesh.new()
		stand_mesh.size = Vector3(8.0, 3.4, 16.0)
		grandstand.mesh = stand_mesh
		grandstand.material_override = MaterialLibrary.infrastructure(Color.WHITE.lerp(accent, 0.18), 3.4)
		grandstand.position = Vector3((safe_edge + 4.5) * side, 1.4, 10.0)
		grandstand.rotation.z = deg_to_rad(-7.0 * side)
		grandstand.visibility_range_end = float(profile.get("foreground_lod", 230.0))
		complex.add_child(grandstand)

		# Layered seating, service bays and media fixtures create a readable paddock
		# silhouette without placing any geometry inside the homologated envelope.
		for tier_index in range(3):
			var tier := MeshInstance3D.new()
			tier.name = "StandTier_%s_%02d" % ["L" if side < 0.0 else "R", tier_index]
			var tier_mesh := BoxMesh.new()
			tier_mesh.size = Vector3(4.8, 0.72, 15.0 - float(tier_index) * 1.4)
			tier_mesh.subdivide_depth = 3
			tier.mesh = tier_mesh
			tier.material_override = MaterialLibrary.infrastructure(Color.WHITE.lerp(accent, 0.14 + float(tier_index) * 0.06), 4.0)
			tier.position = Vector3((safe_edge + 2.5 + float(tier_index) * 1.35) * side, 0.75 + float(tier_index) * 0.82, 10.0)
			tier.visibility_range_end = float(profile.get("foreground_lod", 230.0))
			complex.add_child(tier)

		var canopy := MeshInstance3D.new()
		canopy.name = "StandCanopy_%s" % ("L" if side < 0.0 else "R")
		var canopy_mesh := PrismMesh.new()
		canopy_mesh.size = Vector3(7.2, 0.45, 17.0)
		canopy.mesh = canopy_mesh
		canopy.material_override = MaterialLibrary.infrastructure(Color.WHITE.lerp(accent, 0.22), 3.2)
		canopy.position = Vector3((safe_edge + 5.1) * side, 5.0, 10.0)
		canopy.rotation.z = deg_to_rad(-5.0 * side)
		canopy.visibility_range_end = float(profile.get("foreground_lod", 230.0))
		complex.add_child(canopy)

		for bay_index in range(3):
			var bay_z := 23.0 + float(bay_index) * 7.0
			var bay := MeshInstance3D.new()
			bay.name = "ServiceBay_%s_%02d" % ["L" if side < 0.0 else "R", bay_index]
			var bay_mesh := BoxMesh.new()
			bay_mesh.size = Vector3(6.8, 3.2, 5.8)
			bay_mesh.subdivide_width = 2
			bay_mesh.subdivide_height = 2
			bay.mesh = bay_mesh
			bay.material_override = MaterialLibrary.infrastructure(Color.WHITE.lerp(accent, 0.10 + float(bay_index) * 0.05), 3.6)
			bay.position = Vector3((safe_edge + 5.8) * side, 1.6, bay_z)
			bay.visibility_range_end = float(profile.get("foreground_lod", 230.0))
			complex.add_child(bay)

			var bay_strip := MeshInstance3D.new()
			bay_strip.name = "ServiceBaySignal_%s_%02d" % ["L" if side < 0.0 else "R", bay_index]
			var bay_strip_mesh := BoxMesh.new()
			bay_strip_mesh.size = Vector3(5.6, 0.16, 0.24)
			bay_strip.mesh = bay_strip_mesh
			bay_strip.material_override = _emissive_material(glow if bay_index % 2 == 0 else accent, 2.7)
			bay_strip.position = Vector3((safe_edge + 5.8) * side, 2.5, bay_z - 2.92)
			bay_strip.visibility_range_end = float(profile.get("foreground_lod", 230.0))
			complex.add_child(bay_strip)

		var camera_mast := MeshInstance3D.new()
		camera_mast.name = "BroadcastMast_%s" % ("L" if side < 0.0 else "R")
		var camera_mesh := CylinderMesh.new()
		camera_mesh.top_radius = 0.22
		camera_mesh.bottom_radius = 0.48
		camera_mesh.height = 9.5
		camera_mesh.radial_segments = 14
		camera_mesh.rings = 3
		camera_mast.mesh = camera_mesh
		camera_mast.material_override = MaterialLibrary.infrastructure(Color.WHITE, 2.5)
		camera_mast.position = Vector3((safe_edge + 1.2) * side, 4.75, -12.0)
		camera_mast.visibility_range_end = float(profile.get("foreground_lod", 230.0))
		complex.add_child(camera_mast)

	var beam := MeshInstance3D.new()
	beam.name = "StartFinishBeam"
	beam.mesh = Fabrication.new().bridge((safe_edge + 1.4) * 2.0, glow)
	beam.material_override = Fabrication.coating_for(spec, true)
	beam.position = Vector3(0.0, 8.55, 0.0)
	complex.add_child(beam)
	beam.visibility_range_end = foreground_lod

	var race_control := MeshInstance3D.new()
	race_control.name = "RaceControlTower"
	var control_mesh := BoxMesh.new()
	control_mesh.size = Vector3(7.4, 8.2, 6.0)
	control_mesh.subdivide_width = 2
	control_mesh.subdivide_height = 3
	race_control.mesh = control_mesh
	race_control.material_override = MaterialLibrary.infrastructure(Color.WHITE.lerp(accent, 0.16), 4.2)
	race_control.position = Vector3(-(safe_edge + 8.0), 4.1, -18.0)
	race_control.visibility_range_end = float(profile.get("foreground_lod", 230.0))
	complex.add_child(race_control)

	for panel_index in range(3):
		var media_panel := MeshInstance3D.new()
		media_panel.name = "LeaguePanel_%02d" % panel_index
		var panel_mesh := BoxMesh.new()
		panel_mesh.size = Vector3(5.6, 1.25, 0.18)
		media_panel.mesh = panel_mesh
		media_panel.material_override = _emissive_material(glow if panel_index % 2 == 0 else accent, 2.2)
		media_panel.position = Vector3(
			(safe_edge + 3.0) * (-1.0 if panel_index % 2 == 0 else 1.0),
			4.0 + float(panel_index) * 1.35,
			-6.0 - float(panel_index) * 4.0
		)
		media_panel.rotation.y = deg_to_rad(8.0 * (-1.0 if panel_index % 2 == 0 else 1.0))
		media_panel.visibility_range_end = float(profile.get("foreground_lod", 230.0))
		complex.add_child(media_panel)

	var finish_strip := MeshInstance3D.new()
	finish_strip.name = "FinishStrip"
	var strip_mesh := BoxMesh.new()
	strip_mesh.size = Vector3(width, 0.075, 1.25)
	finish_strip.mesh = strip_mesh
	finish_strip.material_override = MaterialLibrary.ceremonial(Color.WHITE, 1.0)
	finish_strip.position = Vector3(0.0, 0.08, 0.0)
	complex.add_child(finish_strip)

	finish_strip.visibility_range_end = foreground_lod
	for light_index in range(5):
		var signal_light := MeshInstance3D.new()
		signal_light.name = "StartSignal_%d" % light_index
		var signal_mesh := SphereMesh.new()
		signal_mesh.radius = 0.34
		signal_mesh.height = 0.68
		signal_light.mesh = signal_mesh
		signal_light.material_override = _emissive_material(glow if light_index >= 3 else accent, 3.4)
		signal_light.position = Vector3((float(light_index) - 2.0) * 1.45, 8.55, 1.36)
		complex.add_child(signal_light)

		signal_light.visibility_range_end = foreground_lod
	for grid_index in range(8):
		var slot := MeshInstance3D.new()
		slot.name = "GridSlot_%02d" % (grid_index + 1)
		var slot_mesh := BoxMesh.new()
		slot_mesh.size = Vector3(5.4, 0.025, 7.2)
		slot.mesh = slot_mesh
		slot.material_override = Presentation.pad(glow if grid_index % 2 == 0 else accent, true)
		slot.position = Vector3(
			TrackSafetyType.grid_lane(grid_index) * width * TrackSafetyType.LANE_SCALE, 0.055,
			float(grid_index / 2) * TrackSafetyType.GRID_ROW_SPACING + 4.5
		)
		slot.visibility_range_end = foreground_lod
		complex.add_child(slot)

	complex.set_meta("environment_detail_tier", "production_web")
	var foreground_mesh_count := _count_geometry_instances(complex)
	complex.set_meta("foreground_mesh_count", foreground_mesh_count)
	root.set_meta("start_complex_mesh_count", foreground_mesh_count)
	root.set_meta("start_complex", complex)


static func _build_gameplay_markers(root: Node3D, length: float, spec: Dictionary) -> void:
	var markers: Array = []
	var holder := Node3D.new()
	holder.name = "GameplayMarkers"
	root.add_child(holder)
	var palette: Dictionary = spec.get("palette", {})
	var pickup_color := _color(palette.get("glow", "#38ddff"), Color("38ddff"))
	var boost_color := _color(palette.get("accent", "#ff8a3d"), Color("ff8a3d"))
	var seed := int(spec.get("seed", 1))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 8191 + 17
	var fork := root.get_node_or_null("FoundryJunction") as FoundryJunction

	for index in range(18):
		var kind := "boost" if index % 4 == 0 else "pickup"
		var progress := fposmod(length * (float(index) + 1.25) / 19.0, length)
		var lane := rng.randf_range(-0.72, 0.72)
		if fork and progress >= fork.entry_at and progress <= fork.merge_at:
			lane = FoundryJunction.CENTRE if index % 2 == 0 else -FoundryJunction.CENTRE
		markers.append({"id": "%s_%02d" % [kind, index], "kind": kind, "progress": progress, "lane": lane, "active": true})
		var pose := sample_pose(root, progress, lane)
		var visual := MeshInstance3D.new()
		visual.name = "%s_%02d" % [kind.capitalize(), index]
		if kind == "pickup":
			Presentation.build_cell(visual, pickup_color)
			visual.position = pose.origin + Vector3.UP * 1.36
			visual.basis = pose.basis
		else:
			var pad := BoxMesh.new()
			pad.size = Vector3(2.8, 0.08, 4.8)
			visual.mesh = pad
			visual.material_override = Presentation.pad(boost_color, false)
			visual.position = pose.origin + Vector3.UP * 0.06
			visual.basis = pose.basis
		holder.add_child(visual)
	root.set_meta("gameplay_markers", markers)


static func _material(color: Color, metallic: float, roughness: float, vertex_color: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	material.vertex_color_use_as_albedo = vertex_color
	return material


static func _emissive_material(color: Color, energy: float) -> StandardMaterial3D:
	var material := _material(color, 0.58, 0.24)
	if OS.has_feature("web"):
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = color * minf(1.55, energy + 0.52)
		return material
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


static func _color(value: Variant, fallback: Color) -> Color:
	if value is Color:
		return value
	if value is String and Color.html_is_valid(value):
		return Color(value)
	return fallback
