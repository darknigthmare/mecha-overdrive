extends SceneTree

## Run with --fixed-fps 30 --resolution 1280x720. Set -- --film to include
## every frame. The actual garage bench supplies all drive and repair signals.
const DIR := "res://../.tmp/impact-rig/"
var movie := false
var frame := 0

func _initialize() -> void:
	call_deferred(&"_shoot")


func _shoot() -> void:
	movie = "--film" in OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var service := root.get_node("SaveSystem") as SaveSystemService
	service.profile = service._default_profile()
	var screen := preload("res://scenes/garage.tscn").instantiate() as GarageScreen
	root.add_child(screen)
	await process_frame
	await process_frame
	screen._show_chassis(6)
	screen.open_drawer("bench")
	var bench := screen.bench
	bench._fault_toggle.pressed.emit()
	var preview := screen.garage_preview as GaragePreview
	preview.rotate(0.90)
	preview.zoom(0.14)
	await _roll(30, "01-stock")
	bench._fault_action(bench.Fault.LEFT)
	await _roll(7, "02-impact")
	bench._fault_action(bench.Fault.PUSH)
	await _roll(31, "03-heat")
	bench._fault_action(bench.Fault.REPAIR)
	await _roll(11, "04-weld")
	await _roll(32, "05-clear")
	screen.close_drawer()
	screen._show_chassis(0)
	screen.open_drawer("bench")
	bench._fault_toggle.pressed.emit()
	preview.zoom(0.16)
	await _roll(25, "06-biped")
	bench._fault_action(bench.Fault.RIGHT)
	await _roll(8, "07-right")
	await _roll(17, "08-dent")
	bench._fault_action(bench.Fault.REPAIR)
	await _roll(14, "09-repair")
	await _roll(25, "10-reset")
	screen.queue_free()
	await process_frame
	print("IMPACT BENCH ", frame)
	quit(0)


func _roll(frames: int, label: String) -> void:
	for i in frames:
		await process_frame
		if movie or i == frames - 1:
			await RenderingServer.frame_post_draw
			var capture := root.get_texture().get_image()
			if movie:
				assert(capture.save_jpg(DIR + "frame-%04d.jpg" % frame, 0.94) == OK)
			if i == frames - 1:
				assert(capture.save_jpg(DIR + label + ".jpg", 0.96) == OK)
		frame += 1
