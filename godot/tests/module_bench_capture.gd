extends SceneTree

## Scripted input in the actual 3D garage. No UI mock-ups, no profile write.
var screen: GarageScreen
var frame := 0


func _initialize() -> void:
	call_deferred(&"_shoot")


func _shoot() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../.tmp/rigmovie"))
	var service := root.get_node("SaveSystem") as SaveSystemService
	service.profile = service._default_profile()
	screen = preload("res://scenes/garage.tscn").instantiate() as GarageScreen
	root.add_child(screen)
	await process_frame
	await process_frame
	screen._show_chassis(6)
	await _roll(30)
	screen.open_drawer("bench")
	screen.bench._select(9)
	await _roll(42)
	screen.bench._select(0)
	await _roll(42)
	screen.bench._select(2)
	await _roll(36)
	screen.bench._select(3)
	await _roll(36)
	screen.bench._select(6)
	await _roll(29)
	screen.bench._select(1)
	await _roll(38)
	screen.bench._inspect(1)
	screen.bench._select(5)
	await _roll(42)
	screen.bench._inspect(2)
	screen.bench._select(2)
	await _roll(36)
	screen.bench._select(3)
	await _roll(30)
	screen.bench._inspect(3)
	screen.bench._select(5)
	await _roll(36)
	screen.close_drawer()
	screen._show_chassis(5)
	screen._draft_loadout["utility"] = "utility_coolant"
	screen._update_preview()
	screen.open_drawer("bench")
	screen.bench._inspect(3)
	screen.bench._select(-1)
	await _roll(23)
	screen.bench._select(4)
	await _roll(44)
	screen.bench._select(8)
	await _roll(24)
	screen.bench._inspect(0)
	screen.bench._select(0)
	await _roll(32)
	screen.close_drawer()
	screen._show_chassis(6)
	screen.open_drawer("bench")
	var bench := screen.bench
	bench._fault_toggle.pressed.emit()
	await _roll(22)
	bench._fault_action(bench.Fault.LEFT)
	await _roll(28)
	bench._fault_action(bench.Fault.PUSH)
	await _roll(56)
	bench._fault_action(bench.Fault.COAST)
	await _roll(28)
	bench._fault_action(bench.Fault.REPAIR)
	await _roll(26)
	screen.close_drawer()
	screen.queue_free()
	await process_frame
	print("BENCH FILM ", frame)
	quit(0)


func _roll(frames: int) -> void:
	for i in frames:
		await process_frame
		await RenderingServer.frame_post_draw
		var path := "res://../.tmp/rigmovie/frame-%04d.jpg" % frame
		if root.get_texture().get_image().save_jpg(path, 0.94) != OK:
			quit(1)
			return
		frame += 1
