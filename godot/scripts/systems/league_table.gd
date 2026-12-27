extends RefCounted
## Championship and expedition share one countback. Each pilot keeps at
## most eight finishing places. Zero means unavailable in an older save.
const RETIRED := 9
const RULE := "À égalité    /    victoires, puis places de 2e, 3e… et dernière manche décisive."
const POINTS := "15   12   10   8   6   5   4   3      /      Abandon   0"


static func history(raw: Variant, rounds: int) -> Array[int]:
	var result: Array[int] = []
	for i in clampi(rounds,0,8):
		var place: Variant = raw[i] if raw is Array and i < (raw as Array).size() else 0
		result.append(int(place) if (place is int or place is float) and place>=1 and place<=RETIRED and int(place)==place else 0)
	return result


static func score(entrants: Array, ranked: Array, rounds: int, retired: bool) -> int:
	var rows := {}
	for entry: Dictionary in entrants:
		rows[entry.id] = entry
		var results := history(entry.get("finishes"),rounds)
		results.append(RETIRED)
		entry["finishes"] = results
	var rank := 0
	var award := 0
	for row: Dictionary in ranked:
		var id := String(row.get("racer_id",""))
		if id not in rows or row.get("dnf",false) or row.get("eliminated",false) or (id=="player" and retired):
			continue
		var entry: Dictionary = rows[id]
		rows.erase(id)
		var points := GameDatabase.CHAMPIONSHIP_POINTS[rank]
		rank += 1
		entry.finishes[-1] = rank
		entry["points"] = maxi(int(entry.get("points",0)),0)+points
		if id == "player":
			award = points
	return award


static func precedes(a: Dictionary, b: Dictionary) -> bool:
	var a_pts := int(a.get("points",0))
	var b_pts := int(b.get("points",0))
	if a_pts!=b_pts:
		return a_pts>b_pts
	var p: Array = a.get("finishes",[])
	var q: Array = b.get("finishes",[])
	for place in range(1,RETIRED):
		var delta := p.count(place)-q.count(place)
		if delta!=0:
			return delta>0
	for i in range(mini(p.size(),q.size())-1,-1,-1):
		if p[i]!=q[i] and p[i] and q[i]:
			return p[i]<q[i]
	# Only possible with all retirements or without archived results.
	return int(a.get("seed_order",0))<int(b.get("seed_order",0))


static func ordered(entrants: Array) -> Array:
	var table := entrants.duplicate(true)
	for i in table.size():
		table[i]["seed_order"] = i
	table.sort_custom(precedes)
	return table


static func details(entry: Dictionary) -> String:
	var marks := PackedStringArray()
	for rank: int in entry.get("finishes",[]):
		marks.append("—" if rank==0 else "×" if rank==RETIRED else str(rank))
	return " · ".join(marks)
