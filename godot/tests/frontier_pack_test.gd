extends SceneTree
## --quick is the CI sample. --shard=0/5 ... 4/5 exercise all 360
## dedicated eight-pilot sprints with the real 120 Hz controller.
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const Book := preload("res://scripts/world/frontier_roadbook.gd")
var failures := 0
var session: GameSessionService
var completed := 0


# Long fleet sweeps advance 120 physics ticks per second without an
# audio consumer. Do not retain a generator on this headless test path.
class NoMix extends AudioDirector:
	func _ready() -> void:
		set_process(false)

	func play_event(_id: String) -> void:
		pass


class Grid extends RaceController:
	func _build_feedback() -> void:
		_audio = NoMix.new()
		add_child(_audio)
		_hud = RaceHUD.new()
		add_child(_hud)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	session = root.get_node("GameSession") as GameSessionService
	var save := root.get_node("SaveSystem") as SaveSystemService
	save.profile = save._default_profile()
	var args := OS.get_cmdline_user_args()
	var quick := args.has("--quick")
	var total := 1
	var shard := 0
	for arg in args:
		if arg.begins_with("--shard="):
			var parts := arg.trim_prefix("--shard=").split("/")
			shard = int(parts[0])
			total = int(parts[1])
	var roster := GameDatabase.get_all_chassis()
	if args.has("--cards"):
		for i in range(shard,roster.size()+1,total):
			for zone: String in Book.DEFAULTS:
				for path: String in Book.DEFAULTS[zone]:
					var open:=i==roster.size()
					_grid(Book.base(zone),"tracked" if open else roster[i].id,quick,"mixed" if open else "division",path.reverse() if open else path)
					await process_frame
		await process_frame
		print("SPECIALS | ",completed," grids, ", failures," failures")
		quit(1 if failures>0 else 0)
		return
	var ids := Atlas.ROUTES.keys()
	if quick:
		ids = ["kh_solar","or_seed","io_flash","si_port","na_isles","ve_night","or_rush","io_rush","kh_delta","na_delta"]
	if args.has("--delta"):
		ids = Atlas.FORKS.keys()
	if args.has("--rivers"):
		ids = ["na_rise","na_isles","na_surge","na_reef","na_rush","or_rush","io_rush"]
	for i in range(shard,roster.size(),total):
		for step in (1 if quick else ids.size()):
			var id: String = ids[(step+i)%ids.size()]
			_grid(id,roster[i].id,quick,"division")
			await process_frame
	if shard==0:
		for id: String in Atlas.FORKS.keys()+["kh_crown","na_reef","ve_convoy","si_vault","or_rescue","io_zero","kh_rush","na_rush","ve_rush","si_rush","or_rush","io_rush"]:
			if (args.has("--rivers") or args.has("--delta")) and id not in ids: continue
			_grid(id,"tracked",quick,"mixed")
			await process_frame
	await process_frame
	print("FRONTIER PACK | ",completed," grids, ", failures," failures")
	quit(1 if failures>0 else 0)


func _grid(id: String, craft: String, quick: bool, policy: String, path := "") -> void:
	var request := {"mode":"quick","track_id":id,"category_chassis_id":craft,
		"difficulty":"pilot","grid_policy":policy,"seed":5421,"laps":7,"drive_damage":true}
	if path!="":
		request["special"]=path
	var cfg := session.configure(request)
	if cfg.is_empty() or cfg.get("special","")!=path:
		failures+=1
		push_error("Rejected card "+path)
		return
	var race := Grid.new()
	root.add_child(race)
	race.start(cfg)
	if path!="":
		id=Book.code(Atlas.ROUTES[id][0],path)
		if race._chart.special!=path or absf(race._chart.length-Book.metres(race._chart.zone,path))>0.15:
			failures+=1
			push_error("Wrong terrain or route "+id)
	race.set_process(false)
	race._running = true
	race._player = null
	race._tape = null
	for r: RacerState in race._racers:
		if (r.chassis_id!=craft and policy=="division") or r.total_laps!=1 or r.drive_enabled or cfg.items_enabled:
			failures += 1
		r.is_player = false
	race._refresh_snapshots_from_racers()
	race._sort_and_rank_snapshots()
	var hits := 0
	var time := 0.0
	var changed := 0
	var orders := {}
	var gates := {}
	for r: RacerState in race._racers:
		if r.frontier.hunt:
			gates[r.racer_id] = 0
	var last := race._snapshots[0]
	var pace := 0.0
	var step_before := Time.get_ticks_msec()
	for tick in (660 if quick else 33600):
		race._step_simulation(RaceController.FIXED_STEP)
		if not gates.is_empty():
			for r: RacerState in race._racers:
				if gates[r.racer_id]==0 and r.frontier.hunt.last>0:
					gates[r.racer_id] = r.frontier.hunt.last
					orders[r.frontier.hunt.last] = true
		if last.racer_id != race._snapshots[0].racer_id:
			changed += 1
		last = race._snapshots[0]
		for value: float in race._contact_cooldowns.values():
			if value>0.379:
				hits += 1
		if race._finish_order.size() == 8:
			break
	var resets := 0
	var finishers := 0
	var charge_count := 0
	var launches := 0
	var crossings := 0
	var bad := 0
	for r: RacerState in race._racers:
		if Atlas.delta(id):
			orders[r.frontier.choices] = true
		resets += r.frontier.resets
		launches += r.frontier.jumps
		crossings += r.frontier.crossings
		if r.finished:
			finishers += 1
		if r.frontier.last_pad!=0:
			charge_count += 1
		if not r.frontier.p.is_finite() or not is_finite(r.distance) or r.dnf or r.frontier.next < 1:
			bad += 1
		time += r.finish_time
		pace += r.frontier.travelled
		if not quick and (not r.finished or r.frontier.resets>0):
			print("ATTENTION ",r.racer_id," ",r.frontier.next," ",r.frontier.resets," ",r.frontier.p)
	if not quick and Atlas.delta(id):
		var common := 7
		var used := 0
		for bits: int in orders:
			common &= bits
			used |= bits
		if common != 0 or used != 7:
			bad += 1
			push_error("Missing one lane "+id)
	if not quick and not gates.is_empty() and orders.size()<2:
		bad += 1
		push_error("No split "+id)
	if bad != 0 or (not quick and (finishers!=8 or resets!=0)) or (quick and pace<800):
		failures += 1
		push_error("%s / %s / %s: %d completed, %d resets, %d invalid" % [id,craft,policy,finishers,resets,bad])
	completed += 1
	print("PACK,%s,%s,%s,%d,%d,%.3f,%d,%d,%d,%.3f,%d,%d,%d,%d" % [id,craft,policy,finishers,resets,time/8.0,hits,changed,charge_count,pace/8.0,Time.get_ticks_msec()-step_before,launches,orders.size(),crossings])
	race.queue_free()
