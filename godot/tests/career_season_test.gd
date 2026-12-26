extends SceneTree

## Exercise the same screens and autoloads as the game. Inject official finishing
## orders at the session boundary to reproduce ties, abandoned runs and payouts.
const Season := preload("res://scripts/systems/league_season.gd")
const Reel := preload("res://scripts/ui/season_cinematic.gd")
const OUTPUT := "res://../.tmp/career14/"
var failures := 0
var save: SaveSystemService
var session: GameSessionService
var capture := false
var config := {}
var exits := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)

func _snap(id: String) -> void:
	if not capture:
		return
	for frame in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_jpg(OUTPUT + id + ".jpg", 0.94) == OK, "capture " + id)

func _press(screen: Node, id: String) -> void:
	var button := screen.find_child(id, true, false) as Button
	_check(button != null and not button.disabled, id)
	if button and not button.disabled:
		button.pressed.emit()

func _result(rank := 1, dnf := false) -> Dictionary:
	var order: Array = Array(config.roster).duplicate(true)
	var player: Dictionary = order.pop_front()
	order.insert(rank - 1, player)
	for entry: Dictionary in order:
		entry["finished"] = not dnf or entry.id != "player"
		entry["dnf"] = dnf and entry.id == "player"
	return {"finished": not dnf, "elapsed": 88.0, "position": rank, "laps_completed": config.laps, "classification": order}

func _film(result: Dictionary, label: String) -> void:
	var reel := Reel.new()
	root.add_child(reel)
	reel.completed.connect(func() -> void: exits += 1)
	reel.play(config, result, {})
	reel.set_process(false)
	reel._process(1.0)
	await _snap(label + "1")
	reel._process(3.0)
	await _snap(label + "2")
	if result.is_empty():
		_press(reel, "Skip")
	else:
		reel._process(4.0)
	reel.finish()
	reel.queue_free()
	await process_frame

func _drive_cup() -> void:
	# Resume through the application itself. Hold the controls for one entire
	# 8-machine round and verify that both reels surround the actual controller.
	save.profile.settings.season_intro_arc_2_seen = true
	var app := MechaOverdriveApp.new()
	root.add_child(app)
	_press(app._active_screen, "Career")
	_press(app._active_screen, "SeasonRace")
	_press(app._active_screen, "Start")
	_check(app._active_screen is Reel, "before-race sequence")
	_press(app._active_screen, "Skip")
	var race := app._race
	_check(race != null and race._racers.size() == 8, "eight actual drivers")
	race.set_process(false)
	race._briefing_remaining = 0.0
	race._countdown = 0.0
	race._running = true
	race._hud.hide_race_briefing()
	race._apply_player_camera_mode()
	race._set_start_lights(0)
	var machine := race._player as RacerState
	for tick in 24000:
		var steer := clampf(-machine.lane * 3.2 - race._curvature_at(machine.distance) * 0.35, -1.0, 1.0)
		race._mobile_control_strengths[&"race_accelerate"] = 1.0
		race._mobile_control_strengths[&"race_left"] = maxf(0.0, -steer)
		race._mobile_control_strengths[&"race_right"] = maxf(0.0, steer)
		race._step_simulation(RaceController.FIXED_STEP)
		if tick == 1400:
			race._update_racer_visuals(0.0)
			race._update_camera(2.0)
			race._update_feedback()
			await _snap("race")
		if race._finished:
			break
	_check(race._finished and session.last_result.get("persisted", false), "race archived")
	if not race._finished:
		return
	print("CAREER GRID ", session.last_result.position, "/8, ", session.last_result.elapsed, " s, ", session.last_result.season)
	await race.race_finished
	_check(app._active_screen is Reel, "after-race sequence")
	_press(app._active_screen, "Skip")
	await process_frame
	await process_frame
	var board := app._active_screen as ResultsScreen
	_check(board != null and board.menu_button.text == "BILAN DE CARRIÈRE", "results after skip")
	board.menu_button.pressed.emit()
	_check((app._active_screen as MainMenuScreen)._page == "career", "career return")
	app.queue_free()
	await process_frame

