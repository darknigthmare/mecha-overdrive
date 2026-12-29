extends RefCounted

## Private sessions share the race integrator, never the league scoring path.
const Salvage := preload("res://scripts/data/salvage.gd")
const Weekend := preload("res://scripts/data/race_weekend.gd")
const Styles := preload("res://scripts/data/workshop_style.gd")
const RIVALS := ["rook","iris","vex"]
const MACHINES := {"rook":"biped","iris":"hover","vex":"tracked"}
const NAMES := {"practice":"Essais libres","qualify":"Qualifications","duel":"Duel", "shadow":"Entraînement", "speed":"Pointe", "rematch":"Revanche", "loan":"Prêt du mécha", "sample":"Essai comparatif", "incident":"Reprise du virage", "sector":"Essai de secteur"}
const GOALS := {
	"practice":"Un tour de chauffe puis un tour lancé.",
	"qualify":"Prends ta place sur la grille en un tour lancé.",
	"duel":"Gagner un tour en face-à-face.",
	"shadow":"Finir avec 1,5 s cumulée dans son aspiration.",
	"speed":"Tenir 90 % de la vitesse de pointe pendant 1 s et finir.",
	"rematch":"Gagner deux tours sans toucher le rival.",
	"loan":"Boucler un tour avec la machine du rival.",
	"sample":"Passer la ligne de mesure. Le montage est temporaire.",
	"sector":"S’entraîner sur le secteur choisi depuis la cabine.",
	"incident":"Repasser le point du choc en solo, sans nouvel impact.",
}
const CAUSES := {
	"rail":["Glissière","Relâche le boost avant le bord et reviens vers le centre."],
	"gate":["Grille fermée","Vise entre les balises avec le boost ou laisse la corde libre."],
	"traffic":["Contact","Laisse une largeur de mécha au moment du dépassement."],
	"weapon":["Attaque","Garde un bouclier pour l’approche et évite de rester dans l’axe."],
	"hazard":["Zone dangereuse","Décale ton entrée et traverse la zone hors des marques au sol."],
}
var peak_speed := 0.0
var shoulder := 0.0
var peak_heat := 0.0
var wake := 0.0
var streak := 0.0
var best_streak := 0.0
var contact := false
var events: Array[Dictionary] = []
var disputes: Array[String] = []
var _last := -1.0

static func progress(raw: Variant) -> Dictionary:
	var source: Dictionary = raw if raw is Dictionary else {}
	var out := {}
	for id: String in RIVALS:
		var old: Dictionary = source[id] if source.get(id) is Dictionary else {}
		var cleared: Array[String] = []
		if old.get("cleared") is Array:
			for mode: String in ["duel","shadow","speed","rematch"]:
				if mode in old.cleared: cleared.append(mode)
		out[id] = {"cleared":cleared,"pending":old.get("pending") is bool and old.pending}
	return out

static func unlocked(state: Dictionary, kind: String) -> bool:
	match kind:
		"loan": return Array(state.cleared).size()>=2
		"rematch": return state.pending or "rematch" in state.cleared
	return kind in ["duel","speed","shadow"]

static func read_log(raw: Variant) -> Dictionary:
	if not raw is Dictionary: return {}
	var data: Dictionary = raw
	if not data.get("track") is String or not GameDatabase.has_track(data.track): return {}
	if not data.get("craft") is String or not GameDatabase.has_chassis(data.craft): return {}
	if not data.get("events") is Array: return {}
	for key: String in ["length","variant","elapsed"]:
		if typeof(data.get(key)) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(data[key])): return {}
	if data.length<100 or data.length>15000 or data.elapsed<=0 or data.elapsed>1801: return {}
	var hits: Array[Dictionary] = []
	for row: Variant in data.events:
		if hits.size()>=4: break
		if not row is Dictionary: continue
		var event: Dictionary = row
		if not event.get("cause") is String or not CAUSES.has(event.cause): continue
		var hit := {"cause":event.cause, "other":event.get("other","") if event.get("other") in RIVALS else ""}
		var valid := true
		for stat: String in ["at","distance","speed","heat","side","loss","lane"]:
			if typeof(event.get(stat)) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(event[stat])):
				valid = false
				break
			hit[stat] = clampf(float(event[stat]),-1.0,150000.0)
		for ratio: String in ["armor","left","right"]:
			var n: Variant = event.get(ratio,1.0 if ratio=="armor" else 0.0)
			if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(n)):
				valid = false
				break
			hit[ratio] = clampf(float(n),0,1)
		if valid and hit.at>=0 and hit.at<=data.elapsed+0.01 and hit.distance>=0: hits.append(hit)
	return {"track":data.track,"craft":data.craft,"elapsed":data.elapsed,"variant":clampi(int(data.variant),0,3),"length":data.length,"events":hits}

