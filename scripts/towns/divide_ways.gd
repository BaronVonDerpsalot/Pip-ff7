class_name DivideWays
extends Node3D
## The two ways to live in The Divide (THE-468, docs/recipes/divide-ways.md): on the Archduke's bank a food critic, a cafe and a painter of ducks, on the
## Duchess's a teacher of humility, a counter of good deeds and a tea stall; what each of them stands beside and does; the toast behind
## the curtains; and the two who are friends in secret, out on the ferry. How far any of it has got is only which talks have been heard.

const ANATOLE := {"creature": "goose", "height": 1.25, "outfit": "critic"}
const ODILE := {"creature": "cat", "height": 1.15}
const BASTIEN := {"creature": "donkey_bright", "height": 1.32, "outfit": "painter"}
const ANAND := {"creature": "peacock", "height": 1.35}
const PILLAI := {"creature": "hedgehog", "height": 1.0, "hue": 0.94, "bright": 1.08}
const KAMALA := {"creature": "tortoise", "height": 1.0}

## Each stand and what it faces, clear of the kart lap and every path.
const CAFE: Array[Vector2] = [Vector2(46, 193), Vector2(39.5, 193.7)]
const EASEL: Array[Vector2] = [Vector2(20, 148), Vector2(26, 150)]
const TEA: Array[Vector2] = [Vector2(158, 177), Vector2(154, 176)]
const MOORING: Array[Vector2] = [Vector2(157, 213), Vector2(156, 207)]
const DEEDS: Array[Vector2] = [Vector2(166.6, 193.4), Vector2(168, 192)]
const PUDDLE := {"at": Vector2(167.9, 192.1), "r": Vector2(0.8, 1.25), "turn": -0.78}    ## across her way
const TOAST_DOOR := Vector2(37.7, 180.6)   ## the house he eats it in
const GONE := 22.0             ## metres from the cafe before he slips off home, or is back at his table
const CRUNCH := 4.5            ## seconds between two bites
const TABLE := 0.74
const DECK := 0.27             ## the ferry's boards over its middle

var folk: DivideFolk
var _bowl: Node3D
var _cup: Node3D               ## the one Pip has just been given
var _duck: Node3D
var _duck_home := Vector3.ZERO
var _duck_swims := 0.0         ## seconds left of its swim
var _fan: Node3D               ## the peacock's tail
var _skiff: Node3D
var _window: Node3D
var _light: OmniLight3D
var _toast_at := {}
var _bites := 0.0
var _noise := AudioStreamPlayer3D.new()
var _bench: Node3D             ## on the ferry
var _aboard: Node3D            ## the ferry, while the two of them are on it
var _rides := 0
var _moving: Tween


func _init(for_folk: DivideFolk) -> void:
	folk = for_folk
	name = "DivideWays"


## What can't be walked through: call it before the houses are made solid.
static func plot(ground: TownGround) -> void:
	ground.mown.append_array([Vector3(18.6, 148.9, 3.8), Vector3(MOORING[0].x, MOORING[0].y, 2.2), Vector3(PUDDLE["at"].x, PUDDLE["at"].y, 3.4)])
	for s: Array in [[CAFE, Vector2(0, -1.5), 3.0, 0.8, 2.3], [CAFE, Vector2(-1.5, 0.7), 0.8, 0.8, 0.9], [CAFE, Vector2(1.5, 0.7), 0.8, 0.8, 0.9], [TEA, Vector2(0, 0.55), 2.3, 0.7, 2.3]]:
		var way: Vector2 = (s[0][1] - s[0][0]).normalized()
		ground._add_house(s[0][0] + way * (s[1] as Vector2).y + Vector2(way.y, -way.x) * (s[1] as Vector2).x, s[2], s[3], way.angle() + PI * 0.5, s[4], "")


## Where nothing may grow: x, z, radius.
static func keep() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for s: Array in [[CAFE, 4.0], [EASEL, 4.0], [TEA, 3.5], [MOORING, 3.0], [DEEDS, 3.0]]:
		out.append(Vector3(s[0][0].x, s[0][0].y, s[1]))
	return out


func add_them() -> void:
	_noise.bus = GameSettings.bus("Effects")
	_noise.unit_size = 5.0
	_noise.max_distance = 30.0
	add_child(_noise)
	for part: Callable in [_cafe, _easel, _tea, _mooring, _deeds, _curtains, _on_the_ferry]:
		part.call()
		await folk.town.call("_breath")
	bridge_moved()


# --- What they stand beside ---------------------------------------------------------------------------------------------------------

## A place on the ground with its front toward the second of `where`.
func _stand(where: Array[Vector2]) -> Node3D:
	var n := Node3D.new()
	n.position = folk._on(where[0])
	n.rotation.y = TownFolk._towards(where[0], where[1])
	add_child(n)
	return n


func _stop_in(stand: Node3D, x: float, z: float, turn := 0.0, clip := TownFolk.STAND, secs := 30.0) -> Dictionary:
	var at := stand.transform * Vector3(x, 0, z)
	return {"at": folk._on(Vector2(at.x, at.z)), "turn": stand.rotation.y + turn, "clip": clip, "secs": secs}


