extends SceneTree
const Yard := preload("res://scripts/data/salvage.gd")
const Ports := preload("res://scripts/data/dock_ports.gd")
var failures := 0
var save: SaveSystemService
var session: GameSessionService
var key := ""

func _initialize() -> void:
	call_deferred("_exercise")

func _check(ok: bool, issue: String) -> void:
	if not ok:
		failures+=1
		push_error(issue)

func _trade(id: String, action: String, index := 0, expected := true) -> void:
	var before := save.profile.duplicate(true)
	var accepted := save.port_action("salvage",action,id,index)
	var label := "%s %s [%d]"%[id,action,index]
	_check(accepted==expected,label)
	if not expected: _check(save.profile==before,"Annulation "+label)

func _malformed() -> void:
	for raw: Variant in [false,null,{"parts":[],"seen":3,"retired":"a","hulls":[],"active":[] }]:
		_check(save._sanitize_profile({"salvage":raw}).salvage==Yard.read(null),"Ancien profil")
	var bad := {"active":"foundry","hulls":{"foundry":{"stages":[9,9,9,9,9],"ready":true},
		"dunes":{"stages":[0,1]},"glacier":{"stages":[1,2,2,2,"2"]},"caldera":[],
		"canopy":{"stages":[2,2,2,2,2]},"abyss":{"stages":[1,0,2,1,2],"ready":true,"craft":"biped","progress":5}},
		"seen":["other","dunes","dunes"],"retired":["canopy","canopy","other"],
		"parts":{"Cadre":999,"Blindage":-4,"Cœur de série":INF,"Faux":10}}
	var state: Dictionary = save._sanitize_profile({"salvage":bad}).salvage
	_check(state.seen==["dunes"] and state.retired==["canopy"] and state.active=="","Identifiants et machine active")
	_check(Dictionary(state.hulls).size()==1 and Dictionary(state.hulls).has("abyss"),"États illégaux ou retirés")
	if Dictionary(state.hulls).has("abyss"):
		_check(not state.hulls.abyss.ready and state.hulls.abyss.progress==2 and state.hulls.abyss.craft=="octopod","Série reconstruite")
	_check(Dictionary(state.parts).size()==5 and state.parts.Cadre==99 and state.parts.Blindage==0 and state.parts["Cœur de série"]==0,"Stock borné")

func _recovery() -> void:
	save.profile=save._default_profile()
	save.profile.credits=280
	_trade("dunes","scan",0,false)
	_trade("foundry","buy",0,false)
	_trade("foundry","scan")
	_trade("foundry","scan",0,false)
	save._temp_path=key+"/missing/save.tmp"
	_trade("foundry","buy",0,false)
	save._temp_path=key+".tmp"
	_check(save.load_profile().credits==280 and Dictionary(save.profile.salvage.hulls).is_empty(),"Pas de débit si le disque échoue")
	_trade("foundry","buy")
	_trade("foundry","remove",0)
	_trade("foundry","fit",0,false)
	_trade("foundry","remove",1)
	_trade("foundry","fit",1)
	_trade("foundry","remove",2)
	_trade("foundry","strip")
	_trade("foundry","strip",0,false)
	_trade("foundry","buy",0,false)
	var state: Dictionary=save.load_profile().salvage
	_check(state.parts=={"Cadre":0,"Propulseur gauche":1,"Propulseur droit":1,"Blindage":0,"Cœur de série":1},"Démontage sans duplication des pièces déposées ou remontées")
	_check(state.retired==["foundry"] and Dictionary(state.hulls).is_empty(),"Série sacrifiée retirée")
	save.profile.credits=340
	_check(save.choose_port("dunes"),"Transfert du stock")
	_trade("dunes","scan")
	_trade("dunes","buy")
	_trade("dunes","remove",2)
	_trade("dunes","fit",2)
	_check(save.profile.credits==0 and save.profile.salvage.parts["Propulseur droit"]==0,"Réemploi interplanétaire gratuit")

