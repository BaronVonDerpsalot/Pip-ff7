extends "res://scripts/market_crowd_test.gd"
## Villager variety test (villager variation kit, colour half): the market crowd test with about 50
## villagers, each given a dusty colourway (fur and belly), clothes (a cut and a colourway, main and trim)
## and hat and bag colours from the palettes, on top of the crowd test's bone builds and props. Only the
## families' plain bodies are used: the named skins (Bulratha, Nutley...) are characters, not crowd.
## Left and right switch the colours off and on for comparison; up and down still add and remove ten.
## Colours: tools/villager_palettes.py. Regions and outfits: scripts/villager_look.gd.

## The fur colour of each family's own texture, which the shader keys the fur from, and how far from it
## still counts as fur (the squirrel's fur runs from red to orange-brown, so it reaches further).
const FUR_KEYS := {"frog": [Color("6f8070"), 0.22], "squirrel": [Color("8c4234"), 0.42]}

## Share of villagers given clothes, and of those, a hat or bag from the props.
@export_range(0.0, 1.0) var clothed_share := 0.8
@export var varied := true

var _look := {}
var _hulls := {}
var _textures := {}


func _ready() -> void:
	for fam: String in families:
		families[fam]["skins"] = [""]
	# Hats suit squirrels too.
	families["squirrel"]["props"].append(["reed_crown", "Head", Vector3(0, 0.1, 0.0), 0.42])
	super._ready()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("move_left") or event.is_action_pressed("move_right"):
		varied = not varied
		for person in _people:
			_show_look(person["body"], varied)
		return
	super._unhandled_input(event)


## Called by the crowd test for each body, then for each of its props (so the props take the body's look).
func _dress(node: Node, _skin: Texture2D, _tint: Color, line: float, mats: Array[ShaderMaterial]) -> void:
	var skel := _find(node, "Skeleton3D") as Skeleton3D
	if skel:
		var fam := "frog" if (node.scene_file_path.contains("frog")) else "squirrel"
		var cuts := VillagerLook.CUTS.keys()
		var skin := _rng.randi() % VillagerLook.skin_rows(fam)
		_look = {
			"skin": skin,
			"cloth": VillagerLook.contrasting_cloth(fam, skin, _rng),
			"cut": cuts[1 + _rng.randi() % (cuts.size() - 1)] if _rng.randf() < clothed_share else "none",
		}
		node.set_meta("look", _look)
		for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			VillagerLook.bake(mi, skel)
			var tex := _texture_of(mi)
			mi.material_override = VillagerLook.body_material(fam, tex, FUR_KEYS[fam][0], FUR_KEYS[fam][1], _hull(line))
		_show_look(node, varied)
		return
	# A prop: recoloured if it has a slot, else drawn as the crowd test draws it.
	var prop := node.scene_file_path.get_file().get_basename()
	if not VillagerLook.PROP_SLOTS.has(prop):
		super._dress(node, null, Color.WHITE, line, mats)
		return
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = VillagerLook.prop_material(prop, _texture_of(mi), _hull(line))
		mi.set_instance_shader_parameter("cloth_row", _look["cloth"] if varied else -1)


## Puts a body's look on (or back to its own colours), props included.
func _show_look(body: Node, on: bool) -> void:
	var look: Dictionary = body.get_meta("look")
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var mat := mi.material_override as ShaderMaterial
		if mat == null or mat.shader != VillagerLook.SHADER:
			continue
		if mat.get_shader_parameter("is_prop"):
			mi.set_instance_shader_parameter("cloth_row", look["cloth"] if on else -1)
		else:
			VillagerLook.apply(mi, look["skin"] if on else -1, look["cloth"], look["cut"] if on else "none")


## One hull material per line thickness (rounded), so villagers share materials.
func _hull(line: float) -> ShaderMaterial:
	var k := snappedf(line, 0.004)
	if not _hulls.has(k):
		var hull := ShaderMaterial.new()
		hull.shader = HULL
		hull.set_shader_parameter("thickness", k)
		_hulls[k] = hull
	return _hulls[k]


func _texture_of(mi: MeshInstance3D) -> Texture2D:
	if _textures.has(mi.mesh):
		return _textures[mi.mesh]
	var src := mi.mesh.surface_get_material(0)
	var tex: Texture2D = (src as BaseMaterial3D).albedo_texture if src is BaseMaterial3D else null
	_textures[mi.mesh] = tex
	return tex
