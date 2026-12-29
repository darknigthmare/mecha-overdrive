extends SceneTree
const Teams:=preload("res://scripts/data/league_teams.gd")
const Weekend:=preload("res://scripts/data/race_weekend.gd")
const Radio:=preload("res://scripts/audio/engineer.gd")
const Walk:=preload("res://scripts/ui/grid_walk.gd")
const Changes:=preload("res://scripts/world/race_changes.gd")
var errors:=0
var launches:=0
var returns:=0

func _initialize()->void:
	call_deferred("_run")

func check(ok:bool,case_name:String)->void:
	if ok:return
	errors+=1
	push_error(case_name)

func _finger(grid:Walk,index:int,button:int,down:bool)->void:
	var touch:=InputEventScreenTouch.new()
	touch.position=grid._arrows[button].get_global_rect().get_center()
	touch.index=index
	touch.pressed=down
	grid._input(touch)

func _run()->void:
	var save:=root.get_node("SaveSystem") as SaveSystemService
	save.profile=save._default_profile()
	var p:=save.profile
	var pristine:=p.duplicate(true)
	_teams(p)
	_radio(p)
	save.profile=pristine.duplicate(true)
	p=save.profile
	var tour:=Walk.new()
	tour.phase=Walk.Phase.TOUR
	root.add_child(tour)
	tour.set_process(false)
	for i in 7:
		check(tour.seat==i and tour.garage.vehicle.get_meta("chassis_id")==Weekend.RIDES[i],"Box %d"%i)
		tour._orbit()
		tour.advance(.05,Vector2.ZERO)
		tour._change(1)
	tour.queue_free()
	await process_frame
	for c:Dictionary in GameDatabase.CHASSIS:
		p.selected_chassis=c.id
		var grid:=Walk.new()
		grid.config={"roster":[{"grid_slot":launches%8}]}
		grid.depart.connect(func()->void: launches+=1)
		root.add_child(grid)
		grid.set_process(false)
		check(grid.phase==Walk.Phase.LOCKER and grid.garage.canopy!=null,"Canopy "+c.id)
		grid.act()
		grid.act()
		for i in 65:grid.advance(.1,Vector2.ZERO)
		check(grid.phase==Walk.Phase.READY and not grid.pilot.visible,"Board "+c.id)
		grid.act()
		_finger(grid,0,3,true)
		_finger(grid,1,1,true)
		check(grid._controls()==Vector2(1,-1),"Gaz et direction simultanés")
		_finger(grid,1,1,false)
		check(grid._controls()==Vector2.UP,"Les gaz restent actifs")
		for i in 15:grid.advance(.1,grid._controls())
		_finger(grid,1,2,true)
		check(grid._controls()==Vector2.DOWN,"Frein prioritaire")
		_finger(grid,0,3,false)
		_finger(grid,1,2,false)
		check(grid._controls()==Vector2.ZERO,"Toutes les commandes relâchées")
		check(grid.garage.vehicle.position.z<-.1,"Manual throttle")
		grid.act()
		for i in 140:grid.advance(.1,Vector2.ZERO)
		check(grid.phase==Walk.Phase.GRID and grid.garage.vehicle.position.is_equal_approx(grid.garage.finish+grid.garage.service),"Grid "+c.id)
		grid.act()
		grid.act()
		grid.queue_free()
		await process_frame
	check(launches==10,"One start per chassis")
	p.selected_chassis=pristine.selected_chassis
	check(pristine==p,"No transaction during the walk")
	var home:=Walk.new()
	home.phase=Walk.Phase.INBOUND
	home.damage={"craft":p.selected_chassis,"track":"foundry","hull":.46,"left":.35,"right":.14}
	home.config={"roster":[{"grid_slot":7}]}
	home.closed.connect(func()->void: returns+=1)
	root.add_child(home)
	home.set_process(false)
	home.act()
	for i in 158:home.advance(.1,Vector2.ZERO)
	check(home.phase==Walk.Phase.BOX and home.garage.repair!=null,"Back to service")
	home.act()
	home.act()
	home.queue_free()
	await process_frame
	check(returns==1,"Single podium")
	print("LIGUE • 7 boxes, 10 machines, 1 retour, 8 manches, radio, %d erreur(s)"%errors)
	quit(1 if errors else 0)