func _ball(r: float, colour: Color, at: Vector3, parent: Node3D, squash := Vector3.ONE) -> void:
	var b := SphereMesh.new()
	b.radius = r
	b.height = r * 2.0
	b.radial_segments = 10
	b.rings = 5
	folk._thing(b, colour, at, Vector3.ZERO, parent).scale = squash


## Everything of one colour under `n` as one piece, so that a stall costs a few draws and not fifty.
func _bake(n: Node3D) -> void:
	var by := {}
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if not by.has(mi.material_override):
			by[mi.material_override] = SurfaceTool.new()
		var at := mi.transform
		var up := mi.get_parent() as Node3D
		while up != n:
			at = up.transform * at
			up = up.get_parent() as Node3D
		(by[mi.material_override] as SurfaceTool).append_from(mi.mesh, 0, at)
	for c in n.get_children():
		if not c is Label3D:
			c.free()
	for m: Material in by:
		var one := folk._thing((by[m] as SurfaceTool).commit(), Color.WHITE, Vector3.ZERO, Vector3.ZERO, n)
		one.material_override = m


func _words(text: String, size: int, colour: Color, at: Vector3, parent: Node3D) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.0036
	l.outline_size = 0
	l.modulate = colour
	l.position = at
	UIStyle.paint_sign(l, "notice")
	parent.add_child(l)


## Striped cloth on four poles, `wide` by `deep`, its front edge scalloped.
func _awning(n: Node3D, mid: Vector3, wide: float, deep: float, one: Color, two: Color) -> void:
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]:
			folk._pole(0.045, 0.045, mid.y + 0.2 - z * 0.34, TownFolk.WOOD, Vector3(mid.x + x * wide, (mid.y + 0.2 - z * 0.34) * 0.5, mid.z + z * deep), Vector3.ZERO, n)
	var strips := roundi(wide / 0.38)
	for i in strips:
		var x := mid.x - wide * 0.5 + (i + 0.5) * wide / strips
		folk._box(Vector3(wide / strips, 0.04, deep + 0.5), one if i % 2 == 0 else two, Vector3(x, mid.y + 0.2, mid.z), Vector3(0.3, 0, 0), n)
		folk._box(Vector3(wide / strips, 0.2, 0.04), one if i % 2 == 0 else two, Vector3(x, mid.y - 0.03, mid.z + deep * 0.5 + 0.22), Vector3.ZERO, n)


func _teacup(parent: Node3D, at: Vector3, colour := DivideFolk.CHALK) -> void:
	folk._pole(0.05, 0.075, 0.1, colour, at + Vector3.UP * 0.05, Vector3.ZERO, parent)
	folk._pole(0.062, 0.062, 0.01, Color("a8683a"), at + Vector3.UP * 0.098, Vector3.ZERO, parent)


func _cafe() -> void:
	var n := _stand(CAFE)
	var red := Color("b8483f")
	_awning(n, Vector3(0, 2.1, -1.1), 3.4, 1.6, red, DivideFolk.CHALK)
	folk._box(Vector3(2.9, 0.9, 0.6), Color("7a4f3a"), Vector3(0, 0.45, -1.5), Vector3.ZERO, n)
	folk._box(Vector3(3.1, 0.08, 0.75), DivideFolk.CHALK, Vector3(0, 0.94, -1.5), Vector3.ZERO, n)
	for i in 3:   # bread, and a pile of it
		folk._pole(0.055, 0.05, 0.62, Color("d79a4e"), Vector3(-1.0 + 0.16 * i, 1.04 + 0.05 * (i % 2), -1.5), Vector3(PI * 0.5, 0.25 * i, 0), n)
	folk._pole(0.2, 0.2, 0.14, Color("f0d27a"), Vector3(0.25, 1.05, -1.5), Vector3.ZERO, n)   # a cheese
	folk._pole(0.13, 0.1, 0.34, Color("8f9a9c"), Vector3(0.95, 1.15, -1.5), Vector3.ZERO, n)   # the coffee pot
	for side: float in [-1.5, 1.5]:
		folk._pole(0.06, 0.06, TABLE, Color("3f3a38"), Vector3(side, TABLE * 0.5, 0.7), Vector3.ZERO, n)
		folk._pole(0.26, 0.2, 0.05, Color("3f3a38"), Vector3(side, 0.03, 0.7), Vector3.ZERO, n)
		folk._pole(0.5, 0.5, 0.05, DivideFolk.CHALK, Vector3(side, TABLE, 0.7), Vector3.ZERO, n)
		folk._pole(0.51, 0.53, 0.14, red, Vector3(side, TABLE - 0.09, 0.7), Vector3.ZERO, n)
		folk._pole(0.05, 0.03, 0.2, Color("5d8a5a"), Vector3(side - 0.2, TABLE + 0.12, 0.5), Vector3.ZERO, n)
		_ball(0.07, Color("e6bd4a"), Vector3(side - 0.2, TABLE + 0.26, 0.5), n)
	for at: Vector2 in [Vector2(-2.25, 0.9), Vector2(-1.5, -0.1), Vector2(2.3, 0.9)]:
		folk._pole(0.18, 0.2, 0.44, Color("9a7650"), Vector3(at.x, 0.22, at.y), Vector3.ZERO, n)
	_teacup(n, Vector3(-1.35, TABLE + 0.02, 0.85))
	folk._box(Vector3(1.9, 0.42, 0.06), Color("4a2c22"), Vector3(0, 2.72, -0.3), Vector3.ZERO, n)
	_words("ODILE'S CAFE", 62, DivideFolk.CHALK, Vector3(0, 2.72, -0.26), n)
	_bake(n)
	_bowl = Node3D.new()
	_bowl.position = Vector3(1.5, TABLE + 0.03, 0.55)
	n.add_child(_bowl)
	folk._pole(0.1, 0.17, 0.1, Color("7f9aa3"), Vector3(0, 0.05, 0), Vector3.ZERO, _bowl)
	folk._pole(0.15, 0.15, 0.01, Color("cf7a35"), Vector3(0, 0.095, 0), Vector3.ZERO, _bowl)
	_bake(_bowl)
	folk.person("odile", ODILE, [_stop_in(n, -0.2, 0.5)])
	folk.person("anatole", ANATOLE, [_stop_in(n, 1.5, -0.15)])["reach"] = 0.6
	_cup = Node3D.new()
	_cup.visible = false
	add_child(_cup)
	_teacup(_cup, Vector3.ZERO)
	_bake(_cup)


