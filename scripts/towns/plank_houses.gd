class_name PlankHouses
extends Node3D
## Stands Tidesend's plank houses, boats and dock props in a town drawn on the map tool (THE-350, docs/recipes/plank-kit.md).
## It reads the plots from TownGround, so a redrawn map fills itself. Each plot in `ground.houses` is then cut down to the house
## that stands on it (c, w, d, h, y), always inside the old one, so walking, bumping and the camera all go by what is drawn.

const KIT := "res://assets/houses/tidesend/"
const HULL := preload("res://scripts/m3d_hull.gdshader")
const FILL := preload("res://scripts/towns/plank_houses.gdshader")
const BIGGEST := 1.3          ## a door is 1.6 m at 1, and Pip is 1.15 m
const SMALLEST := 0.93
const INK := 0.028
const NEAR := 45.0            ## further off than this, times Quality.reach: the plainer model. Its ink goes a little sooner
## At most this many of a kind in one town. The others may turn up as often as they like.
const FEW := {"grand": 3, "lookout": 4, "boathouse": 5, "hut": 5}
const INK_TO := 75.0          ## where a line is half a pixel wide
const BLOCKS := 4             ## big shared blocks in one town, at most
const APART := 34.0           ## metres between two of them
## How a small house has been looked after: paint gone, dirt, roof gone, bleached (plank_houses.gdshader), and what its bare wood and its worst
## tin are. The same model never stands twice in one state near by (the user, 28 Dec 2026). The big shared blocks stay as they are.
const WEAR: Array[Array] = [[Vector4(0.0, 0.0, 0.0, -0.22), "grey", "rust"], [Vector4(0.26, 0.3, 0.26, -0.05), "grey", "rust"],
		[Vector4(0.36, 0.55, 0.36, 0.04), "grey2", "mosstin"], [Vector4(0.52, 0.9, 0.56, 0.16), "grey2", "rust"], [Vector4(0.18, 0.75, 0.62, 0.0), "brown", "mosstin"],
		[Vector4(0.0, 0.2, 0.3, -0.12), "grey", "mosstin"]]
const ROOFS := {"rust": 0.0, "tealtin": 0.0, "mosstin": 0.3, "tin": 0.5}   ## and how much each is held back
const LEAN := 0.022           ## how far the worst of them have sunk to one side, in radians
const PROPS: Array[String] = ["barrel", "crate", "crab_pot"]

var ground: TownGround
var placed: Array[Dictionary] = []   ## {model, skin, c}
var rows: Dictionary                 ## the picture's strips by name: [top, height] in pixels
var homes := {}                      ## model to the Rect2 of the town it must stand in, for a block the story gives an address
var tide_mark := -99.0               ## wood that stands lower than this is stained by the tide
var _models: Dictionary
var _folder := KIT
var _more: Dictionary                ## see _init
var _shapes := {}                    ## model to its floors and rails, shared by every copy
var _skins := {}                     ## name to material
var _afloat_skins := {}
var _coats := {}                     ## [skin, trimmings, wear, roof] to material
var _meshes := {}                    ## model to [fill, ink, far]
var _ink: ShaderMaterial
var _near := NEAR * Quality.reach()
var climbs: Array[Dictionary] = []   ## {model, trail}: a walk up every stair and along every walkway, and back down
var doors: Array[Dictionary] = []    ## every front door in the kit: {at: its sill, out: the way it looks, house: the node it is on}
var _afloat: Array[Node3D] = []
var _panes := {}                     ## folder to where the glass is on each of its models (tools/plank_kit/panes.py)
var _glazed: Array[Dictionary] = []  ## every window's glass, for the rooms behind it: {node, at, round}
var _windows: WindowRooms
var _due := false
var _rng := RandomNumberGenerator.new()