func _run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	if capture:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	var app := MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
	session = root.get_node("GameSession") as GameSessionService
	save = root.get_node("SaveSystem") as SaveSystemService
	var path := "user://test_season_%s" % Time.get_ticks_usec()
	save._save_path = path + ".json"
	save._temp_path = path + ".tmp"
	save._backup_path = path + ".bak"
	var old := save._default_profile()
	old.erase("season")
	old.k17_completed = 2
	old.credits = 4200
	save.profile = save._sanitize_profile(old)
	save.profile.settings.reduced_motion = true
	session.championship = {}
	_check(save.profile.season.team == "" and save.profile.credits == 4200 and save.profile.k17_completed == 2, "legacy migration")
	_check(Season.read({"version":1,"team":7,"sponsor":"courier"}).team == "", "invalid contract")
	_check(not save.sign_season("invalid", "forge"), "invalid team")
	_check(not session.configure({"mode":"quick"}).has("season"), "optional entry")
	var menu := preload("res://scenes/main_menu.tscn").instantiate() as MainMenuScreen
	root.add_child(menu)
	menu.race_requested.connect(func(next: Dictionary) -> void: config = next)
	_press(menu, "Career")
	await _snap("teams")
	_press(menu, "Team_umbra")
	await _snap("sponsors")
	_press(menu, "Sponsor_forge")
	await _snap("sign")
	save._temp_path = "user://missing_career_dir/bad.tmp"
	_press(menu, "Sign")
	_check(save.profile.season.team == "", "rollback signature")
	save._temp_path = path + ".tmp"
	_press(menu, "Sign")
	save.load_profile()
	_check(save.profile.season.team == "umbra" and not save.sign_season("relay", "courier"), "signature persisted and locked")
	await _snap("hub")
	_press(menu, "History")
	_press(menu, "Back")
	_press(menu, "SeasonRace")
	_press(menu, "Craft_biped")
	_press(menu, "Start")
	_check(config.has("season") and config.season.rival == "brakk", "signed grid")
	if not config.has("season"):
		quit(1)
		return
	menu.queue_free()
	await process_frame
	await _film({}, "pre")
	var before := save.profile.duplicate(true)
	save._temp_path = "user://missing_career_dir/bad.tmp"
	var failed := session.complete_race(_result())
	_check(not failed.persisted and not failed.has("season") and failed.reward == 0 and save.profile == before, "rollback round")
	save._temp_path = path + ".tmp"
	var result := session.retry_result_persistence()
	_check(result.persisted and result.has("season"), "retry season")
	if not result.has("season"):
		quit(1)
		return
	_check(result.season.bonus == 450 and save.profile.credits == before.credits + result.reward, "duel reward")
	var credits := int(save.profile.credits)
	session.retry_result_persistence()
	session.complete_race(_result())
	_check(not save.record_race_result(result) and save.profile.credits == credits, "stale result")
	await _film(result, "post")
	_check(exits == 2, "skip and natural ending exactly once")
	var screen := preload("res://scenes/results.tscn").instantiate() as ResultsScreen
	root.add_child(screen)
	screen.present(result)
	await _snap("results")
	_check(screen.menu_button.text == "BILAN DE CARRIÈRE", "results link")
	screen.queue_free()
	save.load_profile()
	session.restore_championship()
	_check(session.championship.round_index == 1 and save.profile.season.duels == 1, "resume round after reload")
	var payout := int(result.season.bonus)
	for i in range(1, int(result.total_rounds)):
		config = session.start_next_championship_round()
		result = session.complete_race(_result())
		payout += int(result.season.bonus)
		_check(result.persisted and config.season.rival == "brakk", "stable rival")
	_check(result.championship_won and payout == 2850, "sponsor, mastery and cup bonus once")
	config = session.configure({"mode":"grand_prix","championship_id":"nexus_open","new_championship":true})
	_check(config.has("season") and config.season.total == 8, "eight open events")
	for i in 8:
		if i > 0:
			config = session.start_next_championship_round()
		result = session.complete_race(_result())
		payout += int(result.season.bonus)
	_check(payout == 5250 and result.championship_won, "season total")
	save.load_profile()
	_check(save.profile.season.open == 1 and save.profile.season.cups == 1, "titles survive reload")
	menu = preload("res://scenes/main_menu.tscn").instantiate() as MainMenuScreen
	root.add_child(menu)
	_press(menu, "Career")
	await _snap("champion")
	_press(menu, "Masteries")
	_check(save.profile.season.masteries == ["biped"], "mastery persisted")
	await _snap("masteries")
	_press(menu, "Master_biped")
	_check(menu._page == "brief", "start mastery from collection")
	menu.queue_free()
	config = session.configure({"mode":"grand_prix","championship_id":"command_cup","new_championship":true})
	result = session.complete_race(_result())
	_check(result.season.bonus == 0, "no repeat earnings")
	config = session.start_next_championship_round()
	before = save.profile.duplicate(true)
	result = session.complete_race(_result(8, true))
	_check(result.persisted and result.reward == 0 and save.profile.season == before.season, "DNF")
	_check(not session.configure({"mode":"quick"}).has("season"), "no quick race side effects")
	await _drive_cup()
	# All ten championships use the same category gate. Re-win the Biped cup
	# first to prove that previously earned gold cannot pay a second time.
	var extra := 0
	for category: Dictionary in GameDatabase.RACE_CATEGORIES:
		var definition := GameDatabase.get_championship_for_chassis(category.chassis_id)
		config = session.configure({"mode":"grand_prix", "championship_id":definition.id, "new_championship":true})
		for i in Array(definition.track_ids).size():
			if i > 0:
				config = session.start_next_championship_round()
			result = session.complete_race(_result())
			extra += int(result.season.bonus)
		_check(result.championship_won and result.season.bonus == (0 if category.chassis_id == "biped" else 300), "maîtrise " + String(category.name))
	save.load_profile()
	_check(extra == 2700 and Array(save.profile.season.masteries).size() == 10, "ten unique masteries, reload")
	print("MASTERY 10/10    +", extra, " CR after Biped")
	for partner: Array in [["relay", "courier", 600], ["vector", "aurora", 1200]]:
		save.profile = save._default_profile()
		session.championship = {}
		config = session.configure({"mode":"grand_prix", "championship_id":"command_cup", "new_championship":true})
		result = session.complete_race(_result())
		_check(not result.has("season"), "unattached cup")
		var saved_grid := Array(session.championship.entrants).duplicate(true)
		_check(save.sign_season(partner[0], partner[1]), "sign between rounds")
		save.load_profile()
		session.restore_championship()
		_check(saved_grid == session.championship.entrants, "signing preserves in-progress roster and points")
		var claimed := 0
		for i in 3:
			config = session.start_next_championship_round()
			result = session.complete_race(_result())
			claimed += int(result.season.bonus)
		_check(claimed == 1950 + int(partner[2]), "alternate sponsor " + String(partner[1]))
		config = session.configure({"mode":"grand_prix", "championship_id":"nexus_open", "new_championship":true})
		_check(config.season.rival == Season.TEAMS[partner[0]].rival, "preferred rival")
		_check(Array(config.roster).any(func(slot: Dictionary) -> bool: return slot.id == "vex"), "Vex at Open")
	for path_part: String in [save._save_path, save._backup_path, save._temp_path]:
		if FileAccess.file_exists(path_part):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path_part))
	await process_frame
	print("CAREER ", "PASS" if failures == 0 else "FAIL", " - signature, cup, Open, replay, DNF, rollback, reload, live stages, unique bonus ", payout)
	quit(0 if failures == 0 else 1)
