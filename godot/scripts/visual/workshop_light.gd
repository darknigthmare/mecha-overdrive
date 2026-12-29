extends RefCounted
## The fixed photographic backplate and the filtered reflection environment
## share one texture. No additional capture camera or per-frame sky changes.
const PLATE := preload("res://assets/stand/atelier.webp")
const REFLECTION := preload("res://scripts/visual/workshop_reflection.gdshader")

static func studio() -> Sky:
	var sky := Sky.new()
	var radiance := ShaderMaterial.new()
	radiance.shader = REFLECTION
	radiance.set_shader_parameter("plate", PLATE)
	sky.sky_material = radiance
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	return sky