## One duck, as he sees it. It might be a potato.
func _painting(n: Node3D, at: Vector3, turn: float, lean: float, big := 1.0) -> void:
	var c := Node3D.new()
	c.position = at
	c.rotation = Vector3(lean, turn, 0)
	c.scale = Vector3.ONE * big
	n.add_child(c)
	folk._box(Vector3(0.66, 0.54, 0.04), Color("9a7650"), Vector3.ZERO, Vector3.ZERO, c)
	folk._box(Vector3(0.6, 0.48, 0.04), Color("cfe3e6"), Vector3(0, 0, 0.012), Vector3.ZERO, c)
	_ball(0.15, Color("c99a52"), Vector3(-0.03, -0.05, 0.035), c, Vector3(1.15, 0.8, 0.12))
	_ball(0.075, Color("c99a52"), Vector3(0.12, 0.08, 0.035), c, Vector3(1.0, 0.9, 0.2))
	_ball(0.035, Color("d97a2b"), Vector3(0.2, 0.07, 0.035), c, Vector3(1.5, 0.6, 0.3))
	_ball(0.012, Color("2b2622"), Vector3(0.13, 0.1, 0.05), c)


func _easel() -> void:
	var n := _stand(EASEL)
	var at := Vector3(0.95, 0, 0.35)
	for leg: Vector3 in [Vector3(-0.25, 0, 0.12), Vector3(0.25, 0, 0.12), Vector3(0, 0, -0.3)]:
		folk._pole(0.025, 0.02, 1.45, TownFolk.WOOD, at + Vector3(leg.x * 0.6, 0.7, leg.z * 0.6), Vector3(-leg.z * 0.7, -0.55, leg.x * 0.5), n)
	_painting(n, at + Vector3(-0.03, 1.02, 0.1), -0.55, -0.12, 1.15)
	for i in 4:   # a few of the four hundred
		_painting(n, Vector3(-1.6 - 0.72 * i, 0.27, 0.5 - 0.3 * i), 0.3 - 0.1 * i, -0.3)
	folk._pole(0.13, 0.15, 0.26, Color("7d8a8c"), Vector3(0.45, 0.13, 0.75), Vector3.ZERO, n)
	folk._pole(0.13, 0.13, 0.02, Color("6fa0b8"), Vector3(0.45, 0.25, 0.75), Vector3.ZERO, n)
	_bake(n)
	folk.person("bastien", BASTIEN, [_stop_in(n, 0.0, 0.0, 0.15, "talk", 30.0)])
	_duck = Node3D.new()
	var white := Color("f4f1e6")
	_ball(0.17, white, Vector3(0, 0.17, 0), _duck, Vector3(0.85, 0.75, 1.25))
	_ball(0.1, white, Vector3(0, 0.38, 0.15), _duck)
	folk._pole(0.06, 0.05, 0.16, white, Vector3(0, 0.28, 0.14), Vector3.ZERO, _duck)
	_ball(0.05, Color("e08a2c"), Vector3(0, 0.365, 0.26), _duck, Vector3(0.9, 0.4, 1.3))
	for x: float in [-0.065, 0.065]:
		_ball(0.014, Color("2b2622"), Vector3(x, 0.41, 0.225), _duck)
		_ball(0.1, Color("e4dfd0"), Vector3(x * 2.0, 0.19, -0.03), _duck, Vector3(0.3, 0.6, 1.1))
	_ball(0.06, white, Vector3(0, 0.25, -0.2), _duck, Vector3(0.7, 0.7, 1.0))
	_bake(_duck)
	add_child(_duck)
	_duck_home = folk._on(Vector2(n.position.x - 1.2, n.position.z + 3.0))
	_duck.position = _duck_home
	_duck.rotation.y = 1.2


