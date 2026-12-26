extends SceneTree

## Reusable native renderer capture for the commercial UX audit. This captures
## the exact Godot UI even when browser automation is unavailable.

const DEFAULT_OUTPUT := "res://../docs/audits/assets/2.11.0-after"
const CAPTURES := [
	["01-accueil", "main_menu", []],
	["02-epreuves", "main_menu", ["Play"]],
	["03-categories", "main_menu", ["Play", "Mode_quick"]],
	["04-circuits", "main_menu", ["Play", "Mode_quick", "Craft_tracked"]],
	["05-depart", "main_menu", ["Play", "Mode_quick", "Craft_tracked", "Track_dunes"]],
	["06-coupes", "main_menu", ["Play", "Mode_grand_prix"]],
	["07-hangar", "garage", []],
	["08-montage", "garage", ["drive"]],
	["09-rivaux", "codex", ["PilotsTab"]],
	["10-objets", "codex", ["ItemsTab"]],
	["11-carriere", "main_menu", ["Career"]],
	["12-options", "main_menu", ["Options"]],
]


func _initialize() -> void:
	call_deferred(&"_capture_flow")


func _capture_flow() -> void:
	var output_dir := _output_directory()
	var absolute_output := ProjectSettings.globalize_path(output_dir)
	var directory_error := DirAccess.make_dir_recursive_absolute(absolute_output)
	if directory_error != OK:
		push_error("Unable to create commercial audit directory: %s" % absolute_output)
		quit(1)
		return

	var active_scene: Node
	var service := root.get_node("SaveSystem") as SaveSystemService
	service.profile = service._default_profile()
	(root.get_node("GameSession") as GameSessionService).championship = {}
	for capture: Array in CAPTURES:
		if is_instance_valid(active_scene):
			active_scene.queue_free()
			await process_frame
		var packed := load("res://scenes/%s.tscn" % capture[1]) as PackedScene
		if packed == null:
			push_error("Unable to load capture scene: %s" % capture[1])
			quit(1)
			return
		active_scene = packed.instantiate()
		root.add_child(active_scene)
		await process_frame
		await process_frame
		if capture[1] == "garage":
			active_scene.call(&"_show_chassis", 6)
			if not Array(capture[2]).is_empty():
				active_scene.call(&"open_drawer", "drive")
		else:
			for id: String in capture[2]:
				var button := active_scene.find_child(id, true, false) as Button
				if not button:
					push_error("Missing button " + id)
					quit(1)
					return
				button.pressed.emit()
				await process_frame
		if capture[0] == "09-rivaux":
			var pilots := active_scene.get_node("%EntriesList") as ItemList
			pilots.select(1)
			pilots.item_selected.emit(1)
		await create_timer(0.9 if capture[1] == "garage" else 0.3).timeout
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		if image == null or image.is_empty():
			push_error("Renderer returned an empty capture for %s" % capture[0])
			quit(1)
			return
		var capture_path := output_dir.path_join(String(capture[0]))
		var review_error := image.save_jpg(capture_path + ".jpg", 0.90)
		if review_error != OK:
			push_error("Unable to save review capture: %s" % capture_path)
			quit(1)
			return
		print("COMMERCIAL AUDIT CAPTURE: %s" % ProjectSettings.globalize_path(capture_path))

	if is_instance_valid(active_scene):
		active_scene.queue_free()
	quit(0)


func _output_directory() -> String:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--capture-output="):
			var requested := argument.trim_prefix("--capture-output=").strip_edges()
			if not requested.is_empty():
				return requested
	return DEFAULT_OUTPUT
