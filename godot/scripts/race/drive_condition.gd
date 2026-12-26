extends RefCounted

## Race and workshop share one deterministic model. Local X is the left unit,
## Y the right one. An impact on the centre splits its energy between both.
var wear := Vector2.ZERO
var thermal := Vector2.ZERO
var peak_loss := Vector2.ZERO
var repairs := 0
var power := Vector2.ONE
var confirmation := 0.0


static func allowed(mode: String) -> bool:
	return mode in ["quick", "elimination"]


static func output(damage: Vector2, temperature: Vector2) -> Vector2:
	var hot := ((temperature - Vector2.ONE * 0.8) * 5.0).clamp(Vector2.ZERO, Vector2.ONE)
	return (Vector2.ONE - damage * 0.62 - hot * 0.18).clamp(Vector2.ONE * 0.20, Vector2.ONE)


func strike(severity: float, hit_side: float) -> void:
	var pulse := clampf(severity, 0.0, 1.0)
	if pulse > 0.0:
		confirmation = 0.0
	var distribution := Vector2(0.5, 0.5)
	if not is_zero_approx(hit_side):
		distribution = Vector2(1.0, 0.0) if hit_side < 0.0 else Vector2(0.0, 1.0)
	wear = (wear + distribution * pulse).min(Vector2.ONE)
	thermal = (thermal + distribution * pulse * 0.56).min(Vector2.ONE)
	_refresh()


func advance(dt: float, throttle: float, brake: float, steer: float, boosting: bool, speed: float) -> void:
	# Cooling is strongest when coasting. Boost keeps both drives under load
	# even after the accelerator has been released. No permanent lockout.
	var demand := 1.0 if boosting else clampf(throttle * (1.0 - brake), 0.0, 1.0)
	confirmation = maxf(0.0, confirmation - dt)
	var load_pair := Vector2(1.0 + steer * 0.25, 1.0 - steer * 0.25) * demand
	var cooling := 0.62 + 0.22 * clampf(speed, 0.0, 1.0) + brake * 0.45
	var boost_heat := 0.31 if boosting else 0.0
	for i in 2:
		var target := load_pair[i] * (0.32 + wear[i] * 1.20 + boost_heat)
		var rate := (1.08 if target > thermal[i] else cooling + (1.0 - demand) * 1.35)
		thermal[i] = clampf(lerpf(thermal[i], target, 1.0 - exp(-dt * rate)), 0.0, 1.0)
		var recovery := (0.085 + 0.33 * (1.0 - demand) + 0.10 * brake) * (1.0 - thermal[i] * 0.32)
		wear[i] = maxf(0.0, wear[i] - dt * recovery)
	_refresh()


func _refresh() -> void:
	power = output(wear, thermal)
	peak_loss = peak_loss.max(Vector2.ONE - power)


func repair() -> void:
	if wear != Vector2.ZERO or maxf(thermal.x, thermal.y) > 0.80:
		repairs += 1
		confirmation = 1.4
	wear = Vector2.ZERO
	thermal = Vector2.ZERO
	power = Vector2.ONE
