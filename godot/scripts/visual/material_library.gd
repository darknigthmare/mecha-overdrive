class_name MaterialLibrary
extends RefCounted

## Shared, Web-friendly textured materials. Every texture has a color fallback,
## so source scenes remain runnable while generated assets are being imported.

const MECHA_ARMOR := "res://assets/textures/openai/mecha_armor.png"
const MECHA_ARMOR_LIGHT := "res://assets/textures/openai/mecha_armor_light.png"
const MECHA_ARMOR_HEAVY := "res://assets/textures/openai/mecha_armor_heavy.png"
const MECHA_DETAIL_PANELS := "res://assets/textures/openai/mecha_detail_panels.png"
const SHELL := "res://assets/textures/openai/shell.png"
const SERVO := "res://assets/textures/openai/servo.png"
const THERMAL := "res://assets/textures/openai/thermal.png"
const OPTICS := "res://assets/textures/openai/optics.png"
const TRACK_SURFACE := "res://assets/textures/openai/track_surface.png"
const TRACK_CRYO := "res://assets/textures/openai/track_cryo.png"
const TRACK_THERMAL := "res://assets/textures/openai/track_thermal.png"
const COCKPIT_COMPOSITE := "res://assets/textures/openai/cockpit_composite.png"
const ENVIRONMENT_PANELS := "res://assets/textures/openai/environment_panels.png"
const TRACK_INFRASTRUCTURE_DETAIL := "res://assets/textures/openai/track_infrastructure_detail.png"
const MODULE_ENERGY := "res://assets/textures/openai/module_energy.png"
const MODULE_MOBILITY := "res://assets/textures/openai/module_mobility.png"
const MODULE_UTILITY := "res://assets/textures/openai/module_utility.png"
const GARAGE_BAY := "res://assets/textures/openai/garage_bay.png"
const PROP_INDUSTRIAL := "res://assets/textures/openai/prop_industrial.png"
const PROP_BIOME := "res://assets/textures/openai/prop_biome.png"
const PROP_URBAN_WET := "res://assets/textures/openai/prop_urban_wet.png"
const RACE_CEREMONIAL := "res://assets/textures/openai/race_ceremonial.png"
const LOCOMOTION_ANTIGRAV := "res://assets/textures/openai/locomotion_antigrav.png"

static var _textures: Dictionary = {}
static var _trim: StandardMaterial3D


## Geometry budgets for the factory's triangle lists. PrimitiveMesh arrays
## also require a GPU readback in WebGL. Count tessellation cells instead.
static func part_triangles(mesh: Mesh) -> int:
	if mesh is ArrayMesh:
		var array := mesh as ArrayMesh
		var entries := 0
		for i in array.get_surface_count():
			var indices := array.surface_get_array_index_len(i)
			entries += indices if indices > 0 else array.surface_get_array_len(i)
		return int(entries / 3.0)
	if mesh is CylinderMesh:
		var tube := mesh as CylinderMesh
		var caps := int(tube.cap_top and tube.top_radius > 0) + int(tube.cap_bottom and tube.bottom_radius > 0)
		return (2 * (tube.rings + 1) + caps) * tube.radial_segments
	if mesh is SphereMesh:
		var sphere := mesh as SphereMesh
		return 2 * (sphere.rings + 1) * sphere.radial_segments
	if mesh is TorusMesh:
		return 2 * (mesh as TorusMesh).ring_segments * (mesh as TorusMesh).rings
	if mesh is BoxMesh:
		var box := mesh as BoxMesh
		var x := 1 + box.subdivide_width
		var y := 1 + box.subdivide_height
		var z := 1 + box.subdivide_depth
		return 4 * (x * y + x * z + z * y)
	return int(mesh.get_faces().size() / 3.0)


static func mecha(color: Color, metallic: float = 0.82, roughness: float = 0.26, repeat: float = 2.0) -> StandardMaterial3D:
	return textured(color, metallic, roughness, MECHA_ARMOR, Vector3(repeat, repeat, 1.0))


static func mecha_detail(color: Color, repeat: float = 3.4) -> StandardMaterial3D:
	return textured(
		color,
		0.34,
		0.52,
		_available_path(MECHA_DETAIL_PANELS, MECHA_ARMOR),
		Vector3.ONE * minf(repeat, 1.4)
	)