func _tea() -> void:
	var n := _stand(TEA)
	var orange := Color("e8862e")
	_awning(n, Vector3(0, 2.0, 0.35), 2.6, 1.5, Color("d6457f"), Color("f0b23c"))
	folk._box(Vector3(2.2, 0.6, 0.55), Color("2f8f8a"), Vector3(0, 0.3, 0.55), Vector3.ZERO, n)
	folk._box(Vector3(2.36, 0.07, 0.7), Color("9a7650"), Vector3(0, 0.64, 0.55), Vector3.ZERO, n)
	_ball(0.19, Color("c79a3f"), Vector3(0.8, 0.84, 0.55), n, Vector3(1.0, 0.85, 1.0))   # the kettle
	folk._pole(0.03, 0.02, 0.22, Color("c79a3f"), Vector3(0.58, 0.88, 0.55), Vector3(0, 0, 0.9), n)
	folk._pole(0.05, 0.02, 0.06, Color("7d5a22"), Vector3(0.8, 1.02, 0.55), Vector3.ZERO, n)
	for i in 4:
		_teacup(n, Vector3(-0.95 + 0.2 * i, 0.675, 0.62 - 0.08 * (i % 2)))
	folk._pole(0.16, 0.12, 0.16, Color("7a4f3a"), Vector3(0.42, 0.75, 0.42), Vector3.ZERO, n)
	_ball(0.07, Color("d9b06a"), Vector3(0.39, 0.85, 0.42), n)   # ginger
	_ball(0.06, Color("d9b06a"), Vector3(0.47, 0.84, 0.46), n)
	for k in 2:   # marigolds, in two swags along the front and down each post
		for i in 11:
			var t := i / 10.0
			_ball(0.062, orange if i % 2 == 0 else Color("f5c542"), Vector3(-1.3 + 1.3 * k + 1.3 * t, 1.86 - 0.34 * sin(t * PI), 1.37), n)
	for x: float in [-1.3, 1.3]:
		for i in 6:
			_ball(0.058, orange if i % 2 == 0 else Color("f5c542"), Vector3(x, 1.8 - 0.13 * i, 1.16), n)
	folk._box(Vector3(0.8, 0.36, 0.05), Color("efe2bd"), Vector3(0, 0.33, 0.85), Vector3.ZERO, n)
	_words("TEA", 74, Color("4a2c22"), Vector3(0, 0.33, 0.885), n)
	folk._box(Vector3(1.5, 0.07, 0.36), Color("9a7650"), Vector3(-2.2, 0.4, 0.9), Vector3(0, 0.5, 0), n)
	for x: float in [-0.55, 0.55]:
		folk._box(Vector3(0.08, 0.38, 0.3), TownFolk.WOOD, Vector3(-2.2 + x * 0.88, 0.19, 0.9 - x * 0.48), Vector3(0, 0.5, 0), n)
	folk._box(Vector3(1.3, 0.28, 0.6), TownFolk.WOOD, Vector3(0, 0.14, -0.1), Vector3.ZERO, n)   # she can't see over it without
	_bake(n)
	var up := _stop_in(n, 0.0, -0.05)
	up["at"] += Vector3.UP * 0.28
	folk.person("kamala", KAMALA, [up])["reach"] = 0.7


func _mooring() -> void:
	var n := _stand(MOORING)
	var at := MOORING[0]
	var wet := Vector2.DOWN
	var least := INF
	for k in 24:   # the way to the water
		var way := Vector2.from_angle(TAU * k / 24.0)
		for r in range(4, 24):
			if folk.ground.height(at + way * r * 0.5) < -0.9:
				if r * 0.5 < least:
					least = r * 0.5
					wet = way
				break
	var houses := folk.town.get("_houses") as PlankHouses
	var berth := at + wet * (least + 1.6)
	_skiff = houses._put("skiff", "red", Vector3(berth.x, 0, berth.y), -wet.angle(), 1.15)
	_skiff.set_meta("draught", 0.14)
	houses.wear(_skiff, houses._afloat_skins["red"])
	houses._afloat.append(_skiff)
	houses.tide_moved()
	var notes := Node3D.new()   # nine letters, pinned to it
	_skiff.add_child(notes)
	for i in 9:
		folk._box(Vector3(0.2, 0.015, 0.15), DivideFolk.CHALK, Vector3(-0.9 + 0.24 * i, 0.62, 0.05 * sin(i * 5.0)), Vector3(0.1 * sin(i * 3.0), sin(i * 7.0), 0), notes)
	_bake(notes)
	var post := at + wet * (least - 1.2) + wet.orthogonal() * 1.5
	folk._board("MR ANAND'S PLACE", folk._on(post), TownFolk._towards(post, at - wet * 2.0), 1.7)
	folk._box(Vector3(1.1, 0.05, 0.8), Color("7a4fa0"), Vector3(0, 0.03, 0), Vector3.ZERO, n)   # his mat
	folk._box(Vector3(0.9, 0.055, 0.6), Color("e0b64a"), Vector3(0, 0.032, 0), Vector3.ZERO, n)
	_bake(n)
	var he := folk.person("anand", ANAND, [_stop_in(n, 0.0, 0.0)])
	_fan = Node3D.new()
	(he["body"] as Node3D).add_child(_fan)
	_fan.position = Vector3(0, 0.5, -0.2)
	for row in 2:
		for i in 13 - row * 2:
			var a := (i - 6.0 + row) * 0.235
			var out := Vector3(sin(a), cos(a), -0.12 - 0.05 * row)
			var long := 1.08 - 0.28 * row
			folk._pole(0.02, 0.012, long, Color("2f7a55"), out * long * 0.5, Vector3(-0.1, 0, -a), _fan)
			var feather := Node3D.new()
			feather.position = out * long
			feather.rotation.z = -a
			_fan.add_child(feather)
			_ball(0.15, Color("2f9a6a") if row == 0 else Color("3fae86"), Vector3.ZERO, feather, Vector3(0.8, 1.25, 0.16))
			_ball(0.085, Color("e0b64a"), Vector3(0, 0.03, 0.02), feather, Vector3(0.95, 1.1, 0.16))
			_ball(0.05, Color("2f4fa8"), Vector3(0, 0.03, 0.033), feather, Vector3(1.0, 1.0, 0.2))
	_bake(_fan)
	_fan.visible = false