## `folder`: another set of models, with a kit.json of its own (scripts/towns/tenement_test.gd). The colours stay the kit's, unless its
## kit.json has `skins` and a `picture`: then it is a district's own style (assets/houses/strand/), and boats, props and what stands in water
## come from the kit, in that style's paint.
## `more`: no moored boats or no jar lamps ({boats, lamps}: false), and shared blocks from a second set beside the first ({folder, models}), and room for more of them ({blocks, apart}).
func _init(town: TownGround, folder := KIT, more := {}) -> void:
	_folder = folder
	_more = more
	ground = town
	name = "PlankHouses"
	_rng.seed = hash(String(town.data["id"]))
	var kit := JSON.parse_string(FileAccess.get_file_as_string(KIT + "kit.json")) as Dictionary
	rows = kit["rows"]
	homes = more.get("homes", {})
	tide_mark = more.get("tide_mark", tide_mark)
	_models = kit["models"] if folder == KIT else (JSON.parse_string(FileAccess.get_file_as_string(folder + "kit.json")) as Dictionary)["models"]
	var style: Dictionary = {} if folder == KIT else JSON.parse_string(FileAccess.get_file_as_string(folder + "kit.json"))
	if style.has("skins"):
		kit["skins"] = style["skins"]
		for id: String in kit["models"]:
			var m: Dictionary = kit["models"][id]
			if not _models.has(id) and (m.has("prop") or bool(m.get("water", false)) or m.has("block")):
				_models[id] = m.merged({"folder": KIT})
	if more.has("models"):
		var others := (JSON.parse_string(FileAccess.get_file_as_string(String(more["folder"]) + "kit.json")) as Dictionary)["models"] as Dictionary
		for id: String in more["models"]:
			_models[id] = (others[id] as Dictionary).merged({"block": true, "folder": more["folder"]})
	if more.has("props"):   # another folder of things to stand about (assets/houses/road/), that no plot picks
		var things := (JSON.parse_string(FileAccess.get_file_as_string(String(more["props"]) + "kit.json")) as Dictionary)["models"] as Dictionary
		for id: String in things:
			_models[id] = (things[id] as Dictionary).merged({"folder": more["props"]})
	var picture := load(folder + String(style["picture"]) if style.has("picture") else KIT + "plank_kit_base.png") as Texture2D
	for skin: String in kit["skins"]:
		var m := ShaderMaterial.new()
		m.shader = FILL
		var strips := PackedVector2Array()
		for s: Array in kit["skins"][skin]:
			strips.append(Vector2(s[0], s[1]))
		m.set_shader_parameter("picture", picture)
		m.set_shader_parameter("skin", strips)
		_afloat_skins[skin] = m.duplicate()              # a boat rides over its own tide mark
		m.set_shader_parameter("tide_mark", tide_mark)
		_skins[skin] = m
	WindowRooms.paint()          # its pictures are read here, off the main thread where the town is built on another
	_ink = ShaderMaterial.new()
	_ink.shader = HULL
	_ink.set_shader_parameter("width", INK)
	_blocks()
	for h in ground.houses:
		if not h.has("block"):
			_house(h)
	if _more.get("boats", true):
		_boats()
	if _more.get("lamps", true):
		_lamps()
	tide_moved()


func _ready() -> void:
	_hang_rooms()


## The rooms behind the windows (WindowRooms), once every house is where it stays. One stood up later gets its own in a moment.
func _hang_rooms() -> void:
	if _windows != null:
		_windows.free()
		_windows = null
	var list := _glazed.filter(func(g: Dictionary) -> bool: return is_instance_valid(g["node"]) and (g["node"] as Node).get_parent() == self)
	if list.is_empty():
		return
	for i in list.size():
		var node := list[i]["node"] as Node3D
		if i == 0 or list[i - 1]["node"] != node:
			node.set_meta("panes", [] as Array[int])
		(node.get_meta("panes") as Array).append(i)
	_windows = WindowRooms.new(hash(String(ground.data["id"])))
	add_child(_windows)
	_windows.hang(list)