static func mecha_for(chassis: Dictionary, color: Color, layer: String = "primary") -> StandardMaterial3D:
	var division_id := String(chassis.get("division_id", "")).to_lower()
	var preferred_path := ""
	match division_id:
		"command", "experimental", "swarm": preferred_path = MECHA_ARMOR_LIGHT
		"ground", "stabilized": preferred_path = MECHA_ARMOR_HEAVY
	var secondary := layer.to_lower() in ["secondary", "dark"]
	var finish := textured(
		color.lerp(Color("99a6b0"), 0.32) if secondary else color,
		0.38 if secondary else 0.22,
		0.49 if secondary else 0.37,
		_available_path(preferred_path, MECHA_ARMOR),
		Vector3(1.2, 1.2, 1.0) if secondary else Vector3.ONE
	)
	return _ambient_paint(finish, 0.12 if secondary else 0.18)


## Retain the livery in backlight without an extra light per vehicle. The
## ambient term follows the bitmap so seams and cavities stay dark.
static func _ambient_paint(finish: StandardMaterial3D, energy: float) -> StandardMaterial3D:
	finish.emission_enabled = true
	finish.emission_texture = finish.albedo_texture
	finish.emission = finish.albedo_color
	finish.emission_energy_multiplier = energy
	finish.metallic_specular = 0.32
	return finish


## Keep the paint legible under the dim ambient light of the Web renderer.
## The outer shell is enamel, with steel restricted to joints and hot metal.
static func enamel(paint: Color) -> StandardMaterial3D:
	var coat := textured(paint.darkened(0.20), 0.24, 0.56, _available_path(SHELL, MECHA_ARMOR_LIGHT))
	# Satin titanium panels and recessed, darker ventilation slots.
	if not OS.has_feature("web"):
		coat.roughness_texture = coat.albedo_texture
		coat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	return _ambient_paint(coat, 0.17)


static func trim() -> StandardMaterial3D:
	if _trim == null:
		_trim = enamel(Color("d4dfe8"))
	return _trim


static func actuator() -> StandardMaterial3D:
	return _ambient_paint(textured(Color("e5eef5"), 0.50, 0.48, _available_path(SERVO, MODULE_MOBILITY)), 0.10)


static func heat_shield() -> StandardMaterial3D:
	return _ambient_paint(textured(Color("ffdab0"), 0.48, 0.46, _available_path(THERMAL, MODULE_ENERGY)), 0.15)


static func status_lens(color: Color) -> StandardMaterial3D:
	var lens := textured(color, 0.28, 0.37, _available_path(OPTICS, MODULE_ENERGY))
	lens.emission_enabled = true
	lens.emission = color
	lens.emission_energy_multiplier = 0.23
	return lens


## Vertex gradients are baked into the nozzle and rear lamp meshes. Only the
## tint changes at runtime. Opaque so overlapping parts still use depth tests.
static func light_array(tint: Color) -> StandardMaterial3D:
	var lamp := StandardMaterial3D.new()
	lamp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lamp.vertex_color_use_as_albedo = true
	lamp.vertex_color_is_srgb = true
	lamp.albedo_color = tint
	return lamp


static func visor() -> StandardMaterial3D:
	var glass := textured(Color("7c96a3"), 0.42, 0.24, _available_path(OPTICS, COCKPIT_COMPOSITE))
	glass.emission_enabled = true
	glass.emission = Color("08293e")
	return glass


static func module_for(slot_id: String, color: Color) -> StandardMaterial3D:
	var preferred_path := ""
	var fallback_path := MECHA_ARMOR
	var metallic := 0.82
	var roughness := 0.3
	var repeat := 2.4
	match slot_id.to_lower():
		"core", "energy":
			preferred_path = MODULE_ENERGY
			metallic = 0.76
			roughness = 0.24
			repeat = 2.0
		"mobility":
			preferred_path = MODULE_MOBILITY
			fallback_path = COCKPIT_COMPOSITE
			metallic = 0.86
			roughness = 0.34
			repeat = 3.0
		"utility":
			preferred_path = MODULE_UTILITY
			fallback_path = ENVIRONMENT_PANELS
			metallic = 0.68
			roughness = 0.4
	return _ambient_paint(textured(color, metallic * 0.7, maxf(0.42, roughness), _available_path(preferred_path, fallback_path), Vector3(repeat, repeat, 1.0)), 0.12)


static func joint(color: Color = Color("18212c")) -> StandardMaterial3D:
	return textured(color, 0.88, 0.3, ENVIRONMENT_PANELS, Vector3(3.0, 3.0, 1.0))


static func cockpit(color: Color = Color("63889a")) -> StandardMaterial3D:
	return textured(color, 0.72, 0.18, COCKPIT_COMPOSITE, Vector3(1.35, 1.35, 1.0))