func _deeds() -> void:
	var n := _stand(DEEDS)
	var list := n.transform * Vector3(-0.4, 0, -1.9)
	folk._board("MY SECRET GOOD DEEDS\n11 SO FAR", folk._on(Vector2(list.x, list.z)), n.rotation.y, 1.9)
	folk.person("pillai", PILLAI, [_stop_in(n, 0.0, 0.0)])


## The house he goes home to: a warm window beside the door, with the curtains shut.
func _curtains() -> void:
	var best := INF
	for d: Dictionary in (folk.town.get("_houses") as PlankHouses).doors:
		var far := Vector2(d["at"].x, d["at"].z).distance_to(TOAST_DOOR)
		if far < best:
			best = far
			_toast_at = d
	var out: Vector2 = _toast_at["out"]
	_window = Node3D.new()
	_window.position = _toast_at["at"]
	_window.rotation.y = atan2(out.x, out.y)
	add_child(_window)
	var w := Vector3(1.68, 1.35, 0.16)   # over the window that is there
	folk._box(Vector3(0.98, 0.92, 0.06), TownFolk.WOOD, w, Vector3.ZERO, _window)
	var cloth := Node3D.new()
	for i in 6:
		folk._box(Vector3(0.15, 0.78, 0.05), Color("f0a848") if i % 2 == 0 else Color("e0913a"), w + Vector3(-0.36 + 0.144 * i, 0, 0.03), Vector3(0, 0.25 if i % 2 == 0 else -0.25, 0), cloth)
	folk._box(Vector3(1.06, 0.07, 0.14), TownFolk.WOOD, w + Vector3(0, -0.48, 0.05), Vector3.ZERO, _window)
	_bake(_window)
	_bake(cloth)
	for mi in cloth.get_children():   # lit from behind
		var m := ((mi as MeshInstance3D).material_override as ShaderMaterial)
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = (m.get_shader_parameter("base_colour") as Color).lightened(0.15)
		(mi as MeshInstance3D).material_override = glow
	_window.add_child(cloth)
	_light = OmniLight3D.new()
	_light.light_color = Color("ffc070")
	_light.light_energy = 1.3
	_light.omni_range = 3.2
	_light.position = w + Vector3(0, 0, 0.7)
	_light.shadow_enabled = false
	_window.add_child(_light)
	_window.visible = false


## A bench along one side of the ferry, for passengers that nobody has seen.
func _on_the_ferry() -> void:
	_bench = Node3D.new()
	(folk.town.get("_boat") as Node3D).add_child(_bench)
	_bench.position = Vector3(-1.05, DECK, -0.8)
	folk._box(Vector3(1.9, 0.07, 0.42), Color("9a7650"), Vector3(0, 0.36, 0), Vector3.ZERO, _bench)
	for x: float in [-0.8, 0.8]:
		folk._box(Vector3(0.09, 0.34, 0.36), TownFolk.WOOD, Vector3(x, 0.17, 0), Vector3.ZERO, _bench)
	_bake(_bench)
	var cups := Node3D.new()
	cups.name = "Cups"
	_bench.add_child(cups)
	_teacup(cups, Vector3(-0.07, 0.395, 0.08))
	_teacup(cups, Vector3(0.1, 0.395, 0.1))
	folk._pole(0.06, 0.05, 0.24, Color("b8483f"), Vector3(0.02, 0.51, -0.09), Vector3.ZERO, cups)   # her flask
	_bake(cups)
	cups.visible = false


# --- As the day goes on ------------------------------------------------------------------------------------------------------------------

func bridge_moved() -> void:
	if _skiff != null:   # somebody has got the message, or the tide
		_skiff.visible = not folk.ground.freed


## Is he at home with the curtains shut?
func at_home() -> bool:
	return _window != null and _window.visible


