extends RefCounted
## Only the racing actions are editable. The menus retain Godot's navigation,
## and Escape/Start always pause, even with an incomplete profile.
const LABELS := {
	"accelerate":"Accélérer", "brake":"Freiner / Reculer",
	"left":"Tourner à gauche", "right":"Tourner à droite",
	"drift":"Déraper", "boost":"Boost",
	"item":"Objet / Cible / Départ", "camera":"Changer de vue",
	"reset":"Replacer le mécha", "map":"Carte des Terres libres",
	"pause":"Pause", "pit":"Arrêt aux stands",
	"pod_left_thrust":"Pod • réacteur gauche", "pod_right_thrust":"Pod • réacteur droit"
}
const KEYS := {
	"accelerate":[KEY_Z,KEY_W,KEY_UP], "brake":[KEY_S,KEY_DOWN],
	"left":[KEY_Q,KEY_A,KEY_LEFT], "right":[KEY_D,KEY_RIGHT],
	"drift":[KEY_CTRL,KEY_C], "boost":[KEY_SHIFT,KEY_X],
	"item":[KEY_SPACE,KEY_E,KEY_ENTER], "camera":[KEY_V,KEY_TAB],
	"reset":[KEY_R], "map":[KEY_M], "pause":[KEY_ESCAPE], "pit":[KEY_P],
	"pod_left_thrust":[KEY_F], "pod_right_thrust":[KEY_J]
}
# Nonnegative codes are digital buttons. Negative codes store both the
# axis and its direction. Each half-axis can be assigned independently.
const PADS := {
	"accelerate":JOY_BUTTON_RIGHT_SHOULDER, "brake":JOY_BUTTON_LEFT_SHOULDER,
	"left":-1, "right":-2, "drift":JOY_BUTTON_B, "boost":JOY_BUTTON_X,
	"item":JOY_BUTTON_A, "camera":JOY_BUTTON_Y, "reset":JOY_BUTTON_LEFT_STICK,
	"map":JOY_BUTTON_BACK, "pause":JOY_BUTTON_START, "pit":JOY_BUTTON_DPAD_UP,
	"pod_left_thrust":-10, "pod_right_thrust":-12
}
const BUTTONS := ["A","B","X","Y","Select","Guide","Start","L3","R3","LB","RB","Croix haut","Croix bas","Croix gauche","Croix droite","Option","Palette 1","Palette 2","Palette 3","Palette 4","Pavé"]
const AXES := ["Stick G gauche","Stick G droite","Stick G haut","Stick G bas","Stick D gauche","Stick D droite","Stick D haut","Stick D bas","","LT","","RT"]
const KEY_NAMES := {KEY_UP:"Haut",KEY_DOWN:"Bas",KEY_LEFT:"Gauche",KEY_RIGHT:"Droite",KEY_ENTER:"Entrée",KEY_SHIFT:"Maj",KEY_SPACE:"Espace",KEY_ESCAPE:"Échap",KEY_CTRL:"Ctrl",KEY_BACKSPACE:"Retour arrière"}


static func slot(id: String, pad: bool) -> String:
	return ("pad." if pad else "key.")+id


static func codes(plan: Dictionary, id: String, pad: bool) -> Array:
	var index := slot(id,pad)
	if index in plan:
		return [int(plan[index])]
	if id in OPTIONAL:
		return [auxiliary(plan,pad)[id]]
	return [PADS[id]] if pad else KEYS[id]


static func valid(id: String, pad: bool, code: int) -> bool:
	if not pad:
		return code>0 and code<KEY_UNKNOWN and code not in [KEY_ESCAPE,KEY_META,KEY_ALT] and OS.get_keycode_string(code)!=""
	if code<0:
		return id in ["accelerate","brake","left","right","drift","boost","pod_left_thrust","pod_right_thrust"] and -code<=AXES.size() and AXES[-code-1]!=""
	return code<BUTTONS.size() and code!=JOY_BUTTON_GUIDE and (code!=JOY_BUTTON_START or id=="pause")


static func conflict(plan: Dictionary, id: String, pad: bool, code: int) -> String:
	for other: String in LABELS:
		if other in OPTIONAL and not plan.has(slot(other,pad)):
			continue
		if other!=id and code in codes(plan,other,pad):
			return other
	return ""


