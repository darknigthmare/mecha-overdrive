extends Node3D
## One owner per 3D view. No canvas post-processing. The sky is the permanent
## fallback while local cubemaps are captured or the GPU budget is reduced.
const Studio := preload("res://scripts/visual/workshop_light.gd")
const View := preload("res://scripts/visual/circuit_presentation.gd")
const Ports := preload("res://scripts/data/dock_ports.gd")
const SURFACE := preload("res://scripts/visual/pit_surface.gdshader")
const SHAFT := preload("res://scripts/visual/light_shaft.gdshader")
const PLATE := preload("res://assets/textures/openai/dock_plating.png")
const TRACK := preload("res://assets/textures/openai/track_surface.png")
var env: Environment
var mode: String
var port: Dictionary
var tier := -1
var night := false
var quiet := false
var probe: ReflectionProbe
var lamps: Array[OmniLight3D] = []
var shafts: Array[MeshInstance3D] = []
var pavement: ShaderMaterial
var _source := Color.WHITE
var _strength := 1.0
var _cover := 0.0
var _door := 0.0
var _wet := 0.0
var _scenes := {}
var _bounce := Color.WHITE
var _shops: Array[Node3D] = []
var _scene_time := 0.0

func install(parent: Node3D, environment: Environment, location: String, local_port: String = "foundry", reduced := false) -> void:
	name = "Lumière"
	env = environment
	mode = location
	quiet = reduced
	port = Ports.get_port(local_port if Ports.PORTS.has(local_port) else "foundry")
	parent.add_child(self)
	if mode == "preview":
		env.sky = Studio.studio()
		env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	if mode in ["garage","town","ship"]:
		if mode!="town": relight(false)
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.tonemap_white = 3.8
	if mode in ["garage","town"]:
		pavement = ShaderMaterial.new()
		pavement.shader = SURFACE
		pavement.set_shader_parameter("tread",PLATE if mode=="garage" else TRACK)
		pavement.set_shader_parameter("workshop",mode=="garage")
		pavement.set_shader_parameter("accent",port.color)
		_wet = 0.88 if port.id=="abyss" else 0.54 if port.id=="tempest" else 0.0
		pavement.set_shader_parameter("rain",_wet if mode=="town" else 0.0)
		if mode=="garage":
			_lamp(Vector3(-3.7,2.4,-1.7),port.color,7.8,1.64)
			_lamp(Vector3(3.2,3.8,1.9),Color("75ecff"),7.4,1.35)
			_beam(Vector3(0,2.95,-7.3),Vector3(8.7,6,6),Color("ffe1ad"))
		else:
			_lamp(Vector3(0,3.3,1),port.color,10,2.2)
			_lamp(Vector3(0,3.3,20),Color("ffb365"),9,1.9)
			for side: int in [-1,1]:
				_beam(Vector3(side*7.7,3.6,0.8),Vector3(2.4,7.3,10.6),port.color)
		if DisplayServer.get_name() != "headless":
			probe = ReflectionProbe.new()
			probe.name = "Réflexion locale"
			probe.size = Vector3(25,11,23) if mode=="garage" else Vector3(46,17,45)
			probe.position = Vector3(0,3.4,0 if mode=="garage" else 4)
			probe.box_projection = true
			probe.intensity = 0.69
			probe.max_distance = 55.0
			probe.update_mode = ReflectionProbe.UPDATE_ONCE
			probe.enable_shadows = false
			# Capture static architecture only. Vehicles and transparent
			# effects never become a frozen reflection of the current driver.
			probe.cull_mask = 1 << 16
			probe.hide()
			add_child(probe)
	update_quality()

func relight(dark: bool) -> void:
	night = dark
	if not _scenes.has(dark):
		_scenes[dark] = Studio.studio() if mode in ["garage","ship"] else View.sky_for(port,env.background_color,env.ambient_light_color.darkened(0.52))
	env.sky = _scenes[dark]
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	_source = env.ambient_light_color
	_strength = env.ambient_light_energy
	_bounce = _source
	# Recapture the whole street on a change of time, never on a frame tick.
	if probe: probe.position.z = 4.1 if dark else 4.0
	if pavement: pavement.set_shader_parameter("night",dark)
	env.tonemap_exposure = 1.08 if night else 1.0

static func architecture(object: MeshInstance3D) -> MeshInstance3D:
	object.layers |= 1 << 16
	return object

func _lamp(at: Vector3, tint: Color, radius: float, power: float) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = tint
	light.omni_range = radius
	light.omni_attenuation = 0.77
	light.light_energy = power
	add_child(light)
	lamps.append(light)

func _beam(at: Vector3, extent: Vector3, tint: Color) -> void:
	var ray := MeshInstance3D.new()
	var volume := BoxMesh.new()
	volume.size = extent
	ray.mesh = volume
	ray.position = at
	var pass_mat := ShaderMaterial.new()
	pass_mat.shader = SHAFT
	pass_mat.set_shader_parameter("tint",tint)
	pass_mat.set_shader_parameter("extent",extent)
	ray.material_override = pass_mat
	ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ray.hide()
	add_child(ray)
	shafts.append(ray)