func tick(delta: float, cam: Camera3D, pip: Vector3) -> void:
	if _window == null or folk.away:
		return
	_ride_with(cam, pip)
	_duck_about(delta, pip)
	if _cup.visible:
		_cup.position = pip + Basis(Vector3.UP, folk._pip.rotation.y) * Vector3(0, 0.34, 0.34)
	if folk.quick or folk.talking:
		return
	var at: Vector3 = folk.who("anatole")["stops"][0]["at"]
	if not at_home():
		if folk.heard.has("dv_anatole") and not folk.heard.has("dv_anatole_toast") and _unseen(cam, pip, at):
			_goes_home(true)
	elif folk.heard.has("dv_anatole_toast") and _unseen(cam, pip, at) and _unseen(cam, pip, _toast_at["at"]):
		_goes_home(false)
	else:
		_bites -= delta
		if _bites <= 0.0:
			_bites = CRUNCH
			_sound_at("res://assets/audio/stack/munch.ogg", _window.global_position, 1.25)


## Far off, or behind the camera and not close.
func _unseen(cam: Camera3D, pip: Vector3, at: Vector3) -> bool:
	var far := pip.distance_to(at)
	return far > GONE * 2.0 or far > 9.0 and cam != null and not cam.is_position_in_frustum(at + Vector3.UP * 0.6) and not cam.is_position_in_frustum(at + Vector3.UP * 1.3)


func _goes_home(home: bool) -> void:
	var n := folk.who("anatole")
	_put_by(n, home)
	_bowl.visible = not home
	_window.visible = home
	_bites = 0.5
	var words := folk.to_read.filter(func(w: Dictionary) -> bool: return w["talk"] == "dv_anatole_toast")
	for w: Dictionary in words:
		folk.to_read.erase(w)
	if home:
		var out: Vector2 = _toast_at["out"]
		var step: Vector3 = _toast_at["at"] + Vector3(out.x, 0, out.y) * (float(_toast_at.get("porch", 0.0)) + 0.5)
		folk.to_read.append({"at": step, "talk": "dv_anatole_toast"})


## Out of the town for now, or back where they stand.
func _put_by(n: Dictionary, gone: bool) -> void:
	n.erase("gone")
	if gone:
		n["gone"] = true
	(n["body"] as Node3D).visible = not gone
	var s: Dictionary = n["stops"][0]
	n["pos"] = s["at"] + (Vector3.DOWN * 60.0 if gone else Vector3.ZERO)
	(n["body"] as Node3D).position = n["pos"]
	(n["body"] as Node3D).rotation.y = s["turn"]


func _sound_at(file: String, at: Vector3, pitch := 1.0, db := 0.0) -> void:
	if folk.quick:
		return
	_noise.stream = load(file)
	_noise.position = at
	_noise.pitch_scale = pitch
	_noise.volume_db = db
	_noise.play()


## Out on the water for a while after it has been painted, and then back up the bank.
func _duck_about(delta: float, pip: Vector3) -> void:
	if _duck_swims > 0.0:
		_duck_swims -= delta
		var bob := 0.03 * sin(folk._clock * 2.2)
		_duck.position.y = maxf(folk.ground.level - 0.05, folk.ground.height(Vector2(_duck.position.x, _duck.position.z))) + bob
		_duck.rotation.y += delta * 0.25
		if _duck_swims <= 0.0:
			if _duck.position.distance_to(pip) < 16.0:
				_duck_swims = 6.0
			else:
				_duck.position = _duck_home
	elif not (_moving != null and _moving.is_running()):
		_duck.rotation.y = 1.2 + 0.5 * sin(folk._clock * 0.4)


## Waddling over the ground to `to`.
func _waddle(t: float, from: Vector2, to: Vector2) -> void:
	var p := from.lerp(to, t)
	_duck.position = Vector3(p.x, maxf(folk.ground.stand(p, -INF), folk.ground.level - 0.05) + 0.03 * absf(sin(t * from.distance_to(to) * 9.0)), p.y)
	_duck.rotation = Vector3(0, TownFolk._towards(from, to), 0.16 * sin(t * from.distance_to(to) * 9.0))


# --- Talking ---------------------------------------------------------------------------------------------------------------------------------

## At his door, with the lit window in the picture.
func hear_toast() -> void:
	folk._turn_pip(_window.global_transform * Vector3(1.68, 0, 0))
	folk.view = [_window.global_transform * Vector3(2.7, 1.6, 4.6), _window.global_transform * Vector3(0.95, 0.6, 0.3)]
	await folk.play("dv_anatole_toast", func(_i: int, text: String) -> void:
		if text.containsn("crunch"):
			_sound_at("res://assets/audio/stack/munch.ogg", _window.global_position, 1.25, 4.0))


func has(id: String) -> bool:
	return id in ["anatole", "odile", "bastien", "anand", "pillai", "kamala"]


func next_talk(id: String) -> String:
	if _aboard != null and id in ["bastien", "kamala"]:
		return "dv_friends_after" if folk.ground.freed and folk.heard.has("dv_friends") else "dv_friends_again"
	var after := "dv_%s_after" % id
	return folk.next_talk("dv_" + id, after if folk.ground.freed and folk.has(after) else "")


