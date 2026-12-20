class_name NpcGfx
extends Node
## NPC graphics levers for the debug menu (Debug > NPC graphics, THE NPC-look thread, 2026-12-15).
##
## Every NPC the game draws goes through Pip's toon fill (pip_toon.gdshader) and hull lines (pip_hull.gdshader):
## villagers (VillagerLive3D), kit creatures (KitCreature) and the market crowd test. This sets the levers on all of
## those materials at once, live, and keeps doing it for NPCs that appear later (a new screen), by walking the tree
## once a second while any lever or model choice is set. Pip's own materials are never touched. Nothing is saved:
## a lever changed here only lives until the game closes, and "Copy values" is how settings are reported back.
##
## Levers whose shader parameters have no effect on a scene simply do nothing there: the painting-light ones
## (light_strength, bounce) need the market crowd's light map, and the screen finish needs crowd_paint.gdshader.

const TOON := preload("res://scripts/pip_toon.gdshader")
const HULL := preload("res://scripts/pip_hull.gdshader")
const PAINT := preload("res://scripts/crowd_paint.gdshader")
const KIT_DIR := "res://assets/creatures/"
## Original kit creature -> its cel-concept version (assets/creatures/<name>/<name>_live.glb).
const CEL_OF := {"general": "general_dark", "fitchwell": "fitchwell_cel", "squirrel": "squirrel_cel"}
## The cel models' textures already carry ink lines, so their outline is scaled back to this share of Pip's.
const CEL_LINE := 0.3
const EVERY := 1.0

