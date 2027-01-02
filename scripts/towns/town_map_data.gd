class_name TownMapData
extends WorldMapData
## The map of a town drawn on the map tool (TownGround), for the same minimap and full map the squares and streets of
## Wickwater get (docs/recipes/map.md). It is one district, found from the start, drawn from the ground Pip walks on.

const PAD := 80               ## metres of country drawn round the map's edge
const FINE := 4                ## picture pixels to a metre, so the shores stay sharp zoomed in
const INK_WIDE := 3            ## and how many of them the inked line is

var ground: TownGround
var next_door: Array[Dictionary] = []   ## the other districts, where they lie from this one: {name, pos}
var town: Node3D              ## the district: its `guide` says where the marks and people are
var ferry_leg := PackedVector2Array()   ## the two ends of the ferry ride on the trail, if it takes one
var _picture: Texture2D
var _painted: Image
var _small: Image             ## the same with its smaller copies, until it is a texture


static func of(town_ground: TownGround, id: String, named: String, ways_out: Array[String]) -> TownMapData:
	var m := TownMapData.new()
	m.ground = town_ground
	m.title = named
	m.bounds = Rect2(Vector2.ZERO, town_ground.size)
	var blurbs := m._read_lines()
	m.unknown_blurb = String(blurbs.get("@unknown", ""))
	m.districts.append({"short": id, "name": named, "blurb": String(blurbs.get(id, "")), "centre": town_ground.size * 0.5,
			"rect": Rect2(town_ground.size * 0.2, town_ground.size * 0.6), "links": ways_out})
	if not town_ground is WildGround and not ways_out.is_empty():   # that one has them as pins, and one that stands alone has none
		var maps: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/town_maps/joins.json"))
		for other: String in WildGround.districts():
			if other != id and other != "strand_road":
				m.next_door.append({"name": String(maps["districts"][other]["name"]), "pos": WildGround.corner(other) + WildGround.size_of(other) * 0.5 - WildGround.corner(id)})
	for p: Dictionary in town_ground.pins:
		if p["kind"] == "building" and String(p["name"]) != "":   # with no name it is a plain house, and no place
			m.places.append({"pos": Vector2(p["x"], p["y"]), "name": String(p["name"]), "kind": "door", "district": id})
	for j in town_ground.joins:
		m.gates.append({"pos": (j["at"] as Vector2) - (j["out"] as Vector2) * 4.0, "text": "", "district": id, "exit": false})
	return m


func make_view() -> WorldMapView:
	return TownMapView.new()


func make_panel() -> WorldMapPanel:
	return TownMapPanel.new()


func is_empty() -> bool:
	return false


func district_at(p: Vector2) -> String:
	return String(districts[0]["short"]) if bounds.grow(TownGround.MARGIN).has_point(p) else ""


func is_seen(_short: String) -> bool:
	return true


func discover_at(_p: Vector2) -> String:
	return ""


func quest_markers() -> Array[Dictionary]:
	var guide := _guide()
	if guide != null:
		return guide.markers
	var none: Array[Dictionary] = []
	return none


## The story's people and where they are now: {pos, name}.
func people() -> Array[Dictionary]:
	var guide := _guide()
	if guide != null:
		return guide.people
	var none: Array[Dictionary] = []
	return none


func _guide() -> TownGuide:
	return town.get("guide") as TownGuide if is_instance_valid(town) else null


const NAMED := 14.0          ## metres from a named place at which he has been there


func visit(p: Vector2) -> void:
	MapFinds.walk(_finds(), p)


func finds() -> Array[Vector2]:
	return MapFinds.left(_finds(), quest_markers())


## Everything worth a "?", in this district's metres: every district's named places and stalls (TownWaypoint's list), the things to
## wear on the Strand road (and its chest, until it is opened), the wonders in the wild, and anybody in trouble in a district that stands. Those last
## have no `r`: they go when they are helped, not when he passes.
func _finds() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not is_instance_valid(town):
		return out
	var here := String(districts[0]["short"])
	var home := WildGround.corner(here)
	if home == Vector2.INF:
		return out
	var offset := func(id: String) -> Vector2:
		return Vector2.ZERO if id == here else WildGround.corner(id) - home
	var shut := func(id: String) -> bool:
		return WildGround.corner(id) == Vector2.INF or Release.first_play() and not Release.FIRST_PLAY_OPEN.has(id)
	var road_rules := preload("res://scripts/towns/strand_road.gd")
	for place: Dictionary in TownWaypoint.places(here):
		var id := String(place["district"])
		if shut.call(id):
			continue
		var entry := {"key": "%s_%s" % [id, place["name"]], "pos": Vector2(place["at"][0], place["at"][1]) + offset.call(id), "r": NAMED}
		if id == "strand_road":   # what is worth the walk is the chest: it stays until he has opened it
			if GameState.get_flag(road_rules.CHEST_FLAG):
				continue
			entry.erase("r")
		out.append(entry)
	if not shut.call("strand_road"):
		var road: Vector2 = offset.call("strand_road")
		for find: Array in road_rules.FINDS:
			if not GameState.has_item(find[0]):
				out.append({"key": "wear_%s" % find[0], "pos": (find[1] as Vector2) + road})
	if not shut.call("wild"):
		var wild: Vector2 = offset.call("wild")
		var crag: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Giant.FOLDER + "crag.json"))
		out.append({"key": "wild_giant", "pos": Vector2(crag["at"][0], crag["at"][1]) - WildGround.corner("wild") + wild, "r": Giant.CLOSE})
		for key: String in WildHelping.PLACES:
			out.append({"key": "wild_" + key, "pos": WildHelping.PLACES[key] + wild, "r": NAMED})
		if not GameState.has_item("jar_lamp"):   # the Swamp Wood is done when he has its prize
			out.append({"key": "wild_wood", "pos": Rect2(SwampWood.BOUNDS).get_center() + wild})
	var stood := {here: town}
	var whole := town.get_parent()
	if whole != null and whole.get("others") is Dictionary:
		stood.merge(whole.get("others") as Dictionary)
		if whole.get("here") != null:
			stood[String(whole.get("here_id"))] = whole.get("here")
	for id: String in stood:
		var folk := (stood[id] as Node).get("folk") as TownFolk
		if folk == null or folk.trouble == null or shut.call(id):
			continue
		for who: Dictionary in folk.trouble.people:
			var n := folk.who(who["id"])
			if n.is_empty() or who["helped"].call():
				continue
			var at: Vector3 = (n["body"] as Node3D).position
			out.append({"key": "trouble_%s" % who["id"], "pos": Vector2(at.x, at.z) + offset.call(id)})
	return out