func _process(_delta: float) -> void:
	update_quality()

func update_quality() -> void:
	var level := int(get_viewport().get_meta(&"weather_quality",1)) if is_inside_tree() else 1
	if level == tier: return
	tier = level
	var full := tier==2 and RenderingServer.get_current_rendering_method()=="forward_plus"
	env.glow_enabled = tier > 0
	if tier>0:
		# Only downsampled levels, no full-frame bloom pedestal.
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
		env.glow_bloom = 0.0
		env.glow_hdr_threshold = 1.08 if full else 0.86
		env.glow_hdr_scale = 1.4
		env.glow_intensity = (0.26 if not quiet else 0.14) * (1.0 if tier==2 else 0.76)
		for i in 7: env.set_glow_level(i, 0.8 if i==1 else 0.42 if i==3 else 0.0)
	env.ssao_enabled = full
	env.ssil_enabled = full
	env.ssr_enabled = full and mode in ["town","dock","garage","ship","preview"]
	env.volumetric_fog_enabled = full and mode in ["town","garage","dock","race"]
	if full:
		env.ssao_radius = 1.35
		env.ssao_intensity = 1.18
		env.ssil_intensity = 0.52
		env.volumetric_fog_density = 0.003 if mode=="garage" else 0.00052
	if probe: probe.visible = tier==2
	if pavement: pavement.set_shader_parameter("level",tier)
	for i in lamps.size(): lamps[i].visible = i<=tier
	if tier==0:
		for ray in shafts: ray.hide()

func gate(open: float) -> void:
	_door = clampf(open,0,1)

func illuminate(dt: float, at: Vector3, overdrive: float, gallery := false, roof := false) -> void:
	var step := clampf(dt,0,0.1)
	_scene_time += step
	var in_shade := 0.0
	var pigment: Color = port.color
	var mix_light := 0.09
	if mode=="town":
		if gallery:
			in_shade = (1.0-smoothstep(6.7,11.0,absf(at.x)))*(1.0-smoothstep(4.0,7.4,absf(at.z-0.8)))
		var high_street := 1.0-smoothstep(1.0,8.0,absf(at.z-1.0))
		mix_light = (0.08+0.12*high_street)*(1.15 if night else 0.8)
		pigment = pigment.lerp(Color("ffb365"),smoothstep(4,17,at.z)*0.7)
		if not _shops.is_empty():
			_light_street(at)
	else:
		mix_light = 0.12 + 0.10 * (1.0-smoothstep(0,5,absf(at.x+3.7)))
		lamps[1].light_energy = 1.3+_door*0.52
		pavement.set_shader_parameter("opening",_door)
	_cover = lerpf(_cover,in_shade,1.0-exp(-step*(3.0 if in_shade>_cover else 5.2)))
	_bounce = _bounce.lerp(_source.lerp(pigment,mix_light),1.0-exp(-step*5.2))
	env.ambient_light_color = _bounce
	env.ambient_light_energy = _strength * (1.0+0.09*_door-0.14*_cover)
	env.tonemap_exposure = (1.08 if night else 1.0) + (0.0 if quiet else 0.14*_cover - 0.04*_door)
	pavement.set_shader_parameter("driver",Vector4(at.x,at.y,at.z,overdrive))
	pavement.set_shader_parameter("gallery",gallery)
	for ray in shafts:
		var lit := _door if mode=="garage" else 1.0 if gallery and roof else 0.0
		ray.visible = tier>0 and lit>0.01
		if ray.visible:
			var mat := ray.material_override as ShaderMaterial
			mat.set_shader_parameter("power",lit)
			mat.set_shader_parameter("clock",0.0 if quiet else _scene_time)

static func neon(object: MeshInstance3D, intensity := 1.17) -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/visual/neon.gdshader")
	material.set_shader_parameter("strength",intensity)
	object.material_override = material
	architecture(object)

# Only two real lights for eight shops. Each is anchored to a canopy.
# A lamp fades to zero before it can move between neighbouring doorways.
func street_lamps(shops: Array[Node3D]) -> void:
	_shops = shops
	_light_street(Vector3.ZERO)

func _light_street(at: Vector3) -> void:
	var nearest := Vector2i(-1,-1)
	var distances := Vector2(INF,INF)
	for i in _shops.size():
		var p := _shops[i].position
		var row := 0 if p.z<0.0 else 1
		var gap := absf(at.x-p.x)
		if gap<distances[row]:
			nearest[row] = i
			distances[row] = gap
	for row in 2:
		if nearest[row]<0: continue
		var shop := _shops[nearest[row]]
		var lamp := lamps[row]
		var tint: Color = shop.get_meta(&"sign_color",port.color)
		lamp.position = shop.position+Vector3(0,2.85,1.28)
		lamp.light_color = tint.lerp(Color.WHITE,0.19)
		lamp.light_energy = (3.4 if night else 1.46)*(1.0-smoothstep(3.4,6.0,distances[row]))
		# In the economy profile, assign the single lamp to the closer row.
		lamp.visible = tier>0 or row==(0 if at.z<3.0 else 1)
