class_name LostThings
## The lost things of Wickwater: one is hidden in each walk-in room, and each has a peg in the Storeroom at the market, where
## the newt keeps Lost Property (docs/recipes/rooms.md). A room hides its own with Room3D.hide_lost. Words: `lost_<id>` when he
## finds it, `store_in_<id>` when he hands it in and `store_hint_<id>` while its peg is empty, in lines/rooms.txt.

## id -> the script of the room it is hidden in, and what the peg's tag says.
const THINGS := {
	"slipper": {"room": "visitors_room", "tag": "SLIPPER\n(left)"},
	"duck": {"room": "boiler_room", "tag": "DUCK\n(rubber)"},
	"drumstick": {"room": "backstage_tent", "tag": "STICK\n(drum)"},
	"glasses": {"room": "moth_nook", "tag": "GLASSES\n(urgent)"},
	"teeth": {"room": "sweet_shop", "tag": "TEETH\n(all)"},
	"comma": {"room": "minutes_room", "tag": "COMMA\n(one)"},
	"nine": {"room": "counting_house", "tag": "NINE\n(or six)"},
	"shadow": {"room": "lantern_workshop", "tag": "SHADOW\n(small)"},
	"knob": {"room": "guest_corridor", "tag": "KNOB\n(door)"},
	"marble": {"room": "beached_cabin", "tag": "MARBLE\n(1 of all)"},
}


## The thing hidden in the room whose script is called `room`, or "".
static func in_room(room: String) -> String:
	for id: String in THINGS:
		if THINGS[id]["room"] == room:
			return id
	return ""


static func found(id: String) -> bool:
	return bool(GameState.get_flag("lost_" + id))


static func find(id: String) -> void:
	GameState.set_flag("lost_" + id)


static func home(id: String) -> bool:
	return bool(GameState.get_flag("lost_%s_home" % id))


static func hand_in(id: String) -> void:
	GameState.set_flag("lost_%s_home" % id)
	GameState.set_flag("lost_home_count", count_home())   # the quest log counts on it


static func count_found() -> int:
	return THINGS.keys().filter(found).size()


static func count_home() -> int:
	return THINGS.keys().filter(home).size()


## What he has on him: found, and not handed in.
static func on_him() -> Array:
	return THINGS.keys().filter(func(id: String) -> bool: return found(id) and not home(id))


static func still_out() -> Array:
	return THINGS.keys().filter(func(id: String) -> bool: return not found(id))