func _glaze(node: Node3D, model: String) -> void:
	var folder := _file(model).get_base_dir() + "/"
	if not _panes.has(folder):
		var file := folder + "panes.json"
		_panes[folder] = JSON.parse_string(FileAccess.get_file_as_string(file)) if FileAccess.file_exists(file) else {}
	for p: Array in (_panes[folder] as Dictionary).get(model, []):
		var v: Array = (p as Array).slice(0, 3).map(func(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2]))
		_glazed.append({"node": node, "round": float(p[3]), "at": Transform3D(Basis(v[1], v[2], (v[1] as Vector3).cross(v[2]).normalized()), v[0])})
	if is_inside_tree() and _panes[folder].has(model) and not _due:
		_due = true
		(func() -> void:
			_due = false
			_hang_rooms()).call_deferred()


# --- Houses -------------------------------------------------------------------------------------------------------------------

func _house(h: Dictionary) -> void:
	var c: Vector2 = h["c"]
	var along := Vector2.RIGHT.rotated(h["a"])
	var out := Vector2.DOWN.rotated(h["a"])       # the way its door looks: towards whatever runs past
	var back := false
	if not h.get("fixed", false) and _off_street(c - out * float(h["d"]) * 0.5) < _off_street(c + out * float(h["d"]) * 0.5):
		along = -along
		out = -out
		back = true
	var wet := false
	for i in 9:
		var q := c + along * float(h["w"]) * (float(i % 3) * 0.4 - 0.4) + out * float(h["d"]) * (floorf(i / 3.0) * 0.4 - 0.4)
		wet = wet or ground.height(q) < TownGround.LAND - 0.3
	# a plot may say what stands on it; asked first, so that _rng deals the others as it did
	var model := String(h.get("model", ""))
	if not _models.has(model):
		model = _pick(h, wet)
	var box: Array = _models[model]["box"]
	var bw := float(box[1]) - float(box[0])
	var bd := float(box[3]) - float(box[2])
	var s := clampf(minf(float(h["w"]) / bw, float(h["d"]) / bd), 0.6, BIGGEST)
	# its floor is level with the ground at the door: a hill behind rises against the wall, and one that falls away shows the posts
	var y := TownGround.LAND
	if not wet:
		y = -99.0
		for i in 5:
			y = maxf(y, ground.height(c + out * float(h["d"]) * 0.45 + along * float(h["w"]) * (i * 0.2 - 0.4)))
	var spare := float(h["w"]) - bw * s
	var side := 1.15 if spare > 1.2 and not wet else 0.0     # room for a barrel or two beside it
	var front := c + out * (float(h["d"]) * 0.5)
	var mid := front - out * bd * s * 0.5 - along * side * 0.5
	var at := mid - along * (float(box[0]) + float(box[1])) * 0.5 * s - out * (float(box[2]) + float(box[3])) * 0.5 * s
	var foot := y - 1.55 * s + 0.1 if wet else y          # on stilts its floor is 1.55 up; keep that level with the town
	var skin := String(h.get("skin", ""))
	if not _skins.has(skin):
		skin = _colour(c)
	var node := _put(model, skin, Vector3(at.x, foot, at.y), -float(h["a"]) + (PI if back else 0.0), s)
	_age(node, model, skin, mid, int(h.get("wear", -1)), String(h.get("roof", "")))
	placed.append({"model": model, "skin": skin, "c": mid, "wear": node.get_meta("wear"), "trim": node.get_meta("trim"), "roof": node.get_meta("roof")})
	if side > 0.0:
		var by := front + along * (bw * s * 0.5 + 0.02)
		for i in _rng.randi_range(1, 2):
			var p := by - out * (0.75 + 1.15 * i)
			_put(PROPS[_rng.randi() % 2], skin, Vector3(p.x, ground.height(p), p.y), _rng.randf() * TAU, 1.0)
	h["c"] = front - out * bd * s * 0.5
	h["w"] = bw * s + side
	h["d"] = bd * s
	h["y"] = y
	h["h"] = maxf(2.5, float(_models[model]["tall"]) * s - (1.55 * s if wet else 0.0) - bd * s * 0.45)


