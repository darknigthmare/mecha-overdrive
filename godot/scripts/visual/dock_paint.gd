extends RefCounted
## Quays, ship hulls and test track share a single finish per static batch.
## The shader reads the builder's vertex colours and projects at metre scale.
const LAYER := preload("res://scripts/visual/dock_paint.gdshader")
const VIEW := preload("res://scripts/visual/circuit_presentation.gd")
const DETAIL := preload("res://assets/textures/openai/mecha_detail_panels.png")
const FLOOR := preload("res://assets/textures/openai/dock_plating.png")
const ROAD := preload("res://assets/textures/openai/track_surface.png")
const BULKHEAD := preload("res://assets/textures/openai/prop_industrial.png")

static func finish(node: MeshInstance3D, skin: String, tint: Color, shadows := false) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = LAYER
	var deck := skin=="deck" or skin=="east"
	mat.set_shader_parameter("tread", ROAD if skin=="track" else FLOOR if deck else DETAIL)
	mat.set_shader_parameter("alloy", DETAIL if skin=="ship" else BULKHEAD)
	mat.set_shader_parameter("spacing", 4.0 if skin=="deck" else 2.0 if skin=="east" else 3.2 if skin=="track" else 1.65)
	mat.set_shader_parameter("wall_scale", 1.55 if skin=="ship" else 2.75)
	mat.set_shader_parameter("alignment", Vector2(0.5,0.0) if skin=="east" else Vector2(0.5,0.5))
	mat.set_shader_parameter("accent", tint)
	mat.set_shader_parameter("hall", skin=="deck")
	mat.set_shader_parameter("ink", 0.60 if deck else 0.55 if skin=="track" else 0.42)
	node.material_override = mat
	if shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

static func light(parent: Node3D, port: Dictionary, shadows: bool) -> void:
	var palette: Dictionary = GameDatabase.get_track(port.id).palette
	var space: bool = port.id in ["orbital","abyss"]
	var warm: bool = port.id in ["caldera","foundry","dunes"]
	var sky := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = VIEW.sky_for(port,Color(palette.sky),Color(palette.ground))
	env.background_energy_multiplier = 0.82
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c2d6f9")
	env.ambient_light_energy = 0.55 if space else 0.65
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.96
	env.tonemap_white = 3.6
	env.fog_enabled = true
	env.fog_light_color = Color(palette.fog).lightened(0.18)
	env.fog_density = 0.0043 if space else 0.0032
	env.fog_sky_affect = 0.09
	sky.environment = env
	parent.add_child(sky)
	preload("res://scripts/visual/scene_light.gd").new().install(parent,env,"dock",port.id)
	for i in 2:
		var spot := DirectionalLight3D.new()
		spot.rotation_degrees = Vector3(-46 if i==0 else -24, 34 if i==0 else 158, 0)
		spot.light_color = (Color("ffdfb6") if warm else Color("f6f7ff")) if i==0 else Color("74cfff")
		spot.light_energy = (1.42 if warm else 1.27) if i==0 else 0.57
		spot.shadow_enabled = i==0 and shadows
		spot.shadow_opacity = 0.76
		spot.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		spot.directional_shadow_max_distance = 39.0
		spot.shadow_bias = 0.039
		spot.shadow_normal_bias = 0.88
		spot.light_angular_distance = 0.38
		parent.add_child(spot)

static func lamp(parent: Node3D, p: Vector3, tint: Color, metres: float, power: float) -> void:
	var fixture := OmniLight3D.new()
	fixture.position = p
	fixture.omni_range = metres
	fixture.omni_attenuation = 0.68
	fixture.light_color = tint
	fixture.light_energy = power
	fixture.light_specular = 0.38
	fixture.distance_fade_enabled = true
	fixture.distance_fade_begin = 20
	fixture.distance_fade_length = 7
	parent.add_child(fixture)