static func road(color: Color, metallic: float = 0.56, roughness: float = 0.4, vertex_color: bool = true) -> StandardMaterial3D:
	return textured(color, metallic, roughness, TRACK_SURFACE, Vector3(1.0, 0.055, 1.0), vertex_color)


static func road_for(track: Dictionary, color: Color, vertex_color: bool = true) -> StandardMaterial3D:
	var preferred_path := ""
	match String(track.get("id", "")).to_lower():
		"glacier", "abyss": preferred_path = TRACK_CRYO
		"foundry", "caldera": preferred_path = TRACK_THERMAL
	return textured(color, 0.56, 0.4, _available_path(preferred_path, TRACK_SURFACE), Vector3(1.0, 0.055, 1.0), vertex_color)


static func environment(color: Color, metallic: float = 0.56, roughness: float = 0.52, repeat: float = 2.0) -> StandardMaterial3D:
	return textured(color, metallic, roughness, ENVIRONMENT_PANELS, Vector3(repeat, repeat, 1.0))



static func infrastructure(color: Color, repeat: float = 3.0) -> StandardMaterial3D:
	return textured(
		color,
		0.65,
		0.42,
		_available_path(TRACK_INFRASTRUCTURE_DETAIL, ENVIRONMENT_PANELS),
		Vector3(repeat, repeat, 1.0)
	)

static func prop_for(track: Dictionary, color: Color = Color.WHITE, repeat: float = 2.4) -> StandardMaterial3D:
	var prop_set := String(track.get("prop_set", "industrial")).to_lower()
	var texture_path := PROP_INDUSTRIAL
	var metallic := 0.66
	var roughness := 0.46
	if prop_set in ["jungle", "ice", "abyss", "desert", "volcanic"]:
		texture_path = PROP_BIOME
		metallic = 0.24
		roughness = 0.68
	elif prop_set in ["urban", "city", "wet"]:
		texture_path = PROP_URBAN_WET
		metallic = 0.54
		roughness = 0.24
	return textured(color, metallic, roughness, _available_path(texture_path, ENVIRONMENT_PANELS), Vector3(repeat, repeat, 1.0))


static func ceremonial(color: Color = Color.WHITE, repeat: float = 2.0) -> StandardMaterial3D:
	return textured(color, 0.78, 0.24, _available_path(RACE_CEREMONIAL, ENVIRONMENT_PANELS), Vector3(repeat, repeat, 1.0))


static func locomotion_for(drive_id: String, color: Color) -> StandardMaterial3D:
	var normalized_drive := drive_id.to_lower()
	var use_antigrav := normalized_drive in ["twin_antigrav", "antigrav", "twin_engine", "remote_thruster", "aeroglider"]
	var texture_path := _available_path(LOCOMOTION_ANTIGRAV, MODULE_MOBILITY) if use_antigrav else MODULE_MOBILITY
	var material := textured(color, 0.46, 0.33, texture_path, Vector3(1.35, 1.35, 1.0))
	material.set_meta("locomotion_drive_id", normalized_drive)
	material.set_meta("texture_path", texture_path)
	material.set_meta("uses_antigrav_texture", use_antigrav and texture_path == LOCOMOTION_ANTIGRAV)
	return material


static func garage_surface() -> StandardMaterial3D:
	return textured(Color.WHITE, 0.58, 0.46, _available_path(GARAGE_BAY, ENVIRONMENT_PANELS), Vector3(2.0, 2.0, 1.0))


static func textured(color: Color, metallic: float, roughness: float, path: String, uv_scale: Vector3 = Vector3.ONE, vertex_color: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	material.vertex_color_use_as_albedo = vertex_color
	# All opaque painted parts share the same WebGL program. An unlit
	# emissive channel starts black until a lamp or instrument uses it.
	if OS.has_feature("web"):
		material.emission_enabled = true
		material.emission = Color.BLACK
	var bitmap := texture(path)
	if bitmap != null:
		material.albedo_texture = bitmap
		material.uv1_scale = uv_scale
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return material


static func _available_path(preferred_path: String, fallback_path: String) -> String:
	if not preferred_path.is_empty() and texture(preferred_path) != null:
		return preferred_path
	return fallback_path


static func emissive(color: Color, energy: float = 2.5, path: String = ENVIRONMENT_PANELS) -> StandardMaterial3D:
	var material := textured(color, 0.62, 0.22, path, Vector3(2.0, 2.0, 1.0))
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


static func texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if _textures.has(path):
		return _textures[path] as Texture2D
	if not ResourceLoader.exists(path):
		return null
	var resource := ResourceLoader.load(path)
	if resource is Texture2D:
		_textures[path] = resource
		return resource as Texture2D
	return null
