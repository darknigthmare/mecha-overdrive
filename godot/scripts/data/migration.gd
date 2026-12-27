extends RefCounted
## One observation site per biome. A photographer can always get all
## three marks there, without waiting for the global weather to change.
const Atlas := preload("res://scripts/data/frontier_atlas.gd")
const SITES := {
	"kharis": [4,"Raie du zénith","sunset","Au couchant, les lames du Four solaire renvoient un dernier rayon sur son dos. Les pilotes de Kharis disent qu’elle transporte le soleil jusqu’à la nuit."],
	"nacre": [5,"Méduse des embruns","day","Au large de la jetée, un vieux canot règle ses voiles sur la pulsation des méduses. Elles sentent la prochaine marée bien avant les instruments du port."],
	"vesper": [0,"Sterne de givre","night","Pour traverser la nuit, les trains emportent une plume blanche dans la cabine de tête. Les premières cartes du glacier ont suivi le vol de ces oiseaux."],
	"silex": [5,"Millefeu","front","Les anneaux orange annoncent une coulée. Les familles du quai comptent les éclats pour savoir si leurs proches pourront rentrer avant la fermeture du col."],
	"oree": [5,"Atlas des lanternes","sunset","Les enfants d’Orée déposent du nectar dans les gondoles vides. À la fin du service, les papillons ramènent sur leurs ailes le pollen de la forêt haute."],
	"ione": [2,"Voile d’orage","front","Sous l’orage, ses quatre filaments dessinent des boucles d’un bleu vif. Les anciens chronométreurs y lisaient les signaux des concurrents perdus sur le lac."],
}
const ADVICE := {"sunset":"Couchant","day":"Jour","night":"Nuit","front":"Tempête"}
const DISTANCE := 105.0
const WIDTH := 320
const HEIGHT := 180
const SIZE := WIDTH*HEIGHT*3
const DYE := "#F784AF"
const IRIS := "#7FB9FA"


static func goal(zone: String) -> Vector2:
	return Atlas.WORLDS[zone].sites[SITES[zone][0]][0]


static func rating(zone: String, phase: String, weather: String) -> bool:
	var needed: String = SITES[zone][2]
	return weather=="front" if needed=="front" else phase==needed


static func title(zone: String) -> String:
	return String(Atlas.WORLDS[zone].sites[SITES[zone][0]][1])


static func tally(album: Dictionary) -> int:
	var total:=0
	for k: String in album:
		total+=int(album[k].stars)
	return total


static func sanitise(raw: Variant) -> Dictionary:
	var album:={}
	if not raw is Dictionary: return album
	var pages:Dictionary=raw
	for zone: String in SITES:
		if not pages.get(zone) is Dictionary: continue
		var cell:Dictionary=pages[zone]
		var rank:Variant=cell.get("stars")
		if not ((rank is int or rank is float) and rank>=1 and rank<=3 and float(rank)==floorf(float(rank))): continue
		if not cell.get("shot") is String: continue
		var shot:String=cell.shot
		if shot.length()!=WIDTH*HEIGHT*4 or Marshalls.base64_to_raw(shot).size()!=SIZE: continue
		album[zone]={"stars":int(rank),"shot":shot}
	return album


static func frame(size: Vector2) -> Rect2i:
	var w:=mini(floori(size.x),floori(size.y*16.0/9.0))
	var h:=floori(w*9.0/16.0)
	return Rect2i(floori((size.x-w)*0.5),floori((size.y-h)*0.5),w,h)


static func preview(image: Image) -> String:
	if image==null or image.is_empty() or image.get_width()<16 or image.get_height()<9: return ""
	var thumb:=image.get_region(frame(image.get_size()))
	thumb.convert(Image.FORMAT_RGB8)
	thumb.resize(WIDTH,HEIGHT,Image.INTERPOLATE_LANCZOS)
	return Marshalls.raw_to_base64(thumb.get_data())


static func picture(encoded: String) -> ImageTexture:
	# Fixed-size RGB is small enough for a six-page notebook and avoids
	# any image parser or unbounded allocation on a modified save.
	if encoded.length()!=WIDTH*HEIGHT*4: return null
	var bytes:=Marshalls.base64_to_raw(encoded)
	if bytes.size()!=SIZE: return null
	return ImageTexture.create_from_image(Image.create_from_data(WIDTH,HEIGHT,false,Image.FORMAT_RGB8,bytes))