static func sanitize(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var out := {}
	for id: String in LABELS:
		for pad: bool in [true,false]:
			var index := slot(id,pad)
			var value: Variant = Dictionary(raw).get(index)
			if not (value is int or value is float) or not is_finite(value) or value!=int(value) or not valid(id,pad,int(value)):
				continue
			out[index] = int(value)
	# If corruption would disable another action, restore just that device.
	for pad: bool in [true,false]:
		for id: String in LABELS:
			var key := slot(id,pad)
			if out.has(key) and conflict(out,id,pad,out[key])!="":
				reset(out,pad)
				break
	return out


static func reset(plan: Dictionary, pad: bool) -> void:
	for id: String in LABELS:
		plan.erase(slot(id,pad))


static func title(code: int, pad: bool) -> String:
	if pad:
		return AXES[-code-1] if code<0 else BUTTONS[code]
	return KEY_NAMES.get(code,OS.get_keycode_string(code))


static func label(plan: Dictionary, id: String, pad: bool, full := false) -> String:
	var words := PackedStringArray()
	for code: int in codes(plan,id,pad):
		var name := title(code,pad)
		if name not in words:
			words.append(name)
		if not full:
			break
	if full and id=="pause" and ("Start" if pad else "Échap") not in words:
		words.append("Start" if pad else "Échap")
	return "  /  ".join(words)


static func prompt(plan: Dictionary, id: String) -> String:
	return label(plan,id,false)+" / "+label(plan,id,true)


# Extra controls introduced after 2.18 follow old custom profiles. A key
# deliberately assigned by the pilot always outranks an automatic choice.
const POD_ACTIONS := ["pod_left_thrust","pod_right_thrust"]
const OPTIONAL := ["pit","pod_left_thrust","pod_right_thrust"]


static func auxiliary(plan: Dictionary, pad: bool) -> Dictionary:
	var reserved := {}
	for id: String in LABELS:
		var key := slot(id,pad)
		if key in plan:
			reserved[plan[key]] = true
		elif id not in OPTIONAL:
			for value: int in ([PADS[id]] if pad else KEYS[id]):
				reserved[value] = true
	var result := {}
	for id: String in OPTIONAL:
		var code: int = int(plan.get(slot(id,pad),PADS[id] if pad else KEYS[id][0]))
		if slot(id,pad) in plan or not reserved.has(code):
			result[id] = code
			reserved[code] = true
	# Keep free defaults before looking for substitutes. There are 18
	# digital choices for 14 actions, even if all the analog axes are in use.
	var reserve := [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN,
		JOY_BUTTON_RIGHT_STICK,JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_LEFT_STICK,
		JOY_BUTTON_X,JOY_BUTTON_Y,JOY_BUTTON_A,JOY_BUTTON_B,JOY_BUTTON_BACK,JOY_BUTTON_MISC1,
		JOY_BUTTON_PADDLE1,JOY_BUTTON_PADDLE2,JOY_BUTTON_PADDLE3,JOY_BUTTON_PADDLE4] if pad else [
		KEY_G,KEY_K,KEY_H,KEY_L,KEY_T,KEY_U,KEY_B,KEY_N,KEY_Y,KEY_I,KEY_O,KEY_V,KEY_R,KEY_F,KEY_J,
		KEY_P,KEY_M,KEY_1,KEY_2,KEY_3,KEY_4]
	for id: String in OPTIONAL:
		if result.has(id): continue
		for candidate: int in reserve:
			if not reserved.has(candidate):
				result[id] = candidate
				reserved[candidate] = true
				break
	return result


static func pod_pair(plan: Dictionary, pad: bool) -> Array:
	var codes_by_id := auxiliary(plan,pad)
	return [codes_by_id.pod_left_thrust,codes_by_id.pod_right_thrust]


static func install(plan: Dictionary) -> void:
	for id: String in LABELS:
		var action := StringName(id if id in POD_ACTIONS else "race_"+id)
		if InputMap.has_action(action):
			Input.action_release(action)
			InputMap.action_erase_events(action)
		else:
			InputMap.add_action(action,0.18)
		for pad: bool in [false,true]:
			var list := codes(plan,id,pad).duplicate()
			if id=="pause":
				var fallback: int = JOY_BUTTON_START if pad else KEY_ESCAPE
				if fallback not in list:
					list.append(fallback)
			for code: int in list:
				var event: InputEvent
				if not pad:
					var keyboard := InputEventKey.new()
					keyboard.keycode = code
					event = keyboard
				elif code<0:
					var motion := InputEventJoypadMotion.new()
					motion.axis = (-code-1)>>1
					motion.axis_value = -1.0 if (-code)%2 else 1.0
					event = motion
				else:
					var button := InputEventJoypadButton.new()
					button.button_index = code
					event = button
				event.device = -1
				InputMap.action_add_event(action,event)
