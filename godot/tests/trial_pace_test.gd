extends SceneTree
## The 120 Hz time-trial controller receives player inputs; neither a save
## nor a rewards transaction is allowed while measuring benchmark laps.
## --full or --shard=0/5 ... 4/5 measure all eighty class / circuit pairs.
class SilentBus extends AudioDirector:
	func _ready() -> void:
		set_process(false)


class Trial extends RaceController:
	var style := 0
	var boost := false

	# No audio hardware or display is required to exercise the 120 Hz physics.
	func _build_feedback() -> void:
		_audio = SilentBus.new()
		add_child(_audio)

	func _player_controls() -> Dictionary:
		var pilot := _player as RacerState
		if style==0:
			return {"throttle":1.0}
		var bend := _curvature_at(pilot.distance+7)
		var steer := -pilot.lane*2.9-pilot.lane_velocity*0.18-bend*0.27
		var throttle := 1.0
		if style==1:
			steer = clampf(steer,-0.36,0.36)
			if absf(bend)>0.25 and pilot.speed>0.85*pilot.top_speed:
				throttle=0.0
		elif style==2:
			if pilot.boost_energy<0.06 or pilot.heat>0.87:
				boost=false
			elif pilot.boost_energy>0.30 and absf(bend)<0.12:
				boost=true
		return {"steer":steer,"throttle":throttle,"boost":boost}

	func _finish_race(_state: Dictionary) -> void:
		_finished = true


var failed := 0
var session: GameSessionService
var count := 0
var layout := 0
var calibration := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var save := root.get_node("SaveSystem") as SaveSystemService
	save.profile = save._default_profile()
	save.profile.settings.tv_voice = false
	session = root.get_node("GameSession") as GameSessionService
	var app := MechaOverdriveApp.new()
	app._register_input_defaults()
	app.free()
	var args := OS.get_cmdline_user_args()
	calibration = "--calibrate" in args
	var full := "--full" in args
	var start := 0
	var step := 1
	for arg in args:
		if arg.begins_with("--layout="): layout = clampi(int(arg.trim_prefix("--layout=")),0,3)
		if arg.begins_with("--shard="):
			var field := arg.trim_prefix("--shard=").split("/")
			full = true
			start = int(field[0])
			step = int(field[1])
	var chassis := GameDatabase.get_all_chassis()
	for track in GameDatabase.get_all_tracks():
		for j in range(start,chassis.size(),step):
			if not full and (track.id!="foundry" or j!=0):
				continue
			for style in 3:
				_laps(track.id,chassis[j].id,style)
				await process_frame
	await create_timer(0.35).timeout
	print("TIME TRIAL ",count," starts, ",failed," failures")
	quit(1 if failed>0 else 0)


func _laps(id: String, craft: String, style: int) -> void:
	var cfg := session.configure({"mode":"time_trial","track_id":id,"variant":layout,"category_chassis_id":craft,
		"performance_class_id":"stock","laps":3,"show_ghost":false})
	if cfg.get("variant") != layout:
		push_error("Mauvais tracé en chrono")
		failed += 1
		return
	var race := Trial.new()
	race.style=style
	root.add_child(race)
	race.start(cfg)
	race.set_process(false)
	race._briefing_remaining=0
	race._countdown=0
	race._running=true
	race._tape=null
	race._echo=null
	var player := race._player as RacerState
	var splits: Array[float] = []
	for i in 54000:
		race._step_simulation(RaceController.FIXED_STEP)
		if player.laps_completed>splits.size():
			splits.append(race._elapsed)
		if race._finished: break
	var expected := style == 2
	var valid_target := calibration or (race._elapsed <= float(cfg.trial_target)) == expected
	if not valid_target or not player.finished or splits.size()!=3 or player.chassis_id!=craft or player.drive_enabled or race._racers.size()!=1:
		failed+=1
		push_error("%s / %s / %d invalid at %.2f s" % [id,craft,style,race._elapsed])
	else:
		print("TRIAL,%s,%s,%d,%.3f,%.3f,%.3f,%.3f,%d" % [id,craft,style,splits[0],splits[1]-splits[0],splits[2]-splits[1],splits[2],layout])
	count+=1
	race.queue_free()
