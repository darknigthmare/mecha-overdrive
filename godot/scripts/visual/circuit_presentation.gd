extends RefCounted

## Shared geometry for two continuous walls. Each wall panel reuses its exact
## collision vertices, including the last segment across the finish line.
const SKY := preload("res://scripts/visual/circuit_sky.gdshader")
const ROAD := preload("res://scripts/visual/circuit_surface.gdshader")
const BARRIER := preload("res://scripts/visual/circuit_wall.gdshader")
const PAD := preload("res://scripts/visual/circuit_pad.gdshader")
const WORLDS := ["foundry", "dunes", "glacier", "orbital", "canopy", "tempest", "abyss", "caldera"]
const DIRECTORY := "res://assets/textures/openai/"


static func sky_for(spec: Dictionary, top: Color, bottom: Color) -> Sky:
	var index := maxi(0, WORLDS.find(String(spec.get("id", ""))))
	var sheet := "sky_meridian.png" if index < 4 else "sky_frontier.png"
	var material := ShaderMaterial.new()
	material.shader = SKY
	material.set_shader_parameter("panorama", load(DIRECTORY + sheet))
	material.set_shader_parameter("sector", float(index % 4))
	material.set_shader_parameter("space", WORLDS[index] == "orbital")
	material.set_shader_parameter("zenith", top)
	material.set_shader_parameter("nadir", bottom.darkened(0.55))
	var sky := Sky.new()
	# This is the reflection probe resolution, independent of the visible sky.
	sky.radiance_size = Sky.RADIANCE_SIZE_32 if OS.has_feature("web") or OS.has_feature("mobile") else Sky.RADIANCE_SIZE_128
	sky.sky_material = material
	return sky


static func road_for(spec: Dictionary, width: float, length: float, tint: Color, accent: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = ROAD
	material.set_shader_parameter("deck", preload("res://assets/textures/openai/circuit_deck.png"))
	material.set_shader_parameter("substrate", MaterialLibrary.road_for(spec, Color.WHITE).albedo_texture)
	material.set_shader_parameter("asphalt", tint.lightened(0.22))
	material.set_shader_parameter("accent", accent)
	material.set_shader_parameter("width", width)
	# An even tile count closes both layers at the start without a cut.
	material.set_shader_parameter("repeats", 2.0 * roundf(length / 16.0) / length)
	var wet := String(spec.get("id", "")) in ["tempest", "abyss", "glacier"]
	material.set_shader_parameter("wetness", 0.94 if wet else 0.18)
	return material


static func add_walls(root: Node3D, faces: PackedVector3Array, count: int) -> void:
	var spec: Dictionary = root.get_meta("spec")
	var palette: Dictionary = spec.get("palette", {})
	var glow := Color(palette.get("glow", "#38ddff"))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var posts := MultiMesh.new()
	posts.transform_format = MultiMesh.TRANSFORM_3D
	var post := BoxMesh.new()
	post.size = Vector3(0.54, 2.8, 0.28)
	post.material = MaterialLibrary.infrastructure(Color("8596a7"), 1.0)
	posts.mesh = post
	posts.instance_count = 2 * count
	var wall_uv := [Vector2(0, 1), Vector2.ZERO, Vector2.RIGHT, Vector2(0, 1), Vector2.RIGHT, Vector2.ONE]
	for i in count:
		var next := (i + 1) % count
		var prev := posmod(i - 1, count)
		var right := (faces[12 * i + 6] - faces[12 * i]).normalized()
		var before := (faces[12 * prev + 6] - faces[12 * prev]).normalized()
		var after := (faces[12 * next + 6] - faces[12 * next]).normalized()
		var turn := before.cross(after).y
		for side in 2:
			var first := i * 12 + side * 6
			var up := (faces[first + 1] - faces[first]).normalized()
			var frame := Basis(right, up, right.cross(up)).orthonormalized()
			var outward := -1.0 if side == 0 else 1.0
			var centre := faces[first] + right * outward * 0.24 + up * 1.15
			posts.set_instance_transform(2 * i + side, Transform3D(frame, centre))
			# Only the outer wall signals a bend. Left turn = arrows on right.
			var active := turn * outward > 0.052
			for vertex in 6:
				var uv: Vector2 = wall_uv[vertex]
				uv.x = (i + uv.x) * 0.5
				surface.set_uv(uv)
				surface.set_color(Color.WHITE if active else Color.BLACK)
				surface.set_normal(-outward * right)
				surface.add_vertex(faces[first + vertex])
	var wall := MeshInstance3D.new()
	wall.name = "SafetyWalls"
	wall.mesh = surface.commit()
	var material := ShaderMaterial.new()
	material.shader = BARRIER
	material.set_shader_parameter("panel", preload("res://assets/textures/openai/league_strip.png"))
	material.set_shader_parameter("accent", glow)
	wall.material_override = material
	root.add_child(wall)
	var supports := MultiMeshInstance3D.new()
	supports.name = "Stanchions"
	supports.multimesh = posts
	wall.add_child(supports)


static func pad(color: Color, grid: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = PAD
	mat.set_shader_parameter("accent", color)
	mat.set_shader_parameter("grid", grid)
	return mat


static func build_cell(visual: MeshInstance3D, color: Color) -> void:
	var core := PrismMesh.new()
	core.size = Vector3(0.92, 0.86, 0.5)
	var light := StandardMaterial3D.new()
	light.albedo_color = color
	light.emission_enabled = true
	light.emission = color
	light.emission_energy_multiplier = 0.78
	light.metallic = 0.54
	light.roughness = 0.26
	visual.mesh = core
	visual.material_override = light
	var ring := MeshInstance3D.new()
	ring.name = "CollectorRing"
	var halo := TorusMesh.new()
	halo.rings = 24
	halo.ring_segments = 6
	halo.inner_radius = 0.69
	halo.outer_radius = 0.81
	ring.mesh = halo
	ring.rotation.x = PI * 0.5
	var rim := light.duplicate() as StandardMaterial3D
	rim.emission = color.lightened(0.28)
	rim.emission_energy_multiplier = 0.52
	ring.material_override = rim
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.add_child(ring)