## Each lever: key, label, where it goes ("toon" or "hull" material, "line" for the hull thickness multiplier, "paint"
## for the crowd's screen finish, or "tone_dark"/"tone_mid" to scale those colours), shader parameter, default,
## range, step, and a hint. `whole` levers are integers.
const LEVERS: Array[Dictionary] = [
	{"key": "outline", "label": "Outline thickness", "to": "line", "param": "thickness", "def": 1.0, "min": 0.0, "max": 3.0, "step": 0.05,
		"hint": "The ink outline, as a multiple of what the model gets now (cel models start at 0.3 of Pip's, the originals at Pip's full). 0 = no outline."},
	{"key": "wobble", "label": "Outline wobble", "to": "hull", "param": "wobble", "def": 0.6, "min": 0.0, "max": 2.0, "step": 0.05,
		"hint": "How much the outline's thickness varies and boils. 0 = steady line."},
	{"key": "ink_light", "label": "Outline lightness", "to": "ink", "param": "ink", "def": 0.0, "min": 0.0, "max": 1.0, "step": 0.05,
		"hint": "The outline's colour: 0 is the game's dark ink, 1 is white, in between a softer, lighter line."},
	{"key": "bands", "label": "Cel bands", "to": "bands", "param": "edge_lit", "def": 3.0, "min": 2.0, "max": 3.0, "step": 1.0, "whole": true,
		"hint": "How many flat tones the shading has: 3 is the game's (dark, middle, lit), 2 drops the lit band so only dark and middle show."},
	{"key": "edge_mid", "label": "Shadow edge", "to": "toon", "param": "edge_mid", "def": 0.0, "min": -0.6, "max": 0.9, "step": 0.02,
		"hint": "Where the dark band ends (the toon ramp's first step). Higher = more of the body in shadow."},
	{"key": "edge_lit", "label": "Light edge", "to": "toon", "param": "edge_lit", "def": 0.3, "min": 0.0, "max": 1.2, "step": 0.02,
		"hint": "Where the lit band starts (the ramp's second step). Above 1 the middle band takes over: a two-step ramp."},
	{"key": "band_soft", "label": "Band softness", "to": "toon", "param": "band_soft", "def": 0.0, "min": 0.0, "max": 0.4, "step": 0.01,
		"hint": "0 = hard cel bands as Pip. Higher blends the steps."},
	{"key": "shadow_k", "label": "Shadow tone", "to": "tone_dark", "param": "tone_dark", "def": 1.0, "min": 0.4, "max": 1.6, "step": 0.02,
		"hint": "Brightness of the dark band, as a multiple of Pip's. Higher = softer shadows."},
	{"key": "mid_k", "label": "Mid tone", "to": "tone_mid", "param": "tone_mid", "def": 1.0, "min": 0.4, "max": 1.25, "step": 0.02,
		"hint": "Brightness of the middle band, as a multiple of Pip's."},
	{"key": "flatten", "label": "Normal flattening", "to": "toon", "param": "flatten", "def": 0.0, "min": 0.0, "max": 1.0, "step": 0.05,
		"hint": "Blends the surface normals toward the body's own rounded shape, so folds and bumps stop breaking the shading into scraps."},
	{"key": "rim", "label": "Rim light", "to": "toon", "param": "rim", "def": 0.0, "min": 0.0, "max": 1.0, "step": 0.05,
		"hint": "A soft lighter edge on the lit side."},
	{"key": "rim_power", "label": "Rim width", "to": "toon", "param": "rim_power", "def": 2.5, "min": 0.5, "max": 6.0, "step": 0.1,
		"hint": "Lower = a wider rim, higher = a thin one."},
	{"key": "tint_mix", "label": "Light tint amount", "to": "toon", "param": "ambient_mix", "def": 0.0, "min": 0.0, "max": 1.0, "step": 0.05,
		"hint": "How far the tint below goes over the whole NPC (the colour of the painting's light)."},
	{"key": "tint_r", "label": "Light tint red", "to": "tint", "param": "ambient_tint", "def": 1.0, "min": 0.5, "max": 1.3, "step": 0.02,
		"hint": "Red of the light tint. Warm/yellow looks come from red and green over blue."},
	{"key": "tint_g", "label": "Light tint green", "to": "tint", "param": "ambient_tint", "def": 1.0, "min": 0.5, "max": 1.3, "step": 0.02,
		"hint": "Green of the light tint."},
	{"key": "tint_b", "label": "Light tint blue", "to": "tint", "param": "ambient_tint", "def": 1.0, "min": 0.5, "max": 1.3, "step": 0.02,
		"hint": "Blue of the light tint. Raise it (or lower red and green) when the NPCs look too yellow."},
	{"key": "light_strength", "label": "Painting light", "to": "toon", "param": "light_strength", "def": 0.0, "min": 0.0, "max": 1.5, "step": 0.05,
		"hint": "How far the NPC takes the painting's own light at its feet. Only the market crowd scene has the painting's light map."},
	{"key": "bounce", "label": "Ground bounce", "to": "toon", "param": "bounce", "def": 0.0, "min": 0.0, "max": 1.5, "step": 0.05,
		"hint": "The ground's colour reflected up the lower body. Too yellow at the crowd's default: lower it. Market crowd scene only."},
	{"key": "tex_soften", "label": "Texture softness", "to": "toon", "param": "tex_soften", "def": 0.0, "min": 0.0, "max": 5.0, "step": 0.25,
		"hint": "Reads a blurrier version of the Meshy texture, so fine detail stops looking like a photo."},
	{"key": "tex_levels", "label": "Texture levels", "to": "toon", "param": "tex_levels", "def": 0.0, "min": 0.0, "max": 12.0, "step": 1.0, "whole": true,
		"hint": "Steps the texture's brightness into this many flat levels (0 = off)."},
	{"key": "tex_sat", "label": "Texture saturation", "to": "toon", "param": "tex_sat", "def": 1.0, "min": 0.0, "max": 1.6, "step": 0.05,
		"hint": "Colour strength of the texture alone, before shading."},
	{"key": "grade_sat", "label": "Final saturation", "to": "toon", "param": "grade_sat", "def": 1.0, "min": 0.0, "max": 1.6, "step": 0.05,
		"hint": "Colour strength after shading, the NPC's last step."},
	{"key": "grade_lift", "label": "Final lift", "to": "toon", "param": "grade_lift", "def": 0.0, "min": -0.2, "max": 0.2, "step": 0.01,
		"hint": "Adds or takes away overall light after shading."},
	{"key": "painterly", "label": "Screen finish: painterly", "to": "paint", "param": "painterly", "def": 2.0, "min": 0.0, "max": 6.0, "step": 1.0, "whole": true,
		"hint": "The crowd layer's Kuwahara paint filter radius (0 = off). Only where the NPCs are drawn in one shared layer (the market crowd scene)."},
	{"key": "sun_rim", "label": "Screen finish: sun rim", "to": "paint", "param": "sun_rim", "def": 1.0, "min": 0.0, "max": 1.0, "step": 0.05,
		"hint": "The bright edge toward the painting's sun. Market crowd scene only."},
	{"key": "grain", "label": "Screen finish: grain", "to": "paint", "param": "grain_strength", "def": 0.15, "min": 0.0, "max": 0.6, "step": 0.01,
		"hint": "Paper grain over the NPCs. Market crowd scene only."},
]