func talk(n: Dictionary, id: String) -> void:
	if folk.quick:
		await folk.play(id)
		return
	await folk.play(id, _act.bind(n))
	_cup.visible = false
	if _moving != null and _moving.is_running() and n["id"] == "pillai":
		await _moving.finished
	if n["id"] == "anand":
		_tail(false)
	elif n["id"] == "anatole":
		_bowl.position.z = 0.55


## What you see them do while they say it.
func _act(i: int, text: String, n: Dictionary) -> void:
	if i == 0 and n["id"] == "bastien":   # from where you can see what he's painting
		var on := Transform3D(Basis(Vector3.UP, TownFolk._towards(EASEL[0], EASEL[1])), n["pos"])
		folk.view = [on * Vector3(2.6, 1.6, 4.2), on * Vector3(0.35, 0.6, 0.4)]
	if text.begins_with("(A goose in a napkin"):
		create_tween().tween_property(_bowl, "position:z", 0.98, 0.7).set_trans(Tween.TRANS_SINE).set_delay(0.5)
	elif text.begins_with("(A cat puts a cup") or text.begins_with("(A tortoise puts a cup"):
		_cup.visible = true
		if text.begins_with("(A cat"):
			_sound_at("res://assets/audio/pokes/ting.ogg", n["pos"], 1.9, -6.0)
	elif text.begins_with("(The duck he's painting"):
		var at := Vector2(_duck.position.x, _duck.position.z)
		var him := Vector2(n["pos"].x, n["pos"].z)
		var beside := Transform3D(Basis(Vector3.UP, TownFolk._towards(EASEL[0], EASEL[1])), n["pos"]) * Vector3(-0.8, 0, 1.15)
		var near_it := Vector2(beside.x, beside.z)
		var out := Vector2(him.x - 7.5, him.y + 0.5)
		_restart()
		_moving.tween_method(_waddle.bind(at, near_it), 0.0, 1.0, 1.3)
		_moving.tween_interval(0.7)
		_moving.tween_method(_waddle.bind(near_it, out), 0.0, 1.0, 3.2)
		_moving.tween_callback(func() -> void:
			_duck_swims = 30.0
			_sound_at("res://assets/audio/pip/move_splash_1.ogg", _duck.position, 1.3, -4.0))
	elif text.begins_with("(His tail goes up"):
		_tail(true)
		(n["body"] as KitCreature).play_clip("talk_big")
	elif text.begins_with("(A hedgehog takes Pip"):
		_over_the_puddle(n, true)
	elif text.begins_with("I'll help you. Five"):
		_over_the_puddle(n, false)


func _restart() -> void:
	if _moving != null:
		_moving.kill()
	_moving = create_tween()


