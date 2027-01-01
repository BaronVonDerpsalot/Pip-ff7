class_name TownEffects
extends RefCounted
## Small effects of Tidesend's, each with a switch (debug menu, "Light, sky and fog"), so that they can be compared (THE-358): wobbly light under
## clear water, a bright edge on Pip and the villagers, the sun through leaves and cloth, and light falling into a cave. All are faked in the
## shaders that were there already, by a uniform that is 0 everywhere else: nothing before The Divide has them.
## Whoever makes a material tells `add`. A switch, or a change in the light, then reaches every one that is still alive.

const NAMES := {
	"ripples": ["Wobbly water light", "Bright ripples on the beds of the clear ponds, and thrown on the cave's walls and the cliff by the waterfall."],
	"edge": ["Bright edge", "A thin bright edge on the sunny side of Pip and the villagers."],
	"through": ["Sun through leaves", "Leaves, lily pads and washing glow when the sun is behind them."],
	"shafts": ["Light shafts", "Beams of light falling into the cave, with dust in them. Painted cards, not real fog."],
	"tracks": ["Prints in sand and mud", "Real dents where Pip and others have walked on a beach or a mudbank, and a trench where he wades through mud."],
	"sea_glow": ["Sea that lights up", "At night, steps and ripples in the shallows glow blue, and so does the edge of the sea."],
	"rooms": ["Rooms behind windows", "A room with depth behind every window of the plank houses. Off: dark glass."],
	"puddles": ["Puddles that reflect", "The lanes' puddles hold the town upside down. Off, they hold only the sky."],
	"wood_dusk": ["Swamp Wood: the dark", "The day goes out under the trees."],
	"wood_lamps": ["Swamp Wood: real lamps", "The four nearest lamps light the trees and ground. Off, they only glow."],
	"wood_mist": ["Swamp Wood: mist", "Haze between the trees and low mist lying in the clearings."],
	"wood_firefly": ["Firefly's light: shadows", "Her light is a real lamp, and the trees throw shadows that swing as she moves."],
	"wood_beams": ["Firefly's light: beams", "Her light hangs in the mist, cut into beams by the trees. Needs her shadows on."],
}
const EDGE := Color(1.0, 0.92, 0.8)   ## the edge's colour by day
const TOON := "res://scripts/pip_toon.gdshader"

static var on := {"ripples": true, "edge": true, "through": true, "shafts": true, "tracks": true, "sea_glow": true, "rooms": true, "puddles": true, "wood_dusk": true, "wood_lamps": true, "wood_mist": true, "wood_firefly": true, "wood_beams": true}
static var sun := Color.WHITE        ## how much of the day's sun there is, and its colour against the day's (TownDusk)
static var sun_way := Vector3.UP    ## towards it (tidesend_town.gd)
static var _all := {"ripples": [], "edge": [], "through": [], "shafts": [], "tracks": [], "sea_glow": [], "rooms": [], "puddles": [], "wood_dusk": [], "wood_lamps": [], "wood_mist": [], "wood_firefly": [], "wood_beams": []}   # of {m: WeakRef, name, full}


## `m`'s uniform `name` is `full` while the effect is on, and 0 while it is off.
static func add(effect: String, m: ShaderMaterial, name: String, full: float) -> void:
	var list: Array = _all[effect]
	if list.size() % 200 == 199:   # those of districts that have been put away
		list.assign(list.filter(func(e: Dictionary) -> bool: return (e["m"] as WeakRef).get_ref() != null))
	list.append({"m": weakref(m), "name": name, "full": full})
	m.set_shader_parameter(name, full if on[effect] else 0.0)
	m.set_shader_parameter("rim_colour" if effect == "edge" else "sun_now", sun * EDGE if effect == "edge" else sun)
	if effect == "through":
		m.set_shader_parameter("sun_way", sun_way)


static func switch(effect: String, to: bool) -> void:
	on[effect] = to
	for e: Dictionary in _all[effect]:
		var m := (e["m"] as WeakRef).get_ref() as ShaderMaterial
		if m != null:
			m.set_shader_parameter(e["name"], e["full"] if to else 0.0)


static var wood := false             ## the Swamp Wood stands, so its switches mean something


static func any() -> bool:
	return wood or (_all["ripples"] as Array).any(func(e: Dictionary) -> bool: return (e["m"] as WeakRef).get_ref() != null)


## The bright edge, on everything of a body's that is painted as Pip is.
static func edge(body: Node, strong := 1.0, from := 0.62) -> void:
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var paints: Array[Material] = [mi.material_override]
		for i in mi.get_surface_override_material_count():
			paints.append(mi.get_surface_override_material(i))
		for m in paints:
			if m is ShaderMaterial and (m as ShaderMaterial).shader != null and (m as ShaderMaterial).shader.resource_path == TOON:
				(m as ShaderMaterial).set_shader_parameter("rim_step", from)
				add("edge", m, "rim", strong)


static func light(colour: Color) -> void:
	sun = colour
	for effect: String in _all:
		for e: Dictionary in _all[effect]:
			var m := (e["m"] as WeakRef).get_ref() as ShaderMaterial
			if m != null:
				m.set_shader_parameter("rim_colour" if effect == "edge" else "sun_now", colour * EDGE if effect == "edge" else colour)
