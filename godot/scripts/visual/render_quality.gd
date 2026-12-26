extends RefCounted

## Only the 3D buffer changes. Canvas layers, input coordinates and the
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
