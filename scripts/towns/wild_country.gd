class_name WildCountry
extends RefCounted
## Whose country a place between the districts is (THE-486, docs/recipes/wild-country.md). Every district runs out into the land round it: its own ground colours and
## its own flowers as far as NEAR metres from its edge, less and less of them to FAR, and plain open country where nobody is near. Answers in the wild's own metres.

const PLAIN := "plain"
const NEAR := 20.0
const FAR := 128.0
const RAGGED := 30.0         ## metres by which that edge wanders in and out
const PIXEL := 8.0           ## metres to a pixel of the picture the ground is painted by,
const STRIPS := ["grass_deep", "grass_pale", "grass_dry", "lane_deep", "lane_pale", "bloom"]   ## and what is in it, one above the other
const HIGH := Vector2(11.0, 17.0)   ## how high up plain country turns to heather
## The ground of a district by tidesend_ground.gdshader's own names, where it isn't Tidesend's. looks_district.gd reads them from here too.
const EARTH := {
	"reach": {"lane_deep": Color("b59a8e"), "lane_pale": Color("dccbbb"), "crust": Color("efe2d2"), "grass_deep": Color("5b8a4c"), "grass_pale": Color("8cb765"), "grass_dry": Color("a9c878")},
	"cypress": {"lane_deep": Color("71573f"), "lane_pale": Color("a88a5d"), "crust": Color("c0a06a"), "grass_deep": Color("3c6a41"), "grass_pale": Color("77a24c"), "grass_dry": Color("a8a04e"), "mud": Color("43362f")},
	"sluice": {"lane_deep": Color("6b5452"), "lane_pale": Color("a58878"), "crust": Color("bf9c80"), "grass_deep": Color("4d7350"), "grass_pale": Color("88a65c"), "grass_dry": Color("b59f5c"), "mud": Color("4b3a4d")},
	"sunken": {"lane_deep": Color("c9b394"), "lane_pale": Color("efe0c0"), "crust": Color("fbf1d8"), "mud": Color("d6bf9e"), "grass_deep": Color("4b8a78"), "grass_pale": Color("8cc29a"), "grass_dry": Color("c9c287")},
	"market": {"lane_deep": Color("9a5f4c"), "lane_pale": Color("dfae7e"), "crust": Color("efc592"), "grass_deep": Color("5b8a3f"), "grass_pale": Color("a3c35a"), "grass_dry": Color("dcc05c"), "mud": Color("7b5c50")},
}
const TIDESEND := {"grass_deep": Color(0.32, 0.39, 0.25), "grass_pale": Color(0.50, 0.55, 0.34), "grass_dry": Color(0.63, 0.61, 0.39), "lane_deep": Color(0.56, 0.47, 0.36), "lane_pale": Color(0.75, 0.67, 0.53)}
const MEADOW := {"grass_deep": Color("56793f"), "grass_pale": Color("8ba656"), "grass_dry": Color("b5ad68"), "lane_deep": Color("94775a"), "lane_pale": Color("c9b08a")}
const MOOR := {"grass_deep": Color("56683f"), "grass_pale": Color("8a8a55"), "grass_dry": Color("a98a72"), "lane_deep": Color("857566"), "lane_pale": Color("b9ab98")}
## What a hillside of each is in flower with, seen from too far off to see a flower: one colour, and another.
const BLOOM := {
	"divide": [Color("f0c03e"), Color("e08a3c")], "strand_road": [Color("f4ecd2"), Color("8c74cf")], "strand": [Color("ee94b8"), Color("f3e6c0")], "reach": [Color("ee8fb4"), Color("fbe6ec")],
	"cypress": [Color("8c74cf"), Color("5b7fd0")], "sluice": [Color("d8432f"), Color("ee7a3c")], "quay": [Color("6a92e0"), Color("8c74cf")], "sunken": [Color("f58f8a"), Color("b9a4e6")],
	"market": [Color("ee5a4c"), Color("f7c437")], "plain": [Color("fbf4dc"), Color("f4cf52")], "moor": [Color("b0588e"), Color("8f5f9e")],
}

var ids: Array[String] = []
var _spots: Array[Rect2] = []
var _ground: WildGround
var _edge := FastNoiseLite.new()
var _drifts := FastNoiseLite.new()
var _which := FastNoiseLite.new()


