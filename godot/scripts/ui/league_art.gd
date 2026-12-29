extends RefCounted
## Stable IDs keep artwork independent of the order of the race catalogue.
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const Licence := preload("res://scripts/ui/pilot_licence.gd")
const ROOT := "res://assets/textures/openai/"
const TRACKS := ["foundry", "dunes", "glacier", "orbital", "canopy", "tempest", "abyss", "caldera"]
const PILOTS := ["vex", "k17", "rook", "nyx", "tao", "sable", "brakk", "iris", "echo"]
const ITEMS := ["ion", "emp", "shield", "overdrive", "mine", "repair", "shockwave", "rail"]
# These two sheets have asymmetric studio compositions. Regions are measured
# individually to leave every craft in frame and avoid adjacent silhouettes.
const CRAFT := {
	"biped": Rect2(20, 2, 800, 493),
	"tripod": Rect2(836, 2, 830, 493),
	"quadruped": Rect2(0, 504, 556, 411),
	"hexapod": Rect2(562, 504, 491, 411),
	"octopod": Rect2(1060, 504, 612, 411),
	"tracked": Rect2(16, 4, 946, 461),
	"monowheel": Rect2(972, 4, 680, 461),
	"orb": Rect2(12, 481, 409, 420),
	"hover": Rect2(427, 481, 702, 296),
	"centurion": Rect2(1122, 576, 549, 303),
}

static func _slice(sheet: String, area: Rect2) -> AtlasTexture:
	var part := AtlasTexture.new()
	part.atlas = load(ROOT + sheet + ".png") as Texture2D
	part.region = area
	part.filter_clip = true
	return part

static func transmission(zone: String,index: int) -> AtlasTexture:
	if not zone in Atlas.WORLDS or index<0 or index>=6:
		return null
	var sheet := zone.left(2)+"_log"
	# Six 1254 px atlases. Inset the region for mip-safe edges.
	return _slice(sheet,Rect2((index%2)*627+6,floori(index/2.0)*418+6,615,406))


static func species(zone: String) -> AtlasTexture:
	var i:=Atlas.WORLDS.keys().find(zone)
	return _slice("wildlife",Rect2((i%2)*627+4,floori(i/2.0)*418+4,619,410)) if i>=0 else null


static func chapter(zone: String) -> AtlasTexture:
	var index := Atlas.WORLDS.keys().find(zone)
	return _slice("twelve",Rect2((index%2)*627+6,floori(index/2.0)*418+6,615,406)) if index>=0 else null


static func freighter(zone: String) -> AtlasTexture:
	var index := Atlas.WORLDS.keys().find(zone)
	return _slice("freight",Rect2((index%2)*627+6,floori(index/2.0)*418+6,615,406)) if index>=0 else null


static func credential(i: int) -> AtlasTexture:
	var tile := AtlasTexture.new()
	tile.atlas = Licence.atlas(i)
	tile.region = Licence.region(i)
	tile.filter_clip = true
	return tile


static func picture(section: StringName, id: String) -> Texture2D:
	match section:
		&"tracks":
			if id in Atlas.ROUTES:
				return load(ROOT + Atlas.ROUTES[id][0] + ".png") as Texture2D
			var i := TRACKS.find(id)
			if i >= 0:
				return _slice("worlds_inner" if i < 4 else "worlds_outer", Rect2((i % 2) * 836 + 3, 473 if i % 4 >= 2 else 3, 830, 464))
		&"items":
			var i := ITEMS.find(id)
			if i >= 0:
				return _slice("powerups", Rect2(roundi((i % 4) * 443.5), 444 if i >= 4 else 0, 443, 443))
		&"pilots":
			if Licence.Workshop.SEATS.has(id):
				return credential(Licence.Workshop.SEATS[id])
			var i := PILOTS.find(id)
			if i >= 0:
				return _slice("rivals", Rect2((i % 3) * 418 + 3, floori(i / 3.0) * 418 + 3, 412, 412))
		&"chassis":
			if id in CRAFT:
				return _slice("gliders" if id in ["tracked", "monowheel", "orb", "hover", "centurion"] else "walkers", CRAFT[id])
	return null