## Levers the user has moved: key -> value. Empty = everything as the game has it.
static var overrides := {}
## Whether Pip himself takes the levers too (off: his look is never touched).
static var include_pip := false
## -1 = leave each NPC's model alone, 0 = originals, 1 = the cel versions.
static var model_choice := -1
static var status := ""
static var _gen := 1
static var _node: NpcGfx

var _clock := 0.0


## Starts the one node that keeps the levers on the NPCs (a child of the tree root), if it isn't there yet.
static func ensure(tree: SceneTree) -> void:
	if is_instance_valid(_node):
		return
	_node = NpcGfx.new()
	_node.name = "NpcGfx"
	tree.root.add_child(_node)


static func lever(key: String) -> Dictionary:
	for l in LEVERS:
		if l.key == key:
			return l
	return {}


static func value(key: String) -> float:
	return float(overrides.get(key, lever(key).def))


static func set_value(tree: SceneTree, key: String, v: float) -> void:
	overrides[key] = v
	_changed(tree)


static func set_model(tree: SceneTree, choice: int) -> void:
	model_choice = choice
	_changed(tree)


static func reset(tree: SceneTree) -> void:
	overrides.clear()
	model_choice = 0 if model_choice >= 0 else -1
	status = "Back to the game's own settings."
	_changed(tree)


## Applies the levers again now (after a switch such as including Pip).
static func refresh(tree: SceneTree) -> void:
	_changed(tree)


static func _changed(tree: SceneTree) -> void:
	_gen += 1
	ensure(tree)
	_node.apply_all()


## The levers as text to paste back: every lever with its value, a * marking the ones moved off their default.
static func report(tree: SceneTree) -> String:
	var scene := tree.current_scene
	var lines: Array[String] = ["NPC graphics settings (%s)" % (scene.scene_file_path.get_file() if scene else "no scene"),
			"models = %s" % ["unchanged", "originals", "cel versions"][model_choice + 1]]
	for l in LEVERS:
		var moved: bool = overrides.has(l.key)
		lines.append("%s%s = %s" % [l.key, " *" if moved else "", str(snappedf(value(l.key), 0.001))])
	return "\n".join(lines)


## Prints the report, writes it to user://npc_gfx.txt and puts it on the clipboard.
static func copy_report(tree: SceneTree) -> void:
	var text := report(tree)
	print(text)
	DisplayServer.clipboard_set(text)
	var f := FileAccess.open("user://npc_gfx.txt", FileAccess.WRITE)
	if f:
		f.store_string(text + "\n")
	status = "Copied to the clipboard, printed, and saved to user://npc_gfx.txt"