## The same as a texture, made the first time it is drawn.
func picture() -> Texture2D:
	if _picture == null:
		make_ready()
		_picture = ImageTexture.create_from_image(_small)
		_small = null
	return _picture


## All the work of it but the last, for another thread: done when the map was first drawn, it held the game up as Pip walked in.
func make_ready() -> void:
	if _small == null:
		_small = paint().duplicate() as Image
		_small.generate_mipmaps()   # the corner map shows it smaller than it is painted


## The land, water, mud and cliffs, FINE pixels a metre, from PAD metres outside the map. Touches nothing in the scene, so a
## town built next door paints it on another thread. Each metre is looked at once, and only the metres along a shore are
## looked at again pixel by pixel.
func paint() -> Image:
	if _painted != null:
		return _painted
	if ground is WildGround:   # far too big for that: a pixel for each corner of it
		_painted = (ground as WildGround).painted_map(PAD)
		return _painted
	var w := int(bounds.size.x) + PAD * 2
	var h := int(bounds.size.y) + PAD * 2
	var rough := PackedByteArray()
	rough.resize(w * h)
	for y in h:
		for x in w:
			rough[y * w + x] = _kind(Vector2(x - PAD + 0.5, y - PAD + 0.5))
	var colours: Array[Color] = [Color(0, 0, 0, 0), Color("8fb9b4"), Color("c4ac7c"), Color("a8875c")]
	var wide := w * FINE
	var high := h * FINE
	var fine := PackedByteArray()
	fine.resize(wide * high)
	var img := Image.create_empty(wide, high, false, Image.FORMAT_RGBA8)
	var shores := PackedInt32Array()   # metres whose neighbours aren't all the same
	for y in h:
		for x in w:
			var k := rough[y * w + x]
			var same := true
			for n: Vector2i in [Vector2i(x - 1, y), Vector2i(x + 1, y), Vector2i(x, y - 1), Vector2i(x, y + 1),
					Vector2i(x - 1, y - 1), Vector2i(x + 1, y - 1), Vector2i(x - 1, y + 1), Vector2i(x + 1, y + 1)]:
				if n.x >= 0 and n.y >= 0 and n.x < w and n.y < h and rough[n.y * w + n.x] != k:
					same = false
					break
			if not same:
				shores.append(y * w + x)
			if k != 0 and same:
				img.fill_rect(Rect2i(x * FINE, y * FINE, FINE, FINE), colours[k])
			for j in FINE:
				for i in FINE:
					var at := (y * FINE + j) * wide + x * FINE + i
					fine[at] = k if same else _kind(Vector2(x - PAD + (i + 0.5) / FINE, y - PAD + (j + 0.5) / FINE))
	var ink := Color(WorldMapView.INK, 0.85)
	for cell in shores:
		for j in FINE:
			for i in FINE:
				var px := cell % w * FINE + i
				var py := cell / w * FINE + j
				var at := py * wide + px
				var k := fine[at]
				if k == 0:
					continue
				# an inked line along every shore and cliff edge, on the far side of it from the land
				var lined := (px >= INK_WIDE and fine[at - INK_WIDE] == 0) or (px < wide - INK_WIDE and fine[at + INK_WIDE] == 0) \
						or (py >= INK_WIDE and fine[at - INK_WIDE * wide] == 0) or (py < high - INK_WIDE and fine[at + INK_WIDE * wide] == 0)
				img.set_pixel(px, py, ink if lined else colours[k])
	_painted = img
	return _painted


## 0 land, 1 water, 2 mud, 3 rock, at `p` on the map.
func _kind(p: Vector2) -> int:
	for rock in ground.rocks:
		if rock.inside(p) > 0.0:
			return 3
	if ground.water_at(p) > 0.0:
		return 2 if ground.sandy(p) or ground._read(ground._mud, p) > 0.0 and ground.still_at(p) <= -99.0 else 1
	return 0