## Gives a house its own state of repair, and doors, shutters and a roof in some other house's colours. Drawn from where it stands and what
## stands near, never from _rng, so that the town's plan stays as it is.
func _age(node: Node3D, model: String, skin: String, c: Vector2, asked := -1, roof := "") -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(Vector2i((c * 4.0).round()))
	var best := []
	var cost := INF
	for state: int in (range(WEAR.size()) if asked < 0 else [clampi(asked, 0, WEAR.size() - 1)]):
		for trim: String in _skins:
			var by := luck.randf() * 0.6
			for p in placed:
				if not p.has("wear"):
					continue
				var off := (p["c"] as Vector2).distance_to(c)
				var kin := 1.0 if _models[p["model"]]["model"] == _models[model]["model"] else 0.35
				by += kin * smoothstep(70.0, 10.0, off) * ((1.5 if p["wear"] == state else 0.0) + (1.0 if p["trim"] == trim else 0.0))
			if by < cost:
				cost = by
				best = [state, trim]
	cost = INF
	for tin: String in ROOFS:
		var by: float = luck.randf() * 0.3 + ROOFS[tin]
		for p in placed:
			if p.has("roof") and p["roof"] == tin:
				by += smoothstep(60.0, 5.0, (p["c"] as Vector2).distance_to(c))
		if by < cost:
			cost = by
			node.set_meta("roof", tin)
	if roof != "":
		node.set_meta("roof", roof)
	node.set_meta("wear", best[0])
	node.set_meta("trim", best[1])
	var key := [skin, best[1], best[0], node.get_meta("roof")]
	if not _coats.has(key):
		var m := _skins[skin].duplicate() as ShaderMaterial
		var strips: PackedVector2Array = m.get_shader_parameter("skin")
		var others: PackedVector2Array = (_skins[best[1]] as ShaderMaterial).get_shader_parameter("skin")
		for i: int in [5, 6, 10]:   # door, shutters, the roof's patches (tools/plank_kit/parts.py, SLOTS)
			strips[i] = others[i]
		strips[9] = _strip(node.get_meta("roof"))
		m.set_shader_parameter("skin", strips)
		var state: Array = WEAR[best[0]]
		m.set_shader_parameter("wear", state[0])
		m.set_shader_parameter("bare", _strip(state[1]))
		m.set_shader_parameter("rotten", _strip(state[2]))
		_coats[key] = m
	wear(node, _coats[key])
	if best[0] == 3:
		node.rotation.z = LEAN if luck.randf() < 0.5 else -LEAN


func _strip(row: String) -> Vector2:
	return Vector2(rows[row][0], rows[row][1])


## The long shared blocks go in first, along a street wherever one fits. The plots it covers become part of it.
func _blocks() -> void:
	var kinds: Array[String] = []
	for id: String in _models:
		if _models[id].has("block"):
			kinds.append(id)
	if kinds.is_empty():
		return
	var plots := ground.houses.size()
	var at: Array[Vector2] = []
	var apart: float = _more.get("apart", APART)
	for n: int in _more.get("blocks", BLOCKS):
		var id := kinds[n % kinds.size()]
		var best := {}
		for i in plots:
			if homes.has(id) and not (homes[id] as Rect2).has_point(ground.houses[i]["c"]):
				continue
			var site := _site(ground.houses[i], id, plots, float(best.get("cost", INF)))
			if site.is_empty() or at.any(func(q: Vector2) -> bool: return q.distance_to(site["c"]) < apart):
				continue
			if best.is_empty() or float(site["cost"]) < float(best["cost"]):
				best = site
		if best.is_empty():
			continue
		var c: Vector2 = best["c"]
		at.append(c)
		var m: Dictionary = _models[id]
		var out: Vector2 = best["out"]
		var along := Vector2(out.y, -out.x)
		var feet := c - along * (float(m["box"][0]) + float(m["box"][1])) * 0.5 - out * (float(m["box"][2]) + float(m["box"][3])) * 0.5
		var turn := PI * 0.5 - out.angle()
		var skin := _colour(c)
		var node := _put(id, skin, Vector3(feet.x, best["y"], feet.y), turn, 1.0)
		_solid(node, id)
		placed.append({"model": id, "skin": skin, "c": c, "node": node})
		ground._add_house(c, best["w"], best["d"], -turn, float(m["tall"]) - 1.6, "")
		var whole: Dictionary = ground.houses[-1]
		whole["y"] = best["y"]
		whole["block"] = true
		whole["climb"] = true
		for i: int in best["covers"]:                         # a plot is never taken off the list: others are found by number
			var h := ground.houses[i]
			h.merge({"c": c, "w": 1.0, "d": 1.0, "y": best["y"], "h": 2.0, "block": true, "climb": true}, true)