## The thing itself, about 30 cm tall with its foot at the origin.
static func make(id: String) -> Node3D:
	var it := Node3D.new()
	var line := 0.012
	match id:
		"slipper":
			var felt := KitForms.paint(Color("4f7fb0"), line)
			KitForms.ball(it, 0.13, felt, Vector3(0, 0.07, 0.1), Vector3(0.85, 0.6, 1.15))
			KitForms.ball(it, 0.12, felt, Vector3(0, 0.045, -0.1), Vector3(0.8, 0.36, 1.1))
			KitForms.ring(it, 0.05, 0.1, KitForms.paint(Color("f6ead2"), line), Vector3(0, 0.1, -0.02))
			KitForms.ball(it, 0.055, KitForms.paint(Color("ffd36a"), line), Vector3(0, 0.16, 0.16))
		"duck":
			var yellow := KitForms.paint(Color("ffd23f"), line)
			KitForms.ball(it, 0.15, yellow, Vector3(0, 0.1, 0), Vector3(1.0, 0.72, 1.2))
			KitForms.ball(it, 0.1, yellow, Vector3(0, 0.25, 0.09))
			KitForms.ball(it, 0.05, KitForms.paint(Color("f0803c"), line), Vector3(0, 0.235, 0.2), Vector3(1.1, 0.45, 1.0))
			for sx: float in [-1.0, 1.0]:
				KitForms.ball(it, 0.018, KitForms.paint(Color("231c28"), 0.0), Vector3(sx * 0.045, 0.285, 0.172))
				KitForms.ball(it, 0.07, yellow, Vector3(sx * 0.13, 0.12, -0.03), Vector3(0.4, 0.7, 1.2))
		"drumstick":
			var stick := KitForms.tube(it, 0.022, 0.017, 0.5, KitForms.paint(Color("d9a566"), line), Vector3(-0.18, 0.03, 0), Vector3(0, 0, -1.25))
			KitForms.ball(stick, 0.04, KitForms.paint(Color("f6ead2"), line), Vector3(0, 0.26, 0), Vector3(1, 1.3, 1))
		"glasses":
			var gold := KitForms.paint(Color("d9a23c"), line * 0.6)
			var glass := KitForms.paint(Color("cfe8f4"), 0.0, 0.25)
			for sx: float in [-1.0, 1.0]:
				KitForms.ring(it, 0.085, 0.108, gold, Vector3(sx * 0.12, 0.12, 0), Vector3(PI / 2.0, 0, 0))
				KitForms.tube(it, 0.086, 0.086, 0.008, glass, Vector3(sx * 0.12, 0.12, -0.004), Vector3(PI / 2.0, 0, 0), 20)
				KitForms.tube(it, 0.01, 0.01, 0.2, gold, Vector3(sx * 0.225, 0.13, 0), Vector3(-PI / 2.0, 0, 0), 6)
			KitForms.tube(it, 0.01, 0.01, 0.05, gold, Vector3(-0.025, 0.14, 0), Vector3(0, 0, -PI / 2.0), 6)
		"teeth":
			var gum := KitForms.paint(Color("e8788a"), line)
			var tooth := KitForms.paint(Color("fffaf0"), 0.007)
			for row in 2:
				var jaw := Node3D.new()
				jaw.position = Vector3(0, 0.05 + row * 0.13, 0)
				jaw.rotation.x = -0.3 * row
				it.add_child(jaw)
				for i in 9:
					var a := lerpf(-1.35, 1.35, i / 8.0)
					var at := Vector3(sin(a) * 0.14, 0, cos(a) * 0.14)
					KitForms.ball(jaw, 0.042, gum, at)
					KitForms.ball(jaw, 0.027, tooth, at * 1.08 + Vector3(0, 0.032 if row == 0 else -0.032, 0), Vector3(0.9, 1.2, 0.7))
		"comma":
			var iron := KitForms.paint(Color("3a3444"), line)
			KitForms.ball(it, 0.1, iron, Vector3(0.02, 0.25, 0))
			for i in 7:
				var t := i / 6.0
				KitForms.ball(it, lerpf(0.082, 0.02, t), iron, Vector3(0.05 + 0.04 * sin(t * 2.6) - 0.13 * t * t, 0.22 - 0.2 * t, 0))
		"nine":
			var brass := KitForms.paint(Color("e0b04c"), line)
			KitForms.ring(it, 0.05, 0.11, brass, Vector3(0, 0.28, 0), Vector3(PI / 2.0, 0, 0))
			for i in 9:
				var a := lerpf(0.0, -1.35, i / 8.0)
				KitForms.ball(it, 0.031, brass, Vector3(-0.15 + 0.23 * cos(a), 0.26 + 0.23 * sin(a), 0))
		"shadow":
			var shade := KitForms.paint(Color("3b3350"), 0.0)
			KitForms.ball(it, 0.1, shade, Vector3(0, 0.1, 0), Vector3(0.85, 1.0, 0.12))
			KitForms.ball(it, 0.11, shade, Vector3(0, 0.25, 0), Vector3(1.05, 0.95, 0.12))
			for sx: float in [-1.0, 1.0]:
				KitForms.ball(it, 0.075, shade, Vector3(sx * 0.12, 0.33, 0), Vector3(1, 1, 0.14))
				KitForms.ball(it, 0.035, shade, Vector3(sx * 0.1, 0.13, 0), Vector3(1.4, 0.6, 0.2))
				KitForms.ball(it, 0.016, KitForms.paint(Color("d9d2ea"), 0.0, 0.3), Vector3(sx * 0.04, 0.265, 0.014), Vector3(1, 1.2, 0.5))
		"knob":
			var brass := KitForms.paint(Color("e0b04c"), line)
			KitForms.tube(it, 0.13, 0.13, 0.03, brass, Vector3(0, 0, 0), Vector3.ZERO, 20)
			KitForms.tube(it, 0.045, 0.05, 0.12, brass, Vector3(0, 0.02, 0))
			KitForms.ball(it, 0.11, brass, Vector3(0, 0.2, 0), Vector3(1, 0.82, 1))
		"marble":
			KitForms.ball(it, 0.13, KitForms.paint(Color("bfe6ee"), line, 0.1), Vector3(0, 0.13, 0))
			for i in 3:
				KitForms.ball(it, 0.132, KitForms.paint([Color("e8573f"), Color("ffd05a"), Color("3f7fc0")][i], 0.0), Vector3(0, 0.13, 0), Vector3(0.22, 1.0, 1.0)).rotation = Vector3(0, i * PI / 3.0, 0.35)
	return it