func impact(cause: String, driver: RacerState, at: float, other := "", side := 0.0, loss := 0.0) -> void:
	if cause=="traffic":
		contact = true
		if other in RIVALS and other not in disputes: disputes.append(other)
	if at-_last<0.7 and not events.is_empty() and events[0].cause==cause: return
	_last = at
	events.push_front({"cause":cause,"other":other,"at":at,"distance":maxf(0,driver.distance),
		"armor":driver.armor/driver.armor_max,"left":driver.drive.wear.x,"right":driver.drive.wear.y,
		"speed":driver.speed,"heat":driver.heat,"side":side,"loss":loss,"lane":driver.lane})
	if events.size()>4: events.pop_back()

func observe(driver: RacerState, dt: float) -> void:
	peak_speed = maxf(peak_speed,driver.speed)
	peak_heat = maxf(peak_heat,driver.heat)
	if absf(driver.lane)>driver.offroad_lane: shoulder += dt
	if driver.drafting: wake += dt
	streak = streak + dt if driver.speed>=driver.top_speed*0.90 else 0.0
	best_streak = maxf(best_streak,streak)

func logbook(driver: RacerState, config: Dictionary, elapsed: float, length: float) -> Dictionary:
	return {"track":config.track_id,"craft":driver.chassis_id,"variant":config.get("variant",0),"events":events.duplicate(true),"elapsed":elapsed,"length":length}

static func _driver(profile: Dictionary, outing: Dictionary) -> Dictionary:
	var id := String(profile.selected_chassis)
	var kit: Dictionary = Dictionary(Dictionary(profile.loadouts).get(id,{})).duplicate()
	var loco: String = Dictionary(profile.locomotions).get(id,LocomotionCatalog.get_default_configuration_id(id))
	var entry := {"racer_id":"player","pilot_id":"player","name":profile.pilot_name,"chassis_id":id,"loadout":kit,"locomotion_id":loco}
	if outing.kind=="sample" and outing.get("pass_b",false):
		kit[outing.slot] = outing.part
	elif outing.kind=="incident" and int(outing.get("plan",-1))>=0:
		var plans: Dictionary = Dictionary(profile.plans).get(id,{})
		var plan: Dictionary = plans.get(str(outing.plan),{})
		if not plan.is_empty():
			entry.loadout = Dictionary(plan.loadout).duplicate()
			entry.locomotion_id = plan.locomotion_id
			entry.identity = plan.style
			entry.paint = plan.paint
	elif outing.kind=="loan":
		var other := _guest(outing.rival)
		entry.merge(other,true)
		entry.racer_id = "player"
		entry.pilot_id = "player"
		entry.name = profile.pilot_name
	# Both passes use the same power budget. Never silently remove a module.
	var total := int(LocomotionCatalog.get_configuration(entry.locomotion_id).get("power_draw",0))
	for slot: String in ["core","mobility","utility"]:
		var module := GameDatabase.get_module_option(slot,String(Dictionary(entry.loadout).get(slot,"")))
		if module.is_empty() or not GameDatabase.is_module_allowed_for_division(module.id,GameDatabase.get_chassis(entry.chassis_id).division_id): return {}
		total += int(module.power_draw)
	if total > int(GameDatabase.get_performance_class("unlimited").module_power_budget): return {}
	return entry