## Puts up one climbable block by hand, its floor level with `at`.
func raise(id: String, skin: String, at: Vector3, turn: float) -> Node3D:
	var node := _put(id, skin, at, turn, 1.0)
	_solid(node, id)
	return node


## The block's own floors, walls, stairs and rails, for him to climb about on.
func _solid(node: Node3D, id: String) -> void:
	if not _shapes.has(id):
		var scene := (load(_file(id)) as PackedScene).instantiate()
		_shapes[id] = {}
		for part: String in ["floors", "rails"]:
			var faces := ConcavePolygonShape3D.new()
			faces.backface_collision = true
			if scene.has_node(part):   # a house that is only walked through has no rails
				faces.set_faces((scene.get_node(part) as MeshInstance3D).mesh.get_faces())
			_shapes[id][part] = faces
		scene.free()
	for part: String in ["floors", "rails"]:
		var body := StaticBody3D.new()
		body.add_to_group("climb")
		body.collision_layer = 1 if part == "floors" else TownWalker.RAILS
		var shape := CollisionShape3D.new()
		shape.shape = _shapes[id][part]
		body.add_child(shape)
		node.add_child(body)
	var trail: PackedVector3Array = []
	for p: Array in _models[id].get("trail", []):
		trail.append(node.transform * Vector3(p[0], p[1], p[2]))
	climbs.append({"model": id, "trail": trail, "out": node.transform.basis.z.normalized()})   # `out`: from its front wall


## Where a block could stand by this plot: {} if it can't. Its cost is the houses it covers and the slope it stands on.
## Only a site cheaper than `beat` is of use, so the slow look at the ground comes last.
func _site(h: Dictionary, id: String, plots: int, beat: float) -> Dictionary:
	if h["name"] != "" or h.has("block"):
		return {}
	var box: Array = _models[id]["box"]
	var w := float(box[1]) - float(box[0])
	var d := float(box[3]) - float(box[2])
	var out := Vector2.DOWN.rotated(h["a"])
	if _off_street(h["c"] - out * float(h["d"]) * 0.5) < _off_street(h["c"] + out * float(h["d"]) * 0.5):
		out = -out
	var along := Vector2(out.y, -out.x)
	var reach := Rect2(h["c"], Vector2.ZERO).grow(Vector2(w, d).length() + 12.0)
	var by := ground.ways.filter(func(o: Dictionary) -> bool: return (o["box"] as Rect2).intersects(reach))
	var best := {}
	for slide in range(-4, 5):
		for back: float in [0.0, 0.8, 1.6]:
			var front: Vector2 = h["c"] + out * (float(h["d"]) * 0.5 - back) + along * slide * 1.5
			var c := front - out * d * 0.5
			var fits := true
			var covers: Array[int] = []
			for i in plots:
				var o := ground.houses[i]
				if _apart(c, out, w, d, o):
					continue
				if o["name"] != "" or o.has("block"):
					fits = false
					break
				covers.append(i)
			if not fits or covers.size() + back * 0.3 + absf(slide) * 0.05 >= minf(beat, float(best.get("cost", INF))):
				continue
			var y := -99.0
			for i in 5:
				y = maxf(y, ground.height(front - out * 0.3 + along * w * (i * 0.24 - 0.48)))
			var slope := 0.0
			for i in 9:
				for k in 5:
					var p := c + along * w * (i / 8.0 - 0.5) + out * d * (k / 4.0 - 0.5)
					var g := ground.height(p)
					slope = maxf(slope, absf(g - y))
					if g < TownGround.LAND - 0.3 or g > y + 0.7 or g < y - 3.0 or _on_path(p, 0.35, by) or ground.space_at(p) >= 0:
						fits = false
						break
				if not fits:
					break
			if not fits:
				continue
			var cost := covers.size() + slope * 0.5 + back * 0.3 + absf(slide) * 0.05
			if best.is_empty() or cost < float(best["cost"]):
				best = {"c": c, "out": out, "w": w, "d": d, "y": y, "covers": covers, "cost": cost}
	return best


