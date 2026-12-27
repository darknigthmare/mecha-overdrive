extends SceneTree
const Team := preload("res://scripts/data/dock_team.gd")
const PanelUI := preload("res://scripts/ui/dock_team_panel.gd")
const Ship := preload("res://scripts/world/dock_ship.gd")
var failures := 0
var panel: PanelUI


func _initialize() -> void:
	call_deferred("_exercise")


func _check(ok: bool, issue: String) -> void:
	if not ok:
		failures += 1
		push_error(issue)


func _press(id: String) -> void:
	var btn := panel.get_node_or_null(id) as Button
	if not btn or btn.disabled:
		_check(false,"Commande indisponible "+id)
		return
	btn.pressed.emit()


func _layout() -> void:
	for node: Node in panel.get_children():
		if node is Label:
			var line := node as Label
			_check(line.get_line_count()*line.get_line_height()<=line.size.y+2,"Hauteur "+line.text)
		if node is Button:
			var btn := node as Button
			var text := btn.get_theme_font("font").get_multiline_string_size(btn.text,HORIZONTAL_ALIGNMENT_LEFT,-1,btn.get_theme_font_size("font_size"))
			_check(text.x<=btn.size.x-22 and text.y<=btn.size.y-6,"Bouton "+btn.text)


func _race() -> Dictionary:
	return {"mode":"quick","track_id":"foundry","variant":2,"finished":true,"elapsed":94.5,"racer_count":8,
		"position":1,"laps_completed":3,"drive_peak_loss":Vector2.ZERO,"dock_repair":{}}


func _contracts() -> void:
	var empty := Team.read(null)
	for bad: Variant in [false,"test",{},[],{"staff":[],"active":"ines","awards":[],"display":"no","sign":false}]:
		_check(Team.read(bad)==empty,"Migration sans écurie")
	var dirty := Team.read({"staff":{"anya":{"progress":8,"paid":true},"no":{},"ines":{},"orin":{}},"active":["anya","no","anya","ines","orin"],"awards":{"foundry/4":1,"fake":1,"dunes/2":8}})
	_check(dirty.active==["anya","ines"] and not dirty.staff.anya.paid and dirty.awards=={},"Écarter faux contrats, doublons et coupes invalides")
	for id: String in Team.CREW:
		var team: Dictionary = Team.change(empty,"hire",id,0).team
		_check(Team.change(team,"hire",id,5000).is_empty(),"Pas de contrat en double")
		_check(Team.change(team,"claim",id,0).is_empty(),"Pas de prime anticipée")
		for patch: Dictionary in [{"dnf":true},{"finished":false},{"mode":"time_trial"},{"convoy_id":"x"},{"k17_id":"x"},{"racer_count":1},{"variant":4},{"elapsed":0}]:
			_check(Team.after(team,_race().merged(patch,true))==team,"Résultat exclu "+str(patch))
		var failed := _race().merged({"laps_completed":1,"variant":0,"position":5,"dock_repair":{"left":0.2,"hull":0.4}},true)
		_check(Team.after(team,failed).staff[id].progress==0,"Condition non atteinte "+id)
		for lap in 4: team = Team.after(team,_race())
		_check(Team.notice(team)!="","Prime disponible "+id)
		var collected := Team.change(team,"claim",id,100)
		_check(collected.credits==100+Team.BONUS and Team.notice(collected.team)=="","Prime reçue "+id)
		_check(Team.change(Team.after(collected.team,_race()),"claim",id,0).is_empty(),"Paiement unique "+id)
	var showcase := Team.read(null)
	for track: Dictionary in GameDatabase.TRACKS:
		for v in 4:
			for place: int in [3,1,2]:
				showcase = Team.after(showcase,_race().merged({"track_id":track.id,"variant":v,"position":place},true))
	for cup: Dictionary in GameDatabase.CHAMPIONSHIPS:
		var result := _race().merged({"mode":"grand_prix","championship_won":true,"championship":{"championship_id":cup.id,"complete":true,"champion_id":"player"}},true)
		showcase = Team.after(showcase,result)
	_check(showcase.awards==Team.read(showcase).awards and Dictionary(showcase.awards).size()==43,"32 podiums et 11 titres")
	for key: String in Team.award_keys():
		_check(showcase.awards[key]==1 and Team.award_name(key)!="","Meilleur résultat conservé "+key)


