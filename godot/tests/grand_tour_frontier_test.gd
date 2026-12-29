extends SceneTree
const Weekend:=preload("res://scripts/data/race_weekend.gd")
const Atlas:=preload("res://scripts/data/frontier_atlas.gd")
const Purse:=preload("res://scripts/systems/race_purse.gd")
class MergeSave extends SaveSystemService:
	var failing:=false
	func _write_profile() -> String:
		return "test" if failing else ""
	func _report_save_failure(_m: String) -> void:
		pass

var errors:=0
func check(ok: bool, msg: String)->void:
	if not ok:
		errors+=1
		push_error(msg)

func _initialize()->void:
	var s:=MergeSave.new()
	var g:=GameSessionService.new()
	g._save_system_override=s
	s.profile=s._default_profile()
	check(s.profile.credits==1800,"solde initial")
	check(s.buy_upgrade("engine","biped") and s.profile.credits==1150,"palier 1")
	check(s.buy_upgrade("engine","biped") and s.profile.credits==0,"palier 2")
	check(not s.buy_upgrade("engine","biped") and s.get_upgrade_level("engine","biped")==2,"palier 3 sans crédits")
	check(s.deliver_mail("kharis","dawn",true)==750 and s.profile.credits==750 and s.deliver_mail("kharis","dawn",true)==0,"courrier")
	check(s.discover_relay("kharis",3) and s.record_jump("kharis",0,91) and s.cross_skyway("kharis",1),"découvertes")
	check(s.manage_ship("kit","garden") and s.profile.credits==290,"jardin")
	for key: String in ["cycle_cup",Atlas.raid_id("pioneers","tracked")]:
		var grid:=g.configure({"mode":"grand_prix","new_championship":true,"championship_id":key})
		check(grid.get("variant")==0,"épreuve homologuée")
		var result:=g.complete_race({"position":1,"finished":true,"elapsed":53.0,"laps_completed":grid.laps})
		check(result.persisted and result.can_continue,"coupe ou raid")
	var held:=s.profile.duplicate(true)
	var old218:=held.duplicate(true)
	for key: String in ["ship","town","salvage","weekend","team","port_id","paddock_rivals","dock_visit","dock_repair","deliveries","convoy","debrief"]:
		old218.erase(key)
	var old222:=held.duplicate(true)
	for key: String in ["mail","relays","skyways","jump_records","rally_badges","raid","raid_titles"]:
		old222.erase(key)
	var a:=s._sanitize_profile(JSON.parse_string(JSON.stringify(old218)))
	var b:=s._sanitize_profile(JSON.parse_string(JSON.stringify(old222)))
	check(a.raid==held.raid and a.mail==held.mail and a.relays.kharis==[3] and a.port_id=="foundry" and a.ship.model=="relay" and a.weekend.stage=="arrival","ancien profil Terres libres")
	check(b.raid=={} and b.mail=={} and b.ship==held.ship and b.weekend==held.weekend,"ancien profil 2.22")
	for p: Dictionary in [a,b]:
		check(p.credits==held.credits and p.upgrades==held.upgrades and p.championship==held.championship,"profil commun")
	g.restore_championship()
	check(g.cup==held.championship and g.raid==held.raid,"restauration simultanée")
	for id: String in Atlas.ROUTES:
		var step:=g.configure({"track_id":id,"variant":3,"drive_damage":true,"roam":true})
		check(step.roam and step.variant==0 and step.racer_count==1 and not step.drive_damage and step.record_key=="" and g.abort_race().is_empty(),"Atlas "+id)
	check(s.profile==held,"aucun effet de la balade")
	var grand:=0
	for j in 8:
		for step: String in ["arrive","camp","inspect","pass"]:
			check(s.port_action("weekend",step,"",j%3),"phase "+step)
		var times:={}
		for index in Weekend.FIELD.size(): times[Weekend.FIELD[index]]=22000+index*1000
		var stage:={"kind":"qualify","track":Weekend.VENUES[j],"variant":Weekend.FORMATS[j]}
		check(Weekend.timed(s.profile,stage,{"done":true,"elapsed":12.5,"rivals":times}),"qualification")
		check(s.port_action("weekend","parade"),"parade")
		var cfg:=g.configure(Weekend.race_config(s.profile.weekend,s.profile))
		var goal:=int(Purse.quote(cfg.track_id,cfg.roster[0].chassis_id,cfg.laps,"quick","pilot",1,Weekend.FORMATS[j]).base)
		check(int(cfg.variant)==Weekend.FORMATS[j] and goal==[776,903,1061,1595,871,1203,998,1829][j],"barème du tracé de la manche")
		var before:=s.profile.duplicate(true)
		var raw:={"position":1,"finished":true,"elapsed":58.1,"classification":cfg.roster,"laps_completed":cfg.laps}
		s.failing=true
		var provisional:=g.complete_race(raw)
		check(provisional.reward==0 and not provisional.has("sponsor_bonus") and s.profile==before,"échec de sauvegarde")
		s.failing=false
		var final:=g.retry_result_persistence()
		check(final.persisted and final.reward==goal+final.sponsor_bonus and s.profile.credits==before.credits+final.reward and s.profile.stats.credits_earned==before.stats.credits_earned+final.reward,"prime et sponsor")
		check(not s.record_race_result(final) and g.retry_result_persistence()==final and s.profile.credits==before.credits+final.reward,"pas de double prime")
		check(s.profile.championship==held.championship and s.profile.raid==held.raid and s.profile.records==held.records,"classements indépendants")
		print("Manche ",j+1,": ",goal," + ",final.sponsor_bonus," = ",final.reward)
		grand+=int(final.reward)
		check(s.port_action("weekend","press","",1),"presse")
		if j<7: check(s.port_action("weekend","travel"),"travel")
		s.profile=s._sanitize_profile(JSON.parse_string(JSON.stringify(s.profile)))
	check(s.profile.credits==held.credits+grand and s.profile.weekend.titles==1 and s.profile.weekend.points==200 and s.profile.ship.kits==["garden"] and s.profile.upgrades.biped.engine==2,"titre et cumul des huit manches")
	check(s.profile.mail.dawn==2 and s.profile.skyways.kharis==[1] and s.profile.jump_records.kharis["0"]==91,"exploration préservée")
	print("Croisement profils 2.18/2.22 et rémunération du Grand Tour, ",errors," erreurs, ",grand," CR")
	s.free()
	g.free()
	quit(1 if errors else 0)
