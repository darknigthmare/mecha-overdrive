extends RefCounted

## Flight hardware belongs to this pilot and this run. No workshop mutation.
const GATES_PER_LAP := 3
var thrust := 1.0
var boost_heat := 1.0
var boost_cost := 1.0
var cooling := 1.0
var impact := 1.0
var wake := 1.0
var repair_delay := 0.90
var coasting := 0.0
var hits := 0
var gates := 0
var total_gates := 0
var seconds := 0.0
var bonus := 0.0
var bonus_notice := 0.0
var _length := 0.0


func _init(spec: Dictionary, length: float, top_speed: float, laps: int) -> void:
	var parts: Array = spec.get("parts", [])
	if "ram" in parts:
		thrust = 1.15
		boost_heat = 1.2
	if "fins" in parts:
		cooling = 1.4
	if "coil" in parts:
		boost_cost = 0.75
	if "guard" in parts:
		impact = 0.65
	if "wake" in parts:
		wake = 1.6
	if "bleed" in parts:
		repair_delay = 0.45
	if spec.get("objective") == "relay":
		_length = length
		total_gates = laps * GATES_PER_LAP
		# Same relative pace for a heavy walker and a twin-engine pod.
		bonus = snappedf(length / (GATES_PER_LAP * top_speed * 0.73), 0.1)
		seconds = bonus + 3.5


func next_gate() -> float:
	return _length * (gates + 1) / GATES_PER_LAP


func on_time(dt: float, distance: float) -> bool:
	seconds = maxf(0.0, seconds - dt)
	bonus_notice = maxf(0.0, bonus_notice - dt)
	if seconds <= 0.0:
		return false
	# Progress is monotonic even if the driver resets across a gate.
	if gates < total_gates and distance >= next_gate():
		gates += 1
		if gates < total_gates:
			seconds += bonus
			bonus_notice = 1.0
	return true


func telemetry(distance: float) -> Dictionary:
	var data := {"convoy_hits": hits, "convoy_repair": coasting / repair_delay}
	if total_gates > 0:
		data["convoy_left"] = seconds
		data["convoy_gate"] = mini(gates + 1, total_gates)
		data["convoy_total"] = total_gates
		data["convoy_metres"] = ceili(maxf(0.0, next_gate() - distance)) if gates < total_gates else 0
		data["convoy_bonus"] = bonus if bonus_notice > 0.0 else 0.0
	return data
