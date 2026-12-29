class_name TownMapData
extends WorldMapData
## The map of a town drawn on the map tool (TownGround), for the same minimap and full map the squares and streets of
## Wickwater get (docs/recipes/map.md). It is one district, found from the start, drawn from the ground Pip walks on.

const PAD := 80               ## metres of country drawn round the map's edge

var ground: TownGround
var town: Node3D              ## the district: its `guide` says where the marks and people are
var _picture: Texture2D
var _painted: Image


static func of(town_ground: TownGround, id: String, named: String, ways_out: Array[String]) -> TownMapData:
	var m := TownMapData.new()
	m.ground = town_ground
	m.title = named
	m.bounds = Rect2(Vector2.ZERO, town_ground.size)
	var blurbs := m._read_lines()
	m.unknown_blurb = String(blurbs.get("@unknown", ""))
	m.districts.append({"short": id, "name": named, "blurb": String(blurbs.get(id, "")), "centre": town_ground.size * 0.5,
			"rect": Rect2(town_ground.size * 0.2, town_ground.size * 0.6), "links": ways_out})
	for p: Dictionary in town_ground.pins:
		if p["kind"] == "building":
			m.places.append({"pos": Vector2(p["x"], p["y"]), "name": String(p["name"]), "kind": "door", "district": id})
	for j in town_ground.joins:
		m.gates.append({"pos": (j["at"] as Vector2) - (j["out"] as Vector2) * 4.0, "text": "", "district": id, "exit": false})
	return m


func make_view() -> WorldMapView:
	return TownMapView.new()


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


## The same as a texture, made the first time it is drawn.
func picture() -> Texture2D:
	if _picture == null:
		_picture = ImageTexture.create_from_image(paint())
	return _picture


## The land, water, mud and cliffs, a pixel a metre, from PAD metres outside the map. Touches nothing in the scene, so a
## town built next door paints it on another thread.
func paint() -> Image:
	if _painted != null:
		return _painted
	var w := int(bounds.size.x) + PAD * 2
	var h := int(bounds.size.y) + PAD * 2
	var kind := PackedByteArray()
	kind.resize(w * h)
	for y in h:
		for x in w:
			var p := Vector2(x - PAD + 0.5, y - PAD + 0.5)
			var k := 0
			if ground.rocks.any(func(rock: TownRock) -> bool: return rock.inside(p) > 0.0):
				k = 3
			elif ground.water_at(p) > 0.0:
				k = 2 if ground.sandy(p) or ground._read(ground._mud, p) > 0.0 and ground.still_at(p) <= -99.0 else 1
			kind[y * w + x] = k
	var colours: Array[Color] = [Color(0, 0, 0, 0), Color("8fb9b4"), Color("c4ac7c"), Color("a8875c")]
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var i := y * w + x
			var k := kind[i]
			var c := colours[k]
			# an inked line along every shore and cliff edge, on the far side of it from the land
			if k != 0 and ((x > 0 and kind[i - 1] == 0) or (x < w - 1 and kind[i + 1] == 0)
					or (y > 0 and kind[i - w] == 0) or (y < h - 1 and kind[i + w] == 0)):
				c = Color(WorldMapView.INK, 0.85)
			img.set_pixel(x, y, c)
	_painted = img
	return _painted
