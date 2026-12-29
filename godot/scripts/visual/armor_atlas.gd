extends RefCounted

## One repeatable stamp for every paint. R/G/B hold occlusion, roughness
## and metal. A doubles as the depth source for the close-range pass.
const SIZE := 128
static var normal: ImageTexture
static var orm: ImageTexture

static func apply(material: StandardMaterial3D, strength: float) -> StandardMaterial3D:
	if not orm:
		_bake()
	material.normal_enabled = true
	material.normal_scale = strength
	material.normal_texture = normal
	material.ao_enabled = true
	material.ao_texture = orm
	material.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	material.roughness_texture = orm
	material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	material.metallic_texture = orm
	material.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	return material


static func _bake() -> void:
	var stamp := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var tangent := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	# Local RNG keeps the traffic and weather seeds intact. Opposite edges
	# meet in the centre of a countersunk seam, including its bevel.
	var rng := RandomNumberGenerator.new()
	rng.seed = 226
	for y in SIZE:
		var brush := rng.randf_range(-0.035, 0.035)
		for x in SIZE:
			var p := Vector2(x, y) + Vector2(0.5, 0.5)
			var corner := (p - Vector2(64, 64)).abs()
			var inset := 64.0 - maxf(maxf(corner.x, corner.y), (corner.x + corner.y + 10.0) * 0.5)
			var joint := 1.0 - smoothstep(0.7, 3.2, absf(inset))
			var bolt := (corner - Vector2(52.5, 52.5)).length()
			var socket := 1.0 - smoothstep(0.25, 1.5, absf(bolt - 2.4))
			var grille := (1.0 - smoothstep(8.0, 10.0, absf(p.x - 26.0))) * (1.0 - smoothstep(11.0, 13.0, absf(p.y - 83.0)))
			var slit := grille * (1.0 - smoothstep(0.45, 2.2, absf(fposmod(p.y, 5.0) - 2.5)))
			var cut := maxf(maxf(joint * 0.58, socket * 0.78), slit)
			var grain := brush + rng.randf_range(-0.04, 0.04)
			var height := 0.8 - 0.69 * cut + grain * 0.19
			stamp.set_pixel(x, y, Color(1.0 - 0.68 * cut, minf(1, 0.85 + grain + 0.15 * cut),
				0.96 - 0.41 * cut - absf(grain), height))
	# Central differences wrap like the sampler. Green points towards -V.
	for y in SIZE:
		for x in SIZE:
			var dx := stamp.get_pixel((x - 1 + SIZE) % SIZE, y).a - stamp.get_pixel((x + 1) % SIZE, y).a
			var dy := stamp.get_pixel(x, (y + 1) % SIZE).a - stamp.get_pixel(x, (y - 1 + SIZE) % SIZE).a
			var n := Vector3(dx, dy, 0.85).normalized() * 0.5 + Vector3.ONE * 0.5
			tangent.set_pixel(x, y, Color(n.x, n.y, n.z))
	stamp.generate_mipmaps()
	tangent.generate_mipmaps(true)
	normal = ImageTexture.create_from_image(tangent)
	orm = ImageTexture.create_from_image(stamp)