func _init(ground: WildGround) -> void:
	_ground = ground
	for id: String in ground.spots:
		ids.append(id)
		_spots.append((ground.spots[id] as Rect2).grow(TownGround.MARGIN))
	_edge.seed = 11
	_edge.frequency = 0.016
	_drifts.seed = 27
	_drifts.frequency = 0.024
	_which.seed = 5
	_which.frequency = 0.013


## How much of each district's country there is at `p`, in the order of `ids`. What is left up to 1 is plain.
func shares(p: Vector2) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var all := 0.0
	var off := _edge.get_noise_2dv(p) * RAGGED
	for r in _spots:
		var d := p.distance_to(p.clamp(r.position, r.end))
		var w := 1.0 - smoothstep(NEAR, FAR, d + off * minf(d / 40.0, 1.0)) if d < FAR + RAGGED else 0.0
		out.append(w)
		all += w
	if all > 1.0:
		for i in out.size():
			out[i] /= all
	return out


## The one whose turn it is at `p`, by a throw of 0 to 1: the mixture comes of throwing often.
func whose(p: Vector2, dice: float) -> String:
	var s := shares(p)
	for i in s.size():
		dice -= s[i]
		if dice < 0.0:
			return ids[i]
	return PLAIN


## How thick flowers stand at `p`, 0 to 1: in drifts, with open grass between.
func drift(p: Vector2) -> float:
	return smoothstep(-0.10, 0.16, _drifts.get_noise_2dv(p))


## Which of a country's flowers a drift is made of, 0 to 1, so that one drift is mostly of one kind.
func kind(p: Vector2) -> float:
	return clampf(0.5 + _which.get_noise_2dv(p) * 1.1, 0.0, 0.999)


func heath(y: float) -> float:
	return smoothstep(HIGH.x, HIGH.y, y)


static func earth(id: String) -> Dictionary:
	return TIDESEND.merged(EARTH.get(id, {}), true)


## One colour of the ground at a place.
func colour(what: String, p: Vector2) -> Color:
	var s := shares(p)
	return _mixed(what, s, heath(_ground.height(p)))


func _mixed(what: String, s: PackedFloat32Array, high: float) -> Color:
	var left := 1.0
	var c := Color(0, 0, 0)
	for i in s.size():
		if s[i] > 0.0:
			c += (earth(ids[i])[what] as Color) * s[i]
			left -= s[i]
	c += (MEADOW[what] as Color).lerp(MOOR[what], high) * maxf(left, 0.0)
	return Color(c.r, c.g, c.b)


## The picture the ground is painted by (wild_ground.gdshader): STRIPS, one above the other, a pixel every PIXEL metres. In the first one's alpha is how far
## from any district it is, in the last one's how thick the flowers are. Made on another thread.
func picture() -> Image:
	var w := ceili(_ground.size.x / PIXEL)
	var h := ceili(_ground.size.y / PIXEL)
	var px := PackedByteArray()
	px.resize(w * h * STRIPS.size() * 4)
	var mine: Array[Dictionary] = []
	for id in ids:
		mine.append(earth(id))
	for z in h:
		for x in w:
			var p := (Vector2(x, z) + Vector2(0.5, 0.5)) * PIXEL
			var s := shares(p)
			var left := 1.0
			var near := 0.0
			for v in s:
				left -= v
				near = maxf(near, v)
			left = maxf(left, 0.0)
			var y := _ground.height(p)
			var high := heath(y)
			var what := kind(p)
			for k in STRIPS.size():
				var c := Color(0, 0, 0)
				if k < 5:
					var name_: String = STRIPS[k]
					for i in s.size():
						if s[i] > 0.0:
							c += (mine[i][name_] as Color) * s[i]
					c += (MEADOW[name_] as Color).lerp(MOOR[name_], high) * left
				else:
					var one := 0 if what < 0.55 else 1
					for i in s.size():
						if s[i] > 0.0:
							c += (BLOOM[ids[i]][one] as Color) * s[i]
					c += (BLOOM["plain"][one] as Color).lerp(BLOOM["moor"][one], high) * left
				c.a = 1.0 if k > 0 and k < 5 else 1.0 - smoothstep(0.75, 1.0, near) if k == 0 else maxf(drift(p), high * left * 0.8) * smoothstep(1.0, 1.6, y)
				var at := ((k * h + z) * w + x) * 4
				px[at] = c.r8
				px[at + 1] = c.g8
				px[at + 2] = c.b8
				px[at + 3] = c.a8
	return Image.create_from_data(w, h * STRIPS.size(), false, Image.FORMAT_RGBA8, px)