func _restore(id: String) -> void:
	_check(save.choose_port(id),"Voyage "+id)
	var balance:=int(save.profile.credits)
	_trade(id,"scan")
	save.profile.credits=0
	_trade(id,"buy",0,false)
	save.profile.credits=balance
	_trade(id,"buy")
	balance-=int(Yard.SITES[id][3])
	_trade(id,"buy",0,false)
	_trade(id,"sell",0,false)
	_trade(id,"race",0,false)
	_trade(id,"remove",-1,false)
	_trade(id,"fit",5,false)
	for i in 5:
		var part:=String(Yard.PARTS[i])
		var keep:=Yard.salvageable(id,i)
		_trade(id,"fit",i,false)
		_trade(id,"remove",i)
		_trade(id,"remove",i,false)
		_check(save.profile.salvage.parts[part]==int(keep),"Contrôle de la dépose "+part)
		if not keep: balance-=int(Yard.FEE[i])
		_trade(id,"fit",i)
		_trade(id,"fit",i,false)
		var hull:Dictionary=save.profile.salvage.hulls[id]
		_check(hull.progress==i+1 and hull.ready==(i==4),"Progression "+part)
		_check(save.profile.credits==balance and save.profile.salvage.parts[part]==0,"Tarif "+part)
	_trade(id,"strip",0,false)
	_trade(id,"race")
	var loaded:=save.load_profile()
	_check(Yard.selected(loaded)==id and loaded.selected_chassis==Yard.SITES[id][1],"Restauration persistante "+id)

# Compare the actual player built by the race controller in stock and
# restored configurations, including heat dissipation (higher is better).
func _machine(config: Dictionary, id: String) -> Dictionary:
	var race:=RaceController.new()
	root.add_child(race)
	race.set_process(false)
	race._config=config
	race._build_racers(0)
	var driver:=race._player as RacerState
	if id!="":
		_check(race._appearances.player.paint==Yard.SITES[id][2] and race._appearances.player.style==Yard.series(id),"Livrée "+id)
	var stats:={"speed":driver.top_speed,"acceleration":driver.acceleration,"handling":driver.handling,
		"armor":driver.armor_max,"stability":driver.offroad_efficiency,"reactor":1.0/driver.heat_generation}
	race.free()
	return stats

func _race(id: String) -> void:
	var spec: Array=Yard.SITES[id]
	var request:={"track_id":id,"mode":"quick","racer_count":2,"seed":777}
	var quick:=session.configure(request)
	_check(Dictionary(quick.roster[0]).get("heritage")==id and not Dictionary(quick.roster[1]).has("heritage"),"Grille réservée au pilote "+id)
	_check(quick.roster[0].chassis_id==spec[1] and String(quick.record_key).ends_with("+relic"+id),"Catégorie et chrono "+id)
	var relic:=_machine(quick,id)
	var trial:=session.configure({"track_id":id,"mode":"time_trial"})
	_check(not Dictionary(trial.roster[0]).has("heritage"),"Chrono homologué indépendant")
	_trade(id,"stock")
	var normal:=session.configure(request)
	_check(not Dictionary(normal.roster[0]).has("heritage") and normal.record_key!=quick.record_key,"Retour au châssis de série")
	var stats:=_machine(normal,"")
	var tuning:={spec[5]:2,spec[6]:4}
	Yard.tune(id,tuning)
	_check(tuning[spec[5]]==8 and tuning[spec[6]]==1,"Réglage additif +6 et −3")
	_check(relic[spec[5]]>stats[spec[5]] and relic[spec[6]]<stats[spec[6]],"Effet mécanique "+id)
	_trade(id,"race")

func _exercise() -> void:
	save=root.get_node("SaveSystem") as SaveSystemService
	session=root.get_node("GameSession") as GameSessionService
	key="user://salvage_%d"%Time.get_ticks_usec()
	save._save_path=key+".json"
	save._temp_path=key+".tmp"
	save._backup_path=key+".bak"
	_malformed()
	_recovery()
	save.profile=save._default_profile()
	save.profile.credits=12000
	var paints:Dictionary=Dictionary(save.profile.paints).duplicate(true)
	_check(Yard.SITES.keys()==Ports.PORTS.keys(),"Une série par monde")
	for id: String in Yard.SITES:
		_restore(id)
		_race(id)
	_check(Dictionary(save.profile.salvage.hulls).size()==8 and save.profile.paints==paints,"Huit machines sans altération des peintures")
	for id: String in Yard.SITES:
		_trade(id,"race")
		_check(save.manage_ship("exhibit",id),"Exposition en soute")
		var before:=int(save.profile.credits)
		_trade(id,"sell")
		_trade(id,"sell",0,false)
		_trade(id,"race",0,false)
		_check(save.profile.credits==before+int(Yard.SITES[id][3])+850,"Versement unique "+id)
		_check(save.profile.ship.exhibit=="" and Yard.selected(save.profile)=="","Désélection après vente "+id)
	var end:=save.load_profile()
	_check(Dictionary(end.salvage.hulls).is_empty() and Array(end.salvage.retired).size()==8,"Huit ventes persistantes")
	for file: String in [save._save_path,save._temp_path,save._backup_path]:
		if FileAccess.file_exists(file): DirAccess.remove_absolute(file)
	print("ÉPAVES • 8 restaurations, 40 postes, 16 départs, récupération et ventes, %d erreur(s)"%failures)
	quit(1 if failures else 0)