func _exercise() -> void:
	_contracts()
	var save := root.get_node("SaveSystem") as SaveSystemService
	var key := "user://team_%d" % Time.get_ticks_usec()
	save._save_path = key+".json"
	save._temp_path = key+".tmp"
	save._backup_path = key+".bak"
	save.profile = save._default_profile()
	save.profile.settings.large_text = true
	save.profile.settings.high_contrast = true
	var scene := Node3D.new()
	root.add_child(scene)
	Ship.build(scene,0,Color.WHITE,"Hangar 08",false)
	var ship := scene.get_node("Tender") as Ship
	ship.install_team(save)
	var room := ship.get_node("Ecurie") as Ship.TeamRoom
	panel = PanelUI.new()
	root.add_child(panel)
	await process_frame
	_layout()
	_press("Hire")
	_press("Cancel")
	_check(save.profile.team.staff=={},"Annuler sans frais")
	_press("Hire")
	_press("Sign")
	_check(room.has_node("ines") and save.profile.credits==1800,"Premier poste offert et visible à bord")
	_press("Member_anya")
	_press("Hire")
	_press("Sign")
	_check(room.has_node("anya") and save.profile.credits==1020,"Deuxième poste, contrat signé")
	var arm := room._arms[1]
	var pose := arm.rotation
	room._process(0.1)
	_check(arm.rotation!=pose,"Préparation animée")
	for id: String in Team.CREW:
		_press("Member_"+id)
		await process_frame
		_layout()
	_press("Member_siva")
	_press("Hire")
	_press("Sign")
	_check(not room.has_node("siva") and save.profile.credits==480,"Troisième recrue en réserve")
	_check(not save.manage_team("assign","siva") and not save.manage_team("hire","orin"),"Capacité et budget")
	_press("Member_ines")
	_press("Rotate")
	_press("Member_siva")
	_press("Rotate")
	_check(room.has_node("siva") and not room.has_node("ines"),"Roulement au poste")
	_press("Tab3")
	_press("Mark3")
	_check((ship.get_node("Callsign") as Label3D).text=="ARC SOLAIRE","Enseigne de l’équipe")
	_press("Tab1")
	for i in 3:
		_press("Ask%d" % i)
		await process_frame
		_layout()
	_check(save.record_race_result(_race()),"Arrivée enregistrée")
	_check(save.profile.team.staff.ines.progress==0 and save.profile.team.staff.siva.progress==1,"Seuls les titulaires progressent")
	_check(save.record_race_result(_race().merged({"variant":0,"position":3},true)),"Second podium")
	_press("Tab2")
	for i in 11:
		_press("Shelf%d" % i)
		await process_frame
		_layout()
	_press("Shelf0")
	_press("Award0")
	_check(save.profile.team.display=="foundry/0" and room._appearance[3]==3,"Trophée en bronze exposé")
	_press("Tab0")
	_press("Member_anya")
	var previous := save.profile.duplicate(true)
	save._temp_path = "user://missing-team-folder/test.tmp"
	_press("Claim")
	_check(save.profile==previous,"Pas de gain si l’écriture échoue")
	save._temp_path = key+".tmp"
	_press("Claim")
	save.load_profile()
	_check(save.profile.team.staff.anya.paid and save.profile.credits==480+Team.BONUS,"Retrait et reprise")
	_check(save.profile.stats.credits_earned==0 and save.profile.season.team=="","Rotation et contrats de ligue indépendants")
	var quiet := Node3D.new()
	root.add_child(quiet)
	Ship.build(quiet,0,Color.WHITE,"Test",true)
	(quiet.get_node("Tender") as Ship).install_team(save)
	_check(not quiet.get_node("Tender/Ecurie").is_processing(),"Mouvements réduits")
	panel.free()
	scene.free()
	quiet.free()
	for file: String in [save._save_path,save._temp_path,save._backup_path]:
		if FileAccess.file_exists(file): DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("ÉCURIE • 6 contrats, 2 postes, 43 trophées, %d erreur(s)" % failures)
	quit(1 if failures else 0)