## Is there a gap between a block here and that plot?
func _apart(c: Vector2, out: Vector2, w: float, d: float, h: Dictionary) -> bool:
	var along := Vector2(out.y, -out.x)
	var u := Vector2.RIGHT.rotated(h["a"])
	var v := Vector2.DOWN.rotated(h["a"])
	var to: Vector2 = h["c"] - c
	if to.length() > (w + d + float(h["w"]) + float(h["d"])) * 0.5 + 0.9:
		return true
	for axis: Vector2 in [along, out, u, v]:
		var mine := absf(axis.dot(along)) * w * 0.5 + absf(axis.dot(out)) * d * 0.5
		var other := absf(axis.dot(u)) * float(h["w"]) * 0.5 + absf(axis.dot(v)) * float(h["d"]) * 0.5
		if absf(axis.dot(to)) > mine + other + 0.6:
			return true
	return false


## The model for a plot: one that fills it, isn't next door already, and hasn't been used too often.
func _pick(h: Dictionary, wet: bool) -> String:
	var named := String(h["name"]).to_lower()
	if named.contains("winch"):
		return "winch_house"
	if named != "":
		return "hut_water" if wet else "hut"
	var best := "shack"
	var most := -INF
	for id: String in _models:
		var m: Dictionary = _models[id]
		var kind: String = m["model"]
		if m.has("prop") or m.has("block") or m.has("asked") or bool(m["water"]) or kind == "privy":
			continue
		var bw := float(m["box"][1]) - float(m["box"][0])
		var bd := float(m["box"][3]) - float(m["box"][2])
		var s := minf(minf(float(h["w"]) / bw, float(h["d"]) / bd), BIGGEST)
		if s < SMALLEST:
			continue
		var score := bw * bd * s * s / (float(h["w"]) * float(h["d"])) + _rng.randf() * 0.7
		var had := 0
		for p in placed:
			if _models[p["model"]]["model"] == kind:
				had += 1
				if (p["c"] as Vector2).distance_to(h["c"]) < 16.0:
					score -= 0.8
		if had >= int(FEW.get(kind, 999)):
			continue
		score -= had * 0.03
		if score > most:
			most = score
			best = id
	return best


## The soft light round a jar, a flat card that always faces the camera.
static func halo() -> QuadMesh:
	var glow := QuadMesh.new()
	glow.size = Vector2(2.2, 2.2)
	var halo := StandardMaterial3D.new()
	halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	halo.disable_fog = true
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color(0.55, 0.36, 0.12))
	soft.gradient.set_color(1, Color.BLACK)
	halo.albedo_texture = soft
	glow.material = halo
	return glow


## A colour nobody near has.
func _colour(c: Vector2) -> String:
	var near := {}
	for p in placed:
		if (p["c"] as Vector2).distance_to(c) < 15.0:
			near[p["skin"]] = true
	var free: Array = _skins.keys().filter(func(s: String) -> bool: return s != "red" and not near.has(s))   # red is coral's twin at a glance
	if free.is_empty():
		free = _skins.keys()
	return free[_rng.randi() % free.size()]


## Metres from p to the nearest street or square's edge.
func _off_street(p: Vector2) -> float:
	var best := INF
	for w in ground.ways_before:
		if _near_box(w["box"], best).has_point(p):   # else it is no nearer than what we have
			best = minf(best, _off(w["line"], p, false) - float(w["w"]) * 0.5)
	for s in ground.spaces:
		best = minf(best, _off(s["line"], p, true))
	return best


func _off(line: PackedVector2Array, p: Vector2, closed: bool) -> float:
	var best := INF
	for i in (line.size() if closed else line.size() - 1):
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[(i + 1) % line.size()])))
	return best