func _process(delta: float) -> void:
	_clock += delta
	if _clock < EVERY:
		return
	_clock = 0.0
	if not overrides.is_empty() or model_choice >= 0:
		apply_all()


## Puts the model choice and every lever on all the NPCs now in the tree.
func apply_all() -> void:
	var root := get_tree().root
	if model_choice >= 0:
		_apply_models(root)
	var saved := overrides
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var skip := _is_pip_or_foe(mi)
		if skip and include_pip and not _is_foe(mi):
			skip = false
		# Pip left out: a material of his that was touched while he was included goes back to the game's own look
		overrides = saved if not (skip and not include_pip) else {}
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_surface_override_material(i) as ShaderMaterial
			if mat == null or mat.shader != TOON:
				continue
			if skip and not mat.has_meta(&"npcgfx_orig"):
				continue
			_apply_toon(mi, mat)
	overrides = saved
	for item: CanvasItem in root.find_children("*", "CanvasItem", true, false):
		var m := item.material as ShaderMaterial
		if m != null and m.shader == PAINT:
			_apply_paint(m)


func _is_foe(node: Node) -> bool:
	var p := node.get_parent()
	while p != null:
		if p is CombatFoeLive3D:
			return true
		p = p.get_parent()
	return false


func _is_pip_or_foe(node: Node) -> bool:
	# a 3D district keeps its own Pip in `_pip` (not a PipLive3D): his materials are never touched either
	var scene := get_tree().current_scene
	var district_pip: Variant = scene.get("_pip") if scene != null else null
	var p := node.get_parent()
	while p != null:
		if p is PipLive3D or p is CombatFoeLive3D or (district_pip != null and p == district_pip):
			return true
		p = p.get_parent()
	return false


## Swaps kit creatures between each original and its cel version: villagers and KitCreature nodes.
func _apply_models(root: Node) -> void:
	for n in get_tree().get_nodes_in_group(&"villagers"):
		var current := str(n.get("creature"))
		var want := _wanted(current)
		if want != "" and want != current and n.has_method("swap_creature"):
			n.call("swap_creature", want)
			_gen += 1
	for kc: KitCreature in root.find_children("*", "KitCreature", true, false):
		var want := _wanted(kc.creature)
		if want != "" and want != kc.creature:
			kc.creature = want
			kc.call("_build")
			_gen += 1


## The creature this one should be under the current model choice, or "" if it has no other version.
func _wanted(current: String) -> String:
	if model_choice == 1:
		return CEL_OF.get(current, "")
	if model_choice == 0:
		for orig: String in CEL_OF:
			if CEL_OF[orig] == current:
				return orig
	return ""


func _creature_of(node: Node) -> String:
	var p := node
	while p != null:
		var c: Variant = p.get("creature")
		if c is String and c != "":
			return c
		p = p.get_parent()
	return ""


static func _is_cel(creature: String) -> bool:
	return creature in CEL_OF.values()


## The shader's own default for a parameter, as a Vector3 when it is a colour.
func _default_of(shader: Shader, param: String) -> Variant:
	return RenderingServer.shader_get_parameter_default(shader.get_rid(), param)