func _teams(p:Dictionary)->void:
	var w:Dictionary=p.weekend
	var raw:=w.duplicate(true)
	raw.teams[0].driver="iris"
	raw.teams[5].machine="inconnu"
	var safe:=Weekend.read(raw)
	check(safe.teams[0].driver=="rook" and safe.teams[5].machine=="quadruped","Malformed transfer")
	var grid:Array[Dictionary]=[{"racer_id":"player"}]
	for id:String in Weekend.FIELD: grid.append({"racer_id":id,"armor_ratio":1.0})
	grid[1].dnf=true
	grid[2].armor_ratio=.30
	var events:Dictionary={}
	for i in 8:
		w.round=i
		w.standings.rook=42
		Teams.advance(w,grid,Weekend.FIELD)
		w=Weekend.read(JSON.parse_string(JSON.stringify(w)))
		if i==0:
			check(w.teams[0].leased and w.teams[1].spare,"Emergency lease and spare")
			check(Weekend.ride(w,"iris")!=Weekend.RIDES[1],"Spare used")
		if i==1: check(not w.teams[0].leased,"Re-entry")
		if i==3: check(Teams.find(w,"rook")!=0 and w.standings.rook==42,"Transfer keeps points")
		var roster:=grid.duplicate(true)
		Weekend.assign(w,roster)
		for j in 7:
			var seat:Dictionary=w.teams[j]
			check(Teams.find(w,seat.driver)==j and seat.funds>=0 and seat.funds<=9000,"Accounts")
			for event:int in seat.news: events[event]=true
			var entry:Dictionary=roster[j+1]
			check(entry.chassis_id==Weekend.ride(w,entry.racer_id) and entry.has("factory_tune"),"Roster")
	check(events.has(3) and events.has(4) and events.has(5) and events.has(9),"Development and recruitment")
	var stats:={}
	Teams.tune({"speed":40,"armor":-99},stats)
	check(stats.speed==6 and stats.armor==-6,"Bounded tuning")

func _radio(p:Dictionary)->void:
	var voice:=Radio.new()
	p.team.staff={"ines":{"progress":2},"siva":{"progress":2}}
	p.team.active=["ines","siva"]
	voice.configure(p)
	var state:={"position":2,"elapsed":4.0,"heat":.85,"armor_ratio":1.0,"drive_wear":Vector2.ZERO,"lap":1,"total_laps":3,
		"distance":130.0,"speed":147.0,"drafting":false,"racer_id":"player"}
	var rivals:=[state,{"racer_id":"iris","display_name":"Iris","distance":141.25}]
	check(voice.update(state,rivals,800,true,"",0).contains("85 %"),"Specialist heat")
	state.elapsed=4.2
	voice.update(state,rivals,800,true,"",0)
	check(voice.spoken=="","Single voice")
	state.elapsed=9.0
	state.heat=.2
	check(voice.update(state,rivals,800,true,"",0).contains("Iris"),"Gap")
	state.elapsed=9.5
	state.armor_ratio=.37
	state.distance=750
	check(voice.update(state,rivals,800,true,"",0).contains("dégâts"),"Impact priority")
	state.elapsed=15.0
	check(voice.update(state,rivals,800,true,"",0).contains("stands"),"Pit recommendation")
	state.lap=3
	state.elapsed=39.0
	check(not voice.update(state,rivals,800,true,"",0).contains("stands"),"No stop after finish")
	state.elapsed=44.0
	check(voice.update(state,rivals,800,false,"Pont à gauche",0).contains("Pont"),"Forecast")
	voice.enabled=false
	check(voice.update(state,rivals,800,false,"",0)=="","Silent mode")
