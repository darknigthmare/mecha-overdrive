extends SceneTree

## Offline only. Periodic 3D density, erosion and high-frequency wisps for
## hardware trilinear filtering. No texture generation during the first race.
const SIZE := 48


func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("A graphics device is required to save ImageTexture3D")
		quit(1)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 17428
	var grid: Array[PackedFloat32Array] = []
	for n: int in [4, 8, 16, 24]:
		var data := PackedFloat32Array()
		data.resize(n * n * n)
		for index in data.size():
			data[index] = rng.randf()
		grid.append(data)
	var layers: Array[Image] = []
	for z in SIZE:
		var layer := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
		for y in SIZE:
			for x in SIZE:
				var p := Vector3(x, y, z) / float(SIZE)
				var a := _noise(grid[0], 4, p)
				var b := _noise(grid[1], 8, p)
				var c := _noise(grid[2], 16, p)
				var d := _noise(grid[3], 24, p)
				layer.set_pixel(x, y, Color(a * 0.53 + b * 0.29 + c * 0.13 + d * 0.05, b * 0.57 + c * 0.27 + d * 0.16, d, 1.0))
		layers.append(layer)
	var volume := ImageTexture3D.new()
	var result := volume.create(Image.FORMAT_RGBA8, SIZE, SIZE, SIZE, false, layers)
	if result == OK:
		result = ResourceSaver.save(volume, "res://assets/textures/cloud_density.res", ResourceSaver.FLAG_COMPRESS)
	quit(result)


func _noise(grid: PackedFloat32Array, n: int, p: Vector3) -> float:
	var pos := p * n
	var cell := Vector3i(pos.floor())
	var f := pos - pos.floor()
	f = f * f * (Vector3.ONE * 3.0 - 2.0 * f)
	var value := 0.0
	for z in 2:
		for y in 2:
			var row := n * (((cell.z + z) % n) * n + ((cell.y + y) % n))
			var line := lerpf(grid[row + cell.x], grid[row + (cell.x + 1) % n], f.x)
			value += line * (f.y if y else 1.0 - f.y) * (f.z if z else 1.0 - f.z)
	return value