static func _guest(id: String) -> Dictionary:
	var pilot := GameDatabase.get_pilot(id)
	var craft := String(MACHINES[id])
	var machine := GameDatabase.get_chassis(craft)
	return {"racer_id":id,"pilot_id":id,"name":pilot.name,"chassis_id":craft,
		"paint":Color(pilot.paint).to_html(false),"identity":Styles.rival(id),"loadout":machine.default_loadout,
		"locomotion_id":LocomotionCatalog.get_default_configuration_id(craft)}

static func configure(profile: Dictionary, outing: Dictionary) -> Dictionary:
	if not NAMES.has(outing.get("kind")) or not GameDatabase.has_track(outing.track): return {}
	var rivals: bool = outing.kind in ["duel","shadow","speed","rematch","loan"]
	if rivals:
		if not outing.get("rival") in RIVALS: return {}
		if not unlocked(progress(profile.get("paddock_rivals"))[outing.rival],outing.kind): return {}
	var driver := _driver(profile,outing)
	if driver.is_empty(): return {}
	var roster: Array[Dictionary] = [driver]
	if rivals and outing.kind!="loan": roster.append(_guest(outing.rival))
	var stage := outing.duplicate(true)
	var session: bool = outing.kind in ["practice","qualify"]
	if session:
		var w: Dictionary=profile.weekend
		if w.stage!=outing.kind or Weekend.VENUES[w.round]!=outing.track or Weekend.FORMATS[w.round]!=outing.variant: return {}
		if outing.kind=="qualify" and (outing.get("observe",false) or w.seal!=Weekend.seal(profile)): return {}
		for i in Weekend.FIELD.size(): roster.append({})
		Weekend.assign(w,roster)
		for i in roster.size(): roster[i].grid_slot=i
	if outing.kind in ["practice","qualify","sector","sample"]: Salvage.decorate(roster,profile)
	var segment: bool = not rivals and not session
	stage.segment = segment
	stage.caption = String(NAMES[outing.kind]) + (("   /   B" if outing.pass_b else "   /   A") if outing.kind=="sample" else "")
	return {"outing":stage,"mode":"quick","track_id":outing.track,"variant":int(outing.variant),
		"category_chassis_id":driver.chassis_id,"roster":roster,"grid_policy":"mixed","performance_class_id":"unlimited",
		"items_enabled":false,"racer_count":roster.size(),"laps":2 if session or segment or outing.kind=="rematch" else 1,
		"drive_damage":true,"difficulty":"pilot","camera_view":Dictionary(profile.settings).get("camera_view","tps"),
		"seed":int(GameDatabase.get_track(outing.track).seed),"time_limit":120.0 if segment else 300.0}

func indicator(stage: Dictionary, meters: float) -> String:
	match stage.kind:
		"practice","qualify": return "Tour chronométré"
		"shadow": return "Aspiration   %.1f / 1,5 s" % wake
		"speed": return "Pointe   %.2f / 1 s" % best_streak
		"rematch": return "Contact enregistré" if contact else "Sans contact"
	if stage.segment: return "%d m restants" % maxi(0,ceili(float(stage.end)-meters))
	return "Tour de prêt" if stage.kind=="loan" else "Face-à-face"

func outcome(driver: RacerState, stage: Dictionary, elapsed: float, position: int) -> Dictionary:
	var done: bool = not driver.dnf and (driver.distance>=float(stage.get("end",INF)) if stage.segment else driver.finished)
	var success := done
	match stage.kind:
		"duel": success = done and position==1
		"rematch": success = done and position==1 and not contact
		"speed": success = done and best_streak>=1.0
		"shadow": success = done and wake>=1.5
		"incident": success = done and events.is_empty()
	return {"elapsed":elapsed,"done":done,"success":success,"position":position,"speed":peak_speed*3.6,
		"handling":driver.handling,"shoulder":shoulder,"heat":peak_heat,"armor":driver.armor/driver.armor_max,"boost":driver.boost_energy,"wake":wake,
		"streak":best_streak,"contact":contact,"hits":events.size(),"craft":driver.chassis_id}