func _apply_toon(mi: MeshInstance3D, mat: ShaderMaterial) -> void:
	if mat.get_meta(&"npcgfx_gen", 0) == _gen:
		return
	mat.set_meta(&"npcgfx_gen", _gen)
	# The game's own values, saved the first time we touch this material so reset can put them back.
	if not mat.has_meta(&"npcgfx_orig"):
		var orig := {}
		for l in LEVERS:
			if l.to in ["toon", "tone_dark", "tone_mid", "tint"] and not orig.has(l.param):
				var v: Variant = mat.get_shader_parameter(l.param)
				orig[l.param] = v if v != null else _default_of(mat.shader, l.param)
		mat.set_meta(&"npcgfx_orig", orig)
	var orig_vals: Dictionary = mat.get_meta(&"npcgfx_orig")
	for l in LEVERS:
		match l.to:
			"toon":
				var v: Variant = overrides.get(l.key, orig_vals[l.param])
				mat.set_shader_parameter(l.param, v)
			"tone_dark", "tone_mid":
				var base: Vector3 = _vec3(orig_vals[l.param])
				var k: float = value(l.key)
				mat.set_shader_parameter(l.param, (base * k).clamp(Vector3.ZERO, Vector3.ONE * 1.5))
	if overrides.has("tint_r") or overrides.has("tint_g") or overrides.has("tint_b"):
		var t := Vector3(value("tint_r"), value("tint_g"), value("tint_b"))
		mat.set_shader_parameter("ambient_tint", t)
	else:
		mat.set_shader_parameter("ambient_tint", _vec3(orig_vals["ambient_tint"]))
	if int(value("bands")) == 2:
		mat.set_shader_parameter("edge_lit", 1.2)  # past 1 the lit band never starts: dark and middle only
	# Normal flattening works round the mesh's own centre.
	mat.set_shader_parameter("flat_centre", mi.get_aabb().get_center())
	if mat.next_pass is ShaderMaterial and (mat.next_pass as ShaderMaterial).shader == HULL:
		_apply_hull(mat.next_pass as ShaderMaterial, _creature_of(mi))


func _apply_hull(hull: ShaderMaterial, creature: String) -> void:
	if hull.get_meta(&"npcgfx_gen", 0) == _gen:
		return
	hull.set_meta(&"npcgfx_gen", _gen)
	if not hull.has_meta(&"npcgfx_thick"):
		var t: Variant = hull.get_shader_parameter("thickness")
		hull.set_meta(&"npcgfx_thick", float(t) if t != null else 0.022)
		var w: Variant = hull.get_shader_parameter("wobble")
		hull.set_meta(&"npcgfx_wobble", float(w) if w != null else 0.6)
	var base: float = hull.get_meta(&"npcgfx_thick")
	# The base was read once, from the model it first dressed: a swap builds a fresh hull, so it is always that model's own.
	var k := CEL_LINE if (_is_cel(creature) and model_choice >= 0) else 1.0
	hull.set_shader_parameter("thickness", base * k * value("outline"))
	if not hull.has_meta(&"npcgfx_ink"):
		var ink: Variant = hull.get_shader_parameter("ink")
		if ink == null:
			ink = _default_of(hull.shader, "ink")
		hull.set_meta(&"npcgfx_ink", ink if ink is Color else Color(0.16, 0.10, 0.09, 1.0))
	var ink0: Color = hull.get_meta(&"npcgfx_ink")
	hull.set_shader_parameter("ink", ink0.lerp(Color(1, 1, 1, ink0.a), value("ink_light")))
	var wobble_now: float = float(overrides.get("wobble", hull.get_meta(&"npcgfx_wobble")))
	hull.set_shader_parameter("wobble", wobble_now)


func _apply_paint(mat: ShaderMaterial) -> void:
	if mat.get_meta(&"npcgfx_gen", 0) == _gen:
		return
	mat.set_meta(&"npcgfx_gen", _gen)
	if not mat.has_meta(&"npcgfx_orig"):
		var orig := {}
		for l in LEVERS:
			if l.to == "paint":
				var v: Variant = mat.get_shader_parameter(l.param)
				orig[l.param] = v if v != null else _default_of(mat.shader, l.param)
		mat.set_meta(&"npcgfx_orig", orig)
	var orig_vals: Dictionary = mat.get_meta(&"npcgfx_orig")
	for l in LEVERS:
		if l.to == "paint":
			var v: Variant = overrides.get(l.key, orig_vals[l.param])
			mat.set_shader_parameter(l.param, int(v) if l.param == "painterly" else v)


func _vec3(v: Variant) -> Vector3:
	if v is Color:
		return Vector3(v.r, v.g, v.b)
	if v is Vector3:
		return v
	return Vector3.ONE