# --- On and round the water -----------------------------------------------------------------------------------------------------

## Boats at their moorings: a few metres off the bank, clear of every path.
func _boats() -> void:
	var at: Array[Vector2] = []
	var i := 0
	for z in range(6, int(ground.size.y) - 4, 5):
		for x in range(6, int(ground.size.x) - 4, 5):
			var p := Vector2(x, z) + Vector2(_rng.randf_range(-2, 2), _rng.randf_range(-2, 2))
			var out := ground.water_before(p)
			if out < 3.6 or out > 7.0 or _off_street(p) < 5.5 or ground.space_at(p) >= 0 or ground.house_at(p, 5.0) >= 0:
				continue
			if at.any(func(q: Vector2) -> bool: return q.distance_to(p) < 17.0):
				continue
			at.append(p)
			var home := i % 3 == 1                               # one in three is lived in
			i += 1
			var shore := Vector2(ground.water_before(p + Vector2.RIGHT) - ground.water_before(p + Vector2.LEFT), ground.water_before(p + Vector2.DOWN) - ground.water_before(p + Vector2.UP))
			var colour := _colour(p)
			var turn := -shore.angle() + PI * 0.5 + _rng.randf_range(-0.25, 0.25)
			if ground.water_at(p) < 3.0 or ground.off_late(p) < 5.5:
				continue
			var boat := _put("houseboat" if home else "skiff", colour, Vector3(p.x, 0, p.y), turn, 1.0 if home else 1.15)
			boat.set_meta("draught", 0.35 if home else 0.14)
			wear(boat, _afloat_skins[_skin_of(boat)])
			_afloat.append(boat)


## Jar lamps round the edge of every square, clear of the ways in. Thin, but solid like the houses.
func _lamps() -> void:
	var at: Array[Vector2] = []
	for s in ground.spaces:
		var line: PackedVector2Array = s["line"]
		var mid := Vector2.ZERO
		for q in line:
			mid += q / line.size()
		for i in line.size():
			var a := line[i]
			var b := line[(i + 1) % line.size()]
			for k in maxi(1, roundi(a.distance_to(b) / 8.0)):
				var e := a.lerp(b, (k + 0.5) / maxi(1, roundi(a.distance_to(b) / 8.0)))
				var p := e + (e - mid).normalized() * 0.35
				if ground.height(p) < TownGround.LAND - 0.3 or _off_paths(p) < 1.2 or ground.space_at(p) >= 0 or ground.house_at(p, 1.6) >= 0 or at.any(func(q: Vector2) -> bool: return q.distance_to(p) < 7.0):
					continue
				at.append(p)
				_put("lamp_post", "grey", Vector3(p.x, ground.height(p), p.y), -(mid - p).angle(), 1.1)
				ground._add_house(p, 0.3, 0.3, 0.0, 2.2, "")


## Is p on a path, or within `spare` of one? Far quicker than _off_paths, which measures every bend of every street.
func _on_path(p: Vector2, spare: float, among: Array[Dictionary]) -> bool:
	for w in among:
		if ground.deck(w, p, -spare) > -INF:
			return true
	return false


func _off_paths(p: Vector2) -> float:
	var best := INF
	for w in ground.ways:
		if not _near_box(w["box"], best).has_point(p):   # no nearer than what we have
			continue
		best = minf(best, _off(w["line"], p, false) - float(w["w"]) * 0.5)
	return best


## Call when the water has moved: the boats ride on it, or sit on the mud.
func tide_moved() -> void:
	for b in _afloat:
		b.position.y = maxf(ground.level - float(b.get_meta("draught")), ground.height(Vector2(b.position.x, b.position.z)))
		if _windows != null:
			_windows.moved(b)


## The rope ferry's raft, to hang on the body that moves. Its deck is 0.25 over its middle.
func ferry() -> Node3D:
	var raft := _made("ferry", "grey")
	wear(raft, _afloat_skins["grey"])
	return raft


