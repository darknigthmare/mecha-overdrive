extends RefCounted

## In-race channel. Messages age on the race clock so pausing also pauses captions.
const Team := preload("res://scripts/data/dock_team.gd")
var enabled := true
var _roster: Dictionary = {}
var _line := ""
var _priority := 0
var _until := 0.0
var _due := 0.0
var _previous_rank := 0
var _previous_hull := 1.0
var _next := {}
var _speaker := "Noor"
var spoken := ""
var _last_lap := 0

func configure(profile: Dictionary) -> void:
	enabled = Dictionary(profile.get("settings",{})).get("engineer",true)
	var squad:=Team.read(profile.get("team"))
	for id: String in squad.active:
		_roster[id] = int(squad.staff[id].progress) + 1

func active(id: String) -> bool:
	return id in _roster

func _offer(time: float, key: String, gap: float, priority: int, expert: String, words: String) -> bool:
	if time<_next.get(key,0.0) or (time<_due and priority<=_priority): return false
	_speaker=String(Team.CREW[expert].name).get_slice(" ",0) if active(expert) else "Noor"
	_next[key]=time+gap
	_priority=priority
	spoken=words
	_line="%s   /   %s"%[_speaker.to_upper(),words]
	_until=time+3.45
	_due=time+4.7
	return true

func update(state: Dictionary, grid: Array, length: float, pits: bool, advice: String, turn: float) -> String:
	spoken=""
	if not enabled or length<=0.0: return ""
	var t:=float(state.elapsed)
	var rank:=int(state.position)
	var offset:=fposmod(float(state.distance),length)
	var hull:=float(state.armor_ratio)
	var drop:=_previous_hull-hull
	var wear: Vector2=state.drive_wear
	var last:=int(state.lap)>=int(state.total_laps)
	var approach:=length-offset < clampf(float(state.speed)*4.0/3.6,95.0,360.0)
	var can_stop:=pits and not last
	var hot:=float(state.heat)
	var bad:=maxf(wear.x,wear.y)
	var need:=hull<0.44 or bad>0.22 or hot>0.90
	if t>=3.0:
		if drop>0.10 or hull<0.22:
			_offer(t,"shell",12,5,"lenn","Blindage à %d %%. %s"%[roundi(hull*100), "Révision intégrale conseillée." if can_stop else "Évite le contact."] if active("lenn") else "Gros dégâts. Protège tes flancs.")
		if need and can_stop and approach:
			var service:="révision intégrale" if hull<0.44 or (bad>0.22 and hot>0.90) else "propulseurs" if bad>0.22 else "refroidissement"
			_offer(t,"pit",12,4,"anya","Stands dans %d m. Service %s."%[ceili(length-offset+7),service] if active("anya") else "Pense aux stands avant la ligne.")
		if not advice.is_empty():
			_offer(t,"change",7,4,"zay",advice)
		if bad>0.18:
			var side:="gauche" if wear.x>wear.y else "droit"
			_offer(t,"motor",13,3,"orin","Moteur %s usé à %d %%. Corrige la dérive."%[side,roundi(bad*100)] if active("orin") else "Transmission endommagée. Cherche une clé verte.")
		if hot>0.90-0.045*int(_roster.get("ines",0)):
			_offer(t,"heat",10,3,"ines","Réacteur à %d %%. Coupe la poussée."%roundi(hot*100) if active("ines") else "Température haute. Relâche le boost.")
		if rank>0 and _previous_rank>rank:
			_offer(t,"pass",5,2,"anya","Tu prends la tête. Ferme l’intérieur." if rank==1 else "Bien joué. Tu passes en position %d."%rank)
		if _previous_rank>0 and rank>_previous_rank:
			_offer(t,"passed",7,2,"anya","Position %d. Reprends son aspiration."%rank)
		if last and int(state.lap)>_last_lap and int(state.total_laps)>1:
			_offer(t,"final",60,2,"anya","Dernier tour. Garde une poussée pour la ligne.")
		if t>=_due and absf(turn)>0.42 and state.speed>126.0:
			_offer(t,"turn",14,1,"zay","Virage serré. Freine avant d’engager la machine.")
		if t>=_due and grid.size()>1:
			_gap(t,state,grid)
		if t>=_due: _offer(t,"open",9999,1,"","Liaison établie. On suit ta télémétrie.")
	_previous_hull=hull
	_previous_rank=rank
	_last_lap=int(state.lap)
	return _line if t<_until else ""

func _gap(t: float,state: Dictionary,grid: Array) -> void:
	var nearest:=INF
	var pilot:=""
	var behind:=false
	for entry: Dictionary in grid:
		if entry.get("racer_id")=="player" or entry.get("dnf",false) or entry.get("eliminated",false) or entry.get("finished",false): continue
		var distance:=float(entry.distance)-float(state.distance)
		if absf(distance)<absf(nearest):
			nearest=distance
			behind=distance<0.0
			pilot=String(entry.get("display_name","Rival")).get_slice(" ",0)
	if not is_finite(nearest):return
	var gap:=absf(nearest)
	var dir:="derrière" if behind else "devant"
	var words:="%s à environ %d m %s."%[pilot,roundi(gap/5.0)*5,dir]
	if gap<3.0: words="%s à ta hauteur. Laisse de la place."%pilot
	elif active("siva"):
		var precision:="%.1f"%gap if _roster.siva>1 else str(roundi(gap))
		words="%s à %s m %s."%[pilot,precision,dir]
		if state.drafting and not behind: words+=" Tu as l’aspiration."
	_offer(t,"gap",12.0-int(_roster.get("siva",0)),1,"siva",words)
