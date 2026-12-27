extends RefCounted
## Pre-race quotations. Race length uses a fixed benchmark, never the player's clock.
## Regenerate from tests/trial_pace_test, category_pack_test --season and frontier_pack_test.
## Each row follows CRAFT. Trial targets blend 1/3 paced + 2/3 boosted stock at 120 Hz.
const CRAFT := ["biped", "tripod", "quadruped", "hexapod", "octopod", "hover", "tracked", "monowheel", "orb", "centurion"]
const PRIZES := [950, 720, 560, 430, 340, 270, 210, 160]
const TRIAL := {
	"foundry": [45.75, 49.25, 36, 44.75, 52, 31.25, 33.75, 31.25, 37.75, 34.25],
	"dunes": [59.75, 64.75, 47.25, 60.5, 68.5, 40.5, 44.25, 42, 49.5, 44.75],
	"glacier": [54.75, 59, 43.25, 53.75, 62.25, 37.5, 40.25, 37.5, 45.75, 41.25],
	"orbital": [60.25, 65, 47.5, 59.25, 68.75, 40.75, 44.5, 41, 49.75, 45],
	"canopy": [57.25, 61.75, 45.25, 56.25, 65.25, 39, 42.25, 39.25, 47.5, 42.75],
	"tempest": [61.25, 66.75, 49, 61, 70.25, 42, 45.5, 42.75, 51.5, 46.25],
	"abyss": [59, 63.75, 46.75, 58, 67, 40.25, 43.5, 40.5, 49, 44.25],
	"caldera": [66.25, 71.5, 52.5, 65.25, 75, 45.25, 48.75, 45.5, 55, 49.5],
}
# Extra time for the standing start, once per event (not per lap).
const START := {
	"foundry": [1.54, 1.3, 0.83, 0.99, 1.27, 1.35, 1.22, 1.1, 1.18, 1.22],
	"dunes": [1.28, 1.08, 0.58, 0.99, 1.04, 1.15, 1.05, 1.1, 0.93, 1.02],
	"glacier": [1.58, 1.32, 0.84, 1.21, 1.3, 1.41, 1.1, 0.88, 1.19, 1.24],
	"orbital": [1.82, 1.57, 1.13, 1.26, 1.55, 1.61, 1.41, 1.38, 1.44, 1.42],
	"canopy": [2.07, 1.8, 1.32, 1.48, 1.77, 1.81, 1.6, 1.56, 1.66, 1.62],
	"tempest": [1.8, 1.53, 1.04, 1, 1.5, 1.58, 1.42, 1.13, 1.2, 1.42],
	"abyss": [1.53, 1.3, 0.82, 0.99, 1.27, 1.35, 1.22, 1.1, 1.17, 1.22],
	"caldera": [1.55, 1.34, 0.83, 1, 1.3, 1.32, 1.22, 1.08, 1.18, 1.21],
}
# Mean duration of eight pilots in the same category, rounded to the second.
const PACK := {
	"foundry": [50, 54, 42, 51, 54, 37, 37, 40, 41, 40],
	"tempest": [78, 76, 59, 73, 78, 52, 55, 53, 65, 56],
	"dunes": [68, 63, 58, 60, 71, 51, 47, 52, 56, 48],
	"abyss": [63, 69, 58, 59, 73, 51, 46, 52, 52, 52],
	"glacier": [70, 68, 54, 64, 65, 51, 50, 49, 58, 50],
	"caldera": [79, 73, 70, 75, 75, 62, 59, 57, 66, 56],
	"orbital": [63, 69, 58, 59, 71, 48, 48, 52, 53, 53],
	"canopy": [68, 63, 60, 64, 65, 51, 47, 53, 57, 48],
	"kh_solar": [80, 80, 69, 75, 82, 60, 61, 63, 67, 61],
	"kh_vein": [107, 106, 92, 100, 109, 81, 81, 83, 90, 81],
	"kh_forge": [104, 104, 90, 98, 106, 79, 79, 81, 87, 79],
	"kh_crown": [156, 155, 135, 147, 159, 119, 119, 122, 132, 119],
	"na_rise": [79, 78, 68, 74, 80, 59, 60, 61, 66, 60],
	"na_isles": [107, 107, 93, 100, 109, 81, 82, 84, 90, 82],
	"na_surge": [142, 142, 123, 134, 145, 109, 109, 111, 120, 109],
	"na_reef": [194, 193, 167, 182, 198, 147, 148, 151, 163, 148],
	"ve_night": [83, 82, 71, 78, 84, 63, 64, 64, 70, 63],
	"ve_fault": [100, 100, 87, 95, 103, 77, 77, 78, 85, 77],
	"ve_halo": [130, 129, 112, 122, 133, 99, 101, 101, 109, 100],
	"ve_convoy": [165, 165, 143, 156, 169, 126, 128, 128, 139, 127],
	"si_port": [88, 87, 76, 82, 89, 67, 67, 69, 74, 67],
	"si_glass": [110, 109, 95, 103, 112, 83, 84, 86, 92, 84],
	"si_vault": [138, 137, 119, 129, 141, 105, 107, 108, 116, 105],
	"si_ember": [190, 190, 165, 178, 194, 145, 146, 150, 161, 146],
	"kh_rush": [59, 58, 51, 56, 60, 45, 46, 46, 50, 45],
	"na_rush": [66, 65, 57, 61, 67, 50, 51, 51, 55, 50],
	"ve_rush": [61, 60, 52, 57, 62, 47, 48, 47, 52, 47],
	"si_rush": [49, 49, 43, 47, 50, 38, 39, 39, 42, 38],
}


static func _reference(id: String, craft: String, laps: int, trial: bool) -> float:
	var i := maxi(CRAFT.find(craft), 0)
	if not PACK.has(id):
		return 60.0
	if not TRIAL.has(id):
		return float(PACK[id][i])
	var total := float(TRIAL[id][i] if trial else PACK[id][i])
	var penalty := float(START[id][i])
	return snappedf((total - penalty) * clampi(laps, 1, 9) / 3.0 + penalty, 0.25)


static func target(id: String, craft: String, laps: int = 3) -> float:
	return _reference(id, craft, laps, true)


static func quote(id: String, craft: String, laps: int, mode: String, difficulty: String, rank: int = 1) -> Dictionary:
	var trial := mode == "time_trial"
	var duration := _reference(id, craft, laps, trial)
	var factor := duration / 60.0
	if trial:
		var finish := roundi(700 * factor)
		return {"base":finish, "bonus":roundi(950 * factor) - finish, "target":duration}
	var prize := int(PRIZES[clampi(rank - 1, 0, PRIZES.size() - 1)])
	if mode == "grand_prix":
		prize += 180
	var grade := float(GameDatabase.get_difficulty(difficulty).get("reward", 1.0))
	return {"base":roundi(prize * grade * factor), "bonus":0, "target":0.0}