func _tail(up: bool) -> void:
	if not up and not _fan.visible:
		return
	var t := create_tween()
	if up:
		_fan.scale = Vector3(0.06, 0.3, 0.6)
		_fan.visible = true
		t.tween_property(_fan, "scale", Vector3.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		t.tween_property(_fan, "scale", Vector3(0.06, 0.25, 0.6), 0.3).set_ease(Tween.EASE_IN)
		t.tween_callback(func() -> void: _fan.visible = false)


## Arm in arm over her puddle, and back again when he asks.
func _over_the_puddle(n: Dictionary, over: bool) -> void:
	var body := n["body"] as Node3D
	var home: Vector3 = n["stops"][0]["at"]
	var mid := Vector2(PUDDLE["at"].x, PUDDLE["at"].y)
	var across := (mid - Vector2(home.x, home.z)) * 2.0
	var side := across.normalized().orthogonal() * 0.5 + across.normalized() * 0.6   # he goes first, so that you can see them both
	var hers := Vector2(home.x, home.z) + (across if over else Vector2.ZERO)
	var pip := folk.town.get("pip") as TownWalker
	var from := [Vector2(body.position.x, body.position.z), Vector2(pip.position.x, pip.position.z)]
	var wide := folk._on(mid)
	var eye := across.normalized().orthogonal() * 4.8
	for way: float in [-1.0, 1.0]:
		var at := wide + Vector3(eye.x * way, 1.7, eye.y * way)
		if folk._sees(wide + Vector3.UP * 0.8, at, false):
			folk.view = [at, wide + Vector3.UP * 0.55]
			break
	folk.walking_him = true
	n.erase("faces")
	_restart()
	var go := func(t: float) -> void:
		var a: Vector2 = (from[0] as Vector2).lerp(hers, t)
		var b: Vector2 = (from[1] as Vector2).lerp(hers + side, t)
		body.position = folk._on(a)
		n["pos"] = body.position
		n["turn"] = TownFolk._towards(from[0], hers)
		pip.put(folk._on(b))
		folk._pip.rotation.y = n["turn"]
	_moving.tween_method(go, 0.0, 1.0, 1.5)
	folk.town.get("_anim").play("pip_walk" if folk.town.get("_anim").has_animation("pip_walk") else "pip_idle")
	_moving.tween_callback(func() -> void:
		folk.walking_him = false
		folk.town.set("_gait", "")
		n["faces"] = folk._pip
		n["turn"] = n["stops"][0]["turn"])


# --- On the ferry ------------------------------------------------------------------------------------------------------------------------------

func _friends() -> Array[Dictionary]:
	return [folk.who("kamala"), folk.who("bastien")]


## Once he has met the two of them, they are on it: every time until he has heard them out, and then every other time.
func will_ride() -> bool:
	if folk.quick or _bench == null or not folk.heard.has("dv_bastien") or not folk.heard.has("dv_kamala"):
		return false
	if not folk.ground.freed and not folk.heard.has("dv_dilly_susan") or folk.quest == null or folk.quest.dilly_owes():
		return false   # Dilly has something of her own to say
	return ride_talk() != "" or _rides % 2 == 1


func ride_talk() -> String:
	if not folk.heard.has("dv_friends"):
		return "dv_friends"
	var next := "dv_friends_after" if folk.ground.freed else "dv_friends_again"
	return "" if folk.heard.has(next) else next


func ferry_moves(off: bool, boat: Node3D) -> void:
	if not off or _bench == null:
		return
	if _aboard == null and will_ride():
		_aboard = boat
		_bench.get_node("Cups").set("visible", true)
		for n in _friends():
			n["clip"] = "sit_drink" if n["id"] == "kamala" else "sit"
			n["on"] = ""
		_sit_them()
	_rides += 1


func riding() -> bool:
	return _aboard != null


func _sit_them() -> void:
	var i := 0
	for n in _friends():
		var body := n["body"] as Node3D
		body.position = _bench.global_transform * Vector3([-0.55, 0.6][i], 0.02, [0.12, 0.1][i])
		n["pos"] = body.position
		n["turn"] = _bench.global_rotation.y + [0.25, -0.1][i]
		if not n.has("faces"):
			body.rotation.y = n["turn"]
		i += 1


## They stay on it after he has got off, until nobody is looking.
func _ride_with(cam: Camera3D, pip: Vector3) -> void:
	if _aboard == null:
		return
	_sit_them()
	if folk.talking or bool(folk.town.get("_riding")) or not _unseen(cam, pip, _aboard.global_position):
		return
	if _friends().any(func(n: Dictionary) -> bool: return not _unseen(cam, pip, n["stops"][0]["at"])):
		return
	_aboard = null
	for n in _friends():
		n["clip"] = n["stops"][0]["clip"]
		n["on"] = ""
		n["turn"] = n["stops"][0]["turn"]
		_put_by(n, false)


# --- Checking it ---------------------------------------------------------------------------------------------------------------------------------

## The toast and the ferry friends, which just talking to people never plays. `ok`: (good, what).
func check(ok: Callable) -> void:
	folk.quick = false
	folk.heard.clear()
	var far := folk._on(CAFE[0]) + Vector3(0, 0, 60)
	tick(0.1, null, far)
	ok.call(not at_home(), "Anatole stays at his table until Pip has met him")
	folk.heard["dv_anatole"] = 1
	tick(0.1, null, far)
	ok.call(at_home() and not (folk.who("anatole")["body"] as Node3D).visible, "then he goes home and shuts the curtains")
	var step: Vector3 = folk.to_read[-1]["at"]
	var spot := Vector2(step.x, step.z)
	ok.call(folk.words_near(folk._on(spot)).get("talk", "") == "dv_anatole_toast" and folk.ground.can_walk(spot), "and Pip can stand at the door and hear it")
	folk.heard["dv_anatole_toast"] = 1
	tick(0.1, null, far)
	ok.call(not at_home() and (folk.who("anatole")["body"] as Node3D).visible and folk.words_near(folk._on(spot)).is_empty(), "once he has been heard he is back at his table")
	var boat := folk.town.get("_boat") as Node3D
	var story := [["", ""], ["dv_bastien", ""], ["dv_kamala", ""], ["dv_dilly_susan", "dv_friends"], ["dv_friends", "dv_friends_again"]]
	var wrong := PackedStringArray()
	for s: Array in story:
		if s[0] != "":
			folk.heard[s[0]] = 1
		_rides = 0
		if will_ride() != (s[1] != "") or s[1] != "" and ride_talk() != s[1]:
			wrong.append("after %s: %s" % s)
	folk.ground.freed = true
	if ride_talk() != "dv_friends_after":
		wrong.append("after the bridge")
	folk.ground.freed = false
	ok.call(wrong.is_empty(), "the two friends ride once he has met them both, and have the right thing to say. %s" % ", ".join(wrong))
	ferry_moves(true, boat)
	var on := riding() and _friends().all(func(n: Dictionary) -> bool: return (n["pos"] as Vector3).distance_to(boat.global_position) < 3.0)
	tick(0.1, null, Vector3(-200, 0, -200))
	ok.call(on and not riding() and _friends().all(func(n: Dictionary) -> bool: return (n["pos"] as Vector3).distance_to(n["stops"][0]["at"]) < 0.1), "they sit on the ferry, and go back to their own banks when nobody is looking")
	folk.heard.clear()
	folk.quick = true
