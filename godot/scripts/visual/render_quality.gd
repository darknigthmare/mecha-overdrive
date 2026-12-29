extends RefCounted

## Only the 3D buffer and scenery change. Canvas layers, input coordinates and the
## player's shadow / motion preferences stay independent of the frame budget.
const FIXED := {"eco": 0, "balanced": 1, "ultra": 2}
const SCALES := [0.70, 0.85, 1.0]
const WINDOW := 0.5
const SLOW_WINDOWS := 4
const FAST_WINDOWS := 12

var _viewport: Viewport
var _mode := ""
var _tier := 1
var _elapsed := 0.0
var _frames := 0
var _slow := 0
var _fast := 0


func _init(viewport: Viewport) -> void:
	_viewport = viewport


static func valid(value: Variant) -> bool:
	return value is String and (value == "auto" or FIXED.has(value))


func configure(profile: Dictionary) -> void:
	var settings: Dictionary = profile.get("settings", {})
	var setting: Variant = settings.get("render_quality", "auto")
	var mode: String = setting if valid(setting) else "auto"
	if _mode == mode:
		return
	_mode = mode
	_levels.clear()
	clear_report()
	var initial := 1 if OS.has_feature("web") or OS.has_feature("mobile") else 2
	_apply(FIXED.get(mode, initial))


func _apply(tier: int) -> void:
	_tier = tier
	_viewport.scaling_3d_scale = SCALES[tier]
	_viewport.set_meta(&"weather_quality", tier)
	_reset_samples()


func _reset_samples() -> void:
	_elapsed = 0.0
	_frames = 0
	_slow = 0
	_fast = 0


func advance(delta: float, racing: bool) -> void:
	if _mode != "auto":
		return
	# Do not blend the cost of loading, pausing or returning from another
	# browser tab into a race. Keep the last useful tier between rounds.
	if not racing or not is_finite(delta) or delta <= 0.0 or delta > 0.5:
		_reset_samples()
		return
	_elapsed += minf(delta, 0.1)
	_frames += 1
	if _elapsed < WINDOW:
		return
	var fps := _frames / _elapsed
	_elapsed = 0.0
	_frames = 0
	# A slow frame cannot change the tier. Recover more cautiously than we
	# step down, with a neutral band that breaks both streaks.
	_slow = _slow + 1 if fps < 36.0 and _tier > 0 else 0
	_fast = _fast + 1 if fps > 52.0 and _tier < 2 else 0
	if _slow >= SLOW_WINDOWS:
		_apply(_tier - 1)
	elif _fast >= FAST_WINDOWS:
		_apply(_tier + 1)


# Record samples separately. A slow night market cannot permanently change
# the first frame of the next trial. Only controlled, interactive frames count.
const CONTEXTS := ["garage", "walk", "urban", "league", "frontier", "inspection"]
const HISTORY := 240
var context := ""
var _levels := {}
var _timings := {}
var _indices := {}
var _seen_tiers := {}
var _settle := 0.0

func sample(delta: float, activity: String) -> void:
	if activity != context:
		if context != "": _levels[context] = _tier
		context = activity if activity in CONTEXTS else ""
		if context != "" and _mode == "auto":
			var initial := 1 if OS.has_feature("web") or OS.has_feature("mobile") else 2
			_apply(int(_levels.get(context,initial)))
		_reset_samples()
		_settle = 0.45
	if context == "" or not is_finite(delta) or delta <= 0 or delta > 0.5:
		_reset_samples()
		return
	if _settle > 0:
		_settle -= minf(delta,0.1)
		return
	if not _timings.has(context):
		_timings[context] = []
		_seen_tiers[context] = []
	var levels: Array = _seen_tiers[context]
	var list: Array = _timings[context]
	var index := int(_indices.get(context,0))
	if list.size() < HISTORY:
		list.append(delta * 1000)
		levels.append(_tier)
	else:
		list[index] = delta * 1000
		levels[index] = _tier
	_indices[context] = (index + 1) % HISTORY
	advance(delta,true)


func stats(activity: String) -> Dictionary:
	var source: Array = _timings.get(activity,[])
	var times: Array = source.duplicate()
	if times.is_empty(): return {}
	times.sort()
	return {"frames": times.size(), "median_ms": (float(times[(times.size()-1)/2])+float(times[times.size()/2]))*0.5,
		"p95_ms": times[ceili(0.95 * times.size()) - 1]}

# Reports are snapshots. Never sort the live ring or reset adaptive tiers
# when the player clears measurement history.
func clear_report() -> void:
	_timings.clear()
	_indices.clear()
	_seen_tiers.clear()

func report(activity: String) -> Dictionary:
	var summary := stats(activity)
	if summary.is_empty(): return {}
	var ordered: Array = _timings[activity]
	var start := int(_indices[activity]) if ordered.size()==HISTORY else 0
	var trace := PackedFloat32Array()
	var levels: Array = _seen_tiers[activity]
	var total := 0.0
	var missed := 0
	for k in ordered.size():
		var idx := (k+start)%ordered.size()
		trace.append(ordered[idx])
		total += float(ordered[idx])
		if float(ordered[idx])>33.34: missed+=1
	summary["trace"] = trace
	summary["over_33"] = missed
	summary["fps"] = float(ordered.size())*1000.0/total
	summary["low"] = levels.min()
	summary["high"] = levels.max()
	return summary