func _skin_of(node: Node3D) -> String:
	return _skins.find_key((node.get_child(0) as MeshInstance3D).material_override)


# --- For whoever dresses the town (tidesend_town.gd) -------------------------------------------------------------------------------

## The paint of a skin, for anything made of the kit's boards.
func paint(skin := "grey") -> ShaderMaterial:
	return _skins[skin]


## One mesh of a model: 0 as seen near, 1 its ink line, 2 the plain one for far off.
func mesh(model: String, part := 0) -> Mesh:
	_made(model, "grey").free()
	return (_meshes[model] as Array[Mesh])[part]


## Stands any model of the kit somewhere.
func stand(model: String, skin: String, at: Vector3, turn := 0.0, big := 1.0) -> Node3D:
	return _put(model, skin, at, turn, big)


## Paints a model stood here with something else than its skin, and its ink with `line`.
func wear(node: Node3D, coat: Material, line: Material = null) -> void:
	for i: int in [0, 2, 3]:
		(node.get_child(i) as MeshInstance3D).material_override = coat
	if line != null:
		(node.get_child(1) as MeshInstance3D).material_override = line


# --- Models ----------------------------------------------------------------------------------------------------------------------

func _put(model: String, skin: String, at: Vector3, turn: float, big: float) -> Node3D:
	var n := _made(model, skin)
	n.position = at
	n.rotation.y = turn
	n.scale = Vector3.ONE * big
	n.set_meta("model", model)
	add_child(n)
	_glaze(n, model)
	var m: Dictionary = _models[model]
	var fronts: Array = m.get("fronts", [])
	if model == "grand":   # its double doors, in the middle of the front
		fronts = [[(float(m["box"][0]) + float(m["box"][1])) * 0.5, 0.5, float(m["box"][3]) - 0.9, 0.0]]
	elif model == "villa":   # its double doors too, at z 2.05 in the model, between the towers
		fronts = [[0.0, 0.5, 2.05, 0.0]]
	for d: Array in fronts:
		var way := turn + float(d[3])
		# how far its porch and steps come out past the door: nobody gets nearer than that, so he knocks from there
		var porch := maxf(0.0, float(m["box"][3]) - float(d[2])) * big if absf(float(d[3])) < 0.3 else 0.0
		doors.append({"at": n.transform * Vector3(d[0], d[1], d[2]), "out": Vector2(sin(way), cos(way)), "house": n, "porch": porch})
	return n


func _file(model: String) -> String:
	return String((_models[model] as Dictionary).get("folder", _folder)) + model + ".glb"


func _made(model: String, skin: String) -> Node3D:
	if not _meshes.has(model):
		var scene := (load(_file(model)) as PackedScene).instantiate()
		var set_of: Array[Mesh] = []
		for part: String in ["fill", "ink", "far"]:
			set_of.append((scene.get_node(part) as MeshInstance3D).mesh if scene.get_node(part) is MeshInstance3D else ArrayMesh.new())   # nothing but leaves has no ink
		if model.begins_with("cypress"):   # making its far one lost the whole trunk, and it popped in as he came near
			set_of[2] = set_of[0]
		_meshes[model] = set_of
		scene.free()
	var whole := Node3D.new()
	var skinned := _skins[skin] as Material
	var fill := _part(whole, model, 0, skinned)
	fill.visibility_range_end = _near
	var line := _part(whole, model, 1, _ink)
	line.visibility_range_end = minf(_near, INK_TO)
	Quality.tag_ink(line)
	var far := _part(whole, model, 2, skinned)
	far.visibility_range_begin = _near
	var shade := _part(whole, model, 2, skinned)       # the plain one casts the shadow, near or far
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return whole


func _part(whole: Node3D, model: String, which: int, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = (_meshes[model] as Array[Mesh])[which]
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	whole.add_child(mi)
	return mi


## A way's box, grown by what we have so far. That is negative on a path, and a short path's box can't shrink past nothing.
func _near_box(box: Rect2, by: float) -> Rect2:
	return box.grow(maxf(minf(by, 1e5), -minf(box.size.x, box.size.y) * 0.5))
